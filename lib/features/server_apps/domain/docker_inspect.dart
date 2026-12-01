import 'dart:convert';

/// One environment variable of a container.
class ContainerEnvVar {
  const ContainerEnvVar({required this.name, required this.value});

  final String name;
  final String value;

  static const _secretHints = [
    'PASSWORD',
    'PASSWD',
    'PASS',
    'TOKEN',
    'SECRET',
    'KEY',
    'CREDENTIAL',
    'APIKEY',
    'API_KEY',
    'PRIVATE',
    'AUTH',
  ];

  /// True when the value must stay masked until the user asks for it.
  bool get isSecret {
    final upper = name.toUpperCase();
    return _secretHints.any(upper.contains);
  }

  static ContainerEnvVar? parse(String raw) {
    final index = raw.indexOf('=');
    if (index <= 0) return null;
    return ContainerEnvVar(
      name: raw.substring(0, index),
      value: raw.substring(index + 1),
    );
  }
}

/// One volume or bind mount of a container.
class ContainerMount {
  const ContainerMount({
    required this.type,
    required this.source,
    required this.destination,
    required this.readOnly,
  });

  final String type;
  final String source;
  final String destination;
  final bool readOnly;
}

/// Parsed `docker inspect` payload for the detail sheet.
class ContainerInspection {
  const ContainerInspection({
    this.env = const [],
    this.mounts = const [],
    this.networks = const [],
    this.ports = const [],
    this.command = const [],
    this.labels = const {},
    this.healthStatus,
  });

  final List<ContainerEnvVar> env;
  final List<ContainerMount> mounts;
  final List<String> networks;
  final List<String> ports;
  final List<String> command;
  final Map<String, String> labels;
  final String? healthStatus;

  bool get isEmpty =>
      env.isEmpty &&
      mounts.isEmpty &&
      networks.isEmpty &&
      ports.isEmpty &&
      command.isEmpty;

  static ContainerInspection? fromJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
    final root = decoded is List ? decoded.firstOrNull : decoded;
    if (root is! Map<String, Object?>) return null;

    final config = root['Config'];
    final configMap = config is Map<String, Object?>
        ? config
        : const <String, Object?>{};

    final env = <ContainerEnvVar>[];
    final rawEnv = configMap['Env'];
    if (rawEnv is List) {
      for (final entry in rawEnv) {
        final parsed = ContainerEnvVar.parse(entry.toString());
        if (parsed != null) env.add(parsed);
      }
    }

    final command = <String>[];
    final cmd = configMap['Cmd'];
    if (cmd is List) command.addAll(cmd.map((entry) => entry.toString()));

    final labels = <String, String>{};
    final rawLabels = configMap['Labels'];
    if (rawLabels is Map) {
      rawLabels.forEach((key, value) {
        labels[key.toString()] = value?.toString() ?? '';
      });
    }

    final mounts = <ContainerMount>[];
    final rawMounts = root['Mounts'];
    if (rawMounts is List) {
      for (final entry in rawMounts) {
        if (entry is! Map) continue;
        mounts.add(
          ContainerMount(
            type: (entry['Type'] ?? '').toString(),
            source: (entry['Source'] ?? '').toString(),
            destination: (entry['Destination'] ?? '').toString(),
            readOnly: entry['RW'] == false,
          ),
        );
      }
    }

    final networkSettings = root['NetworkSettings'];
    final networkMap = networkSettings is Map<String, Object?>
        ? networkSettings
        : const <String, Object?>{};

    final networks = <String>[];
    final rawNetworks = networkMap['Networks'];
    if (rawNetworks is Map) {
      networks.addAll(rawNetworks.keys.map((key) => key.toString()));
    }

    final ports = <String>[];
    final rawPorts = networkMap['Ports'];
    if (rawPorts is Map) {
      rawPorts.forEach((key, value) {
        if (value is List && value.isNotEmpty) {
          for (final binding in value) {
            if (binding is Map) {
              final hostIp = (binding['HostIp'] ?? '').toString();
              final hostPort = (binding['HostPort'] ?? '').toString();
              ports.add(
                hostPort.isEmpty
                    ? '$key'
                    : '${hostIp.isEmpty ? '0.0.0.0' : hostIp}:$hostPort → $key',
              );
            }
          }
        } else {
          ports.add('$key');
        }
      });
    }

    final state = root['State'];
    final stateMap = state is Map<String, Object?>
        ? state
        : const <String, Object?>{};
    final health = stateMap['Health'];
    final healthMap = health is Map<String, Object?>
        ? health
        : const <String, Object?>{};

    return ContainerInspection(
      env: env,
      mounts: mounts,
      networks: networks,
      ports: ports,
      command: command,
      labels: labels,
      healthStatus: healthMap['Status']?.toString(),
    );
  }
}
