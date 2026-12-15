import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';

import 'message_window.dart';

/// Email selezionate nella lista. Una sola = quella aperta in lettura.
class MailSelection extends ChangeNotifier {
  List<MimeMessage> _items = [];
  MimeMessage? _anchor;

  List<MimeMessage> get items => List.unmodifiable(_items);
  MimeMessage? get opened => _items.length == 1 ? _items.single : null;
  bool get isEmpty => _items.isEmpty;

  bool contains(MimeMessage m) => _items.any((x) => sameMessage(x, m));

  /// Clic su [m]. [toggle] = Ctrl/Cmd, [range] = Maiusc.
  void click(
    MimeMessage m,
    List<MimeMessage> visible, {
    bool toggle = false,
    bool range = false,
  }) {
    final anchor = _anchor;
    final to = visible.indexWhere((x) => sameMessage(x, m));
    final from = anchor == null
        ? -1
        : visible.indexWhere((x) => sameMessage(x, anchor));
    if (range && from >= 0 && to >= 0) {
      _items = from <= to
          ? visible.sublist(from, to + 1)
          : visible.sublist(to, from + 1);
    } else if (toggle) {
      _items = contains(m)
          ? _items.where((x) => !sameMessage(x, m)).toList()
          : [..._items, m];
      _anchor = m;
    } else {
      _items = [m];
      _anchor = m;
    }
    notifyListeners();
  }

  /// Su cosa agisce un comando avviato da [m]: tutta la selezione se [m]
  /// ne fa parte, altrimenti solo [m].
  List<MimeMessage> targetsFor(MimeMessage m) => contains(m) ? items : [m];

  void clear() {
    if (_items.isEmpty) return;
    _items = [];
    _anchor = null;
    notifyListeners();
  }

  /// Dopo un aggiornamento: via i messaggi spariti, e per gli altri si
  /// passa agli oggetti appena scaricati.
  void sync(List<MimeMessage> loaded) {
    if (_items.isEmpty) return;
    final next = <MimeMessage>[
      for (final m in _items)
        ?loaded.where((x) => sameMessage(x, m)).firstOrNull,
    ];
    var changed = next.length != _items.length;
    for (var i = 0; !changed && i < next.length; i++) {
      changed = !identical(next[i], _items[i]);
    }
    if (!changed) return;
    _items = next;
    notifyListeners();
  }
}
