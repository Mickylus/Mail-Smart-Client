import 'dart:math';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Larghezze effettive delle colonne per una certa finestra.
typedef PaneWidths = ({double sidebar, double list, bool rail});

/// Dimensioni scelte dall'utente, ricordate tra un avvio e l'altro.
class LayoutPrefs extends ChangeNotifier {
  LayoutPrefs._();

  static final instance = LayoutPrefs._();

  /// Sotto questa larghezza: una colonna sola con menu a scomparsa.
  static const singlePaneBelow = 700.0;

  /// Sotto questa larghezza la barra laterale diventa una fila di icone.
  static const railBelow = 1100.0;

  static const railWidth = 68.0;
  static const minSidebar = 200.0, maxSidebar = 360.0;
  static const minList = 260.0, maxList = 720.0;
  static const minReader = 300.0;

  double _sidebar = 240;
  double _list = 390;
  bool _collapsed = false;
  Size _compose = const Size(760, 680);

  bool get collapsed => _collapsed;
  Size get compose => _compose;

  /// Adatta le preferenze allo spazio disponibile (bordi esclusi).
  PaneWidths widthsFor(double window, {double chrome = 40}) {
    final rail = _collapsed || window < railBelow;
    final sidebar = rail ? railWidth : _sidebar;
    final room = window - chrome - sidebar - minReader;
    return (
      sidebar: sidebar,
      list: _list.clamp(minList, max(minList, min(maxList, room))),
      rail: rail,
    );
  }

  void resizeSidebar(double width) {
    _sidebar = width.clamp(minSidebar, maxSidebar);
    notifyListeners();
  }

  void resizeList(double width) {
    _list = width.clamp(minList, maxList);
    notifyListeners();
  }

  void resizeCompose(Size size) {
    _compose = Size(max(420, size.width), max(380, size.height));
    notifyListeners();
  }

  void resetSidebar() => resizeSidebar(240);
  void resetList() => resizeList(390);

  void toggleCollapsed() {
    _collapsed = !_collapsed;
    notifyListeners();
    save();
  }

  static const _key = 'layout';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getStringList(_key);
      if (v == null || v.length != 5) return;
      final n = v.map(double.parse).toList();
      _sidebar = n[0].clamp(minSidebar, maxSidebar);
      _list = n[1].clamp(minList, maxList);
      _collapsed = n[2] == 1;
      _compose = Size(max(420, n[3]), max(380, n[4]));
    } catch (_) {
      // Preferenze assenti o rovinate: restano i valori predefiniti.
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, [
        for (final n in [
          _sidebar,
          _list,
          _collapsed ? 1.0 : 0.0,
          _compose.width,
          _compose.height,
        ])
          '$n',
      ]);
    } catch (_) {}
  }
}
