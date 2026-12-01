import 'package:dartssh2/dartssh2.dart';

import '../../ssh/data/ssh_connection.dart';

/// Runs one-off commands on the server through ephemeral `exec` channels.
///
/// The interactive shell keeps its own channel, so a telemetry query never
/// disturbs the terminal, and a long `docker logs` never blocks the prompt.
/// Output is returned in memory only; nothing is logged.
class RemoteExecService {
  RemoteExecService(this.connection);

  final SshConnection connection;

  static const defaultTimeout = Duration(seconds: 20);

  Future<SshCommandResult> run(String command, {Duration? timeout}) =>
      connection.execute(command, timeout: timeout ?? defaultTimeout);

  /// Runs [command] and throws when it exits non-zero.
  Future<String> runChecked(String command, {Duration? timeout}) async {
    final result = await run(command, timeout: timeout);
    if (!result.succeeded) {
      throw RemoteCommandException(
        command: command,
        exitCode: result.exitCode,
        stderr: result.stderr,
      );
    }
    return result.stdout;
  }

  /// Opens a long-lived command channel for live output. The caller owns the
  /// returned session and must close it when done.
  Future<SSHSession> start(String command) => connection.startCommand(command);

  /// POSIX single-quote escaping: the only safe way to embed a user value.
  static String quote(String value) => "'${value.replaceAll("'", "'\\''")}'";
}

/// A remote command that exited non-zero.
///
/// [stderr] stays in memory for diagnostics; the UI shows a generic, localized
/// message instead of the raw server output.
class RemoteCommandException implements Exception {
  const RemoteCommandException({
    required this.command,
    required this.exitCode,
    required this.stderr,
  });

  final String command;
  final int exitCode;
  final String stderr;

  /// True when the command failed because `sudo -n` needed a password.
  bool get needsSudo =>
      stderr.toLowerCase().contains('sudo') &&
      (stderr.contains('password is required') ||
          stderr.contains('a terminal is required') ||
          stderr.contains('no tty present'));

  @override
  String toString() => 'RemoteCommandException($exitCode)';
}
