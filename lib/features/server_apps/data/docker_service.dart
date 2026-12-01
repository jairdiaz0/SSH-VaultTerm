import 'dart:convert';

import 'package:dartssh2/dartssh2.dart';

import '../domain/container_stats.dart';
import '../domain/docker_container.dart';
import '../domain/docker_disk_usage.dart';
import '../domain/docker_inspect.dart';
import 'remote_exec_service.dart';

/// A live `docker logs -f` stream. Closing it cancels the follow.
class DockerLogFollow {
  DockerLogFollow._(this._session);

  final SSHSession _session;
  bool _closed = false;

  /// Lines as Docker writes them. The command redirects stderr into stdout so
  /// errors are visible in the same stream.
  Stream<String> get lines => _session.stdout
      .cast<List<int>>()
      .transform(utf8.decoder)
      .transform(const LineSplitter());

  /// Stops the follow and releases the channel.
  Future<void> cancel() async {
    if (_closed) return;
    _closed = true;
    try {
      _session.close();
    } catch (_) {
      // Already gone.
    }
  }
}

/// Native Docker control over SSH `exec` channels. No agent, no API socket:
/// just the `docker` CLI the server already has.
class DockerService {
  DockerService(this.exec, {this.useSudo = false});

  final RemoteExecService exec;

  /// Prefix commands with `sudo -n` when the user is not in the `docker` group.
  ///
  /// `-n` never prompts, so a missing permission fails fast instead of leaving
  /// a channel waiting for a password nobody can type.
  final bool useSudo;

  static const _jsonFormat = '{{json .}}';

  String _docker(String arguments) {
    final command = 'docker $arguments';
    return useSudo ? 'sudo -n $command' : command;
  }

  Future<List<DockerContainer>> listContainers() async {
    final result = await exec.run(
      _docker("ps -a --no-trunc --format '$_jsonFormat'"),
      timeout: const Duration(seconds: 20),
    );
    if (!result.succeeded) {
      throw RemoteCommandException(
        command: 'docker ps',
        exitCode: result.exitCode,
        stderr: result.stderr,
      );
    }
    return _parseLines(result.stdout, DockerContainer.fromJsonLine);
  }

  Future<List<ContainerStats>> stats() async {
    final result = await exec.run(
      _docker("stats --no-stream --format '$_jsonFormat'"),
      timeout: const Duration(seconds: 25),
    );
    if (!result.succeeded) {
      throw RemoteCommandException(
        command: 'docker stats',
        exitCode: result.exitCode,
        stderr: result.stderr,
      );
    }
    return _parseLines(result.stdout, ContainerStats.fromJsonLine);
  }

  Future<void> start(String container) =>
      _action('start', container, timeout: const Duration(seconds: 40));

  Future<void> stop(String container) =>
      _action('stop', container, timeout: const Duration(seconds: 60));

  Future<void> restart(String container) =>
      _action('restart', container, timeout: const Duration(seconds: 60));

  Future<void> _action(
    String verb,
    String container, {
    required Duration timeout,
  }) async {
    final result = await exec.run(
      _docker('$verb ${RemoteExecService.quote(container)}'),
      timeout: timeout,
    );
    if (!result.succeeded) {
      throw RemoteCommandException(
        command: 'docker $verb',
        exitCode: result.exitCode,
        stderr: result.stderr,
      );
    }
  }

  /// One-shot log snapshot, kept for diagnostics and tests.
  Future<String> logs(String container, {int tail = 200}) async {
    final result = await exec.run(
      _docker('logs --tail $tail ${RemoteExecService.quote(container)} 2>&1'),
      timeout: const Duration(seconds: 25),
    );
    return result.stdout;
  }

  /// Starts `docker logs -f --tail 200` on a dedicated channel.
  Future<DockerLogFollow> followLogs(String container, {int tail = 200}) async {
    final session = await exec.start(
      _docker(
        'logs -f --tail $tail ${RemoteExecService.quote(container)} 2>&1',
      ),
    );
    return DockerLogFollow._(session);
  }

  /// Full inspection for the details sheet.
  Future<ContainerInspection?> inspect(String container) async {
    final result = await exec.run(
      _docker('inspect ${RemoteExecService.quote(container)}'),
      timeout: const Duration(seconds: 20),
    );
    if (!result.succeeded) return null;
    return ContainerInspection.fromJson(result.stdout);
  }

  /// Command the terminal runs to get a shell inside the container.
  ///
  /// `/bin/sh` first; `/bin/bash` only runs when the first exec fails (missing
  /// shell), never after the user simply exits the shell with status 0.
  String shellCommand(String container) {
    final name = RemoteExecService.quote(container);
    final prefix = useSudo ? 'sudo -n ' : '';
    return '${prefix}docker exec -it $name /bin/sh || '
        '${prefix}docker exec -it $name /bin/bash';
  }

  Future<List<DockerDiskUsage>> diskUsage() async {
    final result = await exec.run(
      _docker("system df --format '$_jsonFormat'"),
      timeout: const Duration(seconds: 20),
    );
    if (!result.succeeded) return const [];
    return _parseLines(result.stdout, DockerDiskUsage.fromJsonLine);
  }

  /// `docker image prune -f`: removes dangling images only.
  Future<void> pruneImages() async {
    final result = await exec.run(
      _docker('image prune -f'),
      timeout: const Duration(seconds: 120),
    );
    if (!result.succeeded) {
      throw RemoteCommandException(
        command: 'docker image prune',
        exitCode: result.exitCode,
        stderr: result.stderr,
      );
    }
  }

  /// `docker system prune -f`: stopped containers, unused networks, dangling
  /// images and build cache. Never adds `-a` or `--volumes`.
  Future<void> pruneSystem() async {
    final result = await exec.run(
      _docker('system prune -f'),
      timeout: const Duration(minutes: 3),
    );
    if (!result.succeeded) {
      throw RemoteCommandException(
        command: 'docker system prune',
        exitCode: result.exitCode,
        stderr: result.stderr,
      );
    }
  }

  List<T> _parseLines<T>(String output, T? Function(String line) parse) {
    final items = <T>[];
    for (final line in output.split('\n')) {
      final item = parse(line);
      if (item != null) items.add(item);
    }
    return items;
  }
}
