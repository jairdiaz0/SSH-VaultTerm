import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/server_apps_palette.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/docker_service.dart';
import '../domain/container_stats.dart';
import '../domain/docker_container.dart';
import '../domain/docker_inspect.dart';
import 'container_status.dart';

/// Copies [text] and confirms it with a snack bar.
///
/// Nothing is logged: the clipboard is the only destination.
Future<void> _copyText(
  BuildContext context,
  String text,
  String confirmation,
) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(confirmation)));
}

/// Live `docker logs -f` viewer.
///
/// The stream is bounded in memory ([_ContainerLogsDialogState._maxLines]) and
/// cancelled when the dialog closes, so closing the viewer stops the follow
/// instead of leaking a channel.
Future<void> showContainerLogs(
  BuildContext context, {
  required String containerName,
  required Future<DockerLogFollow?> Function() follow,
  required AppLocalizations l10n,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ContainerLogsDialog(
    containerName: containerName,
    follow: follow,
    l10n: l10n,
  ),
);

class _ContainerLogsDialog extends StatefulWidget {
  const _ContainerLogsDialog({
    required this.containerName,
    required this.follow,
    required this.l10n,
  });

  final String containerName;
  final Future<DockerLogFollow?> Function() follow;
  final AppLocalizations l10n;

  @override
  State<_ContainerLogsDialog> createState() => _ContainerLogsDialogState();
}

class _ContainerLogsDialogState extends State<_ContainerLogsDialog> {
  /// Hard cap so a chatty container cannot exhaust memory.
  static const _maxLines = 2000;

  final TextEditingController _filter = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<String> _lines = <String>[];

  DockerLogFollow? _follow;
  StreamSubscription<String>? _subscription;
  bool _done = false;
  bool _failed = false;
  bool _autoScroll = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    unawaited(_start());
  }

  Future<void> _start() async {
    final follow = await widget.follow();
    if (!mounted) {
      await follow?.cancel();
      return;
    }
    if (follow == null) {
      setState(() {
        _done = true;
        _failed = true;
      });
      return;
    }
    _follow = follow;
    _subscription = follow.lines.listen(
      (line) {
        if (!mounted) return;
        setState(() {
          _lines.add(line);
          if (_lines.length > _maxLines) {
            _lines.removeRange(0, _lines.length - _maxLines);
          }
        });
        _scrollToBottom();
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _done = true);
      },
      onError: (Object _) {
        if (!mounted) return;
        setState(() {
          _done = true;
          _failed = true;
        });
      },
      cancelOnError: true,
    );
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    _autoScroll = position.pixels >= position.maxScrollExtent - 48;
  }

  void _scrollToBottom() {
    if (!_autoScroll) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  List<String> get _filtered {
    final query = _filter.text.trim().toLowerCase();
    if (query.isEmpty) return _lines;
    return _lines.where((line) => line.toLowerCase().contains(query)).toList();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    unawaited(_follow?.cancel());
    _filter.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final palette = context.serverApps;
    final liveColor = _failed
        ? palette.error
        : _done
        ? palette.stopped
        : palette.active;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900, maxHeight: 640),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(AppIcons.logs, size: AppIconSize.md),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.containerLogsTitle(widget.containerName),
                      style: context.texts.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _LiveBadge(
                    color: liveColor,
                    label: _done
                        ? l10n.containerLogsStopped
                        : l10n.containerLogsLive,
                  ),
                  IconButton(
                    key: const Key('logs-clear'),
                    tooltip: l10n.containerLogsClearAction,
                    icon: const Icon(AppIcons.delete, size: AppIconSize.sm),
                    onPressed: () => setState(_lines.clear),
                  ),
                  IconButton(
                    key: const Key('logs-copy'),
                    tooltip: l10n.containerLogsCopyAction,
                    icon: const Icon(AppIcons.copy, size: AppIconSize.sm),
                    onPressed: _filtered.isEmpty
                        ? null
                        : () => _copyText(
                            context,
                            _filtered.join('\n'),
                            l10n.containerLogsCopied,
                          ),
                  ),
                  IconButton(
                    key: const Key('logs-close'),
                    tooltip: l10n.commonClose,
                    icon: const Icon(AppIcons.close, size: AppIconSize.sm),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: TextField(
                key: const Key('logs-filter'),
                controller: _filter,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(AppIcons.search, size: AppIconSize.sm),
                  hintText: l10n.containerLogsFilterHint,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                decoration: BoxDecoration(
                  color: context.tokens.terminalTheme.background,
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                ),
                clipBehavior: Clip.antiAlias,
                child: _body(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = widget.l10n;
    final lines = _filtered;
    if (lines.isEmpty) {
      final message = _lines.isEmpty
          ? (_done ? l10n.containerLogsEmpty : l10n.containerLogsWaiting)
          : l10n.serverAppsEmptyFiltered;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.tokens.terminalTheme.foreground),
          ),
        ),
      );
    }
    return SelectionArea(
      child: ListView.builder(
        key: const Key('logs-list'),
        controller: _scroll,
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: lines.length,
        itemBuilder: (context, index) => Text(
          lines[index],
          style: TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: 12,
            height: 1.4,
            color: context.tokens.terminalTheme.foreground,
          ),
        ),
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: TextStyle(fontSize: 11, color: color)),
        ],
      ),
    );
  }
}

/// Container details: stats, masked environment variables, mounts, networks,
/// published ports, command and labels.
Future<void> showContainerDetails(
  BuildContext context, {
  required DockerContainer container,
  required Future<ContainerInspection?> Function() loadInspection,
  required Future<ContainerStats?> Function() loadStats,
  required AppLocalizations l10n,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ContainerDetailsDialog(
    container: container,
    loadInspection: loadInspection,
    loadStats: loadStats,
    l10n: l10n,
  ),
);

class _ContainerDetailsDialog extends StatefulWidget {
  const _ContainerDetailsDialog({
    required this.container,
    required this.loadInspection,
    required this.loadStats,
    required this.l10n,
  });

  final DockerContainer container;
  final Future<ContainerInspection?> Function() loadInspection;
  final Future<ContainerStats?> Function() loadStats;
  final AppLocalizations l10n;

  @override
  State<_ContainerDetailsDialog> createState() =>
      _ContainerDetailsDialogState();
}

class _ContainerDetailsDialogState extends State<_ContainerDetailsDialog> {
  ContainerInspection? _inspection;
  ContainerStats? _stats;
  bool _loading = true;
  bool _showSecrets = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final results = await Future.wait<Object?>([
      widget.loadInspection(),
      widget.loadStats(),
    ]);
    if (!mounted) return;
    setState(() {
      _inspection = results[0] as ContainerInspection?;
      _stats = results[1] as ContainerStats?;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final palette = context.serverApps;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.serverAppsInspectTitle(widget.container.name),
                          style: context.texts.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.container.shortId,
                          style: context.texts.bodySmall?.copyWith(
                            fontFamily: 'JetBrainsMono',
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('details-close'),
                    tooltip: l10n.commonClose,
                    icon: const Icon(AppIcons.close, size: AppIconSize.sm),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: _content(context),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = widget.l10n;
    final palette = context.serverApps;
    final inspection = _inspection;
    final stats = _stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _KeyValue(
          label: l10n.serverAppsInspectHealth,
          value: l10n.containerHealthLabel(widget.container.health),
        ),
        _KeyValue(
          label: l10n.serverAppsInspectImage,
          value: widget.container.image,
        ),
        if (widget.container.portsDisplay.isNotEmpty)
          _KeyValue(
            label: l10n.serverAppsInspectPorts,
            value: widget.container.portsDisplay,
          ),
        if (stats != null) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _StatMeter(
                  label: l10n.serverAppsCpuLabel,
                  value: stats.cpuPercent,
                  progress: (stats.cpuValue ?? 0) / 100,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StatMeter(
                  label: l10n.serverAppsMemoryLabel,
                  value: '${stats.memoryUsage} (${stats.memoryPercent})',
                  progress: (stats.memoryPercentValue ?? 0) / 100,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Net ${stats.networkIo} · Block ${stats.blockIo} · PIDs ${stats.pids}',
            style: context.texts.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
        if (inspection == null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: Text(
              l10n.serverAppsInspectEmpty,
              style: context.texts.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          )
        else ...[
          if (inspection.env.isNotEmpty) ...[
            _SectionTitle(
              title: l10n.serverAppsInspectEnv,
              trailing: TextButton.icon(
                key: const Key('details-toggle-secrets'),
                onPressed: () => setState(() => _showSecrets = !_showSecrets),
                icon: Icon(
                  _showSecrets ? AppIcons.eyeOff : AppIcons.eye,
                  size: AppIconSize.sm,
                ),
                label: Text(
                  _showSecrets
                      ? l10n.serverAppsHideSecrets
                      : l10n.serverAppsRevealSecrets,
                ),
              ),
            ),
            for (final variable in inspection.env)
              _EnvRow(variable: variable, revealed: _showSecrets, l10n: l10n),
          ],
          if (inspection.command.isNotEmpty)
            _Section(
              title: l10n.serverAppsInspectCommand,
              child: SelectableText(
                inspection.command.join(' '),
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 12,
                ),
              ),
            ),
          if (inspection.mounts.isNotEmpty)
            _Section(
              title: l10n.serverAppsInspectMounts,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final mount in inspection.mounts)
                    _KeyValue(
                      label: mount.readOnly ? 'ro' : 'rw',
                      value: '${mount.source} → ${mount.destination}',
                    ),
                ],
              ),
            ),
          if (inspection.networks.isNotEmpty)
            _Section(
              title: l10n.serverAppsInspectNetworks,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final network in inspection.networks)
                    Chip(
                      label: Text(network),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          if (inspection.labels.isNotEmpty)
            _Section(
              title: l10n.serverAppsInspectLabels,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in inspection.labels.entries)
                    _KeyValue(label: entry.key, value: entry.value),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _StatMeter extends StatelessWidget {
  const _StatMeter({
    required this.label,
    required this.value,
    required this.progress,
  });

  final String label;
  final String value;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.texts.bodySmall?.copyWith(
            color: palette.textSecondary,
          ),
        ),
        Text(value, style: context.texts.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.chip),
          child: LinearProgressIndicator(
            value: progress.clamp(0, 1).toDouble(),
            minHeight: 6,
            backgroundColor: palette.border,
          ),
        ),
      ],
    );
  }
}

class _EnvRow extends StatelessWidget {
  const _EnvRow({
    required this.variable,
    required this.revealed,
    required this.l10n,
  });

  final ContainerEnvVar variable;
  final bool revealed;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    final masked = variable.isSecret && !revealed;
    final value = masked ? '••••••••' : variable.value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 200,
            child: Text(
              variable.name,
              style: const TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 12,
                color: palette.textSecondary,
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.serverAppsCopyAction,
            visualDensity: VisualDensity.compact,
            icon: const Icon(AppIcons.copy, size: AppIconSize.sm),
            onPressed: () =>
                _copyText(context, variable.value, l10n.serverAppsCopied),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
    child: Row(
      children: [
        Expanded(child: Text(title, style: context.texts.titleSmall)),
        ?trailing,
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle(title: title),
      child,
    ],
  );
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.serverApps;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: context.texts.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(value, style: context.texts.bodySmall),
          ),
        ],
      ),
    );
  }
}
