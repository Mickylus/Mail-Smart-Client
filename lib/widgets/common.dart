import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/sender_logos.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';

/// Mittente da mostrare: nome se c'è, altrimenti indirizzo.
String senderLabel(MimeMessage m) {
  final from = m.from?.firstOrNull ?? m.sender;
  if (from == null) return tr.unknownSender;
  final name = from.personalName?.trim();
  return (name == null || name.isEmpty) ? from.email : name;
}

String subjectLabel(MimeMessage m) {
  final s = m.decodeSubject()?.trim();
  return (s == null || s.isEmpty) ? tr.noSubject : s;
}

String initialsOf(String name) {
  final parts = name
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
}

String senderEmail(MimeMessage m) =>
    (m.from?.firstOrNull ?? m.sender)?.email ?? '';

/// Avatar del mittente: logo dell'azienda se c'è (vedi [SenderLogos]),
/// altrimenti le iniziali su un colore stabile per nome.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.email, this.size = 40});

  final String name;

  /// Se presente, si prova a mostrare il logo del dominio.
  final String? email;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initials = _Initials(name: name, size: size);
    final email = this.email;
    if (email == null || email.isEmpty) return initials;
    return ListenableBuilder(
      listenable: SenderLogos.instance,
      builder: (context, _) => FutureBuilder<SenderLogo?>(
        future: SenderLogos.instance.logoFor(email),
        initialData: SenderLogos.instance.cachedLogo(email),
        builder: (context, snap) {
          final logo = snap.data;
          if (logo == null) return initials;
          final image = logo.isSvg
              ? SvgPicture.memory(
                  logo.bytes,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => initials,
                )
              : Image.memory(
                  logo.bytes,
                  cacheWidth: 128,
                  gaplessPlayback: true,
                  width: size * 0.62,
                  height: size * 0.62,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => initials,
                );
          return Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              // Fondo chiaro: i loghi sono pensati per sfondi bianchi.
              color: const Color(0xFFFBFAF7),
              shape: BoxShape.circle,
              border: Border.all(color: context.colors.divider),
            ),
            child: image,
          );
        },
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hue =
        (name.codeUnits.fold(7, (h, u) => (h * 31 + u) & 0xFFFFFF) % 12) * 30.0;
    final bg = HSLColor.fromAHSL(1, hue, 0.45, dark ? 0.26 : 0.86).toColor();
    final fg = HSLColor.fromAHSL(1, hue, 0.5, dark ? 0.82 : 0.27).toColor();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

/// Etichetta grigia "Coming soon" per le funzioni IA non ancora attive.
class ComingSoonBadge extends StatelessWidget {
  const ComingSoonBadge({super.key, this.onDark = false});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = onDark ? c.sidebarMuted : c.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.6)),
      ),
      child: Text(
        'Coming soon',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

/// Riquadro in grigio che anticipa una funzione IA non ancora disponibile.
class AiComingSoonCard extends StatelessWidget {
  const AiComingSoonCard({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.auto_awesome_outlined,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.textMuted.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: headingFont(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.textMuted,
                      ),
                    ),
                    const ComingSoonBadge(),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: c.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Messaggio di errore con pulsante "Riprova".
class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 40, color: c.textMuted),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: c.text, height: 1.4),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onRetry,
                  child: Text(context.l10n.retry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

void showError(BuildContext context, Object error) =>
    showInfo(context, error.toString());

void showInfo(BuildContext context, String text) =>
    showInfoOn(ScaffoldMessenger.of(context), text);

/// Come [showInfo], per quando il contesto di partenza può non esserci più.
void showInfoOn(
  ScaffoldMessengerState messenger,
  String text, {
  SnackBarAction? action,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        width: 420,
        persist: false,
        duration: Duration(seconds: action == null ? 4 : 7),
      ),
    );
}
