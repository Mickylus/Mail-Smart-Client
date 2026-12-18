import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ai/ai_controller.dart';
import 'background/desktop.dart';
import 'background/mail_monitor.dart';
import 'background/mail_opener.dart';
import 'background/notifier.dart';
import 'background/updater.dart';
import 'data/account_store.dart';
import 'data/layout_prefs.dart';
import 'data/sender_logos.dart';
import 'l10n/l10n.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'theme/backgrounds.dart';
import 'theme/palette.dart';
import 'widgets/title_bar.dart';

/// I temi si costruiscono una volta sola (GoogleFonts e ColorScheme
/// sono costosi da ricreare a ogni rebuild).
final _lightTheme = buildAppTheme(Brightness.light);
final _darkTheme = buildAppTheme(Brightness.dark);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final accounts = AccountStore();
  await Future.wait([
    ThemeController.instance.load(),
    BackgroundController.instance.load(),
    LayoutPrefs.instance.load(),
    LocaleController.instance.load(),
    SenderLogos.instance.load(),
    AiController.instance.load(),
    Notifier.instance.load(),
    accounts.load(),
  ]);
  final desktop = Desktop.instance;
  await desktop.init();
  if (!desktop.available) return runApp(MailSmartApp(accounts: accounts));

  final opener = MailOpener(accounts);
  final monitor = MailMonitor(accounts)
    ..onMail = Notifier.instance.mailArrived
    ..onEvents = Notifier.instance.eventsFound;
  LocaleController.instance.addListener(desktop.updateLabels);
  desktop.onFirstHide = Notifier.instance.stillRunning;
  runApp(MailSmartApp(accounts: accounts, monitor: monitor, opener: opener));
  monitor.start();
  await WindowsToasts.instance.init(
    (target) => target == null ? desktop.show() : opener.open(target),
  );
  // Le build di sviluppo hanno un numero di versione che non conta.
  if (kDebugMode) return;
  Updater.instance.onFound = (u) => Notifier.instance.updateFound(u.version);
  await Updater.instance.start(await desktop.version());
}

class MailSmartApp extends StatelessWidget {
  const MailSmartApp({
    super.key,
    required this.accounts,
    this.monitor,
    this.opener,
  });

  final AccountStore accounts;

  /// Presenti solo dove l'app può restare attiva in background.
  final MailMonitor? monitor;
  final MailOpener? opener;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeController.instance,
        LocaleController.instance,
      ]),
      builder: (context, _) => MaterialApp(
        title: 'Mail Smart',
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: ThemeController.instance.mode,
        locale: LocaleController.instance.locale,
        supportedLocales: supportedAppLocales,
        localeListResolutionCallback: (system, _) =>
            LocaleController.resolveSystemLocale(system),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        navigatorObservers: [?opener],
        builder: (context, child) => _Scaled(
          scale: ThemeController.instance.scale,
          child: WindowFrame(child: child!),
        ),
        home: HomeScreen(accounts: accounts, monitor: monitor, opener: opener),
      ),
    );
  }
}

/// Ingrandisce o rimpicciolisce tutta l'interfaccia: i widget vedono una
/// finestra più piccola (o più grande) e il risultato viene scalato. Il
/// rapporto dei pixel cresce con la scala, così testo e immagini restano
/// nitidi. Sempre presente, anche al 100%: cambiando scala l'albero resta
/// lo stesso e non si perde lo stato delle pagine aperte.
class _Scaled extends StatelessWidget {
  const _Scaled({required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size / scale;
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: mq.copyWith(
            size: size,
            devicePixelRatio: mq.devicePixelRatio * scale,
            padding: mq.padding / scale,
            viewPadding: mq.viewPadding / scale,
            viewInsets: mq.viewInsets / scale,
          ),
          child: child,
        ),
      ),
    );
  }
}
