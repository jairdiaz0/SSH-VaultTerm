import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/shared/models/connection.dart';

Connection _connection() => Connection(
  id: 'c1',
  name: 'Server',
  hostname: 'example.com',
  port: 22,
  username: 'root',
  authType: AuthenticationType.password,
  position: 0,
  createdAt: DateTime.utc(2024, 1, 1),
  updatedAt: DateTime.utc(2024, 1, 2),
  localHostname: '192.168.1.50',
  remoteHostname: 'vpn.example.com',
  macAddress: 'aa:bb:cc:dd:ee:ff',
  environmentTag: 'production',
  enableFailover: true,
  enableWakeOnLan: true,
  copyOnSelect: true,
  readOnlyMode: true,
);

void main() {
  group('Connection new fields', () {
    test('survive a JSON round trip', () {
      final restored = Connection.fromJson(_connection().toJson());

      expect(restored.localHostname, '192.168.1.50');
      expect(restored.remoteHostname, 'vpn.example.com');
      expect(restored.macAddress, 'aa:bb:cc:dd:ee:ff');
      expect(restored.environmentTag, 'production');
      expect(restored.enableFailover, isTrue);
      expect(restored.enableWakeOnLan, isTrue);
      expect(restored.copyOnSelect, isTrue);
      expect(restored.readOnlyMode, isTrue);
    });

    test('default to null/false when absent from older JSON', () {
      final restored = Connection.fromJson({
        'id': 'c2',
        'name': 'Old',
        'hostname': 'h',
        'port': 22,
        'username': 'u',
        'authType': 'password',
        'connectionType': 'ssh',
        'tags': <String>[],
        'favorite': false,
        'position': 0,
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
      });

      expect(restored.localHostname, isNull);
      expect(restored.environmentTag, isNull);
      expect(restored.enableFailover, isFalse);
      expect(restored.readOnlyMode, isFalse);
    });

    test('copyWith updates only the requested field', () {
      final updated = _connection().copyWith(environmentTag: 'staging');

      expect(updated.environmentTag, 'staging');
      expect(updated.localHostname, '192.168.1.50');
      expect(updated.enableFailover, isTrue);
    });
  });
}
