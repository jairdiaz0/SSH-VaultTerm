import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';

import '../../../app/error_messages.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/wake_on_lan.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/models/connection.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../server_apps/presentation/server_apps_panel.dart';
import '../../sftp/presentation/sftp_panel.dart';
import '../../ssh/domain/ssh_connection_state.dart';
import '../../terminal/presentation/terminal_pane.dart';
import 'workspace_actions.dart';
import 'workspace_controller.dart';

/// Extension providing localized connection status strings.
extension AppLocalizationsExtensions on AppLocalizations {
  String connectionStatus({required SshConnectionStatus label}) =>
      switch (label) {
        SshConnectionStatus.connected => connectionStatusConnected,
        SshConnectionStatus.connecting ||
        SshConnectionStatus.awaitingHostKey ||
        SshConnectionStatus.authenticating => connectionStatusConnecting,
        SshConnectionStatus.disconnectedUnexpectedly ||
        SshConnectionStatus.sessionEnded ||
        SshConnectionStatus.failed => connectionStatusFailed,
        SshConnectionStatus.disconnected => connectionStatusDisconnected,
      };
}

/// View of the open connection: terminal for SSH, file explorer for SFTP.
/// One connection shows one view; there is no split panel.
class WorkspacePanel extends StatelessWidget {
  const WorkspacePanel({super.key, required this.controller, this.onDismiss});

  final WorkspaceController controller;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final connection = controller.connection;
        if (connection == null) {
          return const _EmptyWorkspace();
        }
        final l10n = AppLocalizations.of(context);
        final busy = controller.isBusy;
        final ended = controller.hasEnded;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _WorkspaceHeader(controller: controller),
            if (busy) const LinearProgressIndicator(minHeight: 2),
            if (!busy && !ended && controller.errorCode != null)
              _ErrorBanner(code: controller.errorCode!),
            Expanded(
              child: ended
                  ? _SessionEnded(controller: controller, onDismiss: onDismiss)
                  : _content(context, connection),
            ),
            SizedBox(
              height: AppSpacing.xl + AppSpacing.sm,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Text(
                    l10n.connectionStatus(label: controller.status),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _content(BuildContext context, Connection connection) {
    if (connection.connectionType == ConnectionType.sftp) {
      final sftp = controller.sftp;
      if (sftp == null) {
        if (controller.isBusy) return const _ConnectingView();
        // A failed attempt is explained by the error banner; everything else
        // (a manual or unexpected disconnect) lands on the reconnect panel
        // instead of a blank screen.
        if (controller.status == SshConnectionStatus.failed) {
          return const SizedBox.shrink();
        }
        return _SessionEnded(controller: controller, onDismiss: onDismiss);
      }
      return SftpPanel(controller: sftp);
    }
    final l10n = AppLocalizations.of(context);
    final serverApps = controller.serverApps;
    if (controller.showServerApps && serverApps != null) {
      return ServerAppsPanel(
        controller: serverApps,
        l10n: l10n,
        onRunCommand: (command) {
          controller.setShowServerApps(false);
          controller.sendTerminal(
            command.endsWith('\r') ? command : '$command\r',
          );
        },
      );
    }
    final terminal = controller.terminal;
    if (terminal == null) {
      if (controller.isBusy) return const _ConnectingView();
      // Same as above: a closed terminal must land on the reconnect panel, not
      // on an empty black area. A failed attempt keeps its error banner.
      if (controller.status == SshConnectionStatus.failed) {
        return const SizedBox.shrink();
      }
      return _SessionEnded(controller: controller, onDismiss: onDismiss);
    }
    final isTouch = Platform.isAndroid || Platform.isIOS;
    return TerminalPane(
      terminal: terminal,
      onKey: controller.sendTerminal,
      l10n: l10n,
      readOnly: controller.readOnly,
      copyOnSelect: connection.copyOnSelect,
      guardCommands: connection.environmentTag == 'production',
      showKeyBar: isTouch,
      onToggleReadOnly: (value) => controller.readOnly = value,
    );
  }
}

class _EmptyWorkspace extends StatelessWidget {
  const _EmptyWorkspace();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: AppIcons.terminal,
      title: l10n.workspaceEmptyTitle,
      message: l10n.workspaceEmptyBody,
    );
  }
}

class _SessionEnded extends StatelessWidget {
  const _SessionEnded({required this.controller, this.onDismiss});

  final WorkspaceController controller;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final connection = controller.connection;
    final unexpected =
        controller.status == SshConnectionStatus.disconnectedUnexpectedly;
    return Center(
      key: const Key('session-ended'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              unexpected ? AppIcons.offline : AppIcons.logout,
              size: 40,
              color: unexpected
                  ? context.colors.error
                  : context.colors.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.sessionEndedTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              unexpected ? l10n.sessionEndedUnexpected : l10n.sessionEndedBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.icon(
                  key: const Key('session-reconnect'),
                  onPressed: connection == null
                      ? null
                      : () =>
                            connectAndExplain(context, controller, connection),
                  icon: const Icon(AppIcons.refresh, size: 16),
                  label: Text(l10n.reconnectAction),
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton(
                  key: const Key('session-close'),
                  onPressed: () {
                    controller.dismiss();
                    onDismiss?.call();
                  },
                  child: Text(l10n.closeWorkspaceAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({required this.controller});

  final WorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final connection = controller.connection!;
    final isSftp = connection.connectionType == ConnectionType.sftp;
    final active = controller.isConnected || controller.isBusy;
    final serverApps = controller.serverApps;
    final showApps = active && (serverApps?.isAvailable ?? false);
    final tagColor = _environmentColor(context, connection.environmentTag);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final density = compact ? VisualDensity.compact : null;
        return Container(
          height: 52,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: context.colors.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(color: context.colors.outlineVariant),
              left: BorderSide(color: tagColor ?? Colors.transparent, width: 4),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSftp
                    ? (active ? Icons.folder : AppIcons.folder)
                    : (active ? AppIcons.terminal : AppIcons.terminal),
                size: 18,
                color: active
                    ? context.colors.secondary
                    : context.colors.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connection.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${connection.username}@${connection.hostname}:${connection.port}',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (showApps) ...[
                IconButton(
                  key: const Key('workspace-terminal-view'),
                  tooltip: l10n.terminalTab,
                  iconSize: 18,
                  visualDensity: density,
                  color: controller.showServerApps
                      ? null
                      : context.colors.secondary,
                  icon: const Icon(AppIcons.terminal),
                  onPressed: () => controller.setShowServerApps(false),
                ),
                IconButton(
                  key: const Key('workspace-apps-view'),
                  tooltip: l10n.serverAppsTab,
                  iconSize: 18,
                  visualDensity: density,
                  color: controller.showServerApps
                      ? context.colors.secondary
                      : null,
                  icon: const Icon(AppIcons.grid),
                  onPressed: () => controller.setShowServerApps(true),
                ),
              ],
              if (active)
                IconButton(
                  key: const Key('workspace-readonly'),
                  tooltip: l10n.terminalReadOnlyAction,
                  iconSize: 18,
                  visualDensity: density,
                  color: controller.readOnly ? context.colors.error : null,
                  icon: Icon(
                    controller.readOnly
                        ? AppIcons.lock
                        : Icons.lock_open_rounded,
                  ),
                  onPressed: () => controller.readOnly = !controller.readOnly,
                ),
              if (!active &&
                  connection.enableWakeOnLan &&
                  (connection.macAddress ?? '').isNotEmpty)
                IconButton(
                  key: const Key('wake-on-lan-button'),
                  tooltip: l10n.wakeOnLanAction,
                  iconSize: 18,
                  visualDensity: density,
                  icon: const Icon(AppIcons.radioOn),
                  onPressed: () => _wake(context, l10n, connection.macAddress!),
                ),
              if (!active && !controller.hasEnded)
                compact
                    ? IconButton(
                        key: const Key('reconnect-button'),
                        tooltip: l10n.reconnectAction,
                        iconSize: 18,
                        visualDensity: density,
                        icon: const Icon(AppIcons.refresh),
                        onPressed: () =>
                            connectAndExplain(context, controller, connection),
                      )
                    : TextButton.icon(
                        key: const Key('reconnect-button'),
                        onPressed: () =>
                            connectAndExplain(context, controller, connection),
                        icon: const Icon(AppIcons.refresh, size: 16),
                        label: Text(l10n.reconnectAction),
                      ),
              if (active)
                compact
                    ? IconButton(
                        key: const Key('disconnect-button'),
                        tooltip: l10n.disconnectAction,
                        iconSize: 18,
                        visualDensity: density,
                        icon: const Icon(AppIcons.linkOff, size: 16),
                        onPressed: controller.close,
                      )
                    : TextButton.icon(
                        key: const Key('disconnect-button'),
                        onPressed: controller.close,
                        icon: const Icon(AppIcons.linkOff, size: 16),
                        label: Text(l10n.disconnectAction),
                      ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _wake(
    BuildContext context,
    AppLocalizations l10n,
    String mac,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await sendMagicPacket(mac);
      messenger?.showSnackBar(SnackBar(content: Text(l10n.wakeOnLanSent(mac))));
    } on Object {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.wakeOnLanFailed)));
    }
  }
}

/// Tinted stripe that identifies the environment of a server at a glance.
Color? _environmentColor(BuildContext context, String? tag) => switch (tag) {
  'homelab' => context.tokens.success,
  'production' => context.colors.error,
  'staging' => context.tokens.warning,
  _ => null,
};

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.code});

  final AppErrorCode code;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      key: const Key('workspace-error'),
      width: double.infinity,
      color: context.colors.error.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(AppIcons.error, size: 16, color: context.colors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              describeAppError(l10n, AppException(code)),
              style: TextStyle(color: context.colors.error, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectingView extends StatelessWidget {
  const _ConnectingView();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.surfaceContainerLow,
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
