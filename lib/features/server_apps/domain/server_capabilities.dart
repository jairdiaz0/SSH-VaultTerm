/// What the remote host offers, detected once after connecting.
class ServerCapabilities {
  const ServerCapabilities({
    this.hasDocker = false,
    this.dockerGroup = false,
    this.isRoot = false,
    this.detected = false,
  });

  final bool hasDocker;

  /// The user belongs to the `docker` group.
  final bool dockerGroup;

  final bool isRoot;

  /// Whether detection actually ran (it fails silently on exotic hosts).
  final bool detected;

  /// The "Servidor / Apps" tab is useful only when Docker is installed.
  bool get hasServerApps => hasDocker;

  /// Docker works without `sudo` when the user is root or in the group.
  bool get dockerAccessible => dockerGroup || isRoot;
}
