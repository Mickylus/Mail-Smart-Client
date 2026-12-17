import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ai/ai_controller.dart';
import 'data/account_store.dart';
import 'data/layout_prefs.dart';
import 'data/sender_logos.dart';
import 'l10n/l10n.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'theme/backgrounds.dart';
import 'theme/palette.dart';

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
    accounts.load(),
  ]);
  runApp(MailSmartApp(accounts: accounts));
}

/// I temi si costruiscono una volta sola (GoogleFonts e ColorScheme
/// sono costosi da ricreare a ogni rebuild).
final _lightTheme = buildAppTheme(Brightness.light);
final _darkTheme = buildAppTheme(Brightness.dark);

class MailSmartApp extends StatelessWidget {
  const MailSmartApp({super.key, required this.accounts});

  final AccountStore accounts;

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
        home: HomeScreen(accounts: accounts),
      ),
    );
  }
}
