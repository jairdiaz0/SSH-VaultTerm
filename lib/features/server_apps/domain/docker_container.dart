import 'dart:convert';

/// Semantic container state, mapped from `docker ps` so the UI never has to
/// parse raw English status strings.
enum ContainerHealth { running, stopped, restarting, paused, error, unknown }

/// One published or exposed port of a container.
class ContainerPort {
  const ContainerPort({
    required this.hostIp,
    required this.hostPort,
    required this.containerPort,
    required this.protocol,
  });

  /// Address Docker binds on the host (`0.0.0.0`, `127.0.0.1`, `::`, ...).
  final String hostIp;

  /// Port on the host. Null when the port is only exposed, not published.
  final int? hostPort;

  final int containerPort;
  final String protocol;

  bool get isPublished => hostPort != null;

  /// `8080 → 80/tcp` for a published port, `80/tcp` otherwise.
  String get display => isPublished
      ? '$hostPort → $containerPort/$protocol'
      : '$containerPort/$protocol';

  /// Parses one entry of the `Ports` column, for example
  /// `0.0.0.0:8080->80/tcp` or `80/tcp`.
  static ContainerPort? parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final arrow = trimmed.indexOf('->');
    final hostPart = arrow < 0 ? null : trimmed.substring(0, arrow);
    final containerPart = arrow < 0 ? trimmed : trimmed.substring(arrow + 2);
    final slash = containerPart.lastIndexOf('/');
    final protocol = slash < 0 ? 'tcp' : containerPart.substring(slash + 1);
    final containerPort = int.tryParse(
      slash < 0 ? containerPart : containerPart.substring(0, slash),
    );
    if (containerPort == null) return null;

    if (hostPart == null) {
      return ContainerPort(
        hostIp: '',
        hostPort: null,
        containerPort: containerPort,
        protocol: protocol,
      );
    }

    String hostIp = '';
    int? hostPort;
    if (hostPart.startsWith('[')) {
      // [::]:8080
      final close = hostPart.indexOf(']');
      if (close > 0) {
        hostIp = hostPart.substring(1, close);
        final rest = hostPart.substring(close + 1);
        hostPort = int.tryParse(rest.replaceFirst(':', ''));
      }
    } else {
      final colon = hostPart.lastIndexOf(':');
      if (colon < 0) {
        hostPort = int.tryParse(hostPart);
      } else {
        hostIp = hostPart.substring(0, colon);
        hostPort = int.tryParse(hostPart.substring(colon + 1));
      }
    }
    return ContainerPort(
      hostIp: hostIp,
      hostPort: hostPort,
      containerPort: containerPort,
      protocol: protocol,
    );
  }
}

/// One container as reported by `docker ps -a --format '{{json .}}'`.
class DockerContainer {
  const DockerContainer({
    required this.id,
    required this.name,
    required this.image,
    required this.state,
    required this.status,
    required this.ports,
    required this.labels,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String image;
  final String state;
  final String status;

  /// Human-readable mapped ports, already normalized for display.
  final String ports;

  final Map<String, String> labels;
  final String createdAt;

  /// Stable key used to match a container between polls.
  String get key => id.isNotEmpty ? id : name;

  /// Short id shown in the card, as `docker ps` does.
  String get shortId => id.length > 12 ? id.substring(0, 12) : id;

  /// Compose project this container belongs to, when any.
  String? get composeProject {
    final project = labels['com.docker.compose.project'];
    return project == null || project.isEmpty ? null : project;
  }

  /// Compose working directory, used for grouping fallbacks.
  String? get composeWorkingDir =>
      labels['com.docker.compose.project.working_dir'];

  /// Image without its tag, for a compact secondary line.
  String get imageName {
    final slash = image.lastIndexOf('/');
    final colon = image.lastIndexOf(':');
    if (colon > slash) return image.substring(0, colon);
    return image;
  }

  /// Image tag, or `latest` when Docker omits it.
  String get imageTag {
    final slash = image.lastIndexOf('/');
    final colon = image.lastIndexOf(':');
    if (colon > slash) return image.substring(colon + 1);
    return 'latest';
  }

  /// Uptime text when running (`Up 5 minutes`), empty otherwise.
  String get uptime => isRunning ? status : '';

  ContainerHealth get health {
    final normalized = state.toLowerCase();
    if (normalized == 'restarting') return ContainerHealth.restarting;
    if (normalized == 'paused') return ContainerHealth.paused;
    if (normalized == 'dead') return ContainerHealth.error;
    if (normalized == 'running') {
      return status.toLowerCase().contains('unhealthy')
          ? ContainerHealth.error
          : ContainerHealth.running;
    }
    if (normalized == 'exited' || normalized == 'created') {
      final code = RegExp(r'Exited \((\d+)\)').firstMatch(status)?.group(1);
      if (code != null && code != '0') return ContainerHealth.error;
      return ContainerHealth.stopped;
    }
    return ContainerHealth.unknown;
  }

  bool get isRunning => health == ContainerHealth.running;

  /// Normalized port list for compact display.
  String get portsDisplay =>
      portMappings.map((port) => port.display).join(', ');

  /// Structured port mappings parsed from the raw `Ports` column.
  List<ContainerPort> get portMappings {
    final result = <ContainerPort>[];
    final seen = <String>{};
    for (final entry in ports.split(',')) {
      final port = ContainerPort.parse(entry);
      if (port == null) continue;
      if (seen.add(port.display)) result.add(port);
    }
    return result;
  }

  static DockerContainer? fromJsonLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, Object?>) return null;
    final id = (decoded['ID'] ?? decoded['Id'] ?? '').toString();
    final name = (decoded['Names'] ?? decoded['Name'] ?? '').toString();
    if (id.isEmpty && name.isEmpty) return null;
    return DockerContainer(
      id: id,
      name: _cleanName(name),
      image: (decoded['Image'] ?? '').toString(),
      state: (decoded['State'] ?? '').toString(),
      status: (decoded['Status'] ?? '').toString(),
      ports: (decoded['Ports'] ?? '').toString(),
      labels: parseLabels((decoded['Labels'] ?? '').toString()),
      createdAt: (decoded['CreatedAt'] ?? '').toString(),
    );
  }

  static String _cleanName(String name) {
    // docker may list several names separated by commas; the first is canonical.
    final first = name.split(',').first.trim();
    return first.startsWith('/') ? first.substring(1) : first;
  }

  static Map<String, String> parseLabels(String raw) {
    final labels = <String, String>{};
    for (final pair in raw.split(',')) {
      final trimmed = pair.trim();
      if (trimmed.isEmpty) continue;
      final separator = trimmed.indexOf('=');
      if (separator <= 0) continue;
      labels[trimmed.substring(0, separator)] = trimmed.substring(
        separator + 1,
      );
    }
    return labels;
  }
}
