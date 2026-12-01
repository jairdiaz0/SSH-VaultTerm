import '../../../l10n/generated/app_localizations.dart';
import '../domain/docker_container.dart';

/// Localized label for a container state.
extension ContainerHealthLabels on AppLocalizations {
  String containerHealthLabel(ContainerHealth health) => switch (health) {
    ContainerHealth.running => containerStatusRunning,
    ContainerHealth.stopped => containerStatusExited,
    ContainerHealth.restarting => containerStatusRestarting,
    ContainerHealth.paused => containerStatusPaused,
    ContainerHealth.error => containerStatusError,
    ContainerHealth.unknown => containerStatusUnknown,
  };
}
