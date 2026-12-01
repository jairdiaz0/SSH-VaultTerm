import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/features/server_apps/domain/container_filter.dart';
import 'package:ssh_vault_term/features/server_apps/domain/docker_container.dart';

DockerContainer _container({
  required String name,
  String image = 'nginx:latest',
  String state = 'running',
  String status = 'Up 1m',
  Map<String, String> labels = const {},
}) => DockerContainer(
  id: name,
  name: name,
  image: image,
  state: state,
  status: status,
  ports: '',
  labels: labels,
  createdAt: '',
);

void main() {
  final running = _container(name: 'web', image: 'nginx:latest');
  final stopped = _container(
    name: 'worker',
    image: 'redis:7',
    state: 'exited',
    status: 'Exited (0) 1h ago',
  );
  final compose = _container(
    name: 'db',
    image: 'postgres:16',
    labels: const {'com.docker.compose.project': 'immich'},
  );

  group('ContainerQuery.apply', () {
    test('filters by state', () {
      final all = [running, stopped, compose];

      expect(
        ContainerQuery.apply(all, filter: ContainerFilter.all, query: ''),
        hasLength(3),
      );
      expect(
        ContainerQuery.apply(
          all,
          filter: ContainerFilter.running,
          query: '',
        ).map((c) => c.name),
        ['web', 'db'],
      );
      expect(
        ContainerQuery.apply(
          all,
          filter: ContainerFilter.stopped,
          query: '',
        ).map((c) => c.name),
        ['worker'],
      );
    });

    test('searches name, image and compose project case-insensitively', () {
      final all = [running, stopped, compose];

      expect(
        ContainerQuery.apply(
          all,
          filter: ContainerFilter.all,
          query: 'REDIS',
        ).single.name,
        'worker',
      );
      expect(
        ContainerQuery.apply(
          all,
          filter: ContainerFilter.all,
          query: 'immich',
        ).single.name,
        'db',
      );
      expect(
        ContainerQuery.apply(
          all,
          filter: ContainerFilter.all,
          query: 'postgres',
        ).single.name,
        'db',
      );
      expect(
        ContainerQuery.apply(
          all,
          filter: ContainerFilter.all,
          query: 'nothing',
        ),
        isEmpty,
      );
    });

    test('ignores surrounding whitespace in the query', () {
      expect(
        ContainerQuery.apply(
          [running],
          filter: ContainerFilter.all,
          query: '  web  ',
        ),
        hasLength(1),
      );
    });
  });

  group('ContainerQuery.group', () {
    test('groups named projects alphabetically and loose containers last', () {
      final groups = ContainerQuery.group([
        compose,
        running,
        _container(
          name: 'cache',
          labels: const {'com.docker.compose.project': 'analytics'},
        ),
      ]);

      expect(groups.map((group) => group.project), [
        'analytics',
        'immich',
        null,
      ]);
      expect(groups.last.containers.single.name, 'web');
      expect(groups.first.isCompose, isTrue);
    });

    test('counts running containers per group', () {
      final groups = ContainerQuery.group([
        compose,
        _container(
          name: 'db2',
          state: 'exited',
          status: 'Exited (0)',
          labels: const {'com.docker.compose.project': 'immich'},
        ),
      ]);

      expect(groups.single.runningCount, 1);
      expect(groups.single.containers, hasLength(2));
    });

    test('returns an empty list for no containers', () {
      expect(ContainerQuery.group(const []), isEmpty);
    });
  });
}
