import 'dart:convert';

import 'human_size.dart';

/// Live resource usage of one container, from `docker stats --no-stream`.
class ContainerStats {
  const ContainerStats({
    required this.name,
    required this.cpuPercent,
    required this.memoryUsage,
    required this.memoryPercent,
    required this.networkIo,
    required this.blockIo,
    required this.pids,
  });

  final String name;
  final String cpuPercent;
  final String memoryUsage;
  final String memoryPercent;
  final String networkIo;
  final String blockIo;
  final String pids;

  /// Numeric CPU usage, when Docker reported one.
  double? get cpuValue =>
      double.tryParse(cpuPercent.replaceAll('%', '').trim());

  /// Numeric memory percentage, when Docker reported one.
  double? get memoryPercentValue =>
      double.tryParse(memoryPercent.replaceAll('%', '').trim());

  /// Used memory in bytes, from `123MiB / 1GiB`.
  int? get memoryUsedBytes {
    final used = memoryUsage.split('/').first.trim();
    return parseHumanSize(used);
  }

  /// Memory limit in bytes, when Docker reported one.
  int? get memoryLimitBytes {
    final parts = memoryUsage.split('/');
    if (parts.length < 2) return null;
    return parseHumanSize(parts[1].trim());
  }

  static ContainerStats? fromJsonLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, Object?>) return null;
    final name = (decoded['Name'] ?? '').toString();
    if (name.isEmpty) return null;
    return ContainerStats(
      name: name,
      cpuPercent: (decoded['CPUPerc'] ?? '—').toString(),
      memoryUsage: (decoded['MemUsage'] ?? '—').toString(),
      memoryPercent: (decoded['MemPerc'] ?? '—').toString(),
      networkIo: (decoded['NetIO'] ?? '—').toString(),
      blockIo: (decoded['BlockIO'] ?? '—').toString(),
      pids: (decoded['PIDs'] ?? '—').toString(),
    );
  }
}
