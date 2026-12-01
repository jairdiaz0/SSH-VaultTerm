import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/features/server_apps/domain/docker_container.dart';

void main() {
  group('DockerContainer.fromJsonLine', () {
    test('parses the fields docker ps emits', () {
      final container = DockerContainer.fromJsonLine(
        '{"ID":"abc123","Names":"/web","Image":"nginx:latest",'
        '"State":"running","Status":"Up 2 hours",'
        '"Ports":"0.0.0.0:8080->80/tcp",'
        '"Labels":"com.docker.compose.project=immich",'
        '"CreatedAt":"2024-01-01 10:00:00"}',
      );

      expect(container, isNotNull);
      expect(container!.id, 'abc123');
      expect(container.name, 'web');
      expect(container.image, 'nginx:latest');
      expect(container.state, 'running');
      expect(container.portsDisplay, '8080 → 80/tcp');
      expect(container.labels['com.docker.compose.project'], 'immich');
      expect(container.composeProject, 'immich');
      expect(container.health, ContainerHealth.running);
      expect(container.shortId, 'abc123');
      expect(container.imageName, 'nginx');
      expect(container.imageTag, 'latest');
    });

    test('rejects malformed or empty lines', () {
      expect(DockerContainer.fromJsonLine(''), isNull);
      expect(DockerContainer.fromJsonLine('not json'), isNull);
      expect(DockerContainer.fromJsonLine('{"Image":"x"}'), isNull);
    });

    test('maps exited containers by exit code', () {
      final clean = DockerContainer.fromJsonLine(
        '{"ID":"a","Names":"/a","State":"exited","Status":"Exited (0) 1h ago"}',
      );
      final failed = DockerContainer.fromJsonLine(
        '{"ID":"b","Names":"/b","State":"exited","Status":"Exited (137) 1h ago"}',
      );

      expect(clean!.health, ContainerHealth.stopped);
      expect(failed!.health, ContainerHealth.error);
    });

    test('treats unhealthy running containers as errors', () {
      final container = DockerContainer.fromJsonLine(
        '{"ID":"a","Names":"/a","State":"running",'
        '"Status":"Up 1m (unhealthy)"}',
      );

      expect(container!.health, ContainerHealth.error);
    });

    test('maps restarting, paused and unknown states', () {
      expect(
        DockerContainer.fromJsonLine(
          '{"ID":"a","Names":"/a","State":"restarting","Status":"Restarting"}',
        )!.health,
        ContainerHealth.restarting,
      );
      expect(
        DockerContainer.fromJsonLine(
          '{"ID":"b","Names":"/b","State":"paused","Status":"Up"}',
        )!.health,
        ContainerHealth.paused,
      );
      expect(
        DockerContainer.fromJsonLine(
          '{"ID":"c","Names":"/c","State":"created","Status":"Created"}',
        )!.health,
        ContainerHealth.stopped,
      );
    });

    test('normalizes duplicate port bindings', () {
      final container = DockerContainer.fromJsonLine(
        '{"ID":"a","Names":"/a","State":"running",'
        '"Ports":"0.0.0.0:8080->80/tcp,:::8080->80/tcp"}',
      );

      expect(container!.portMappings, hasLength(1));
      expect(container.portsDisplay, '8080 → 80/tcp');
    });

    test('keeps registry ports inside the image name', () {
      final container = DockerContainer.fromJsonLine(
        '{"ID":"a","Names":"/a","State":"running",'
        '"Image":"registry.local:5000/team/app:v1.2"}',
      );

      expect(container!.imageName, 'registry.local:5000/team/app');
      expect(container.imageTag, 'v1.2');
    });

    test('assumes the latest tag when docker omits it', () {
      final container = DockerContainer.fromJsonLine(
        '{"ID":"a","Names":"/a","State":"running","Image":"alpine"}',
      );

      expect(container!.imageName, 'alpine');
      expect(container.imageTag, 'latest');
    });

    test('has no compose project without the label', () {
      final container = DockerContainer.fromJsonLine(
        '{"ID":"a","Names":"/a","State":"running"}',
      );

      expect(container!.composeProject, isNull);
      expect(container.composeWorkingDir, isNull);
    });
  });

  group('ContainerPort.parse', () {
    test('parses IPv4, IPv6 and exposed-only entries', () {
      final ipv4 = ContainerPort.parse('0.0.0.0:8080->80/tcp')!;
      final ipv6 = ContainerPort.parse('[::]:443->443/tcp')!;
      final exposed = ContainerPort.parse('80/tcp')!;

      expect(ipv4.hostIp, '0.0.0.0');
      expect(ipv4.hostPort, 8080);
      expect(ipv4.containerPort, 80);
      expect(ipv4.protocol, 'tcp');
      expect(ipv4.isPublished, isTrue);

      expect(ipv6.hostIp, '::');
      expect(ipv6.hostPort, 443);

      expect(exposed.isPublished, isFalse);
      expect(exposed.display, '80/tcp');
    });

    test('keeps the protocol of UDP mappings', () {
      final port = ContainerPort.parse('127.0.0.1:53->53/udp')!;

      expect(port.protocol, 'udp');
      expect(port.display, '53 → 53/udp');
    });

    test('rejects entries without a container port', () {
      expect(ContainerPort.parse(''), isNull);
      expect(ContainerPort.parse('not-a-port'), isNull);
    });
  });

  group('DockerContainer.parseLabels', () {
    test('splits comma separated pairs and keeps empty values', () {
      final labels = DockerContainer.parseLabels('a=1,b=,c=3');

      expect(labels, {'a': '1', 'b': '', 'c': '3'});
    });
  });
}
