import 'dart:convert';

import 'human_size.dart';

/// One row of `docker system df --format '{{json .}}'`.
class DockerDiskUsage {
  const DockerDiskUsage({
    required this.type,
    required this.totalCount,
    required this.active,
    required this.size,
    required this.reclaimable,
    required this.reclaimableBytes,
  });

  final String type;
  final int totalCount;
  final int active;
  final String size;
  final String reclaimable;
  final int reclaimableBytes;

  static DockerDiskUsage? fromJsonLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, Object?>) return null;
    final type = (decoded['Type'] ?? '').toString();
    if (type.isEmpty) return null;
    final reclaimable = (decoded['Reclaimable'] ?? '').toString();
    // "500MB (40%)" -> the size is everything before the percentage.
    final sizePart = reclaimable.split('(').first.trim();
    return DockerDiskUsage(
      type: type,
      totalCount: int.tryParse((decoded['TotalCount'] ?? '').toString()) ?? 0,
      active: int.tryParse((decoded['Active'] ?? '').toString()) ?? 0,
      size: (decoded['Size'] ?? '').toString(),
      reclaimable: reclaimable,
      reclaimableBytes: parseHumanSize(sizePart) ?? 0,
    );
  }
}
