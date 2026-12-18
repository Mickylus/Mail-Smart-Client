import 'package:flutter/material.dart';

import '../background/desktop.dart';
import '../l10n/l10n.dart';
import '../theme/backgrounds.dart';
import '../theme/palette.dart';
import 'logo.dart';

/// Altezza della barra della finestra disegnata dall'app.
const titleBarHeight = 34.0;
const _buttonWidth = 46.0;

/// Fascia in alto da cui si ridimensiona la finestra.
const _resizeEdge = 4.0;

const _closeHover = Color(0xFFC42B1C);

/// Sfondo sotto tutta l'app e, su Windows, la barra della finestra al posto
/// di quella di sistema: si fonde con lo sfondo, come nelle app moderne.
class WindowFrame extends StatelessWidget {
  const WindowFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AppBackdrop(
    child: Column(
      children: [
        if (Desktop.instance.available) const _TitleBar(),
        Expanded(child: child),
      ],
    ),
  );
}

/// Trascinandola si sposta la finestra, con il doppio clic si ingrandisce.
/// Sta fuori dal Navigator: niente Tooltip, che cercherebbe un Overlay.
class _TitleBar extends StatelessWidget {
  const _TitleBar();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final desktop = Desktop.instance;
    return Material(
      type: MaterialType.transparency,
      child: SizedBox(
        height: titleBarHeight,
        child: ListenableBuilder(
          listenable: desktop,
          builder: (context, _) => Stack(
            children: [
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (_) => desktop.startDrag(),
                      onDoubleTap: desktop.toggleMaximize,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Row(
                          children: [
                            const MailSmartLogo(size: 16),
                            const SizedBox(width: 8),
                            Text(
                              'Mail Smart',
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _WindowButton(
                    icon: Icons.remove_rounded,
                    label: l.windowMinimize,
                    onPressed: desktop.minimize,
                  ),
                  _WindowButton(
                    icon: desktop.maximized
                        ? Icons.filter_none_rounded
                        : Icons.crop_square_rounded,
                    label: desktop.maximized
                        ? l.windowRestore
                        : l.windowMaximize,
                    onPressed: desktop.toggleMaximize,
                  ),
                  _WindowButton(
                    icon: Icons.close_rounded,
                    label: l.close,
                    hover: _closeHover,
                    onPressed: desktop.close,
                  ),
                ],
              ),
              if (!desktop.maximized)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: _resizeEdge,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeUpDown,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (_) => desktop.startResizeTop(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  const _WindowButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.hover,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// Colore al passaggio del mouse; null = grigio leggero.
  final Color? hover;

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hover = widget.hover;
    return Semantics(
      button: true,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onPressed,
          child: Container(
            width: _buttonWidth,
            height: titleBarHeight,
            color: !_hover
                ? Colors.transparent
                : hover ?? c.text.withValues(alpha: 0.08),
            child: Icon(
              widget.icon,
              size: 16,
              color: _hover && hover != null ? Colors.white : c.text,
            ),
          ),
        ),
      ),
    );
  }
}
