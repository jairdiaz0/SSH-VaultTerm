import 'dart:async';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';

import '../../ssh/data/ssh_connection.dart';

/// An encrypted local port forward to a service on the server.
///
/// Only `127.0.0.1` is bound, so nothing is exposed to the network: the
/// forwarded service is reachable from this machine and nowhere else. Closing
/// the tunnel drops every proxied socket.
class LocalTunnel {
  LocalTunnel._({
    required this.localPort,
    required this.remoteHost,
    required this.remotePort,
  });

  final int localPort;
  final String remoteHost;
  final int remotePort;

  ServerSocket? _server;
  final List<Socket> _sockets = [];
  final List<SSHForwardChannel> _forwards = [];
  bool _closed = false;

  bool get isActive => !_closed;

  String get localUrl => 'http://127.0.0.1:$localPort';

  String get origin => '127.0.0.1:$localPort';

  String get destination => '$remoteHost:$remotePort';

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final socket in _sockets) {
      try {
        socket.destroy();
      } catch (_) {
        // Already gone.
      }
    }
    _sockets.clear();
    for (final forward in _forwards) {
      try {
        unawaited(forward.sink.close());
      } catch (_) {
        // Already gone.
      }
    }
    _forwards.clear();
    try {
      await _server?.close();
    } catch (_) {
      // Already gone.
    }
    _server = null;
  }
}

/// Binds a loopback port and forwards it to [remotePort] on the server.
///
/// [preferredLocalPort] is tried first; if it is taken (or out of range) a free
/// ephemeral port is used instead, and the caller can read the real port from
/// [LocalTunnel.localPort].
Future<LocalTunnel> openLocalTunnel(
  SshConnection connection, {
  required int remotePort,
  String remoteHost = '127.0.0.1',
  int preferredLocalPort = 0,
}) async {
  ServerSocket? server;
  if (preferredLocalPort > 0 && preferredLocalPort <= 65535) {
    try {
      server = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        preferredLocalPort,
      );
    } on SocketException {
      server = null;
    }
  }
  server ??= await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final tunnel = LocalTunnel._(
    localPort: server.port,
    remoteHost: remoteHost,
    remotePort: remotePort,
  );
  tunnel._server = server;
  server.listen((socket) {
    unawaited(() async {
      try {
        final forward = await connection.client.forwardLocal(
          remoteHost,
          remotePort,
        );
        tunnel._forwards.add(forward);
        tunnel._sockets.add(socket);
        unawaited(forward.stream.cast<List<int>>().pipe(socket));
        unawaited(socket.cast<List<int>>().pipe(forward.sink));
      } catch (_) {
        // A refused forward must not leave a dangling socket behind.
        socket.destroy();
      }
    }());
  });
  return tunnel;
}
