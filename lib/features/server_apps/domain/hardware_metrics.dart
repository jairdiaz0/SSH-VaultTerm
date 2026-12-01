/// One mounted filesystem as reported by `df`.
class DiskUsage {
  const DiskUsage({
    required this.source,
    required this.target,
    required this.size,
    required this.used,
    required this.available,
    required this.percent,
  });

  final String source;
  final String target;
  final int size;
  final int used;
  final int available;

  /// Usage percentage as reported by `df`, already rounded by the server.
  final int percent;

  /// Above this threshold the UI warns about a nearly full disk.
  static const criticalPercent = 90;

  bool get isCritical => percent >= criticalPercent;
}

/// Snapshot of the host resources collected with a single `exec` call.
///
/// Every metric is nullable on purpose: a host without a sensor or without
/// `/proc/meminfo` must show "unavailable" instead of a fake zero.
class HardwareMetrics {
  const HardwareMetrics({
    this.cpuPercent,
    this.memTotal = 0,
    this.memUsed = 0,
    this.memAvailable = 0,
    this.temperatureC,
    this.disks = const <DiskUsage>[],
    this.updatedAt,
  });

  /// CPU usage from two `/proc/stat` samples, clamped to 0..100.
  final double? cpuPercent;

  /// Total physical memory in bytes.
  final int memTotal;

  /// Used memory in bytes (`MemTotal - MemAvailable`).
  final int memUsed;

  /// Reclaimable memory in bytes (`MemAvailable`).
  final int memAvailable;

  /// Hottest CPU sensor in °C. Null on VMs and hosts without a sensor.
  final double? temperatureC;

  final List<DiskUsage> disks;

  /// When the snapshot was parsed, for the "last updated" label.
  final DateTime? updatedAt;

  static const temperatureAlertC = 80.0;

  static const warningPercent = 70.0;
  static const criticalPercent = 85.0;

  bool get hasCpu => cpuPercent != null;
  bool get hasMemory => memTotal > 0;
  bool get hasTemperature => temperatureC != null;

  double get memoryPercent {
    if (memTotal <= 0) return 0;
    return (memUsed / memTotal * 100).clamp(0, 100).toDouble();
  }

  bool get temperatureAlert =>
      temperatureC != null && temperatureC! > temperatureAlertC;

  bool get isEmpty => !hasCpu && !hasMemory && !hasTemperature && disks.isEmpty;

  bool get hasCriticalDisk => disks.any((disk) => disk.isCritical);

  /// Severity of a percentage, shared by every KPI bar.
  static MetricSeverity severityOf(double percent) {
    if (percent > criticalPercent) return MetricSeverity.critical;
    if (percent >= warningPercent) return MetricSeverity.warning;
    return MetricSeverity.normal;
  }

  MetricSeverity get cpuSeverity =>
      cpuPercent == null ? MetricSeverity.unknown : severityOf(cpuPercent!);

  MetricSeverity get memorySeverity =>
      hasMemory ? severityOf(memoryPercent) : MetricSeverity.unknown;
}

/// How a KPI should be coloured.
enum MetricSeverity { normal, warning, critical, unknown }
