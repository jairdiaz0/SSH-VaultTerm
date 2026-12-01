import '../domain/server_capabilities.dart';
import 'remote_exec_service.dart';

/// Detects Docker and the current permissions with one cheap `exec` call.
///
/// Every probe is independent (`;` instead of `&&`), so a missing tool never
/// hides the rest of the answer.
class ServerDetectionService {
  ServerDetectionService(this.exec);

  final RemoteExecService exec;

  static const _command =
      "printf 'DOCKER='; command -v docker >/dev/null 2>&1 && echo 1 || echo 0; "
      "printf 'GROUP='; id -nG 2>/dev/null | grep -qw docker && echo 1 || echo 0; "
      "printf 'ROOT='; [ \"\$(id -u)\" = 0 ] && echo 1 || echo 0";

  Future<ServerCapabilities> detect() async {
    final result = await exec.run(
      _command,
      timeout: const Duration(seconds: 8),
    );
    final values = <String, String>{};
    for (final line in result.stdout.split('\n')) {
      final index = line.indexOf('=');
      if (index <= 0) continue;
      values[line.substring(0, index).trim()] = line
          .substring(index + 1)
          .trim();
    }
    return ServerCapabilities(
      hasDocker: values['DOCKER'] == '1',
      dockerGroup: values['GROUP'] == '1',
      isRoot: values['ROOT'] == '1',
      detected: result.succeeded,
    );
  }
}
