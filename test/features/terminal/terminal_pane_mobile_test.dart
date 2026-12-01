import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ssh_vault_term/app/localizations.dart';
import 'package:ssh_vault_term/app/theme/app_theme.dart';
import 'package:ssh_vault_term/features/terminal/presentation/terminal_pane.dart';
import 'package:ssh_vault_term/l10n/generated/app_localizations.dart';
import 'package:xterm/xterm.dart';

Widget host(Widget child, {double width = 360, double height = 640}) =>
    MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('es'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SizedBox(width: width, height: height, child: child),
      ),
    );

void main() {
  testWidgets('phone terminal shows the control/special key bar', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    final terminal = Terminal();
    final sent = <String>[];
    await tester.pumpWidget(
      host(
        TerminalPane(
          terminal: terminal,
          onKey: sent.add,
          l10n: l10n,
          showKeyBar: true,
        ),
      ),
    );
    await tester.pump();

    // The reported bug was the copy/paste toolbar being shown instead of the
    // key bar, leaving the user without Ctrl/Esc/Tab/arrows.
    expect(find.byKey(const Key('keybar-esc-key')), findsOneWidget);
    expect(find.byKey(const Key('keybar-tab-key')), findsOneWidget);
    expect(find.byKey(const Key('keybar-menu')), findsOneWidget);
    expect(find.byKey(const Key('keybar-keyboard')), findsOneWidget);

    await tester.tap(find.byKey(const Key('keybar-esc-key')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('keybar-tab-key')));
    await tester.pump();

    expect(sent, ['\x1b', '\t']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('key bar fits a narrow phone without overflowing', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    final terminal = Terminal();
    await tester.pumpWidget(
      host(
        TerminalPane(
          terminal: terminal,
          onKey: (_) {},
          l10n: l10n,
          showKeyBar: true,
        ),
        width: 320,
        height: 568,
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop terminal keeps the icon toolbar', (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    final terminal = Terminal();
    await tester.pumpWidget(
      host(
        TerminalPane(terminal: terminal, onKey: (_) {}, l10n: l10n),
        width: 1024,
        height: 768,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('terminal-copy')), findsOneWidget);
    expect(find.byKey(const Key('keybar-esc-key')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
