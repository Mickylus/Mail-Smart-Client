import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Lingue dell'app.
const supportedAppLocales = [Locale('en'), Locale('it')];

/// Scelta della lingua: quella del sistema, oppure fissa.
enum AppLanguage { system, it, en }

/// Lingua scelta dall'utente, salvata tra un avvio e l'altro.
class LocaleController extends ChangeNotifier {
  LocaleController._();

  static final instance = LocaleController._();
  static const _prefsKey = 'language';

  AppLanguage _language = AppLanguage.system;
  AppLanguage get language => _language;

  /// Locale da passare a MaterialApp (null = segui il sistema).
  Locale? get locale => switch (_language) {
    AppLanguage.system => null,
    AppLanguage.it => const Locale('it'),
    AppLanguage.en => const Locale('en'),
  };

  /// Lingua effettiva: italiano se scelto o se il sistema è in italiano,
  /// altrimenti inglese.
  Locale get resolved {
    final l = locale;
    if (l != null) return l;
    return resolveSystemLocale(PlatformDispatcher.instance.locales);
  }

  static Locale resolveSystemLocale(List<Locale>? system) {
    for (final l in system ?? const <Locale>[]) {
      if (l.languageCode == 'it') return const Locale('it');
      if (l.languageCode == 'en') return const Locale('en');
    }
    return const Locale('en');
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      _language = AppLanguage.values.firstWhere(
        (l) => l.name == saved,
        orElse: () => AppLanguage.system,
      );
    } catch (_) {}
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, language.name);
    } catch (_) {}
  }
}

/// Testi tradotti nei widget: `context.l10n.reply`.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Testi tradotti fuori dai widget (servizi, formattazione date).
AppLocalizations get tr =>
    lookupAppLocalizations(LocaleController.instance.resolved);
