import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';

/// Sfondi predefiniti, disegnati via codice: nitidi a ogni dimensione e
/// senza immagini da scaricare. Ognuno ha colori per tema chiaro e scuro.
enum AppBackground {
  plain(
    [Color(0xFFEEF1F4)],
    [Color(0xFF0B0F14)],
    Colors.transparent,
    Colors.transparent,
  ),
  dots(
    [Color(0xFFEAF0F7)],
    [Color(0xFF0C121B)],
    Color(0xFFB4C6DC),
    Color(0xFF26374D),
  ),
  grid(
    [Color(0xFFF1EFE8)],
    [Color(0xFF13120E)],
    Color(0xFFDAD5C5),
    Color(0xFF2B2920),
  ),
  stripes(
    [Color(0xFFE6F1EE)],
    [Color(0xFF0B1513)],
    Color(0xFFD3E6E0),
    Color(0xFF12211D),
  ),
  waves(
    [Color(0xFFE0EDF6)],
    [Color(0xFF08131C)],
    Color(0xFFA9CBE2),
    Color(0xFF1C3C53),
  ),
  hexagons(
    [Color(0xFFFAF0DA)],
    [Color(0xFF17120A)],
    Color(0xFFEACF93),
    Color(0xFF3D2F14),
  ),
  triangles(
    [Color(0xFFEBE9F6)],
    [Color(0xFF100F1B)],
    Color(0xFFC9C3E8),
    Color(0xFF2A2647),
  ),
  contours(
    [Color(0xFFE7EFE2)],
    [Color(0xFF0D140B)],
    Color(0xFFB5CCA6),
    Color(0xFF263B1E),
  ),
  confetti(
    [Color(0xFFF7EEEE)],
    [Color(0xFF161011)],
    Color(0xFFE58A7B),
    Color(0xFF7D4238),
  ),
  aurora(
    [Color(0xFFCDEBE3), Color(0xFFD5E3F8), Color(0xFFE6DAF5)],
    [Color(0xFF07201C), Color(0xFF0B1830), Color(0xFF1D1130)],
    Colors.transparent,
    Colors.transparent,
  ),
  sunset(
    [Color(0xFFFCE3C8), Color(0xFFF8CFCB), Color(0xFFDCCBE8)],
    [Color(0xFF2A160B), Color(0xFF2A1018), Color(0xFF170F28)],
    Colors.transparent,
    Colors.transparent,
  );

  const AppBackground(this._light, this._dark, this._lightInk, this._darkInk);

  final List<Color> _light, _dark;
  final Color _lightInk, _darkInk;

  List<Color> colors(Brightness b) => b == Brightness.dark ? _dark : _light;
  Color ink(Brightness b) => b == Brightness.dark ? _darkInk : _lightInk;

  String label(AppLocalizations t) => switch (this) {
    plain => t.bgPlain,
    dots => t.bgDots,
    grid => t.bgGrid,
    stripes => t.bgStripes,
    waves => t.bgWaves,
    hexagons => t.bgHexagons,
    triangles => t.bgTriangles,
    contours => t.bgContours,
    confetti => t.bgConfetti,
    aurora => t.bgAurora,
    sunset => t.bgSunset,
  };
}

/// Sfondo scelto dall'utente, salvato tra un avvio e l'altro.
class BackgroundController extends ChangeNotifier {
  BackgroundController._();

  static final instance = BackgroundController._();
  static const _prefsKey = 'background';

  AppBackground _value = AppBackground.waves;
  AppBackground get value => _value;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      _value = AppBackground.values.firstWhere(
        (b) => b.name == saved,
        orElse: () => AppBackground.waves,
      );
    } catch (_) {
      // Preferenze non disponibili: resta lo sfondo predefinito.
    }
  }

  Future<void> set(AppBackground value) async {
    if (value == _value) return;
    _value = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, value.name);
    } catch (_) {}
  }
}

/// Disegna lo sfondo scelto dietro a [child].
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ListenableBuilder(
        listenable: BackgroundController.instance,
        builder: (context, _) =>
            _CachedBackground(BackgroundController.instance.value),
      ),
      child,
    ],
  );
}

/// Lo sfondo a tutta finestra, trasformato in immagine appena pronto.
/// Ridisegnare migliaia di forme a ogni fotogramma rallenterebbe tutta l'app.
class _CachedBackground extends StatefulWidget {
  const _CachedBackground(this.background);

  final AppBackground background;

  @override
  State<_CachedBackground> createState() => _CachedBackgroundState();
}

typedef _BackgroundKey = (AppBackground, Brightness, Size, double);

class _CachedBackgroundState extends State<_CachedBackground> {
  ui.Image? _image;
  _BackgroundKey? _imageKey;
  _BackgroundKey? _wanted;
  bool _rendering = false;

  /// Un'immagine alla volta: mentre si ridimensiona la finestra si disegnano
  /// le forme, e alla fine si prepara solo l'ultima misura.
  Future<void> _render() async {
    if (_rendering) return;
    _rendering = true;
    try {
      while (mounted && _wanted != null && _wanted != _imageKey) {
        final key = _wanted!;
        final (background, brightness, size, ratio) = key;
        final recorder = ui.PictureRecorder();
        _BackgroundPainter(
          background,
          brightness,
          1,
        ).paint(Canvas(recorder)..scale(ratio), size);
        final picture = recorder.endRecording();
        final ui.Image image;
        try {
          image = await picture.toImage(
            (size.width * ratio).ceil(),
            (size.height * ratio).ceil(),
          );
        } finally {
          picture.dispose();
        }
        if (!mounted || key != _wanted) {
          image.dispose();
          continue;
        }
        final old = _image;
        setState(() {
          _image = image;
          _imageKey = key;
        });
        old?.dispose();
      }
    } catch (e) {
      // Resta il disegno diretto, solo più lento.
      debugPrint('Sfondo non memorizzato: $e');
    } finally {
      _rendering = false;
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final key = (widget.background, brightness, box.biggest, ratio);
        _wanted = key;
        if (key == _imageKey) {
          return RepaintBoundary(
            child: RawImage(
              image: _image,
              scale: ratio,
              fit: BoxFit.none,
              alignment: Alignment.topLeft,
              filterQuality: FilterQuality.none,
            ),
          );
        }
        if (!box.biggest.isEmpty) unawaited(_render());
        return BackgroundPreview(widget.background);
      },
    );
  }
}

/// Un singolo sfondo: anche anteprima nelle Impostazioni, con [scale] ridotta.
class BackgroundPreview extends StatelessWidget {
  const BackgroundPreview(this.background, {super.key, this.scale = 1});

  final AppBackground background;
  final double scale;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _BackgroundPainter(
        background,
        Theme.of(context).brightness,
        scale,
      ),
    ),
  );
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter(this.background, this.brightness, this.scale);

  final AppBackground background;
  final Brightness brightness;
  final double scale;

  @override
  bool shouldRepaint(_BackgroundPainter old) =>
      old.background != background ||
      old.brightness != brightness ||
      old.scale != scale;

  @override
  void paint(Canvas canvas, Size real) {
    final rect = Offset.zero & real;
    final colors = background.colors(brightness);
    final base = Paint();
    if (colors.length == 1) {
      base.color = colors.single;
    } else {
      base.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect);
    }
    canvas
      ..drawRect(rect, base)
      ..save()
      ..clipRect(rect)
      ..scale(scale);
    _pattern(canvas, real / scale);
    canvas.restore();
  }

  void _pattern(Canvas canvas, Size size) {
    final ink = background.ink(brightness);
    final fill = Paint()..color = ink;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    switch (background) {
      case AppBackground.plain || AppBackground.aurora || AppBackground.sunset:
        break;

      case AppBackground.dots:
        for (var y = 12.0; y < size.height; y += 24) {
          for (var x = 12.0; x < size.width; x += 24) {
            canvas.drawCircle(Offset(x, y), 1.8, fill);
          }
        }

      case AppBackground.grid:
        for (var x = 0.0; x < size.width; x += 28) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
        }
        for (var y = 0.0; y < size.height; y += 28) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
        }

      case AppBackground.stripes:
        final wide = Paint()
          ..color = ink
          ..strokeWidth = 18;
        for (var x = -size.height; x < size.width + 40; x += 51) {
          canvas.drawLine(
            Offset(x - 20, size.height + 20),
            Offset(x + size.height + 20, -20),
            wide,
          );
        }

      case AppBackground.waves:
        for (var y = 0.0; y < size.height + 20; y += 22) {
          final path = Path()..moveTo(-40, y);
          for (var x = -40.0; x < size.width + 40; x += 40) {
            path
              ..quadraticBezierTo(x + 10, y - 10, x + 20, y)
              ..quadraticBezierTo(x + 30, y + 10, x + 40, y);
          }
          canvas.drawPath(path, line);
        }

      case AppBackground.hexagons:
        const r = 26.0;
        final w = r * sqrt(3);
        var odd = false;
        for (var y = 0.0; y < size.height + r * 2; y += r * 1.5) {
          for (var x = odd ? w / 2 : 0.0; x < size.width + w; x += w) {
            // Bastano tre lati: gli altri li disegnano i vicini.
            canvas.drawPath(
              Path()
                ..moveTo(x - w / 2, y + r / 2)
                ..lineTo(x - w / 2, y - r / 2)
                ..lineTo(x, y - r)
                ..lineTo(x + w / 2, y - r / 2),
              line,
            );
          }
          odd = !odd;
        }

      case AppBackground.triangles:
        const side = 56.0;
        final h = side * sqrt(3) / 2;
        final random = Random(7);
        var odd = false;
        for (var y = 0.0; y < size.height + h; y += h) {
          final start = odd ? -side * 1.5 : -side;
          for (var x = start; x < size.width + side; x += side) {
            for (final up in const [true, false]) {
              final path = Path();
              if (up) {
                path
                  ..moveTo(x, y + h)
                  ..lineTo(x + side / 2, y)
                  ..lineTo(x + side, y + h);
              } else {
                path
                  ..moveTo(x + side / 2, y)
                  ..lineTo(x + side * 1.5, y)
                  ..lineTo(x + side, y + h);
              }
              canvas.drawPath(
                path..close(),
                Paint()
                  ..color = ink.withValues(alpha: random.nextDouble() * 0.6),
              );
            }
          }
          odd = !odd;
        }

      case AppBackground.contours:
        final ground = Paint()..color = background.colors(brightness).first;
        // Colline concentriche deformate, come su una carta topografica.
        for (final (cx, cy, phase) in const [
          (0.12, 0.18, 0.0),
          (0.85, 0.3, 2.1),
          (0.4, 0.95, 4.0),
        ]) {
          final center = Offset(size.width * cx, size.height * cy);
          for (var ring = 16; ring >= 1; ring--) {
            final path = Path();
            for (var i = 0; i <= 72; i++) {
              final a = i / 72 * 2 * pi;
              final d =
                  ring *
                  26.0 *
                  (1 +
                      0.13 * sin(3 * a + phase) +
                      0.07 * sin(5 * a - phase + ring * 0.12));
              final p = center + Offset(cos(a) * d * 1.25, sin(a) * d);
              i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
            }
            // Il riempimento copre le colline dietro: le linee non si incrociano.
            canvas
              ..drawPath(path, ground)
              ..drawPath(path, line);
          }
        }

      case AppBackground.confetti:
        final random = Random(3);
        final hue = HSLColor.fromColor(ink);
        for (var y = 0.0; y < size.height; y += 46) {
          for (var x = 0.0; x < size.width; x += 46) {
            final paint = Paint()
              ..color = hue
                  .withHue((hue.hue + random.nextInt(4) * 75) % 360)
                  .toColor()
                  .withValues(alpha: 0.55);
            canvas
              ..save()
              ..translate(
                x + 8 + random.nextDouble() * 30,
                y + 8 + random.nextDouble() * 30,
              )
              ..rotate(random.nextDouble() * pi);
            if (random.nextBool()) {
              canvas.drawRRect(
                RRect.fromRectAndRadius(
                  const Rect.fromLTWH(-6, -2, 12, 4),
                  const Radius.circular(2),
                ),
                paint,
              );
            } else {
              canvas.drawCircle(Offset.zero, 3, paint);
            }
            canvas.restore();
          }
        }
    }
  }
}
