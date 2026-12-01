import 'docker_container.dart';

/// Filter selected in the containers toolbar.
enum ContainerFilter { all, running, stopped }

/// A set of containers that belong to the same Docker Compose project.
class ContainerGroup {
  const ContainerGroup({required this.project, required this.containers});

  /// Compose project name, or null for containers without the label.
  final String? project;

  final List<DockerContainer> containers;

  bool get isCompose => project != null;

  int get runningCount =>
      containers.where((container) => container.isRunning).length;
}

/// Pure search, filter and grouping rules, so the UI never queries SSH per
/// keystroke.
abstract final class ContainerQuery {
  /// Applies [filter] and a case-insensitive [query] over name and image.
  static List<DockerContainer> apply(
    List<DockerContainer> containers, {
    required ContainerFilter filter,
    required String query,
  }) {
    final needle = query.trim().toLowerCase();
    return containers.where((container) {
      final matchesFilter = switch (filter) {
        ContainerFilter.all => true,
        ContainerFilter.running => container.isRunning,
        ContainerFilter.stopped => !container.isRunning,
      };
      if (!matchesFilter) return false;
      if (needle.isEmpty) return true;
      return container.name.toLowerCase().contains(needle) ||
          container.image.toLowerCase().contains(needle) ||
          (container.composeProject?.toLowerCase().contains(needle) ?? false);
    }).toList();
  }

  /// Groups by `com.docker.compose.project`. Named projects are alphabetical
  /// and the project-less group always comes last.
  static List<ContainerGroup> group(List<DockerContainer> containers) {
    final byProject = <String?, List<DockerContainer>>{};
    for (final container in containers) {
      byProject.putIfAbsent(container.composeProject, () => []).add(container);
    }
    final named = byProject.keys.whereType<String>().toList()..sort();
    final groups = <ContainerGroup>[
      for (final project in named)
        ContainerGroup(project: project, containers: byProject[project]!),
    ];
    final loose = byProject[null];
    if (loose != null && loose.isNotEmpty) {
      groups.add(ContainerGroup(project: null, containers: loose));
    }
    return groups;
  }
}
