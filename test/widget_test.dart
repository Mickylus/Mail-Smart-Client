import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/l10n/l10n.dart';
import 'package:mail_smart_client/main.dart';
import 'package:mail_smart_client/theme/palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _account = AccountConfig(
  email: 'mario@example.com',
  displayName: 'Mario Rossi',
  loginName: 'mario@example.com',
  imapHost: 'imap.example.com',
  imapPort: 993,
  imapSecurity: SocketType.ssl,
  smtpHost: 'smtp.example.com',
  smtpPort: 587,
  smtpSecurity: SocketType.starttls,
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('AccountStore', () {
    test('salva, ricarica e rimuove un account', () async {
      final store = AccountStore();
      await store.load();
      expect(store.hasAccounts, isFalse);

      await store.save(_account, 'segreta');
      expect(store.active?.email, 'mario@example.com');
      expect(await store.passwordFor(_account), 'segreta');

      // Le impostazioni sopravvivono al riavvio, la password no in chiaro.
      final reloaded = AccountStore();
      await reloaded.load();
      final a = reloaded.active!;
      expect(a.smtpPort, 587);
      expect(a.smtpSecurity, SocketType.starttls);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('accounts'), isNot(contains('segreta')));

      await reloaded.remove(a);
      expect(reloaded.hasAccounts, isFalse);
      expect(await reloaded.passwordFor(a), isNull);
    });

    test('la configurazione diventa un MailAccount con i server giusti', () {
      final m = _account.toMailAccount('pwd');
      expect(m.email, 'mario@example.com');
      expect(m.incoming.serverConfig.hostname, 'imap.example.com');
      expect(m.outgoing.serverConfig.port, 587);
      expect(m.outgoing.serverConfig.socketType, SocketType.starttls);
    });
  });

  for (final (lang, hint) in const [
    (AppLanguage.it, 'password per le app'),
    (AppLanguage.en, 'app password'),
  ]) {
    for (final size in const [Size(1440, 900), Size(400, 860)]) {
      testWidgets(
        'Senza account compare la schermata di accesso (${lang.name}, ${size.width.toInt()}px)',
        (tester) async {
          await LocaleController.instance.setLanguage(lang);
          addTearDown(
            () => LocaleController.instance.setLanguage(AppLanguage.system),
          );
          final t = lookupAppLocalizations(Locale(lang.name));
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          final store = AccountStore();
          await store.load();
          await tester.pumpWidget(MailSmartApp(accounts: store));
          await tester.pump();

          expect(find.text(t.setupTitle), findsOneWidget);

          // Validazione: email non valida.
          await tester.enterText(
            find.byType(TextFormField).at(1),
            'non-una-email',
          );
          await tester.tap(find.text(t.signIn));
          await tester.pump();
          expect(find.text(t.emailInvalid), findsOneWidget);

          // Suggerimento specifico per Gmail.
          await tester.enterText(
            find.byType(TextFormField).at(1),
            'test@gmail.com',
          );
          await tester.pump();
          expect(find.textContaining(hint), findsWidgets);
        },
      );
    }
  }

  testWidgets('Stile Primer: chiaro e scuro, salvato nelle preferenze', (
    tester,
  ) async {
    final store = AccountStore();
    await store.load();
    await ThemeController.instance.setStyle(AppStyle.primer);
    await ThemeController.instance.setMode(ThemeMode.light);
    addTearDown(() async {
      await ThemeController.instance.setStyle(AppStyle.classic);
      await ThemeController.instance.setMode(ThemeMode.system);
    });

    await tester.pumpWidget(MailSmartApp(accounts: store));
    await tester.pumpAndSettle();
    var scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, MailColors.primerLight.background);

    await ThemeController.instance.setMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, MailColors.primerDark.background);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_style'), 'primer');
  });

  testWidgets('Tema scuro: usa la palette Graphite', (tester) async {
    final store = AccountStore();
    await store.load();
    await ThemeController.instance.setMode(ThemeMode.dark);
    addTearDown(() => ThemeController.instance.setMode(ThemeMode.system));

    await tester.pumpWidget(MailSmartApp(accounts: store));
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, MailColors.dark.background);

    await ThemeController.instance.setMode(ThemeMode.light);
    await tester.pumpAndSettle();
    final light = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(light.backgroundColor, MailColors.light.background);
  });
}
