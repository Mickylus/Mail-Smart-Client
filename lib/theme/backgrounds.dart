import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Impostazioni
// ---------------------------------------------------------------------------

/// Opacità predefinita dei pannelli e limiti dello slider.
const defaultPanelOpacity = 0.66;
const minPanelOpacity = 0.2;

const _photoKey = 'background_photo';
const _opacityKey = 'panel_opacity';

/// Formati accettati per la foto di sfondo.
const _photoTypes = XTypeGroup(
  label: 'images',
  extensions: ['jpg', 'jpeg', 'png', 'webp', 'bmp', 'gif'],
);

/// Colori di "Nebbia": base e tre macchie sfumate (centro, raggio, colore).
const _mistBase = (light: Color(0xFFEEF2F8), dark: Color(0xFF0B0F16));
const _mistBlobs = [
  (Alignment(-0.6, -0.6), 1.2, Color(0xFF9FD4F0), Color(0xFF123B5C)),
  (Alignment(0.7, -0.3), 1.1, Color(0xFFC7B8F2), Color(0xFF2E2160)),
  (Alignment(0, 1), 1.2, Color(0xFFA9E6D2), Color(0xFF0E3D33)),
];

// ---------------------------------------------------------------------------
// Stato
// ---------------------------------------------------------------------------

/// Sfondo (Nebbia o una foto dell'utente) e trasparenza dei pannelli,
/// ricordati tra un avvio e l'altro.
class BackgroundController extends ChangeNotifier {
  BackgroundController._();

  static final instance = BackgroundController._();

  /// Copia della foto scelta, nella cartella dell'app. Null = Nebbia.
  String? _photo;
  String? get photo => _photo;

  double _opacity = defaultPanelOpacity;

  /// Opacità dei pannelli: più è bassa, più si vede lo sfondo.
  double get opacity => _opacity;

  /// La barra laterale è scura anche nel tema chiaro: resta più piena.
  double get sidebarOpacity => 1 - (1 - _opacity) * 0.47;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final photo = prefs.getString(_photoKey);
      _photo = photo != null && File(photo).existsSync() ? photo : null;
      _opacity = (prefs.getDouble(_opacityKey) ?? defaultPanelOpacity).clamp(
        minPanelOpacity,
        1,
      );
    } catch (_) {
      // Preferenze non disponibili: restano i valori predefiniti.
    }
  }

  /// Mentre si trascina lo slider; [saveOpacity] alla fine.
  void setOpacity(double value) {
    _opacity = value.clamp(minPanelOpacity, 1);
    notifyListeners();
  }

  Future<void> saveOpacity() =>
      _save((prefs) => prefs.setDouble(_opacityKey, _opacity));

  /// Chiede una foto e la copia nella cartella dell'app, così resta anche
  /// se l'originale viene spostato. Ogni copia ha un nome nuovo: la cache
  /// delle immagini riconosce i file dal percorso.
  Future<void> pickPhoto() async {
    final file = await openFile(acceptedTypeGroups: const [_photoTypes]);
    if (file == null) return;
    final dir = await getApplicationSupportDirectory();
    final ext = file.name.split('.').last.toLowerCase();
    final copy = File(
      '${dir.path}/background_${DateTime.now().millisecondsSinceEpoch}.$ext',
    );
    await copy.writeAsBytes(await file.readAsBytes());
    await _setPhoto(copy.path);
  }

  Future<void> removePhoto() => _setPhoto(null);

  Future<void> _setPhoto(String? path) async {
    final old = _photo;
    if (path == old) return;
    _photo = path;
    notifyListeners();
    if (old != null) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
    await _save(
      (prefs) => path == null
          ? prefs.remove(_photoKey)
          : prefs.setString(_photoKey, path),
    );
  }

  Future<void> _save(Future<bool> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (_) {}
  }
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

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
            BackgroundPreview(photo: BackgroundController.instance.photo),
      ),
      child,
    ],
  );
}

/// Lo sfondo: a tutta finestra e come anteprima nelle Impostazioni.
class BackgroundPreview extends StatelessWidget {
  const BackgroundPreview({super.key, this.photo});

  /// Null = Nebbia.
  final String? photo;

  @override
  Widget build(BuildContext context) {
    final mist = RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _MistPainter(Theme.of(context).brightness),
      ),
    );
    final photo = this.photo;
    if (photo == null) return mist;
    // Decodificata alla larghezza dello schermo: una foto da 50 megapixel
    // non resta in memoria a piena risoluzione.
    final display = View.of(context).display.size;
    return RepaintBoundary(
      child: Image.file(
        File(photo),
        fit: BoxFit.cover,
        cacheWidth: display.longestSide.round(),
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => mist,
      ),
    );
  }
}

/// "Nebbia": tre macchie di colore sfumate su una base uniforme.
class _MistPainter extends CustomPainter {
  const _MistPainter(this.brightness);

  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = brightness == Brightness.dark;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..color = dark ? _mistBase.dark : _mistBase.light,
    );
    for (final (center, radius, light, darkColor) in _mistBlobs) {
      final color = dark ? darkColor : light;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: center,
            radius: radius,
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_MistPainter old) => old.brightness != brightness;
}
