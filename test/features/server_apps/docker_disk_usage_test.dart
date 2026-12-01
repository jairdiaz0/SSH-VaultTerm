import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/features/server_apps/domain/docker_disk_usage.dart';

void main() {
  group('DockerDiskUsage.fromJsonLine', () {
    test('strips the percentage from the reclaimable size', () {
      final row = DockerDiskUsage.fromJsonLine(
        '{"Type":"Images","TotalCount":"10","Active":"2",'
        '"Size":"5GB","Reclaimable":"2.5GB (50%)"}',
      );

      expect(row, isNotNull);
      expect(row!.type, 'Images');
      expect(row.totalCount, 10);
      expect(row.active, 2);
      expect(row.size, '5GB');
      expect(row.reclaimable, '2.5GB (50%)');
      expect(row.reclaimableBytes, 2500000000);
    });

    test('rejects lines without a type', () {
      expect(DockerDiskUsage.fromJsonLine('{"Size":"1GB"}'), isNull);
      expect(DockerDiskUsage.fromJsonLine(''), isNull);
    });
  });
}
