import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Colori dell'app per ruolo. Due varianti:
/// - [light]: palette "Taupe" (Taupe, Grey Olive, Silver, Parchment + Ocra)
/// - [dark]: palette "Graphite" (Graphite, Grey, Silver + Ocra)
@immutable
class MailColors extends ThemeExtension<MailColors> {
  const MailColors({
    required this.sidebar,
    required this.sidebarCard,
    required this.sidebarText,
    required this.sidebarMuted,
    required this.background,
    required this.surface,
    required this.field,
    required this.text,
    required this.textMuted,
    required this.border,
    required this.divider,
    required this.accent,
    required this.onAccent,
    required this.strong,
    required this.onStrong,
    required this.danger,
  });

  /// Barra laterale.
  final Color sidebar;

  /// Riquadri sulla barra laterale (stato account, voce "coming soon").
  final Color sidebarCard;
  final Color sidebarText;
  final Color sidebarMuted;

  /// Sfondo dell'app e della lista email.
  final Color background;

  /// Pannello di lettura, dialoghi.
  final Color surface;

  /// Campi di testo.
  final Color field;

  final Color text;

  /// Testo secondario: orari, anteprime, etichette.
  final Color textMuted;

  /// Contorni di campi e pulsanti.
  final Color border;

  /// Separatori tra righe.
  final Color divider;

  /// Ocra: azione principale, cartella selezionata, badge.
  final Color accent;
  final Color onAccent;

  /// Pulsanti scuri (chip attivo, "Rivedi").
  final Color strong;
  final Color onStrong;

  final Color danger;

  static const light = MailColors(
    sidebar: Color(0xFF463F3A), // Taupe
    sidebarCard: Color(0xFF3A3430),
    sidebarText: Color(0xFFF4F3EE), // Parchment
    sidebarMuted: Color(0xFFBCB8B1), // Silver
    background: Color(0xFFF4F3EE), // Parchment
    surface: Color(0xFFFBFAF7),
    field: Color(0xFFFBFAF7),
    text: Color(0xFF463F3A), // Taupe
    textMuted: Color(0xFF6B635E), // Grey Olive scuro (contrasto testo)
    border: Color(0xFFBCB8B1), // Silver
    divider: Color(0xFFDCD9D2),
    accent: Color(0xFFE2B65F), // Ocra
    onAccent: Color(0xFF463F3A),
    strong: Color(0xFF463F3A),
    onStrong: Color(0xFFF4F3EE),
    danger: Color(0xFFA4442F),
  );

  static const dark = MailColors(
    sidebar: Color(0xFF262425),
    sidebarCard: Color(0xFF2E2C2D),
    sidebarText: Color(0xFFECE9E2),
    sidebarMuted: Color(0xFFC1BDB3), // Silver
    background: Color(0xFF323031), // Graphite
    surface: Color(0xFF3D3B3C), // Graphite chiaro
    field: Color(0xFF323031),
    text: Color(0xFFECE9E2),
    textMuted: Color(0xFFC1BDB3), // Silver
    border: Color(0xFF7F7979), // Grey
    divider: Color(0xFF4A4748),
    accent: Color(0xFFE2B65F), // Ocra
    onAccent: Color(0xFF262425),
    strong: Color(0xFFC1BDB3),
    onStrong: Color(0xFF262425),
    danger: Color(0xFFE58C76),
  );

  @override
  MailColors copyWith() => this;

  @override
  MailColors lerp(ThemeExtension<MailColors>? other, double t) {
    if (other is! MailColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return MailColors(
      sidebar: l(sidebar, other.sidebar),
      sidebarCard: l(sidebarCard, other.sidebarCard),
      sidebarText: l(sidebarText, other.sidebarText),
      sidebarMuted: l(sidebarMuted, other.sidebarMuted),
      background: l(background, other.background),
      surface: l(surface, other.surface),
      field: l(field, other.field),
      text: l(text, other.text),
      textMuted: l(textMuted, other.textMuted),
      border: l(border, other.border),
      divider: l(divider, other.divider),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      strong: l(strong, other.strong),
      onStrong: l(onStrong, other.onStrong),
      danger: l(danger, other.danger),
    );
  }
}

extension MailColorsContext on BuildContext {
  MailColors get colors =>
      Theme.of(this).extension<MailColors>() ?? MailColors.light;
}

/// Tema scelto dall'utente (sistema / chiaro / scuro), salvato tra un avvio e l'altro.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final instance = ThemeController._();
  static const _prefsKey = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      _mode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      // Preferenze non disponibili: resta il tema di sistema.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, mode.name);
    } catch (_) {}
  }
}
