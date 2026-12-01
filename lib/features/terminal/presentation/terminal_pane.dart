import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'terminal_key_bar.dart';

/// Interactive terminal pane with modern conventions (copy/paste, search, zoom,
/// read-only mode). Mimics the feel of Windows Terminal / PowerShell / PuTTY.
///
/// [onKey] forwards raw terminal sequences produced by the on-screen key bar.
class TerminalPane extends StatefulWidget {
  const TerminalPane({
    super.key,
    required this.terminal,
    required this.onKey,
    required this.l10n,
    this.onReconnect,
    this.readOnly = false,
    this.copyOnSelect = false,
    this.guardCommands = false,
    this.onToggleReadOnly,
    this.showKeyBar = false,
  });

  final Terminal terminal;
  final void Function(String data) onKey;
  final AppLocalizations l10n;
  final VoidCallback? onReconnect;
  final bool readOnly;
  final bool copyOnSelect;

  /// When true, destructive commands (rm -rf, mkfs, dd, shutdown, reboot,
  /// poweroff, halt) ask for confirmation before being sent.
  final bool guardCommands;

  /// Called by the in-pane lock button. The lock state is owned by the shell so
  /// it survives rebuilds and can be reflected in the header.
  final ValueChanged<bool>? onToggleReadOnly;

  /// Whether the touch key bar is shown below the terminal.
  final bool showKeyBar;

  @override
  State<TerminalPane> createState() => _TerminalPaneState();
}

class _TerminalPaneState extends State<TerminalPane> {
  final TerminalController _controller = TerminalController();
  final GlobalKey<TerminalViewState> _viewKey = GlobalKey<TerminalViewState>();
  final ScrollController _scroll = ScrollController();
  final FocusNode _focusNode = FocusNode();

  double _fontSize = 13;
  bool _searchOpen = false;
  final TextEditingController _searchText = TextEditingController();
  List<_SearchMatch> _matches = const [];
  int _matchIndex = -1;
  TerminalHighlight? _highlight;

  static const _minFont = 9.0;
  static const _maxFont = 26.0;

  /// Regex of commands that can destroy data or take a host offline.
  static final _destructive = RegExp(
    r'(\brm\s+-[a-zA-Z]*[rf])|(\bmkfs\b)|(\bdd\s+if=)|(\bshutdown\b)|'
    r'(\breboot\b)|(\bpoweroff\b)|(\bhalt\b)|(>\s*/dev/sd)',
    caseSensitive: false,
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onSelectionChanged);
    if (widget.showKeyBar) {
      // On a phone the soft keyboard must be attached from the first frame so
      // the IME caret tracks the terminal cursor instead of sitting at 0,0.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _restoreKeyboard();
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onSelectionChanged);
    _highlight?.dispose();
    _searchText.dispose();
    _scroll.dispose();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool get _isTouch {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
  }

  // ---------------------------------------------------------------------------
  // Selection / clipboard
  // ---------------------------------------------------------------------------

  void _onSelectionChanged() {
    if (!widget.copyOnSelect) return;
    final selection = _controller.selection;
    if (selection == null) return;
    final text = widget.terminal.buffer.getText(selection);
    if (text.trim().isEmpty) return;
    unawaited(Clipboard.setData(ClipboardData(text: text)));
  }

  Future<void> _copySelection() async {
    final selection = _controller.selection;
    if (selection == null) return;
    final text = widget.terminal.buffer.getText(selection);
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    _controller.clearSelection();
    _toast(widget.l10n.terminalCopied);
  }

  Future<void> _paste() async {
    if (widget.readOnly) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) return;
    if (widget.guardCommands && _destructive.hasMatch(text)) {
      final proceed = await _confirmDestructive(text);
      if (!proceed) return;
    }
    widget.terminal.paste(text);
    _controller.clearSelection();
    _focusNode.requestFocus();
  }

  /// Smart right-click: copy a live selection, otherwise paste.
  void _onSecondaryTap() {
    if (_controller.selection != null) {
      unawaited(_copySelection());
    } else {
      unawaited(_paste());
    }
  }

  void _selectAll() {
    _controller.setSelection(
      widget.terminal.buffer.createAnchor(
        0,
        widget.terminal.buffer.height - widget.terminal.viewHeight,
      ),
      widget.terminal.buffer.createAnchor(
        widget.terminal.viewWidth,
        widget.terminal.buffer.height - 1,
      ),
    );
  }

  void _clearScreen() {
    if (widget.readOnly) return;
    widget.onKey('clear\r');
  }

  // ---------------------------------------------------------------------------
  // Search
  // ---------------------------------------------------------------------------

  void _openSearch() {
    setState(() => _searchOpen = true);
  }

  void _closeSearch() {
    setState(() {
      _searchOpen = false;
      _matches = const [];
      _matchIndex = -1;
    });
    _highlight?.dispose();
    _highlight = null;
    _searchText.clear();
    _focusNode.requestFocus();
  }

  void _runSearch(String query) {
    _highlight?.dispose();
    _highlight = null;
    if (query.isEmpty) {
      setState(() {
        _matches = const [];
        _matchIndex = -1;
      });
      return;
    }
    final buffer = widget.terminal.buffer;
    final matches = <_SearchMatch>[];
    final lower = query.toLowerCase();
    for (var y = 0; y < buffer.height; y++) {
      final line = buffer.lines[y].getText().toLowerCase();
      var start = line.indexOf(lower);
      while (start != -1) {
        matches.add(_SearchMatch(y, start, start + query.length));
        start = line.indexOf(lower, start + 1);
      }
    }
    setState(() {
      _matches = matches;
      _matchIndex = matches.isEmpty ? -1 : 0;
    });
    if (matches.isNotEmpty) _scrollToMatch(0);
  }

  void _stepMatch(int delta) {
    if (_matches.isEmpty) return;
    final next = (_matchIndex + delta) % _matches.length;
    final wrapped = next < 0 ? next + _matches.length : next;
    setState(() => _matchIndex = wrapped);
    _scrollToMatch(wrapped);
  }

  void _scrollToMatch(int index) {
    if (index < 0 || index >= _matches.length) return;
    final match = _matches[index];
    final buffer = widget.terminal.buffer;
    final safeY = match.line.clamp(0, buffer.height - 1);
    _highlight?.dispose();
    _highlight = _controller.highlight(
      p1: buffer.createAnchor(match.start, safeY),
      p2: buffer.createAnchor(match.end, safeY),
      color: context.tokens.palette.warning.withValues(alpha: 0.5),
    );
    if (_scroll.hasClients) {
      final lineHeight = _fontSize * 1.3;
      _scroll.jumpTo(
        (match.line * lineHeight - _scroll.position.viewportDimension / 2)
            .clamp(0.0, _scroll.position.maxScrollExtent),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Zoom (via buttons, Ctrl +/-, and Ctrl+0 reset). No pointer-signal handling;
  // zoom is UI-bound only.
  // ---------------------------------------------------------------------------

  void _zoom(double delta) {
    setState(() {
      _fontSize = (_fontSize + delta).clamp(_minFont, _maxFont);
    });
  }

  void _resetZoom() => setState(() => _fontSize = 13);

  // ---------------------------------------------------------------------------
  // Destructive-command guard
  // ---------------------------------------------------------------------------

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (keys.isControlPressed && event.logicalKey == LogicalKeyboardKey.keyF) {
      _openSearch();
      return KeyEventResult.handled;
    }
    if (keys.isControlPressed && keys.isShiftPressed) {
      if (event.logicalKey == LogicalKeyboardKey.keyC) {
        unawaited(_copySelection());
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyV) {
        unawaited(_paste());
        return KeyEventResult.handled;
      }
    }
    if (keys.isControlPressed) {
      if (event.logicalKey == LogicalKeyboardKey.equal ||
          event.logicalKey == LogicalKeyboardKey.add) {
        _zoom(1);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.minus) {
        _zoom(-1);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.digit0) {
        _resetZoom();
        return KeyEventResult.handled;
      }
    }
    if (widget.guardCommands &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      final command = _currentLine();
      if (_destructive.hasMatch(command)) {
        unawaited(_guardEnter(command));
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  String _currentLine() {
    final buffer = widget.terminal.buffer;
    final y = buffer.absoluteCursorY.clamp(0, buffer.height - 1);
    return buffer.lines[y].getText();
  }

  Future<void> _guardEnter(String command) async {
    final proceed = await _confirmDestructive(command);
    if (proceed && mounted) {
      widget.onKey('\r');
      _focusNode.requestFocus();
    }
  }

  Future<bool> _confirmDestructive(String command) async {
    final l10n = widget.l10n;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          AppIcons.warning,
          color: Theme.of(context).colorScheme.error,
        ),
        title: Text(l10n.criticalCommandTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.criticalCommandBody),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                command.trim(),
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.criticalCommandSend),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _toast(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  /// Re-focuses the terminal and re-attaches the soft keyboard so the IME
  /// caret keeps following the terminal cursor after a key-bar tap.
  void _restoreKeyboard() {
    if (!mounted) return;
    _focusNode.requestFocus();
    _viewKey.currentState?.requestKeyboard();
  }

  /// Keeps the cursor visible after on-screen key input, which bypasses the
  /// terminal view's own insert path (and therefore its auto-scroll).
  void _scrollToBottom() {
    if (!_scroll.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = TerminalStyle(
      fontFamily: tokens.terminalStyle.fontFamily,
      fontSize: _fontSize,
      height: tokens.terminalStyle.height,
    );

    return ColoredBox(
      color: context.colors.surface,
      child: Column(
        children: [
          if (_searchOpen) _buildSearchBar(context),
          Expanded(
            child: GestureDetector(
              onLongPress: _isTouch ? _showMobileMenu : null,
              child: TerminalView(
                widget.terminal,
                key: _viewKey,
                controller: _controller,
                theme: tokens.terminalTheme,
                textStyle: style,
                scrollController: _scroll,
                focusNode: _focusNode,
                padding: const EdgeInsets.all(AppSpacing.sm),
                autofocus: true,
                hardwareKeyboardOnly: !widget.showKeyBar,
                keyboardType: widget.showKeyBar
                    ? TextInputType.text
                    : TextInputType.emailAddress,
                // On touch, keep the block cursor painted and let xterm track
                // the IME caret and detect backspace from the soft keyboard.
                alwaysShowCursor: widget.showKeyBar,
                deleteDetection: widget.showKeyBar,
                cursorType: TerminalCursorType.block,
                readOnly: widget.readOnly,
                onKeyEvent: _onKeyEvent,
                onSecondaryTapUp: (_, _) => _onSecondaryTap(),
                shortcuts: _shortcuts(),
              ),
            ),
          ),
          if (widget.showKeyBar)
            TerminalKeyBar(
              onInput: (data) {
                widget.onKey(data);
                _scrollToBottom();
                _restoreKeyboard();
              },
              onMenu: _showMobileMenu,
              onKeyboard: _restoreKeyboard,
              keyboardTooltip: widget.l10n.terminalKeyboardAction,
            )
          else
            _buildToolbar(context),
        ],
      ),
    );
  }

  Map<ShortcutActivator, Intent> _shortcuts() => {
    const SingleActivator(LogicalKeyboardKey.keyC, control: true, shift: true):
        CopySelectionTextIntent.copy,
    const SingleActivator(LogicalKeyboardKey.keyV, control: true, shift: true):
        const PasteTextIntent(SelectionChangedCause.keyboard),
    const SingleActivator(LogicalKeyboardKey.keyA, control: true):
        const SelectAllTextIntent(SelectionChangedCause.keyboard),
  };

  Widget _buildToolbar(BuildContext context) {
    final l10n = widget.l10n;
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Row(
        children: [
          _iconButton(
            key: 'terminal-copy',
            icon: Icons.copy_rounded,
            tooltip: l10n.terminalCopyAction,
            onPressed: _copySelection,
          ),
          _iconButton(
            key: 'terminal-paste',
            icon: Icons.content_paste_rounded,
            tooltip: l10n.terminalPasteAction,
            onPressed: widget.readOnly ? null : _paste,
          ),
          _iconButton(
            key: 'terminal-search',
            icon: Icons.search_rounded,
            tooltip: l10n.terminalSearchHint,
            onPressed: _openSearch,
          ),
          const Spacer(),
          _iconButton(
            key: 'terminal-zoom-out',
            icon: Icons.remove_rounded,
            tooltip: l10n.terminalZoomOut,
            onPressed: () => _zoom(-1),
          ),
          _iconButton(
            key: 'terminal-zoom-in',
            icon: Icons.add_rounded,
            tooltip: l10n.terminalZoomIn,
            onPressed: () => _zoom(1),
          ),
          if (widget.onToggleReadOnly != null)
            _iconButton(
              key: 'terminal-readonly',
              icon: widget.readOnly
                  ? Icons.lock_rounded
                  : Icons.lock_open_rounded,
              tooltip: l10n.terminalReadOnlyAction,
              active: widget.readOnly,
              onPressed: () => widget.onToggleReadOnly!(!widget.readOnly),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final l10n = widget.l10n;
    final total = _matches.length;
    final current = _matchIndex + 1;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: context.colors.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 16),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              autofocus: true,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.terminalSearchHint,
                border: InputBorder.none,
                suffixText: total == 0
                    ? (widget.l10n.terminalSearchNoResults)
                    : l10n.terminalSearchMatches(current, total),
                suffixStyle: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF86868B),
                ),
              ),
              controller: _searchText,
              onChanged: _runSearch,
              onSubmitted: (_) => _stepMatch(1),
            ),
          ),
          IconButton(
            key: const Key('terminal-search-prev'),
            tooltip: l10n.terminalSearchPrevious,
            icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 18),
            onPressed: () => _stepMatch(-1),
          ),
          IconButton(
            key: const Key('terminal-search-next'),
            tooltip: l10n.terminalSearchNext,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
            onPressed: () => _stepMatch(1),
          ),
          IconButton(
            key: const Key('terminal-search-close'),
            tooltip: l10n.terminalSearchClose,
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: _closeSearch,
          ),
        ],
      ),
    );
  }

  Widget _iconButton({
    required String key,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    bool active = false,
  }) => IconButton(
    key: Key(key),
    tooltip: tooltip,
    iconSize: 18,
    visualDensity: VisualDensity.compact,
    color: active ? context.colors.primary : null,
    icon: Icon(icon),
    onPressed: onPressed,
  );

  void _showMobileMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l10n = widget.l10n;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: Text(l10n.terminalCopyAction),
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(_copySelection());
                },
              ),
              ListTile(
                leading: const Icon(Icons.content_paste_rounded),
                title: Text(l10n.terminalPasteAction),
                enabled: !widget.readOnly,
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(_paste());
                },
              ),
              ListTile(
                leading: const Icon(Icons.select_all_rounded),
                title: Text(l10n.terminalSelectAllAction),
                onTap: () {
                  Navigator.of(context).pop();
                  _selectAll();
                },
              ),
              ListTile(
                leading: const Icon(Icons.search_rounded),
                title: Text(l10n.terminalSearchHint),
                onTap: () {
                  Navigator.of(context).pop();
                  _openSearch();
                },
              ),
              ListTile(
                leading: const Icon(Icons.clear_all_rounded),
                title: Text(l10n.terminalClearAction),
                enabled: !widget.readOnly,
                onTap: () {
                  Navigator.of(context).pop();
                  _clearScreen();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SearchMatch {
  const _SearchMatch(this.line, this.start, this.end);

  final int line;
  final int start;
  final int end;
}
