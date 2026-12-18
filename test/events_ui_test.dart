import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/ai/ai_controller.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/data/sender_logos.dart';
import 'package:mail_smart_client/l10n/l10n.dart';
import 'package:mail_smart_client/main.dart';
import 'package:mail_smart_client/widgets/events.dart';
import 'package:mail_smart_client/widgets/message_list.dart';

import 'support/fake_ai.dart';
import 'support/fake_mail_server.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('it'));

  for (final width in [400.0, 1280.0]) {
    testWidgets('eventi a ${width.toInt()}px', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = FakeMailServer();
      final store = AccountStore();
      Future<void> settle() async {
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.runAsync(() async {
        AiController.instance = await readyAi(FakeClassifier());
        await LocaleController.instance.setLanguage(AppLanguage.it);
        await SenderLogos.instance.setEnabled(false);
        await server.start();
        server.folders['INBOX']!
          ..add(FakeMessage(1, 'Cena', source: mailSource(1, 'Cena')))
          ..add(
            FakeMessage(2, 'Ciao', source: mailSource(2, 'Ciao', body: 'Ehi')),
          );
        await store.save(server.account, 'pwd');
      });
      await tester.pumpWidget(MailSmartApp(accounts: store));
      await settle();
      expect(find.byType(MessageTile), findsNWidgets(2));

      // Filtro.
      await tester.tap(find.text(l.filterWithEvents));
      await settle();
      expect(find.byType(MessageTile), findsOneWidget);

      // Elenco, e ritorno all'email.
      if (width < 700) {
        await tester.tap(find.byTooltip(l.menu));
        await settle();
      }
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text(l.detectedEvents),
            matching: find.byType(Row),
          ),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(l.detectedEvents));
      await settle();
      expect(find.text('Evento: Cena'), findsOneWidget);
      await tester.tap(find.text(l.eventsRescan));
      for (
        var i = 0;
        i < 10 && (i == 0 || find.text(l.eventsRescan).evaluate().isEmpty);
        i++
      ) {
        await settle();
      }
      expect(find.text(l.eventsRescan), findsOneWidget);
      expect(find.text('Evento: Cena'), findsOneWidget);
      await tester.tap(find.text(l.eventOpenMail));
      await settle();

      // Scheda nell'email aperta.
      expect(find.byType(EventCard), findsOneWidget);
      expect(find.textContaining('Ci vediamo il'), findsWidgets);
      await tester.tap(find.text(l.eventAdd));
      await settle();
      expect(find.text(l.eventGoogleCalendar), findsOneWidget);
      await tester.tap(find.text(l.eventAdd));
      await settle();
      await tester.tap(find.text(l.eventIgnore));
      await settle();
      expect(find.byType(EventCard), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(server.stop);
      await tester.pump(const Duration(minutes: 1));
    });
  }

  testWidgets('impostazioni: il peso si vede prima di attivare', (t) async {
    Future<void> show(AiController ai) async {
      AiController.instance = ai;
      await t.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AiSettings()),
        ),
      );
      await t.pump();
    }

    await show(AiController(supported: true, classifier: FakeClassifier()));
    expect(find.textContaining('1.2 GB'), findsOneWidget);
    expect(t.widget<SwitchListTile>(find.byType(SwitchListTile)).value, false);

    await show(AiController(supported: false, classifier: FakeClassifier()));
    expect(find.text(l.aiNotSupported), findsOneWidget);
    expect(
      t.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );

    late AiController ready;
    await t.runAsync(() async => ready = await readyAi(FakeClassifier()));
    await show(ready);
    expect(find.text(l.aiRemoveModel), findsOneWidget);

    // I PDF si analizzano solo su richiesta.
    expect(ready.readPdfs, isFalse);
    await t.tap(find.text(l.aiAnalyzePdfs));
    await t.pump();
    expect(ready.readPdfs, isTrue);
  });
}
