import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// Spazio tra i pannelli, dove si vede lo sfondo.
const panelGap = 10.0;

/// Pannello arrotondato appoggiato sullo sfondo.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(12);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: color ?? c.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: c.divider),
        ),
        child: child,
      ),
    );
  }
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
