import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/features/server_apps/domain/container_stats.dart';

void main() {
  group('ContainerStats.fromJsonLine', () {
    test('parses the docker stats fields', () {
      final stats = ContainerStats.fromJsonLine(
        '{"Name":"web","CPUPerc":"12.50%","MemUsage":"1GiB / 2GiB",'
        '"MemPerc":"50.00%","NetIO":"1kB / 2kB","BlockIO":"0B / 0B",'
        '"PIDs":"12"}',
      );

      expect(stats, isNotNull);
      expect(stats!.name, 'web');
      expect(stats.cpuValue, 12.5);
      expect(stats.memoryPercentValue, 50);
      expect(stats.memoryUsedBytes, 1024 * 1024 * 1024);
      expect(stats.memoryLimitBytes, 2 * 1024 * 1024 * 1024);
    });

    test('returns null for malformed or nameless lines', () {
      expect(ContainerStats.fromJsonLine(''), isNull);
      expect(ContainerStats.fromJsonLine('not json'), isNull);
      expect(ContainerStats.fromJsonLine('{"CPUPerc":"1%"}'), isNull);
    });

    test('reports null numbers when docker prints a dash', () {
      final stats = ContainerStats.fromJsonLine(
        '{"Name":"web","CPUPerc":"—","MemUsage":"—","MemPerc":"—"}',
      )!;

      expect(stats.cpuValue, isNull);
      expect(stats.memoryPercentValue, isNull);
      expect(stats.memoryUsedBytes, isNull);
      expect(stats.memoryLimitBytes, isNull);
    });
  });
}
