import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_tokens.dart';

/// Modifier and shortcut bar for touch terminals.
///
/// Ctrl/Alt are latches applied to the next key pressed **in this bar**. Applying
/// them to the soft keyboard needs a real device (the IME path is not
/// verifiable here), so that half is reported as unverified, not simulated.
///
/// The bar scrolls horizontally and always keeps its overflow menu reachable,
/// so it fits on a narrow phone without clipping any key.
class TerminalKeyBar extends StatefulWidget {
  const TerminalKeyBar({
    super.key,
    required this.onInput,
    this.onMenu,
    this.onKeyboard,
    this.keyboardTooltip,
  });

  final void Function(String data) onInput;

  /// Opens the terminal action sheet (copy, paste, search, zoom…).
  final VoidCallback? onMenu;

  /// Focuses the terminal and brings up the on-screen keyboard.
  final VoidCallback? onKeyboard;

  /// Tooltip for the keyboard button (localized by the caller).
  final String? keyboardTooltip;

  @override
  State<TerminalKeyBar> createState() => _TerminalKeyBarState();
}

class _TerminalKeyBarState extends State<TerminalKeyBar> {
  bool _ctrl = false;
  bool _alt = false;

  void _send(String data) {
    var output = data;
    if (_ctrl && data.length == 1) {
      final code = data.toUpperCase().codeUnitAt(0);
      if (code >= 0x40 && code <= 0x5F) {
        output = String.fromCharCode(code - 0x40);
      }
    }
    if (_alt) output = '\x1b$output';
    setState(() {
      _ctrl = false;
      _alt = false;
    });
    widget.onInput(output);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Row(
        children: [
          if (widget.onKeyboard != null)
            IconButton(
              key: const Key('keybar-keyboard'),
              tooltip: widget.keyboardTooltip,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.keyboard_rounded, size: AppIconSize.sm),
              onPressed: widget.onKeyboard,
            ),
          if (widget.onMenu != null)
            IconButton(
              key: const Key('keybar-menu'),
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              visualDensity: VisualDensity.compact,
              icon: const Icon(AppIcons.more, size: AppIconSize.sm),
              onPressed: widget.onMenu,
            ),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              children: [
                _toggle('Ctrl', _ctrl, () => setState(() => _ctrl = !_ctrl)),
                _toggle('Alt', _alt, () => setState(() => _alt = !_alt)),
                _key('Esc', 'esc-key', () => _send('\x1b')),
                _key('Tab', 'tab-key', () => _send('\t')),
                _key('↑', 'arrow-up', () => _send('\x1b[A')),
                _key('↓', 'arrow-down', () => _send('\x1b[B')),
                _key('→', 'arrow-right', () => _send('\x1b[C')),
                _key('←', 'arrow-left', () => _send('\x1b[D')),
                _key('C', 'ctrl-c', () => _send('\x03')),
                _key('D', 'ctrl-d', () => _send('\x04')),
                _key('Z', 'ctrl-z', () => _send('\x1a')),
                _key('L', 'ctrl-l', () => _send('\x0c')),
                _key('|', 'pipe', () => _send('|')),
                _key('/', 'slash', () => _send('/')),
                _key('~', 'tilde', () => _send('~')),
                _key('-', 'dash', () => _send('-')),
                _key('_', 'underscore', () => _send('_')),
                _key('&', 'amp', () => _send('&')),
                _key('>', 'redirect', () => _send('>')),
                _key(r'$', 'dollar', () => _send(r'$')),
                _key('*', 'star', () => _send('*')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggle(String label, bool active, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
    child: TextButton(
      key: Key('keybar-${label.toLowerCase()}'),
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: active
            ? context.colors.primary.withValues(alpha: 0.20)
            : Colors.transparent,
        minimumSize: const Size(44, 36),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      child: Text(label),
    ),
  );

  Widget _key(String label, String keyName, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
    child: OutlinedButton(
      key: Key('keybar-$keyName'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 36),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      child: Text(label),
    ),
  );
}
