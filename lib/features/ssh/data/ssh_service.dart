import 'dart:async';

import 'package:dartssh2/dartssh2.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/app_logger.dart';
import '../../../shared/models/connection.dart';
import '../../connections/data/credential_service.dart';
import '../domain/host_key_verifier.dart';
import '../domain/private_key_inspector.dart';
import '../domain/ssh_connection_state.dart';
import '../domain/ssh_error_mapper.dart';
import 'known_host_repository.dart';
import 'ssh_connection.dart';

/// Opens a TCP socket to an SSH server. Injected so tests can simulate
/// unreachable hosts without touching the network.
typedef SshSocketOpener = Future<SSHSocket> Function(
  String host,
  int port, {
  Duration? timeout,
});

Future<SSHSocket> _connectSocket(String host, int port, {Duration? timeout}) =>
    SSHSocket.connect(host, port, timeout: timeout);

typedef SshProgress = void Function(SshConnectionState state);

/// Opens SSH sessions for one unlocked profile.
///
/// Credentials are read from the secret store only when a connection starts;
/// host keys are verified through [TofuHostKeyVerifier] and persisted in the
/// profile database. Nothing here logs a secret, a command or terminal output.
class SshService {
  SshService({
    required this.profileId,
    required this.credentials,
    required this.knownHosts,
    required this.logger,
    SshSocketOpener? openSocket,
    this.connectTimeout = const Duration(seconds: 20),
    this.handshakeTimeout = const Duration(seconds: 20),
    this.authTimeout = const Duration(seconds: 30),
    this.keepAliveInterval = const Duration(seconds: 10),
    DateTime Function()? clock,
  }) : _openSocket = openSocket ?? _connectSocket,
       _clock = clock ?? DateTime.now;

  final String profileId;
  final CredentialService credentials;
  final KnownHostRepository knownHosts;
  final AppLogger logger;

  final Duration connectTimeout;
  final Duration handshakeTimeout;
  final Duration authTimeout;
  final Duration keepAliveInterval;

  final SshSocketOpener _openSocket;
  final DateTime Function() _clock;

  /// Connects and authenticates, reporting every state through [onProgress].
  ///
  /// [confirmHostKey] is mandatory: an unknown host key must be confirmed by the
  /// user, and a changed one is refused without asking. Throws an
  /// [AppException] whose code is safe to display; the returned connection is
  /// already authenticated.
  Future<SshConnection> connect(
    Connection connection, {
    required HostKeyConfirmation confirmHostKey,
    SshProgress? onProgress,
  }) async {
    final credentialId = connection.credentialId;
    if (credentialId == null || credentialId.isEmpty) {
      failWith(AppErrorCode.credentialMissing, cause: 'no credential id');
    }
    final secret = await credentials.load(
      profileId: profileId,
      credentialId: credentialId,
    );
    if (secret == null || secret.isEmpty) {
      failWith(AppErrorCode.credentialMissing, cause: 'no stored secret');
    }

    final material = _authMaterial(connection, secret);
    final endpoints = _endpoints(connection);

    onProgress?.call(const SshConnectionState(SshConnectionStatus.connecting));

    Object? lastError;
    StackTrace? lastStackTrace;
    AppErrorCode? lastCode;

    for (final endpoint in endpoints) {
      // Host keys are stored per (connection, host, port), so each endpoint
      // verifies its own key. The same physical server presents the same key on
      // the LAN and the VPN, but a different host must never inherit a trust
      // decision silently.
      final verifier = TofuHostKeyVerifier(
        connectionId: connection.id,
        hostname: endpoint.hostname,
        port: endpoint.port,
        knownHosts: knownHosts,
        confirm: _progressHostKey(onProgress, confirmHostKey),
        clock: _clock,
      );

      SSHClient? client;
      try {
        final socket = await _openSocket(
          endpoint.hostname,
          endpoint.port,
          timeout: endpoint.timeout,
        );
        final created = SSHClient(
          socket,
          username: connection.username,
          onVerifyHostKey: (keyType, fingerprint) async {
            final accepted = await verifier.verify(keyType, fingerprint);
            if (accepted) {
              onProgress?.call(
                const SshConnectionState(SshConnectionStatus.authenticating),
              );
            }
            return accepted;
          },
          identities: material.identities,
          onPasswordRequest: material.password == null
              ? null
              : () => material.password,
          keepAliveInterval: keepAliveInterval,
          handshakeTimeout: handshakeTimeout,
          authTimeout: authTimeout,
          // Host key verification is never disabled: dartssh2's own default is
          // false and the app keeps it that way on purpose.
        );
        client = created;
        await created.authenticated;
      } catch (error, stackTrace) {
        try {
          await client?.close();
        } catch (_) {
          // Best effort: the next endpoint (or the final error) is what matters.
        }
        lastError = error;
        lastStackTrace = stackTrace;
        lastCode = verifier.lastAccepted == false
            ? (verifier.status == HostKeyStatus.changed
                  ? AppErrorCode.hostKeyChanged
                  : AppErrorCode.hostKeyRejected)
            : mapSshError(error);
        // A host key decision is final: never pivot to another endpoint and
        // never return a second prompt for a key the user rejected.
        if (lastCode == AppErrorCode.hostKeyChanged ||
            lastCode == AppErrorCode.hostKeyRejected) {
          logger.warning('ssh.connect.failed', {
            'connection': connection.id,
            'code': lastCode.name,
          });
          onProgress?.call(
            SshConnectionState(SshConnectionStatus.failed, errorCode: lastCode),
          );
          throw AppException(lastCode, cause: error, stackTrace: stackTrace);
        }
        // This endpoint was unreachable: try the next one (failover).
        continue;
      }

      logger.info('ssh.connected', {
        'connection': connection.id,
        'host': endpoint.hostname,
        'port': endpoint.port,
        if (endpoint.isFailover) 'failover': true,
      });
      onProgress?.call(const SshConnectionState(SshConnectionStatus.connected));
      return SshConnection(connection: connection, client: client);
    }

    final code = lastCode ?? AppErrorCode.connectionFailed;
    logger.warning('ssh.connect.failed', {
      'connection': connection.id,
      'code': code.name,
    });
    onProgress?.call(
      SshConnectionState(SshConnectionStatus.failed, errorCode: code),
    );
    throw AppException(code, cause: lastError, stackTrace: lastStackTrace);
  }

  /// How long a non-final endpoint gets before the next one is tried.
  static const _failoverProbe = Duration(milliseconds: 1200);

  /// Ordered endpoints to try.
  ///
  /// Without failover this is just the primary host. With failover it tries the
  /// local LAN address, then the primary host, then the VPN/DDNS address. Every
  /// endpoint except the last only gets [_failoverProbe], so an unreachable LAN
  /// never stalls the whole timeout before the VPN is reached.
  List<_SshEndpoint> _endpoints(Connection connection) {
    final hosts = <String>[];
    final seen = <String>{};
    void add(String? host) {
      final value = host?.trim() ?? '';
      if (value.isEmpty) return;
      if (!seen.add('$value:${connection.port}')) return;
      hosts.add(value);
    }

    if (connection.enableFailover) {
      add(connection.localHostname);
      add(connection.hostname);
      add(connection.remoteHostname);
    } else {
      add(connection.hostname);
    }
    if (hosts.isEmpty) add(connection.hostname);

    return [
      for (var index = 0; index < hosts.length; index++)
        _SshEndpoint(
          hostname: hosts[index],
          port: connection.port,
          timeout: (!connection.enableFailover || index == hosts.length - 1)
              ? connectTimeout
              : _failoverProbe,
          isFailover: connection.enableFailover && index > 0,
        ),
    ];
  }

  HostKeyConfirmation _progressHostKey(
    SshProgress? onProgress,
    HostKeyConfirmation confirm,
  ) {
    return (challenge) async {
      onProgress?.call(
        const SshConnectionState(SshConnectionStatus.awaitingHostKey),
      );
      try {
        return await confirm(challenge);
      } catch (_) {
        // A prompt that blows up (window closed, for instance) is a refusal,
        // never an implicit acceptance.
        return false;
      }
    };
  }

  ({List<SSHKeyPair>? identities, String? password}) _authMaterial(
    Connection connection,
    CredentialSecret secret,
  ) {
    switch (connection.authType) {
      case AuthenticationType.password:
        final password = secret.password;
        if (password == null || password.isEmpty) {
          failWith(AppErrorCode.credentialMissing, cause: 'no password');
        }
        return (identities: null, password: password);
      case AuthenticationType.privateKey:
        final pem = secret.privateKeyPem;
        if (pem == null || pem.isEmpty) {
          failWith(AppErrorCode.credentialMissing, cause: 'no private key');
        }
        return (
          identities: PrivateKeyInspector.decode(
            pem,
            passphrase: secret.passphrase,
          ),
          password: null,
        );
    }
  }
}

/// One host to attempt, with the timeout it gets before the next is tried.
class _SshEndpoint {
  const _SshEndpoint({
    required this.hostname,
    required this.port,
    required this.timeout,
    required this.isFailover,
  });

  final String hostname;
  final int port;
  final Duration timeout;
  final bool isFailover;
}
