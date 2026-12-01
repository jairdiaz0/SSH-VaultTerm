import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/features/server_apps/domain/hardware_metrics.dart';
import 'package:ssh_vault_term/features/server_apps/domain/hardware_metrics_parser.dart';

const _sample = '''
===CPU===
100 0 100 800 0 0 0 0
200 0 200 1400 0 0 0 0
===MEM===
MemTotal: 8000000
MemFree: 1000000
MemAvailable: 6000000
Buffers: 100000
Cached: 900000
===TEMP===
x86_pkg_temp 45000
amdgpu 70000
===DISK===
Filesystem Type 1B-blocks Used Available Capacity Mounted on
/dev/sda1 ext4 1000 500 500 50% /
/dev/sdb1 ext4 2000 1900 100 95% /DATA
tmpfs tmpfs 500 0 500 0% /run
/dev/sda1 ext4 1000 400 600 40% /boot
''';

void main() {
  group('HardwareMetricsParser', () {
    test('parses every section of a healthy snapshot', () {
      final metrics = HardwareMetricsParser.parse(_sample);

      // (800 total delta - 600 idle delta) / 800 = 25 %.
      expect(metrics.cpuPercent, closeTo(25, 0.001));
      expect(metrics.memTotal, 8000000 * 1024);
      expect(metrics.memAvailable, 6000000 * 1024);
      expect(metrics.memUsed, 2000000 * 1024);
      expect(metrics.memoryPercent, closeTo(25, 0.001));
      expect(metrics.temperatureC, 45);
      expect(metrics.disks, hasLength(2));
    });

    test('ignores pseudo filesystems and keeps the shallowest mount', () {
      final metrics = HardwareMetricsParser.parse(_sample);

      expect(metrics.disks.map((disk) => disk.target), ['/DATA', '/']);
      expect(
        metrics.disks.any((disk) => disk.source.contains('tmpfs')),
        isFalse,
      );
      // /dev/sda1 is mounted twice; only the shallowest mount point survives.
      expect(
        metrics.disks.where((disk) => disk.source == '/dev/sda1'),
        hasLength(1),
      );
    });

    test('sorts filesystems by usage and flags critical ones', () {
      final metrics = HardwareMetricsParser.parse(_sample);

      expect(metrics.disks.first.target, '/DATA');
      expect(metrics.disks.first.percent, 95);
      expect(metrics.disks.first.isCritical, isTrue);
      expect(metrics.disks.last.isCritical, isFalse);
      expect(metrics.hasCriticalDisk, isTrue);
    });

    test('missing sections degrade to empty values, not an exception', () {
      final metrics = HardwareMetricsParser.parse('');

      expect(metrics.cpuPercent, isNull);
      expect(metrics.memTotal, 0);
      expect(metrics.temperatureC, isNull);
      expect(metrics.disks, isEmpty);
      expect(metrics.isEmpty, isTrue);
      expect(metrics.hasTemperature, isFalse);
    });

    test('needs two CPU samples to compute usage', () {
      final single = HardwareMetricsParser.parse(
        '===CPU===\n100 0 100 800 0 0 0 0\n',
      );
      final identical = HardwareMetricsParser.parse(
        '===CPU===\n100 0 100 800 0 0 0 0\n100 0 100 800 0 0 0 0\n',
      );

      expect(single.cpuPercent, isNull);
      expect(identical.cpuPercent, isNull);
    });

    test('rejects CPU counters that go backwards', () {
      final metrics = HardwareMetricsParser.parse(
        '===CPU===\n200 0 200 1400 0 0 0 0\n100 0 100 800 0 0 0 0\n',
      );

      expect(metrics.cpuPercent, isNull);
    });

    test('counts iowait as idle', () {
      final metrics = HardwareMetricsParser.parse(
        '===CPU===\n0 0 0 100 100 0 0 0\n0 0 100 100 100 0 0 0\n',
      );

      // Total delta 100 (all busy), idle delta 0.
      expect(metrics.cpuPercent, closeTo(100, 0.001));
    });

    test('falls back to MemFree + Buffers + Cached without MemAvailable', () {
      final metrics = HardwareMetricsParser.parse(
        '===MEM===\nMemTotal: 1000000\nMemFree: 200000\n'
        'Buffers: 100000\nCached: 300000\n',
      );

      expect(metrics.memTotal, 1000000 * 1024);
      expect(metrics.memAvailable, 600000 * 1024);
      expect(metrics.memUsed, 400000 * 1024);
    });

    test('never reports more available memory than installed', () {
      final metrics = HardwareMetricsParser.parse(
        '===MEM===\nMemTotal: 1000\nMemAvailable: 5000\n',
      );

      expect(metrics.memUsed, 0);
      expect(metrics.memAvailable, 1000 * 1024);
    });

    test('ignores GPU-only and out-of-range temperatures', () {
      expect(
        HardwareMetricsParser.parse('===TEMP===\namdgpu 70000\n').temperatureC,
        isNull,
      );
      expect(
        HardwareMetricsParser.parse('===TEMP===\ncpu 0\ncpu 200000\n')
            .temperatureC,
        isNull,
      );
    });

    test('accepts raw degrees as Celsius', () {
      final metrics = HardwareMetricsParser.parse('===TEMP===\ncpu 72\n');

      expect(metrics.temperatureC, 72);
      expect(metrics.temperatureAlert, isFalse);
    });

    test('flags a temperature above the alert threshold', () {
      final metrics = HardwareMetricsParser.parse('===TEMP===\ncpu 91000\n');

      expect(metrics.temperatureC, 91);
      expect(metrics.temperatureAlert, isTrue);
    });

    test('skips fuse mounts and malformed disk rows', () {
      final metrics = HardwareMetricsParser.parse(
        '===DISK===\nFilesystem Type 1B-blocks Used Available Capacity Mounted on\n'
        'gvfsd-fuse fuse.gvfsd-fuse 0 0 0 0% /run/user/1000/gvfs\n'
        '/dev/sda1 ext4 notanumber 1 1 1% /\n'
        '/dev/sdb1 ext4 100 90 10 90% /data\n',
      );

      expect(metrics.disks, hasLength(1));
      expect(metrics.disks.single.target, '/data');
    });
  });

  group('HardwareMetrics.severityOf', () {
    test('maps percentages to the shared thresholds', () {
      expect(HardwareMetrics.severityOf(0), MetricSeverity.normal);
      expect(HardwareMetrics.severityOf(69.9), MetricSeverity.normal);
      expect(HardwareMetrics.severityOf(70), MetricSeverity.warning);
      expect(HardwareMetrics.severityOf(85), MetricSeverity.warning);
      expect(HardwareMetrics.severityOf(85.1), MetricSeverity.critical);
    });

    test('reports unknown severity without data', () {
      const metrics = HardwareMetrics();

      expect(metrics.cpuSeverity, MetricSeverity.unknown);
      expect(metrics.memorySeverity, MetricSeverity.unknown);
    });
  });
}
