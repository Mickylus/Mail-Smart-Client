import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/data/sender_logos.dart';
import 'package:mail_smart_client/main.dart';
import 'package:mail_smart_client/widgets/compose.dart';
import 'package:mail_smart_client/widgets/mail_toolbar.dart';
import 'package:mail_smart_client/widgets/message_list.dart';
import 'package:mail_smart_client/widgets/message_view.dart';
import 'package:mail_smart_client/widgets/sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mail_server.dart';

void main() {
  for (final width in [900.0, 1280.0, 1920.0]) {
    testWidgets('email a schermo intero a ${width.toInt()}px', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.physicalSize = Size(width, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = FakeMailServer();
      final store = AccountStore();
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.runAsync(() async {
        await SenderLogos.instance.setEnabled(false);
        await server.start(inbox: 30);
        await store.save(server.account, 'pwd');
      });
      await tester.pumpWidget(MailSmartApp(accounts: store));
      await settle();

      void expectFull(bool full) {
        expect(tester.takeException(), isNull);
        final gone = full ? findsNothing : findsWidgets;
        expect(find.byType(MessageTile), gone);
        expect(find.byType(Sidebar), gone);
        final reader = tester.getSize(find.byType(MessageView)).width;
        expect(reader, full ? closeTo(width - 20, 4) : lessThan(width * 0.8));
      }

      // Senza un'email aperta il pulsante è spento.
      final enter = find.byIcon(Icons.open_in_full_rounded);
      await tester.tap(enter);
      await tester.pump();
      expect(find.byType(MessageTile), findsWidgets);

      // Pulsante ed Esc; l'elenco resta dove era.
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await settle();
      final tile = find.byType(MessageTile).at(3);
      await tester.tap(tile);
      await settle();
      expectFull(false);
      final top = tester.getTopLeft(tile);
      final state = tester.state(find.byType(MessageView));
      await tester.tap(enter);
      await settle();
      expectFull(true);
      expect(tester.state(find.byType(MessageView)), same(state));
      // A schermo intero la barra in alto sparisce: restano le azioni.
      expect(find.byType(MailSearchField), findsNothing);
      expect(find.byType(ReaderBar), findsOneWidget);

      // Esc non scavalca la finestra di scrittura aperta sopra.
      await tester.tap(find.byIcon(Icons.reply_rounded).first);
      await settle();
      expect(find.byType(ComposeView), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle();
      if (find.byType(ComposeView).evaluate().isNotEmpty) {
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await settle();
      }
      expectFull(true);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle();
      expectFull(false);
      expect(tester.getTopLeft(tile), top);

      // Doppio clic, e freccia per tornare.
      await tester.tap(find.byType(MessageTile).at(4));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(MessageTile).at(4));
      await settle();
      expectFull(true);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await settle();
      expectFull(false);

      // Eliminando l'email si torna all'elenco.
      await tester.tap(enter);
      await settle();
      expectFull(true);
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await settle();
      expect(server.folders['Trash'], hasLength(1));
      expect(find.byType(MessageTile), findsWidgets);
      expect(find.byType(MessageView), findsNothing);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(server.stop);
      await tester.pump(const Duration(seconds: 60));
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
