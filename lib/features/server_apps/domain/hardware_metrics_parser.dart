import 'hardware_metrics.dart';

/// Parses the combined telemetry command output.
///
/// The remote script prints a `===SECTION===` header before each block, so a
/// missing tool on the server only empties its own section. Anything
/// unrecognized is ignored instead of failing the whole snapshot.
abstract final class HardwareMetricsParser {
  static const cpuMarker = '===CPU===';
  static const memMarker = '===MEM===';
  static const tempMarker = '===TEMP===';
  static const diskMarker = '===DISK===';

  /// Filesystem types that never represent persistent storage.
  static const _pseudoFilesystems = {
    'tmpfs',
    'devtmpfs',
    'squashfs',
    'overlay',
    'efivarfs',
    'udev',
    'ramfs',
    'proc',
    'sysfs',
    'cgroup',
    'cgroup2',
    'autofs',
    'securityfs',
    'debugfs',
    'tracefs',
    'configfs',
    'pstore',
    'bpf',
    'mqueue',
    'hugetlbfs',
    'nsfs',
    'fusectl',
    'binfmt_misc',
  };

  /// Sensor names that are not the CPU package.
  static const _excludedSensorHints = [
    'gpu',
    'nvme',
    'drive',
    'hdd',
    'ssd',
    'amdgpu',
    'nouveau',
    'iwlwifi',
    'wifi',
    'battery',
    'ambient',
    'acpitz',
  ];

  /// Sensor names we trust first, in order.
  static const _preferredSensorHints = [
    'x86_pkg_temp',
    'k10temp',
    'coretemp',
    'cpu_thermal',
    'package',
    'cpu',
  ];

  static HardwareMetrics parse(String output, {DateTime? now}) {
    final sections = _sections(output);
    final memory = _parseMemory(sections[memMarker]);
    return HardwareMetrics(
      cpuPercent: _parseCpu(sections[cpuMarker]),
      memTotal: memory.total,
      memUsed: memory.used,
      memAvailable: memory.available,
      temperatureC: _parseTemperature(sections[tempMarker]),
      disks: _parseDisks(sections[diskMarker]),
      updatedAt: now ?? DateTime.now(),
    );
  }

  static Map<String, String> _sections(String output) {
    final result = <String, String>{};
    String? current;
    final buffer = StringBuffer();
    for (final line in output.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('===') && trimmed.endsWith('===')) {
        if (current != null) result[current] = buffer.toString();
        current = trimmed;
        buffer.clear();
        continue;
      }
      if (current != null) buffer.writeln(line);
    }
    if (current != null) result[current] = buffer.toString();
    return result;
  }

  /// Two lines of `/proc/stat` counters: user nice system idle iowait irq
  /// softirq steal. `guest`/`guest_nice` are intentionally absent because they
  /// are already counted inside `user`/`nice`.
  static double? _parseCpu(String? section) {
    if (section == null) return null;
    final lines = section
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.length < 2) return null;
    final first = _counters(lines[0]);
    final second = _counters(lines[1]);
    if (first == null || second == null) return null;

    var totalDelta = 0;
    for (var i = 0; i < first.length; i++) {
      final delta = second[i] - first[i];
      // A counter that goes backwards means the snapshot is unusable.
      if (delta < 0) return null;
      totalDelta += delta;
    }
    if (totalDelta <= 0) return null;

    // index 3 is idle, index 4 is iowait.
    final idleDelta = (second[3] - first[3]) + (second[4] - first[4]);
    final busy = totalDelta - idleDelta;
    return (busy / totalDelta * 100).clamp(0, 100).toDouble();
  }

  static List<int>? _counters(String line) {
    final parts = line
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length < 5) return null;
    final values = <int>[];
    for (var i = 0; i < 8; i++) {
      final raw = i < parts.length ? int.tryParse(parts[i]) : 0;
      if (raw == null) return null;
      values.add(raw);
    }
    return values;
  }

  static ({int total, int used, int available}) _parseMemory(String? section) {
    if (section == null) return (total: 0, used: 0, available: 0);
    final values = <String, int>{};
    for (final line in section.split('\n')) {
      final match = RegExp(r'^(\w+):\s*(\d+)').firstMatch(line.trim());
      if (match == null) continue;
      values[match.group(1)!] = int.parse(match.group(2)!);
    }
    final total = values['MemTotal'] ?? 0;
    if (total <= 0) return (total: 0, used: 0, available: 0);

    // /proc/meminfo reports kB.
    final totalBytes = total * 1024;
    final availableKb = values['MemAvailable'];
    final int availableBytes;
    if (availableKb != null) {
      availableBytes = availableKb * 1024;
    } else {
      // Conservative fallback for kernels older than 3.14.
      final free = values['MemFree'] ?? 0;
      final buffers = values['Buffers'] ?? 0;
      final cached = values['Cached'] ?? 0;
      availableBytes = (free + buffers + cached) * 1024;
    }
    final clampedAvailable = availableBytes.clamp(0, totalBytes);
    return (
      total: totalBytes,
      used: totalBytes - clampedAvailable,
      available: clampedAvailable,
    );
  }

  static double? _parseTemperature(String? section) {
    if (section == null) return null;
    final candidates = <({String name, double celsius})>[];
    for (final line in section.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final raw = int.tryParse(parts.last);
      if (raw == null) continue;
      final name = parts.sublist(0, parts.length - 1).join(' ').toLowerCase();
      // thermal_zone and hwmon both report millidegrees Celsius.
      final celsius = raw >= 1000 ? raw / 1000 : raw.toDouble();
      if (celsius <= 0 || celsius > 150) continue;
      if (_excludedSensorHints.any(name.contains)) continue;
      candidates.add((name: name, celsius: celsius));
    }
    if (candidates.isEmpty) return null;
    for (final hint in _preferredSensorHints) {
      for (final candidate in candidates) {
        if (candidate.name.contains(hint)) return candidate.celsius;
      }
    }
    // No CPU-named sensor: use the hottest remaining valid reading.
    candidates.sort((a, b) => b.celsius.compareTo(a.celsius));
    return candidates.first.celsius;
  }

  static List<DiskUsage> _parseDisks(String? section) {
    if (section == null) return const [];
    final bySource = <String, DiskUsage>{};
    for (final line in section.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final parts = trimmed.split(RegExp(r'\s+'));
      // source fstype size used avail capacity mountpoint...
      if (parts.length < 7) continue;
      if (parts[0] == 'Filesystem') continue;
      final source = parts[0];
      final fstype = parts[1].toLowerCase();
      if (_pseudoFilesystems.contains(fstype)) continue;
      if (fstype.startsWith('fuse')) continue;
      if (source == 'none' || source == '-') continue;

      final size = int.tryParse(parts[2]);
      final used = int.tryParse(parts[3]);
      final available = int.tryParse(parts[4]);
      final percent = int.tryParse(parts[5].replaceAll('%', ''));
      if (size == null ||
          used == null ||
          available == null ||
          percent == null) {
        continue;
      }
      final target = parts.sublist(6).join(' ');
      final disk = DiskUsage(
        source: source,
        target: target,
        size: size,
        used: used,
        available: available,
        percent: percent.clamp(0, 100),
      );
      final existing = bySource[source];
      if (existing == null || _depth(target) < _depth(existing.target)) {
        bySource[source] = disk;
      }
    }
    final disks = bySource.values.toList();
    // Show the most used filesystems first: they are the ones worth watching.
    disks.sort((a, b) => b.percent.compareTo(a.percent));
    return disks;
  }

  static int _depth(String path) =>
      path.split('/').where((p) => p.isNotEmpty).length;
}
