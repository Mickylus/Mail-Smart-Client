import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'detected_event.dart';

/// Eventi trovati nelle email di un account. Restano sul dispositivo, in
/// SharedPreferences.
class EventStore extends ChangeNotifier {
  EventStore(this.accountId) : _epoch = _epochs[accountId] ?? 0;

  final String accountId;

  static const _maxAnalyzed = 2000;
  static const _keepPast = Duration(days: 30);

  /// Cambia quando l'account viene rimosso: un archivio ancora aperto non
  /// deve riscrivere ciò che è stato cancellato.
  static final _epochs = <String, int>{};
  final int _epoch;

  static String _prefsKey(String accountId) => 'events_$accountId';

  /// Email già analizzate, dalla più vecchia. Anche quelle senza eventi.
  final _byMessage = <String, List<DetectedEvent>>{};
  bool _disposed = false;
  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey(accountId));
      if (raw == null) return;
      (jsonDecode(raw) as Map<String, dynamic>).forEach((key, list) {
        _byMessage[key] = [
          for (final e in list as List)
            DetectedEvent.fromJson(e as Map<String, dynamic>),
        ];
      });
    } catch (e) {
      debugPrint('Impossibile leggere gli eventi: $e');
    }
    if (!_disposed) notifyListeners();
  }

  bool isAnalyzed(String key) => _byMessage.containsKey(key);

  /// Eventi di un'email, senza quelli ignorati.
  List<DetectedEvent> eventsFor(String key) => [
    for (final e in _byMessage[key] ?? const <DetectedEvent>[])
      if (!e.ignored) e,
  ];

  /// Eventi da oggi in poi, dal più vicino. Lo stesso evento ripetuto in più
  /// email (invito e promemoria) compare una volta.
  List<DetectedEvent> upcoming(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final seen = <(DateTime, String)>{};
    final all = [
      for (final list in _byMessage.values)
        for (final e in list)
          if (!e.ignored && !e.start.isBefore(today)) e,
    ]..sort((a, b) => a.start.compareTo(b.start));
    return [
      for (final e in all)
        if (seen.add((e.start, e.title.toLowerCase()))) e,
    ];
  }

  Future<void> save(String key, List<DetectedEvent> events) async {
    await load();
    if (_disposed) return;
    // Una nuova analisi non fa ricomparire ciò che è stato ignorato.
    final ignored = {
      for (final e in _byMessage[key] ?? const <DetectedEvent>[])
        if (e.ignored) e.start,
    };
    _byMessage.remove(key);
    _byMessage[key] = [
      for (final e in events) ignored.contains(e.start) ? e.ignore() : e,
    ];
    _prune();
    notifyListeners();
    await _persist();
  }

  Future<void> ignore(DetectedEvent event) async {
    final list = _byMessage[event.messageKey];
    if (list == null) return;
    _byMessage[event.messageKey] = [
      for (final e in list) e.id == event.id ? e.ignore() : e,
    ];
    if (!_disposed) notifyListeners();
    await _persist();
  }

  void _prune() {
    final oldest = DateTime.now().subtract(_keepPast);
    _byMessage.updateAll(
      (_, list) => list.any((e) => e.start.isBefore(oldest))
          ? list.where((e) => !e.start.isBefore(oldest)).toList()
          : list,
    );
    // Prima si dimenticano le email senza eventi.
    for (final onlyEmpty in [true, false]) {
      if (_byMessage.length <= _maxAnalyzed) return;
      final extra = _byMessage.keys
          .where((k) => !onlyEmpty || _byMessage[k]!.isEmpty)
          .take(_byMessage.length - _maxAnalyzed)
          .toList();
      extra.forEach(_byMessage.remove);
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if ((_epochs[accountId] ?? 0) != _epoch) return;
      await prefs.setString(_prefsKey(accountId), jsonEncode(_byMessage));
    } catch (e) {
      debugPrint('Eventi non salvati: $e');
    }
  }

  /// Cancella gli eventi di un account rimosso.
  static Future<void> clear(String accountId) async {
    _epochs[accountId] = (_epochs[accountId] ?? 0) + 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey(accountId));
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
