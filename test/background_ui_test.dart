import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/background/desktop.dart';
import 'package:mail_smart_client/background/mail_monitor.dart';
import 'package:mail_smart_client/background/mail_opener.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/data/sender_logos.dart';
import 'package:mail_smart_client/main.dart';
import 'package:mail_smart_client/widgets/message_view.dart';
import 'package:mail_smart_client/widgets/settings_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_ai.dart';
import 'support/fake_mail_server.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('il clic su una notifica cambia account e apre l\'email', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final one = FakeMailServer(), two = FakeMailServer();
    final store = AccountStore();
    late AccountConfig first, second;
    await tester.runAsync(() async {
      await SenderLogos.instance.setEnabled(false);
      await one.start(inbox: 2);
      await two.start(inbox: 1);
      first = one.account;
      second = AccountConfig.fromJson({
        ...two.account.toJson(),
        'email': 'altro@example.com',
      });
      await store.save(second, 'pwd');
      await store.save(first, 'pwd');
    });
    expect(first.id, isNot(second.id));
    final opener = MailOpener(store);
    final monitor = MailMonitor(store);
    await tester.pumpWidget(
      MailSmartApp(accounts: store, monitor: monitor, opener: opener),
    );
    monitor.start();
    await settle();
    expect(store.active!.id, first.id);

    late FakeMessage mail;
    await tester.runAsync(() async {
      mail = two.deliver('Ciao', source: mailSource(1000, 'Ciao'));
    });
    final target = MailTarget(
      second.id,
      path: 'INBOX',
      uid: mail.uid,
      key: '<${mail.uid}@x>',
    );

    // Con una finestra aperta sopra si aspetta che l'utente la chiuda.
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    showDialog<void>(
      context: nav.context,
      builder: (_) => const AlertDialog(title: Text('bozza')),
    );
    await settle();
    opener.open(target);
    await settle();
    expect(find.text('bozza'), findsOneWidget);
    expect(store.active!.id, first.id);

    nav.pop();
    await settle();
    expect(store.active!.id, second.id);
    expect(find.byType(MessageView), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    monitor.dispose();
    await tester.runAsync(() async {
      await one.stop();
      await two.stop();
    });
    await tester.pump(const Duration(seconds: 60));
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  for (final width in [400.0, 1280.0]) {
    testWidgets(
      'impostazioni di chiusura, avvio e notifiche (${width.toInt()}px)',
      (tester) async {
        tester.view.physicalSize = Size(width, 5000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var autostart = false;
        final closeToTray = <bool>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(Desktop.channel, (call) async {
          switch (call.method) {
            case 'getAutostart':
              return autostart;
            case 'setAutostart':
              autostart = call.arguments as bool;
            case 'setCloseToTray':
              closeToTray.add(call.arguments as bool);
          }
          return null;
        });
        final before = Desktop.instance;
        Desktop.instance = Desktop();
        addTearDown(() {
          Desktop.instance = before;
          messenger.setMockMethodCallHandler(Desktop.channel, null);
        });
        await Desktop.instance.init();
        expect(closeToTray, [true]);

        final store = AccountStore();
        await store.load();
        await tester.pumpWidget(MailSmartApp(accounts: store));
        showSettingsDialog(
          tester.element(find.byType(Scaffold).first),
          accounts: store,
          onAddAccount: () {},
        );
        await tester.pumpAndSettle();
        Future<void> tap(String text) async {
          await tester.ensureVisible(find.text(text));
          await tester.tap(find.text(text));
          await tester.pumpAndSettle();
        }

        await tap('Quit');
        expect(closeToTray, [true, false]);
        await tap('Open when Windows starts');
        expect((autostart, Desktop.instance.autostart), (true, true));
        await tap('New emails');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
