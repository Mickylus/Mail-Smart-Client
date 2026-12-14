import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/account_store.dart';
import 'data/sender_logos.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final accounts = AccountStore();
  await Future.wait([
    ThemeController.instance.load(),
    SenderLogos.instance.load(),
    accounts.load(),
  ]);
  runApp(MailSmartApp(accounts: accounts));
}

class MailSmartApp extends StatelessWidget {
  const MailSmartApp({super.key, required this.accounts});

  final AccountStore accounts;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'Mail Smart',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeController.instance.mode,
        locale: const Locale('it'),
        supportedLocales: const [Locale('it')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: HomeScreen(accounts: accounts),
      ),
    );
  }
}
