import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Scale dell'interfaccia proposte nelle Impostazioni.
const uiScales = [0.8, 0.9, 1.0, 1.1, 1.25, 1.5];

/// Colori dell'app per ruolo, in stile Primer: blu accento, verde per
/// l'azione principale, inchiostro scuro. Variante [light] e [dark].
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
    Color? action,
    Color? onAction,
  }) : action = action ?? accent,
       onAction = onAction ?? onAccent;

  /// Tavolozza per [brightness].
  static MailColors of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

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

  /// Accento: cartella selezionata, link, badge.
  final Color accent;
  final Color onAccent;

  /// Pulsanti scuri (chip attivo, "Rivedi").
  final Color strong;
  final Color onStrong;

  final Color danger;

  /// Pulsante dell'azione principale (Scrivi, Invia, Accedi).
  /// Se non indicato coincide con [accent].
  final Color action;
  final Color onAction;

  /// Stella delle email "Speciali", uguale nei due temi.
  static const star = Color(0xFFE3A008);

  static const light = MailColors(
    sidebar: Color(0xFF1F2328), // Ink
    sidebarCard: Color(0xFF2D3239),
    sidebarText: Color(0xFFF6F8FA),
    sidebarMuted: Color(0xFFB7BDC5),
    background: Color(0xFFF6F8FA), // canvas subtle
    surface: Color(0xFFFFFFFF),
    field: Color(0xFFFFFFFF),
    text: Color(0xFF1F2328),
    textMuted: Color(0xFF59636E),
    border: Color(0xFFD1D9E0),
    divider: Color(0xFFE1E6EB),
    accent: Color(0xFF0969DA), // Accent
    onAccent: Color(0xFFFFFFFF),
    strong: Color(0xFF1F2328),
    onStrong: Color(0xFFFFFFFF),
    danger: Color(0xFFCF222E),
    action: Color(0xFF1F883D), // Success
    onAction: Color(0xFFFFFFFF),
  );

  static const dark = MailColors(
    sidebar: Color(0xFF010409),
    sidebarCard: Color(0xFF151B23),
    sidebarText: Color(0xFFF0F6FC),
    sidebarMuted: Color(0xFF9198A1),
    background: Color(0xFF0D1117), // dark canvas
    surface: Color(0xFF151B23),
    field: Color(0xFF0D1117),
    text: Color(0xFFF0F6FC),
    textMuted: Color(0xFF9198A1),
    border: Color(0xFF3D444D),
    divider: Color(0xFF262C34),
    accent: Color(0xFF4493F8),
    onAccent: Color(0xFF0D1117),
    strong: Color(0xFFD1D9E0),
    onStrong: Color(0xFF0D1117),
    danger: Color(0xFFF85149),
    action: Color(0xFF238636),
    onAction: Color(0xFFFFFFFF),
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
      action: l(action, other.action),
      onAction: l(onAction, other.onAction),
    );
  }
}

extension MailColorsContext on BuildContext {
  MailColors get colors =>
      Theme.of(this).extension<MailColors>() ?? MailColors.light;
}

/// Aspetto scelto dall'utente: tema (sistema / chiaro / scuro) e scala
/// dell'interfaccia, salvati tra un avvio e l'altro.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final instance = ThemeController._();
  static const _modeKey = 'theme_mode';
  static const _scaleKey = 'ui_scale';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  double _scale = 1;
  double get scale => _scale;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_modeKey);
      _mode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
      final scale = prefs.getDouble(_scaleKey);
      if (uiScales.contains(scale)) _scale = scale!;
    } catch (_) {
      // Preferenze non disponibili: restano i valori predefiniti.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _save((prefs) => prefs.setString(_modeKey, mode.name));
  }

  Future<void> setScale(double scale) async {
    if (scale == _scale) return;
    _scale = scale;
    notifyListeners();
    await _save((prefs) => prefs.setDouble(_scaleKey, scale));
  }

  Future<void> _save(Future<bool> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (_) {}
  }
}
