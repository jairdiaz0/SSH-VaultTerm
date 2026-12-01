import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ssh_vault_term/app/localizations.dart';
import 'package:ssh_vault_term/app/theme/app_theme.dart';
import 'package:ssh_vault_term/features/sftp/presentation/sftp_controller.dart';
import 'package:ssh_vault_term/features/sftp/presentation/sftp_panel.dart';
import 'package:ssh_vault_term/l10n/generated/app_localizations.dart';

import '../../support/fake_sftp_gateway.dart';

Widget host(Widget child, {double width = 320, double height = 640}) =>
    MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('es'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SizedBox(width: width, height: height, child: child),
      ),
    );

FakeSftpGateway populatedGateway() => FakeSftpGateway(
  tree: {
    '/home/test': [
      FakeSftpGateway.dir('/home/test', 'docs'),
      FakeSftpGateway.file('/home/test', 'notes.txt', size: 2048),
    ],
  },
);

Future<SftpController> pumpPanel(
  WidgetTester tester,
  FakeSftpGateway gateway, {
  double width = 320,
  double height = 640,
}) async {
  final controller = SftpController(gateway: gateway);
  addTearDown(controller.dispose);
  await controller.initialize();
  await tester.pumpWidget(
    host(
      SftpPanel(controller: controller),
      width: width,
      height: height,
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('narrow phone lists files without right overflow', (
    tester,
  ) async {
    await pumpPanel(tester, populatedGateway());

    // The 37 px right overflow came from fixed permissions/date columns; on a
    // phone they must collapse so the row fits.
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('sftp-entry-docs')), findsOneWidget);
    expect(find.byKey(const Key('sftp-entry-notes.txt')), findsOneWidget);
    expect(find.text('rw-r--r--'), findsNothing);
  });

  testWidgets('narrow toolbar does not overflow', (tester) async {
    await pumpPanel(tester, populatedGateway(), width: 320);

    expect(tester.takeException(), isNull);
    // The actions still exist (scrollable), just not clipped.
    expect(find.byKey(const Key('sftp-back')), findsOneWidget);
    expect(find.byKey(const Key('sftp-upload')), findsOneWidget);
  });

  testWidgets('wide layout still shows permissions and date columns', (
    tester,
  ) async {
    await pumpPanel(tester, populatedGateway(), width: 900, height: 700);

    expect(tester.takeException(), isNull);
    expect(find.text('rw-r--r--'), findsOneWidget);
  });
}
