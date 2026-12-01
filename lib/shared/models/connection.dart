import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';

enum AuthenticationType {
  password,
  privateKey;

  static AuthenticationType fromStorage(String value) => switch (value) {
    'password' => AuthenticationType.password,
    'privateKey' => AuthenticationType.privateKey,
    _ => throw ArgumentError.value(value, 'value', 'unknown auth type'),
  };
}

/// What the connection opens: a terminal or a file explorer.
enum ConnectionType {
  ssh,
  sftp;

  static ConnectionType fromStorage(String? value) => switch (value) {
    null || '' || 'ssh' => ConnectionType.ssh,
    'sftp' => ConnectionType.sftp,
    _ => throw ArgumentError.value(value, 'value', 'unknown connection type'),
  };
}

/// One server. Serves both the terminal and the SFTP browser.
///
/// [credentialId] points into the secret store; the SQLite row never contains a
/// password or a private key.
class Connection {
  const Connection({
    required this.id,
    this.collectionId,
    required this.name,
    required this.hostname,
    required this.port,
    required this.username,
    required this.authType,
    this.connectionType = ConnectionType.ssh,
    this.credentialId,
    this.description,
    this.tags = const <String>[],
    this.favorite = false,
    required this.position,
    required this.createdAt,
    required this.updatedAt,
    // Phase 1: Failover, WoL, environment, terminal preferences
    this.localHostname,
    this.remoteHostname,
    this.macAddress,
    this.environmentTag,
    this.enableFailover = false,
    this.enableWakeOnLan = false,
    this.copyOnSelect = false,
    this.readOnlyMode = false,
  });

  final String id;
  final String? collectionId;
  final String name;
  final String hostname;
  final int port;
  final String username;
  final AuthenticationType authType;

  /// Terminal (SSH) or file explorer (SFTP) when opened.
  final ConnectionType connectionType;
  final String? credentialId;
  final String? description;
  final List<String> tags;
  final bool favorite;
  final int position;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Optional local LAN hostname/IP for failover (e.g., 192.168.1.50).
  final String? localHostname;

  /// Optional remote/VPN/DDNS hostname/IP for failover (e.g., Tailscale, ZeroTier, domain).
  final String? remoteHostname;

  /// Optional MAC address for Wake-on-LAN.
  final String? macAddress;

  /// Environment tag for visual identification: 'homelab', 'production', 'staging', or custom.
  final String? environmentTag;

  /// When true, try localHostname first (1200ms), then fall back to remoteHostname.
  final bool enableFailover;

  /// When true, show Wake-on-LAN button in the connection header.
  final bool enableWakeOnLan;

  /// When true, copy to clipboard immediately on text selection (mouse up).
  final bool copyOnSelect;

  /// When true, block keyboard input (read-only monitoring mode).
  final bool readOnlyMode;

  Map<String, Object?> toRow() => {
    'id': id,
    'collection_id': collectionId,
    'name': name,
    'hostname': hostname,
    'port': port,
    'username': username,
    'auth_type': authType.name,
    'connection_type': connectionType.name,
    'credential_id': credentialId,
    'description': description,
    'tags': jsonEncode(tags),
    'favorite': favorite ? 1 : 0,
    'position': position,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'local_hostname': localHostname,
    'remote_hostname': remoteHostname,
    'mac_address': macAddress,
    'environment_tag': environmentTag,
    'enable_failover': enableFailover ? 1 : 0,
    'enable_wake_on_lan': enableWakeOnLan ? 1 : 0,
    'copy_on_select': copyOnSelect ? 1 : 0,
    'read_only_mode': readOnlyMode ? 1 : 0,
  };

  static Connection fromRow(Row row) => Connection(
    id: row['id'] as String,
    collectionId: row['collection_id'] as String?,
    name: row['name'] as String,
    hostname: row['hostname'] as String,
    port: row['port'] as int,
    username: row['username'] as String,
    authType: AuthenticationType.fromStorage(row['auth_type'] as String),
    connectionType: ConnectionType.fromStorage(
      row['connection_type'] as String?,
    ),
    credentialId: row['credential_id'] as String?,
    description: row['description'] as String?,
    tags: (jsonDecode(row['tags'] as String) as List).cast<String>(),
    favorite: (row['favorite'] as int) == 1,
    position: row['position'] as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    localHostname: row['local_hostname'] as String?,
    remoteHostname: row['remote_hostname'] as String?,
    macAddress: row['mac_address'] as String?,
    environmentTag: row['environment_tag'] as String?,
    enableFailover: (row['enable_failover'] as int) == 1,
    enableWakeOnLan: (row['enable_wake_on_lan'] as int) == 1,
    copyOnSelect: (row['copy_on_select'] as int) == 1,
    readOnlyMode: (row['read_only_mode'] as int) == 1,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'collectionId': collectionId,
    'name': name,
    'hostname': hostname,
    'port': port,
    'username': username,
    'authType': authType.name,
    'connectionType': connectionType.name,
    'credentialId': credentialId,
    'description': description,
    'tags': tags,
    'favorite': favorite,
    'position': position,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'localHostname': localHostname,
    'remoteHostname': remoteHostname,
    'macAddress': macAddress,
    'environmentTag': environmentTag,
    'enableFailover': enableFailover,
    'enableWakeOnLan': enableWakeOnLan,
    'copyOnSelect': copyOnSelect,
    'readOnlyMode': readOnlyMode,
  };

  static Connection fromJson(Map<String, Object?> json) => Connection(
    id: json['id']! as String,
    collectionId: json['collectionId'] as String?,
    name: json['name']! as String,
    hostname: json['hostname']! as String,
    port: json['port']! as int,
    username: json['username']! as String,
    authType: AuthenticationType.fromStorage(json['authType']! as String),
    connectionType: ConnectionType.fromStorage(
      json['connectionType'] as String?,
    ),
    credentialId: json['credentialId'] as String?,
    description: json['description'] as String?,
    tags: (json['tags']! as List).cast<String>(),
    favorite: json['favorite']! as bool,
    position: json['position']! as int,
    createdAt: DateTime.parse(json['createdAt']! as String),
    updatedAt: DateTime.parse(json['updatedAt']! as String),
    localHostname: json['localHostname'] as String?,
    remoteHostname: json['remoteHostname'] as String?,
    macAddress: json['macAddress'] as String?,
    environmentTag: json['environmentTag'] as String?,
    enableFailover: json['enableFailover'] as bool? ?? false,
    enableWakeOnLan: json['enableWakeOnLan'] as bool? ?? false,
    copyOnSelect: json['copyOnSelect'] as bool? ?? false,
    readOnlyMode: json['readOnlyMode'] as bool? ?? false,
  );

  Connection copyWith({
    String? collectionId,
    String? name,
    String? hostname,
    int? port,
    String? username,
    AuthenticationType? authType,
    ConnectionType? connectionType,
    String? credentialId,
    String? description,
    List<String>? tags,
    bool? favorite,
    int? position,
    DateTime? updatedAt,
    String? localHostname,
    String? remoteHostname,
    String? macAddress,
    String? environmentTag,
    bool? enableFailover,
    bool? enableWakeOnLan,
    bool? copyOnSelect,
    bool? readOnlyMode,
  }) => Connection(
    id: id,
    collectionId: collectionId ?? this.collectionId,
    name: name ?? this.name,
    hostname: hostname ?? this.hostname,
    port: port ?? this.port,
    username: username ?? this.username,
    authType: authType ?? this.authType,
    connectionType: connectionType ?? this.connectionType,
    credentialId: credentialId ?? this.credentialId,
    description: description ?? this.description,
    tags: tags ?? this.tags,
    favorite: favorite ?? this.favorite,
    position: position ?? this.position,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localHostname: localHostname ?? this.localHostname,
    remoteHostname: remoteHostname ?? this.remoteHostname,
    macAddress: macAddress ?? this.macAddress,
    environmentTag: environmentTag ?? this.environmentTag,
    enableFailover: enableFailover ?? this.enableFailover,
    enableWakeOnLan: enableWakeOnLan ?? this.enableWakeOnLan,
    copyOnSelect: copyOnSelect ?? this.copyOnSelect,
    readOnlyMode: readOnlyMode ?? this.readOnlyMode,
  );
}
