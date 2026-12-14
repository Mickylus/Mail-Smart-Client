import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/palette.dart';

/// Icona di Mail Smart: busta su riquadro ocra.
class MailSmartLogo extends StatelessWidget {
  const MailSmartLogo({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        Icons.mail_outline_rounded,
        size: size * 0.56,
        color: c.onAccent,
      ),
    );
  }
}

/// Logo + scritta "Mail Smart". [color] è il colore del testo.
class MailSmartWordmark extends StatelessWidget {
  const MailSmartWordmark({super.key, required this.color, this.logoSize = 36});

  final Color color;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MailSmartLogo(size: logoSize),
        SizedBox(width: logoSize * 0.3),
        Flexible(
          child: Text(
            'Mail Smart',
            overflow: TextOverflow.fade,
            softWrap: false,
            style: headingFont(fontSize: logoSize * 0.56, color: color),
          ),
        ),
      ],
    );
  }
}
