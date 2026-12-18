import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/data/layout_prefs.dart';
import 'package:mail_smart_client/data/mail_service.dart';
import 'package:mail_smart_client/l10n/l10n.dart';
import 'package:mail_smart_client/theme/app_theme.dart';
import 'package:mail_smart_client/theme/backgrounds.dart';
import 'package:mail_smart_client/widgets/compose.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mail_server.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('se l’invio fallisce la bozza si riapre intatta', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = FakeMailServer()..rejectMail = true;
    await tester.runAsync(server.start);
    final service = MailService(server.account, 'pwd');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: supportedAppLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => openCompose(context, service),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Ridimensiona trascinando l'angolo.
    final before = tester.getSize(find.byType(ComposeView));
    await tester.drag(
      find.byKey(const ValueKey('compose-resize')),
      const Offset(60, -40),
    );
    await tester.pumpAndSettle();
    final after = tester.getSize(find.byType(ComposeView));
    expect(after.width, greaterThan(before.width + 40));
    expect(after.height, lessThan(before.height));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'anna@example.com');
    await tester.enterText(fields.at(1), 'Oggetto prova');
    await tester.enterText(fields.at(2), 'Testo lungo da non perdere');
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ComposeView), findsNothing); // chiusa subito
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ComposeView), findsOneWidget);
    expect(find.text('Testo lungo da non perdere'), findsOneWidget);
    expect(find.text('Oggetto prova'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    service.dispose();
    await tester.runAsync(server.stop);
    await tester.pump(const Duration(seconds: 60));
  });

  test('le colonne lasciano sempre spazio alla lettura', () {
    final prefs = LayoutPrefs.instance;
    prefs
      ..resizeSidebar(9999)
      ..resizeList(9999);
    for (var width = 700.0; width <= 3000; width += 50) {
      final w = prefs.widthsFor(width);
      expect(
        width - 40 - w.sidebar - w.list,
        greaterThanOrEqualTo(LayoutPrefs.minReader - 1),
        reason: 'finestra $width',
      );
      expect(w.rail, width < LayoutPrefs.railBelow);
    }
    prefs
      ..resetSidebar()
      ..resetList();
  });

  test('larghezze e sfondo si ricordano al riavvio', () async {
    final prefs = LayoutPrefs.instance;
    prefs.resizeList(500);
    await prefs.save();
    prefs.resizeList(300);
    await prefs.load();
    expect(prefs.widthsFor(1920).list, 500);
    prefs.resetList();

    final bg = BackgroundController.instance;
    bg.setOpacity(0.4);
    await bg.saveOpacity();
    bg.setOpacity(0.9);
    await bg.load();
    expect(bg.opacity, 0.4);
    bg.setOpacity(defaultPanelOpacity);
    await bg.saveOpacity();

    // Una foto che non c'è più torna a Nebbia.
    SharedPreferences.setMockInitialValues({
      'background_photo': 'C:/manca.jpg',
    });
    await bg.load();
    expect(bg.photo, isNull);
  });
}
