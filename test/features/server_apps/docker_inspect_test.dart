import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/features/server_apps/domain/docker_inspect.dart';

const _payload = '''
[{
  "Config": {
    "Env": ["PATH=/usr/bin", "DB_PASSWORD=s3cr3t", "TOKEN=abc"],
    "Cmd": ["nginx", "-g", "daemon off;"],
    "Labels": {"com.docker.compose.project": "immich"}
  },
  "Mounts": [
    {"Type": "bind", "Source": "/srv/data", "Destination": "/data", "RW": true},
    {"Type": "volume", "Source": "vol", "Destination": "/var/lib", "RW": false}
  ],
  "NetworkSettings": {
    "Networks": {"bridge": {}, "immich_default": {}},
    "Ports": {
      "80/tcp": [{"HostIp": "0.0.0.0", "HostPort": "8080"}],
      "443/tcp": null
    }
  },
  "State": {"Health": {"Status": "healthy"}}
}]
''';

void main() {
  group('ContainerInspection.fromJson', () {
    test('parses env, mounts, networks, ports, command and labels', () {
      final inspection = ContainerInspection.fromJson(_payload);

      expect(inspection, isNotNull);
      expect(inspection!.env, hasLength(3));
      expect(inspection.env.first.name, 'PATH');
      expect(inspection.env.first.value, '/usr/bin');
      expect(inspection.command, ['nginx', '-g', 'daemon off;']);
      expect(inspection.labels['com.docker.compose.project'], 'immich');
      expect(inspection.mounts, hasLength(2));
      expect(inspection.mounts.first.readOnly, isFalse);
      expect(inspection.mounts.last.readOnly, isTrue);
      expect(inspection.networks, containsAll(['bridge', 'immich_default']));
      expect(inspection.ports, contains('0.0.0.0:8080 → 80/tcp'));
      expect(inspection.ports, contains('443/tcp'));
      expect(inspection.healthStatus, 'healthy');
      expect(inspection.isEmpty, isFalse);
    });

    test('accepts a single object payload', () {
      final inspection = ContainerInspection.fromJson('{"Config": {}}');

      expect(inspection, isNotNull);
      expect(inspection!.isEmpty, isTrue);
    });

    test('returns null for malformed payloads', () {
      expect(ContainerInspection.fromJson(''), isNull);
      expect(ContainerInspection.fromJson('not json'), isNull);
      expect(ContainerInspection.fromJson('[]'), isNull);
      expect(ContainerInspection.fromJson('"text"'), isNull);
    });
  });

  group('ContainerEnvVar', () {
    test('flags secret-looking names and leaves the rest alone', () {
      expect(ContainerEnvVar.parse('DB_PASSWORD=s3cr3t')!.isSecret, isTrue);
      expect(ContainerEnvVar.parse('API_TOKEN=abc')!.isSecret, isTrue);
      expect(ContainerEnvVar.parse('PATH=/usr/bin')!.isSecret, isFalse);
      expect(ContainerEnvVar.parse('TZ=Europe/Madrid')!.isSecret, isFalse);
    });

    test('keeps the full value when it contains an equals sign', () {
      final variable = ContainerEnvVar.parse('DSN=user=admin;pass=x')!;

      expect(variable.name, 'DSN');
      expect(variable.value, 'user=admin;pass=x');
    });

    test('rejects entries without a name', () {
      expect(ContainerEnvVar.parse('NOEQUALS'), isNull);
      expect(ContainerEnvVar.parse('=value'), isNull);
    });
  });
}
