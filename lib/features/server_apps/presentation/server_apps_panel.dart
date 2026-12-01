import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/server_apps_palette.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/format/bytes.dart';
import '../domain/container_filter.dart';
import '../domain/container_stats.dart';
import '../domain/docker_container.dart';
import '../domain/hardware_metrics.dart';
import 'container_dialogs.dart';
import 'container_status.dart';
import 'server_apps_controller.dart';

/// "Servidor / Apps": host telemetry plus Docker management.
///
/// Polling only runs while this widget is mounted and visible; switching back to
/// the terminal stops the timer. The controller defers any notification raised
/// during the build phase, so mounting inside a `LayoutBuilder` is safe.
class ServerAppsPanel extends StatefulWidget {
  const ServerAppsPanel({
    super.key,
    required this.controller,
    required this.l10n,
    this.onRunCommand,
  });

  final ServerAppsController controller;
  final AppLocalizations l10n;

  /// Sends a command to the existing terminal (container shell).
  final ValueChanged<String>? onRunCommand;

  @override
  State<ServerAppsPanel> createState() => _ServerAppsPanelState();
}

class _ServerAppsPanelState extends State<ServerAppsPanel> {
  late final TextEditingController _search = TextEditingController(
    text: widget.controller.query,
  );

  ServerAppsController get _controller => widget.controller;
  AppLocalizations get _l10n => widget.l10n;

  @override
  void initState() {
    super.initState();
    _controller.setVisible(true);
  }

  @override
  void dispose() {
    _controller.setVisible(false);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final Widget body;
        if (!_controller.capabilities.detected) {
          body = _StatusView(
            icon: AppIcons.server,
            title: _l10n.serverAppsDetecting,
            busy: true,
          );
        } else if (!_controller.isAvailable) {
          body = _StatusView(
            icon: AppIcons.server,
            title: _l10n.serverAppsNoDocker,
          );
        } else {
          body = _content(context);
        }
        return ColoredBox(color: context.serverApps.background, child: body);
      },
    );
  }

  Widget _content(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(controller: _controller, l10n: _l10n),
        if (_controller.error != null)
          _ErrorBanner(
            message: _errorMessage(_controller.error!),
            onDismiss: _controller.clearError,
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 640 ? 2 : 1;
              return RefreshIndicator(
                onRefresh: _controller.refresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _MetricsSection(
                        metrics: _controller.metrics,
                        l10n: _l10n,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _Toolbar(
                        controller: _controller,
                        search: _search,
                        l10n: _l10n,
                        onClear: () {
                          _search.clear();
                          _controller.setQuery('');
                        },
                      ),
                    ),
                    ..._containerSlivers(columns),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpacing.md),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        _PruneBar(
          controller: _controller,
          l10n: _l10n,
          onPruneImages: _pruneImages,
          onPruneSystem: _pruneSystem,
        ),
      ],
    );
  }

  /// One `_ContainerCard` wired to this panel's actions.
  Widget _cardFor(DockerContainer container) => _ContainerCard(
    container: container,
    stats: _controller.stats[container.name],
    l10n: _l10n,
    onStart: () => _start(container),
    onStop: () => _stop(container),
    onRestart: () => _restart(container),
    onLogs: () => _logs(container),
    onShell: () => _shell(container),
    onDetails: () => _details(container),
    onTunnels: () => _tunnels(container),
    onLoadStats: () => _loadStats(container),
  );

  List<Widget> _containerSlivers(int columns) {
    final groups = _controller.groups;
    if (groups.isEmpty) {
      final message = _controller.containers.isEmpty
          ? _l10n.serverAppsNoContainers
          : _l10n.serverAppsEmptyFiltered;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: context.serverApps.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ];
    }
    final slivers = <Widget>[];
    for (final group in groups) {
      final collapsed = _controller.isGroupCollapsed(group.project);
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          sliver: SliverToBoxAdapter(
            child: _GroupHeader(
              group: group,
              collapsed: collapsed,
              l10n: _l10n,
              onToggle: () => _controller.toggleGroup(group.project),
            ),
          ),
        ),
      );
      if (collapsed) continue;
      final containers = group.containers;
      final rows = <Widget>[];
      for (var i = 0; i < containers.length; i += columns) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                for (var slot = 0; slot < columns; slot++)
                  Expanded(
                    child: i + slot < containers.length
                        ? _cardFor(containers[i + slot])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        );
      }
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          sliver: SliverList(delegate: SliverChildListDelegate(rows)),
        ),
      );
    }
    return slivers;
  }

  String _errorMessage(ServerAppsError error) => switch (error) {
    ServerAppsError.sudoRequired => _l10n.serverAppsSudoRequired,
    ServerAppsError.tunnelFailed => _l10n.serverAppsTunnelFailed,
    ServerAppsError.commandFailed => _l10n.serverAppsActionFailed,
  };

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    bool danger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(_l10n.commonCancel),
          ),
          FilledButton(
            style: danger
                ? FilledButton.styleFrom(
                    backgroundColor: context.colors.error,
                    foregroundColor: context.colors.onError,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(_l10n.confirmAction),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Starting is additive and never destructive, so it runs without a dialog.
  Future<void> _start(DockerContainer container) async {
    final ok = await _controller.startContainer(container);
    if (!ok) _snack(_l10n.serverAppsActionFailed);
  }

  Future<void> _stop(DockerContainer container) async {
    final confirmed = await _confirm(
      title: _l10n.containerStopAction,
      body: _l10n.containerConfirmStop(container.name),
      danger: true,
    );
    if (!confirmed) return;
    final ok = await _controller.stopContainer(container);
    if (!ok) _snack(_l10n.serverAppsActionFailed);
  }

  Future<void> _restart(DockerContainer container) async {
    final confirmed = await _confirm(
      title: _l10n.containerRestartAction,
      body: _l10n.containerConfirmRestart(container.name),
      danger: true,
    );
    if (!confirmed) return;
    final ok = await _controller.restartContainer(container);
    if (!ok) _snack(_l10n.serverAppsActionFailed);
  }

  void _shell(DockerContainer container) {
    widget.onRunCommand?.call(_controller.shellCommand(container));
  }

  Future<void> _logs(DockerContainer container) => showContainerLogs(
    context,
    containerName: container.name,
    follow: () => _controller.startLogs(container),
    l10n: _l10n,
  );

  Future<void> _details(DockerContainer container) => showContainerDetails(
    context,
    container: container,
    loadInspection: () => _controller.inspect(container),
    loadStats: () => _controller.loadStats(container),
    l10n: _l10n,
  );

  Future<void> _loadStats(DockerContainer container) async {
    final stats = await _controller.loadStats(container);
    if (stats == null) _snack(_l10n.serverAppsActionFailed);
  }

  Future<void> _tunnels(DockerContainer container) async {
    final published = container.portMappings
        .where((port) => port.isPublished)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _l10n.serverAppsTunnelsTitle(container.name),
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (published.isEmpty)
                  Text(
                    _l10n.serverAppsTunnelNoPorts,
                    style: context.texts.bodySmall,
                  )
                else
                  for (final port in published)
                    _TunnelRow(
                      container: container,
                      port: port,
                      controller: _controller,
                      l10n: _l10n,
                      onCopy: _copyUrl,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _copyUrl(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    _snack(_l10n.serverAppsTunnelCopied);
  }

  Future<void> _pruneImages() async {
    final confirmed = await _confirm(
      title: _l10n.serverAppsPruneImagesAction,
      body: _l10n.serverAppsPruneImagesConfirm,
      danger: true,
    );
    if (!confirmed) return;
    final ok = await _controller.pruneImages();
    _snack(ok ? _l10n.serverAppsPruneDone : _l10n.serverAppsActionFailed);
  }

  Future<void> _pruneSystem() async {
    final confirmed = await _confirm(
      title: _l10n.serverAppsPruneSystemAction,
      body: _l10n.serverAppsPruneSystemConfirm,
      danger: true,
    );
    if (!confirmed) return;
    final ok = await _controller.pruneSystem();
    _snack(ok ? _l10n.serverAppsPruneDone : _l10n.serverAppsActionFailed);
  }
}

Color _severityColor(ServerAppsPalette palette, MetricSeverity severity) =>
    switch (severity) {
      MetricSeverity.normal => palette.active,
      MetricSeverity.warning => palette.restarting,
      MetricSeverity.critical => palette.error,
      MetricSeverity.unknown => palette.unknown,
    };

MetricSeverity _temperatureSeverity(double? celsius) {
  if (celsius == null) return MetricSeverity.unknown;
  if (celsius > 80) return MetricSeverity.critical;
  if (celsius >= 70) return MetricSeverity.warning;
  return MetricSeverity.normal;
}

class _StatusView extends StatelessWidget {
  const _StatusView({
    required this.icon,
    required this.title,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppIconSize.hero, color: palette.unknown),
            const SizedBox(height: AppSpacing.md),
            Text(title, textAlign: TextAlign.center),
            if (busy)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.md),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.l10n});

  final ServerAppsController controller;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    final updatedAt = controller.metrics.updatedAt;
    final time = updatedAt == null
        ? null
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(updatedAt.toLocal()),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(AppIcons.server, size: AppIconSize.md, color: palette.accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.connection.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleSmall,
                ),
                if (time != null)
                  Text(
                    l10n.serverAppsLastUpdate(time),
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (controller.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              key: const Key('server-apps-refresh'),
              tooltip: l10n.serverAppsRefresh,
              icon: const Icon(AppIcons.refresh, size: AppIconSize.md),
              onPressed: controller.refresh,
            ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.badgeBackground(palette.error),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Row(
        children: [
          Icon(AppIcons.warning, size: AppIconSize.sm, color: palette.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: context.texts.bodySmall?.copyWith(color: palette.error),
            ),
          ),
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: Icon(
              AppIcons.close,
              size: AppIconSize.sm,
              color: palette.error,
            ),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _MetricsSection extends StatelessWidget {
  const _MetricsSection({required this.metrics, required this.l10n});

  final HardwareMetrics metrics;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    if (metrics.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Text(
          l10n.serverAppsMetricsUnavailable,
          style: context.texts.bodySmall?.copyWith(
            color: palette.textSecondary,
          ),
        ),
      );
    }
    final cards = <Widget>[
      if (metrics.hasCpu)
        _KpiCard(
          icon: AppIcons.cpu,
          label: l10n.serverAppsCpuLabel,
          value: '${metrics.cpuPercent!.round()} %',
          progress: metrics.cpuPercent! / 100,
          color: _severityColor(palette, metrics.cpuSeverity),
        ),
      if (metrics.hasMemory)
        _KpiCard(
          icon: AppIcons.memory,
          label: l10n.serverAppsMemoryLabel,
          value: '${metrics.memoryPercent.round()} %',
          subtitle:
              '${formatBytes(metrics.memUsed)} / ${formatBytes(metrics.memTotal)}',
          progress: metrics.memoryPercent / 100,
          color: _severityColor(palette, metrics.memorySeverity),
        ),
      if (metrics.hasTemperature)
        _KpiCard(
          icon: AppIcons.thermometer,
          label: l10n.serverAppsTempLabel,
          value: '${metrics.temperatureC!.toStringAsFixed(0)} °C',
          color: _severityColor(
            palette,
            _temperatureSeverity(metrics.temperatureC),
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cards.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 720
                    ? cards.length
                    : (constraints.maxWidth >= 420 ? 2 : 1);
                final width =
                    (constraints.maxWidth - AppSpacing.sm * (columns - 1)) /
                    columns;
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final card in cards)
                      SizedBox(width: width, child: card),
                  ],
                );
              },
            ),
          if (metrics.disks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: _DiskPanel(disks: metrics.disks, l10n: l10n),
            ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.subtitle,
    this.progress,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? subtitle;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: AppIconSize.sm, color: color),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: context.texts.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: context.texts.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          if (progress != null) ...[
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.chip),
              child: LinearProgressIndicator(
                value: progress!.clamp(0, 1).toDouble(),
                minHeight: 5,
                color: color,
                backgroundColor: palette.border,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiskPanel extends StatelessWidget {
  const _DiskPanel({required this.disks, required this.l10n});

  final List<DiskUsage> disks;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcons.disk, size: AppIconSize.sm, color: palette.accent),
              const SizedBox(width: AppSpacing.xs),
              Text(
                l10n.serverAppsDiskLabel,
                style: context.texts.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
          for (final disk in disks)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: _DiskRow(disk: disk),
            ),
        ],
      ),
    );
  }
}

class _DiskRow extends StatelessWidget {
  const _DiskRow({required this.disk});

  final DiskUsage disk;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    final color = _severityColor(
      palette,
      HardwareMetrics.severityOf(disk.percent.toDouble()),
    );
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            disk.target,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodySmall,
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.chip),
            child: LinearProgressIndicator(
              value: disk.percent / 100,
              minHeight: 6,
              color: color,
              backgroundColor: palette.border,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '${disk.percent} %',
          style: context.texts.bodySmall?.copyWith(color: color),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 96,
          child: Text(
            '${formatBytes(disk.used)} / ${formatBytes(disk.size)}',
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.controller,
    required this.search,
    required this.l10n,
    required this.onClear,
  });

  final ServerAppsController controller;
  final TextEditingController search;
  final AppLocalizations l10n;
  final VoidCallback onClear;

  String _filterLabel(ContainerFilter filter) => switch (filter) {
    ContainerFilter.all => l10n.serverAppsFilterAll,
    ContainerFilter.running => l10n.serverAppsFilterRunning,
    ContainerFilter.stopped => l10n.serverAppsFilterStopped,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('container-search'),
            controller: search,
            onChanged: controller.setQuery,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(AppIcons.search, size: AppIconSize.sm),
              hintText: l10n.serverAppsSearchHint,
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.serverAppsClearSearch,
                      icon: const Icon(AppIcons.close, size: AppIconSize.sm),
                      onPressed: onClear,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final filter in ContainerFilter.values)
                      ChoiceChip(
                        key: Key('filter-${filter.name}'),
                        label: Text(_filterLabel(filter)),
                        selected: controller.filter == filter,
                        onSelected: (_) => controller.setFilter(filter),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                l10n.serverAppsContainerCount(controller.containers.length),
                style: context.texts.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.group,
    required this.collapsed,
    required this.l10n,
    required this.onToggle,
  });

  final ContainerGroup group;
  final bool collapsed;
  final AppLocalizations l10n;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return InkWell(
      key: Key('group-${group.project ?? 'other'}'),
      onTap: onToggle,
      borderRadius: BorderRadius.circular(AppRadii.chip),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            Icon(
              collapsed ? AppIcons.chevronRight : AppIcons.chevronDown,
              size: AppIconSize.sm,
              color: palette.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              group.isCompose ? AppIcons.layers : AppIcons.container,
              size: AppIconSize.sm,
              color: palette.accent,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                group.project ?? l10n.serverAppsOtherContainers,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleSmall?.copyWith(
                  color: palette.textPrimary,
                ),
              ),
            ),
            _CountBadge(
              text: '${group.runningCount}/${group.containers.length}',
              color: palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: color)),
    );
  }
}

enum _CardMenuAction { shell, stats, tunnels, details }

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: AppIconSize.sm),
      const SizedBox(width: AppSpacing.sm),
      Text(label),
    ],
  );
}

class _ContainerCard extends StatelessWidget {
  const _ContainerCard({
    required this.container,
    required this.stats,
    required this.l10n,
    required this.onStart,
    required this.onStop,
    required this.onRestart,
    required this.onLogs,
    required this.onShell,
    required this.onDetails,
    required this.onTunnels,
    required this.onLoadStats,
  });

  final DockerContainer container;
  final ContainerStats? stats;
  final AppLocalizations l10n;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onRestart;
  final VoidCallback onLogs;
  final VoidCallback onShell;
  final VoidCallback onDetails;
  final VoidCallback onTunnels;
  final VoidCallback onLoadStats;

  Color _healthColor(ServerAppsPalette palette) => switch (container.health) {
    ContainerHealth.running => palette.active,
    ContainerHealth.stopped => palette.stopped,
    ContainerHealth.restarting || ContainerHealth.paused => palette.restarting,
    ContainerHealth.error => palette.error,
    ContainerHealth.unknown => palette.unknown,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    final color = _healthColor(palette);
    final ports = container.portMappings;
    final name = container.name;
    return Material(
      color: palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onDetails,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                  _CountBadge(
                    text: l10n.containerHealthLabel(container.health),
                    color: color,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    AppIcons.package,
                    size: 12,
                    color: palette.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${container.imageName}:${container.imageTag}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              if (container.uptime.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    container.uptime,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              if (ports.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final port in ports)
                        ActionChip(
                          key: Key('port-$name-${port.display}'),
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            port.display,
                            style: const TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 10,
                            ),
                          ),
                          onPressed: onTunnels,
                        ),
                    ],
                  ),
                ),
              if (stats != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Row(
                    children: [
                      Icon(AppIcons.cpu, size: 12, color: palette.accent),
                      const SizedBox(width: 4),
                      Text(stats!.cpuPercent, style: context.texts.bodySmall),
                      const SizedBox(width: AppSpacing.md),
                      Icon(AppIcons.memory, size: 12, color: palette.accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          stats!.memoryUsage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              Divider(height: AppSpacing.lg, color: palette.border),
              Row(
                children: [
                  if (container.isRunning)
                    IconButton(
                      key: Key('container-stop-$name'),
                      tooltip: l10n.containerStopAction,
                      icon: const Icon(AppIcons.stop, size: AppIconSize.sm),
                      onPressed: onStop,
                    )
                  else
                    IconButton(
                      key: Key('container-start-$name'),
                      tooltip: l10n.containerStartAction,
                      icon: const Icon(AppIcons.play, size: AppIconSize.sm),
                      onPressed: onStart,
                    ),
                  IconButton(
                    key: Key('container-restart-$name'),
                    tooltip: l10n.containerRestartAction,
                    icon: const Icon(AppIcons.restart, size: AppIconSize.sm),
                    onPressed: onRestart,
                  ),
                  IconButton(
                    key: Key('container-logs-$name'),
                    tooltip: l10n.containerLogsAction,
                    icon: const Icon(AppIcons.logs, size: AppIconSize.sm),
                    onPressed: onLogs,
                  ),
                  const Spacer(),
                  PopupMenuButton<_CardMenuAction>(
                    key: Key('container-more-$name'),
                    tooltip: l10n.moreActions,
                    icon: const Icon(AppIcons.more, size: AppIconSize.sm),
                    onSelected: (action) => switch (action) {
                      _CardMenuAction.shell => onShell(),
                      _CardMenuAction.stats => onLoadStats(),
                      _CardMenuAction.tunnels => onTunnels(),
                      _CardMenuAction.details => onDetails(),
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _CardMenuAction.shell,
                        enabled: container.isRunning,
                        child: _MenuRow(
                          icon: AppIcons.terminal,
                          label: l10n.containerShellAction,
                        ),
                      ),
                      PopupMenuItem(
                        value: _CardMenuAction.stats,
                        enabled: container.isRunning,
                        child: _MenuRow(
                          icon: AppIcons.activity,
                          label: l10n.serverAppsStatsAction,
                        ),
                      ),
                      PopupMenuItem(
                        value: _CardMenuAction.tunnels,
                        enabled: ports.any((port) => port.isPublished),
                        child: _MenuRow(
                          icon: AppIcons.link,
                          label: l10n.serverAppsTunnelsAction,
                        ),
                      ),
                      PopupMenuItem(
                        value: _CardMenuAction.details,
                        child: _MenuRow(
                          icon: AppIcons.info,
                          label: l10n.serverAppsDetailsAction,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TunnelRow extends StatefulWidget {
  const _TunnelRow({
    required this.container,
    required this.port,
    required this.controller,
    required this.l10n,
    required this.onCopy,
  });

  final DockerContainer container;
  final ContainerPort port;
  final ServerAppsController controller;
  final AppLocalizations l10n;
  final ValueChanged<String> onCopy;

  @override
  State<_TunnelRow> createState() => _TunnelRowState();
}

class _TunnelRowState extends State<_TunnelRow> {
  bool _busy = false;

  Future<void> _open() async {
    setState(() => _busy = true);
    final tunnel = await widget.controller.openTunnel(
      widget.container,
      widget.port,
      preferredLocalPort: widget.port.hostPort ?? 0,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (tunnel == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(widget.l10n.serverAppsTunnelFailed)),
      );
    }
  }

  Future<void> _close(ContainerTunnel tunnel) =>
      widget.controller.closeTunnel(tunnel);

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    final tunnel = widget.controller.tunnelFor(widget.container, widget.port);
    final label = widget.port.display;
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcons.plug, size: 14, color: palette.accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (tunnel == null)
                _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : FilledButton.tonalIcon(
                        key: Key('tunnel-open-$label'),
                        onPressed: _open,
                        icon: const Icon(AppIcons.link, size: AppIconSize.sm),
                        label: Text(widget.l10n.serverAppsTunnelOpen),
                      )
              else
                TextButton.icon(
                  key: Key('tunnel-close-$label'),
                  onPressed: () => _close(tunnel),
                  icon: const Icon(AppIcons.linkOff, size: AppIconSize.sm),
                  label: Text(widget.l10n.serverAppsTunnelClose),
                ),
            ],
          ),
          if (tunnel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _TunnelLine(
              label: widget.l10n.serverAppsTunnelOrigin,
              value: tunnel.tunnel.origin,
            ),
            _TunnelLine(
              label: widget.l10n.serverAppsTunnelDestination,
              value: tunnel.tunnel.destination,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => widget.onCopy(tunnel.tunnel.localUrl),
                icon: const Icon(AppIcons.copy, size: AppIconSize.sm),
                label: Text(widget.l10n.serverAppsTunnelCopy),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TunnelLine extends StatelessWidget {
  const _TunnelLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: context.texts.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _PruneBar extends StatelessWidget {
  const _PruneBar({
    required this.controller,
    required this.l10n,
    required this.onPruneImages,
    required this.onPruneSystem,
  });

  final ServerAppsController controller;
  final AppLocalizations l10n;
  final VoidCallback onPruneImages;
  final VoidCallback onPruneSystem;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: palette.card,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.disk,
                      size: AppIconSize.sm,
                      color: palette.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      l10n.serverAppsPruneReclaimable(
                        formatBytes(controller.reclaimableBytes),
                      ),
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('prune-images'),
                  onPressed: onPruneImages,
                  icon: const Icon(AppIcons.delete, size: AppIconSize.sm),
                  label: Text(l10n.serverAppsPruneImagesAction),
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('prune-system'),
                  onPressed: onPruneSystem,
                  icon: const Icon(AppIcons.blocks, size: AppIconSize.sm),
                  label: Text(l10n.serverAppsPruneSystemAction),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
