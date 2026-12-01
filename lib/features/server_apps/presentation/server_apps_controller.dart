import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../../../shared/models/connection.dart';
import '../../ssh/data/ssh_connection.dart';
import '../data/docker_service.dart';
import '../data/hardware_telemetry_service.dart';
import '../data/local_tunnel.dart';
import '../data/remote_exec_service.dart';
import '../data/server_detection_service.dart';
import '../domain/container_filter.dart';
import '../domain/container_stats.dart';
import '../domain/docker_container.dart';
import '../domain/docker_disk_usage.dart';
import '../domain/docker_inspect.dart';
import '../domain/hardware_metrics.dart';
import '../domain/server_capabilities.dart';

/// What went wrong in the last action, so the UI can pick a localized message
/// instead of showing raw server output.
enum ServerAppsError { commandFailed, sudoRequired, tunnelFailed }

/// One open SSH tunnel to a published container port.
class ContainerTunnel {
  const ContainerTunnel({
    required this.containerName,
    required this.port,
    required this.tunnel,
  });

  final String containerName;
  final ContainerPort port;
  final LocalTunnel tunnel;

  String get key => '$containerName:${port.containerPort}/${port.protocol}';
}

/// Drives the "Servidor / Apps" panel.
///
/// Polling only runs while the panel is visible: [setVisible] starts and stops
/// the timer, so a terminal-only session never spends a single extra channel.
/// Notifications raised during a build are deferred to the next frame, so a
/// widget mounted inside a `LayoutBuilder` never triggers
/// `setState() called during build`.
class ServerAppsController extends ChangeNotifier {
  ServerAppsController({
    required this.ssh,
    required this.connection,
    this.pollInterval = const Duration(seconds: 5),
  });

  final SshConnection ssh;
  final Connection connection;
  final Duration pollInterval;

  late final RemoteExecService _exec = RemoteExecService(ssh);
  late final ServerDetectionService _detection = ServerDetectionService(_exec);
  late final HardwareTelemetryService _telemetry = HardwareTelemetryService(
    _exec,
  );

  DockerService? _docker;
  Timer? _timer;
  bool _visible = false;
  bool _disposed = false;
  bool _loading = false;
  int _generation = 0;

  ServerCapabilities _capabilities = const ServerCapabilities();
  HardwareMetrics _metrics = const HardwareMetrics();
  List<DockerContainer> _containers = const [];
  List<DockerDiskUsage> _diskUsage = const [];
  Map<String, ContainerStats> _stats = const {};
  ServerAppsError? _error;
  final List<ContainerTunnel> _tunnels = [];

  ContainerFilter _filter = ContainerFilter.all;
  String _query = '';
  final Set<String> _collapsedGroups = {};

  ServerCapabilities get capabilities => _capabilities;
  HardwareMetrics get metrics => _metrics;
  List<DockerContainer> get containers => _containers;
  List<DockerDiskUsage> get diskUsage => _diskUsage;
  Map<String, ContainerStats> get stats => _stats;
  ServerAppsError? get error => _error;
  bool get isLoading => _loading;
  bool get isVisible => _visible;

  ContainerFilter get filter => _filter;
  String get query => _query;

  /// True once detection finished and found something worth showing.
  bool get isAvailable => _capabilities.hasServerApps;

  /// Containers that match the current search and filter.
  List<DockerContainer> get visibleContainers =>
      ContainerQuery.apply(_containers, filter: _filter, query: _query);

  /// Visible containers grouped by Compose project.
  List<ContainerGroup> get groups => ContainerQuery.group(visibleContainers);

  bool isGroupCollapsed(String? project) =>
      _collapsedGroups.contains(project ?? '__loose__');

  List<ContainerTunnel> get tunnels => List.unmodifiable(_tunnels);

  ContainerTunnel? tunnelFor(DockerContainer container, ContainerPort port) {
    final key = '${container.name}:${port.containerPort}/${port.protocol}';
    for (final tunnel in _tunnels) {
      if (tunnel.key == key) return tunnel;
    }
    return null;
  }

  int get reclaimableBytes =>
      _diskUsage.fold(0, (total, row) => total + row.reclaimableBytes);

  void setFilter(ContainerFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    _notify();
  }

  void setQuery(String query) {
    if (_query == query) return;
    _query = query;
    _notify();
  }

  void toggleGroup(String? project) {
    final key = project ?? '__loose__';
    if (!_collapsedGroups.remove(key)) _collapsedGroups.add(key);
    _notify();
  }

  /// Runs detection once. Cheap, and safe to call after every connect.
  Future<void> detect() async {
    try {
      final capabilities = await _detection.detect();
      if (_disposed) return;
      _capabilities = capabilities;
      _docker = capabilities.hasDocker
          ? DockerService(_exec, useSudo: !capabilities.dockerAccessible)
          : null;
      _notify();
      if (_visible && capabilities.hasDocker) unawaited(refresh());
    } catch (_) {
      // A host without a POSIX shell simply has no server apps: stay hidden.
      if (_disposed) return;
      _capabilities = const ServerCapabilities(detected: true);
      _notify();
    }
  }

  /// Starts or stops the polling loop. Safe to call from `initState`: any
  /// notification raised here is deferred to after the current frame.
  void setVisible(bool visible) {
    if (_disposed || _visible == visible) return;
    _visible = visible;
    if (visible) {
      _timer?.cancel();
      _timer = Timer.periodic(pollInterval, (_) => unawaited(refresh()));
      unawaited(refresh());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> refresh() async {
    if (_disposed || !isAvailable || _loading) return;
    _loading = true;
    _error = null;
    _notify();
    final generation = ++_generation;
    try {
      final docker = _docker;
      final results = await Future.wait<Object>([
        _telemetry.fetch(),
        docker?.listContainers() ?? Future.value(const <DockerContainer>[]),
        docker?.diskUsage() ?? Future.value(const <DockerDiskUsage>[]),
      ]);
      if (_disposed || generation != _generation) return;
      _metrics = results[0] as HardwareMetrics;
      _containers = results[1] as List<DockerContainer>;
      _diskUsage = results[2] as List<DockerDiskUsage>;
      // Drop stats of containers that no longer exist.
      final names = _containers.map((container) => container.name).toSet();
      _stats = {
        for (final entry in _stats.entries)
          if (names.contains(entry.key)) entry.key: entry.value,
      };
    } on RemoteCommandException catch (failure) {
      _error = failure.needsSudo
          ? ServerAppsError.sudoRequired
          : ServerAppsError.commandFailed;
    } catch (_) {
      _error = ServerAppsError.commandFailed;
    } finally {
      if (!_disposed && generation == _generation) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<bool> startContainer(DockerContainer container) =>
      _action(() => _docker!.start(container.key));

  Future<bool> stopContainer(DockerContainer container) =>
      _action(() => _docker!.stop(container.key));

  Future<bool> restartContainer(DockerContainer container) =>
      _action(() => _docker!.restart(container.key));

  Future<bool> _action(Future<void> Function() run) async {
    final docker = _docker;
    if (docker == null) return false;
    _error = null;
    try {
      await run();
      await refresh();
      return true;
    } on RemoteCommandException catch (failure) {
      _error = failure.needsSudo
          ? ServerAppsError.sudoRequired
          : ServerAppsError.commandFailed;
      _notify();
      return false;
    } catch (_) {
      _error = ServerAppsError.commandFailed;
      _notify();
      return false;
    }
  }

  /// Command to run in the existing terminal to get a shell inside [container].
  ///
  /// It reuses the live SSH session on purpose: a second connection would
  /// trigger a second host-key prompt, and the app never duplicates channels
  /// for something the current one can do.
  String shellCommand(DockerContainer container) =>
      _docker?.shellCommand(container.key) ??
      'docker exec -it ${RemoteExecService.quote(container.key)} /bin/sh';

  /// Loads live stats for one container. On demand: `docker stats` is slow.
  Future<ContainerStats?> loadStats(DockerContainer container) async {
    final docker = _docker;
    if (docker == null) return null;
    try {
      final rows = await docker.stats();
      if (_disposed) return null;
      final next = <String, ContainerStats>{..._stats};
      for (final row in rows) {
        next[row.name] = row;
      }
      _stats = next;
      _notify();
      return rows.where((row) => row.name == container.name).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Future<ContainerInspection?> inspect(DockerContainer container) async {
    final docker = _docker;
    if (docker == null) return null;
    try {
      return await docker.inspect(container.key);
    } catch (_) {
      return null;
    }
  }

  /// Starts `docker logs -f` for [container]. The caller must cancel it.
  Future<DockerLogFollow?> startLogs(DockerContainer container) async {
    final docker = _docker;
    if (docker == null) return null;
    try {
      return await docker.followLogs(container.key);
    } catch (_) {
      return null;
    }
  }

  /// Opens (or reuses) a loopback tunnel to the published [port].
  Future<ContainerTunnel?> openTunnel(
    DockerContainer container,
    ContainerPort port, {
    int preferredLocalPort = 0,
  }) async {
    final published = port.hostPort;
    if (published == null) {
      _error = ServerAppsError.tunnelFailed;
      _notify();
      return null;
    }
    final existing = tunnelFor(container, port);
    if (existing != null) return existing;
    try {
      final tunnel = await openLocalTunnel(
        ssh,
        remotePort: published,
        preferredLocalPort: preferredLocalPort,
      );
      if (_disposed) {
        await tunnel.close();
        return null;
      }
      final created = ContainerTunnel(
        containerName: container.name,
        port: port,
        tunnel: tunnel,
      );
      _tunnels.add(created);
      _notify();
      return created;
    } catch (_) {
      _error = ServerAppsError.tunnelFailed;
      _notify();
      return null;
    }
  }

  Future<void> closeTunnel(ContainerTunnel tunnel) async {
    _tunnels.remove(tunnel);
    _notify();
    await tunnel.tunnel.close();
  }

  Future<bool> pruneImages() => _action(() => _docker!.pruneImages());

  Future<bool> pruneSystem() => _action(() => _docker!.pruneSystem());

  void clearError() {
    if (_error == null) return;
    _error = null;
    _notify();
  }

  /// Defers the notification when the widget tree is mid-build, which is the
  /// only phase where `notifyListeners` would throw.
  void _notify() {
    if (_disposed) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    for (final tunnel in _tunnels) {
      unawaited(tunnel.tunnel.close());
    }
    _tunnels.clear();
    super.dispose();
  }
}
