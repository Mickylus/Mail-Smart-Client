import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/backgrounds.dart';
import '../theme/palette.dart';

/// Spazio tra i pannelli, dove si vede lo sfondo.
const panelGap = 10.0;

const _panelRadius = BorderRadius.all(Radius.circular(12));
const _panelShadow = BoxDecoration(
  borderRadius: _panelRadius,
  boxShadow: [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 12,
      offset: Offset(0, 2),
      // Solo fuori dal bordo: dentro scurirebbe il pannello trasparente.
      blurStyle: BlurStyle.outer,
    ),
  ],
);

/// Pannello arrotondato, trasparente quanto scelto nelle Impostazioni,
/// appoggiato sullo sfondo. [sidebar]: colore e opacità della barra laterale.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.sidebar = false});

  final Widget child;
  final bool sidebar;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = BackgroundController.instance;
    return DecoratedBox(
      decoration: _panelShadow,
      child: ListenableBuilder(
        listenable: bg,
        child: child,
        builder: (context, child) => Material(
          color: (sidebar ? c.sidebar : c.surface).withValues(
            alpha: sidebar ? bg.sidebarOpacity : bg.opacity,
          ),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: _panelRadius,
            side: BorderSide(color: c.divider),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Mentre [frozen] è vero lascia [child] alla larghezza che aveva: reimpaginare
/// un'email lunga a ogni movimento del mouse farebbe andare a scatti.
class FreezeWidth extends StatefulWidget {
  const FreezeWidth({super.key, required this.frozen, required this.child});

  final ValueListenable<bool> frozen;
  final Widget child;

  @override
  State<FreezeWidth> createState() => _FreezeWidthState();
}

class _FreezeWidthState extends State<FreezeWidth> {
  double? _width;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.frozen,
    child: widget.child,
    builder: (context, frozen, child) => LayoutBuilder(
      builder: (context, box) {
        final width = frozen ? _width ?? box.maxWidth : box.maxWidth;
        _width = width;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: width,
            maxWidth: width,
            child: child,
          ),
        );
      },
    ),
  );
}

/// Bordo trascinabile tra due colonne. Doppio clic = larghezza predefinita.
class ResizeHandle extends StatefulWidget {
  const ResizeHandle({
    super.key,
    required this.width,
    required this.onResize,
    required this.onEnd,
    required this.onReset,
  });

  /// Larghezza attuale della colonna a sinistra.
  final double width;
  final ValueChanged<double> onResize;
  final VoidCallback onEnd;
  final VoidCallback onReset;

  @override
  State<ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<ResizeHandle> {
  bool _hover = false;
  double? _startWidth;
  double _startX = 0;

  void _finish() {
    setState(() => _startWidth = null);
    widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = _hover || _startWidth != null;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (d) => setState(() {
          _startWidth = widget.width;
          _startX = d.globalPosition.dx;
        }),
        onHorizontalDragUpdate: (d) =>
            widget.onResize(_startWidth! + d.globalPosition.dx - _startX),
        onHorizontalDragEnd: (_) => _finish(),
        onHorizontalDragCancel: () {
          if (_startWidth != null) _finish();
        },
        onDoubleTap: () {
          widget.onReset();
          widget.onEnd();
        },
        child: SizedBox(
          width: panelGap,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 4,
              height: active ? 64 : 32,
              decoration: BoxDecoration(
                color: active ? c.accent : c.textMuted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
