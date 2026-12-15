import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/data/sender_logos.dart';
import 'package:mail_smart_client/main.dart';
import 'package:mail_smart_client/widgets/message_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mail_server.dart';

void main() {
  for (final width in [400.0, 720.0, 1000.0, 1280.0, 1920.0]) {
    testWidgets('schermata principale a ${width.toInt()}px', (tester) async {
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
        await server.start(inbox: 5);
        await store.save(server.account, 'pwd');
      });
      await tester.pumpWidget(MailSmartApp(accounts: store));
      await settle();
      expect(tester.takeException(), isNull);
      expect(find.byType(MessageTile), findsNWidgets(5));

      if (width >= 700) {
        // Tasto destro.
        await tester.tap(
          find.byType(MessageTile).at(1),
          buttons: kSecondaryButton,
          kind: PointerDeviceKind.mouse,
        );
        await settle();
        expect(find.byType(PopupMenuItem<VoidCallback>), findsWidgets);
        await tester.tapAt(const Offset(2, 2));
        await settle();

        // Trascinamento sul Cestino della barra laterale.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(MessageTile).first),
          kind: PointerDeviceKind.mouse,
        );
        await gesture.moveBy(const Offset(-30, 0));
        await tester.pump();
        await gesture.moveTo(
          tester.getCenter(find.byIcon(Icons.delete_outline_rounded).last),
        );
        await tester.pump();
        await gesture.up();
        await settle();
        expect(server.folders['Trash'], hasLength(1));
        expect(find.byType(MessageTile), findsNWidgets(4));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(server.stop);
      await tester.pump(const Duration(seconds: 60));
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
