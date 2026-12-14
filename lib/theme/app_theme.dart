import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'palette.dart';

/// Font dei titoli e del logo, secondo lo stile scelto.
TextStyle headingFont({
  double? fontSize,
  FontWeight fontWeight = FontWeight.w700,
  Color? color,
  AppStyle? style,
}) => switch (style ?? ThemeController.instance.style) {
  AppStyle.classic => GoogleFonts.spaceGrotesk(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: -0.2,
  ),
  // Primer: titoli 600, meno marcati.
  AppStyle.primer => GoogleFonts.monaSans(
    fontSize: fontSize,
    fontWeight: fontWeight == FontWeight.w700 ? FontWeight.w600 : fontWeight,
    color: color,
    letterSpacing: -0.3,
  ),
};

ThemeData buildAppTheme(
  Brightness brightness, {
  AppStyle style = AppStyle.classic,
}) {
  final c = MailColors.of(style, brightness);
  final primer = style == AppStyle.primer;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    secondary: c.strong,
    onSecondary: c.onStrong,
    error: c.danger,
    onError: c.surface,
    surface: c.surface,
    onSurface: c.text,
    surfaceContainerHighest: c.field,
    outline: c.border,
    outlineVariant: c.divider,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    extensions: [c],
  );

  final text =
      (primer
              ? GoogleFonts.monaSansTextTheme(base.textTheme)
              : GoogleFonts.interTextTheme(base.textTheme))
          .apply(bodyColor: c.text, displayColor: c.text);

  // Primer usa angoli più stretti (6 px) rispetto allo stile classico.
  final radius = BorderRadius.circular(primer ? 6 : 12);

  return base.copyWith(
    textTheme: text.copyWith(
      headlineSmall: headingFont(fontSize: 24, color: c.text, style: style),
      titleLarge: headingFont(fontSize: 20, color: c.text, style: style),
    ),
    iconTheme: IconThemeData(color: c.textMuted),
    dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(primer ? 12 : 20),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.action,
        foregroundColor: c.onAction,
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.text,
        minimumSize: const Size(44, 40),
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.textMuted),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.field,
      hintStyle: TextStyle(color: c.textMuted),
      labelStyle: TextStyle(color: c.textMuted),
      floatingLabelStyle: TextStyle(color: c.text),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: primer ? c.accent : c.text, width: 1.5),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.strong,
      contentTextStyle: TextStyle(color: c.onStrong),
      actionTextColor: c.accent,
      behavior: SnackBarBehavior.floating,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.strong,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: TextStyle(color: c.onStrong, fontSize: 12),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.accent : null,
      ),
      checkColor: WidgetStatePropertyAll(c.onAccent),
    ),
  );
}
