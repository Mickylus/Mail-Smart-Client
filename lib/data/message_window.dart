import 'dart:math';

import 'package:enough_mail/enough_mail.dart';

/// Stesso messaggio: per UID quando c'è su entrambi, altrimenti per numero
/// di sequenza.
bool sameMessage(MimeMessage a, MimeMessage b) =>
    identical(a, b) ||
    (a.uid != null && b.uid != null
        ? a.uid == b.uid
        : a.sequenceId != null && a.sequenceId == b.sequenceId);

/// Messaggi caricati della cartella aperta, dal più recente.
///
/// I numeri di sequenza IMAP scalano ogni volta che un messaggio sparisce:
/// qui restano allineati al server, così la pagina successiva non salta
/// email e le notifiche di eliminazione colpiscono la riga giusta.
class MessageWindow {
  final List<MimeMessage> _items = [];

  /// Nascosti in attesa che il server confermi uno spostamento.
  final Set<MimeMessage> _hidden = Set.identity();

  /// Tutto ciò che ha numero (o UID) >= di questo è già stato caricato.
  int? _oldestSeq;
  int? _oldestUid;

  List<MimeMessage> get items => _hidden.isEmpty
      ? List.unmodifiable(_items)
      : _items.where((m) => !_hidden.contains(m)).toList(growable: false);

  bool get hasOlder => (_oldestSeq ?? 1) > 1;

  void clear() {
    _items.clear();
    _hidden.clear();
    _oldestSeq = null;
    _oldestUid = null;
  }

  /// Accoda una pagina (già dal più recente), senza duplicati.
  void addPage(Iterable<MimeMessage> page) {
    for (final m in page) {
      final seq = m.sequenceId;
      final uid = m.uid;
      if (seq != null) _oldestSeq = min(_oldestSeq ?? seq, seq);
      if (uid != null) _oldestUid = min(_oldestUid ?? uid, uid);
      // Segnati come eliminati ma non ancora rimossi dal server.
      if (m.isDeleted || _items.any((x) => sameMessage(x, m))) continue;
      _items.add(m);
    }
  }

  /// Nuova email in cima. False se c'era già.
  bool addNew(MimeMessage m) {
    if (_items.any((x) => sameMessage(x, m))) return false;
    _items.insert(0, m);
    final seq = m.sequenceId;
    final uid = m.uid;
    if (seq != null) _oldestSeq ??= seq;
    if (uid != null) _oldestUid ??= uid;
    return true;
  }

  /// Numeri di sequenza (inclusi) della prossima pagina, null se è finita.
  (int, int)? nextRange(int pageSize) {
    final oldest = _oldestSeq;
    if (oldest == null || oldest <= 1) return null;
    return (max(1, oldest - pageSize), oldest - 1);
  }

  void hide(Iterable<MimeMessage> messages) => _hidden.addAll(messages);
  void unhide(Iterable<MimeMessage> messages) =>
      _hidden.removeAll(messages.toList());

  /// Il server ha rimosso il messaggio numero [seq].
  void expungeSeq(int seq) {
    _items.removeWhere((m) {
      if (m.sequenceId != seq) return false;
      _hidden.remove(m);
      return true;
    });
    for (final m in _items) {
      final s = m.sequenceId;
      if (s != null && s > seq) m.sequenceId = s - 1;
    }
    final oldest = _oldestSeq;
    if (oldest != null && seq < oldest) _oldestSeq = oldest - 1;
  }

  /// Il server ha rimosso i messaggi con questi UID.
  void vanishUids(Iterable<int> uids) {
    for (final uid in uids) {
      final i = _items.indexWhere((m) => m.uid == uid);
      if (i >= 0 && _items[i].sequenceId != null) {
        expungeSeq(_items[i].sequenceId!);
        continue;
      }
      if (i >= 0) _hidden.remove(_items.removeAt(i));
      final oldestUid = _oldestUid;
      final oldestSeq = _oldestSeq;
      if (oldestUid != null && oldestSeq != null && uid < oldestUid) {
        // Più vecchio di tutti quelli caricati: scalano tutti.
        _oldestSeq = oldestSeq - 1;
        for (final m in _items) {
          final s = m.sequenceId;
          if (s != null) m.sequenceId = s - 1;
        }
      }
    }
  }

  /// Toglie messaggi spostati da noi. [renumber] se il server li ha già
  /// rimossi dalla cartella senza notificarlo (comando MOVE).
  void removeOwn(Iterable<MimeMessage> messages, {required bool renumber}) {
    final gone = Set<MimeMessage>.identity()..addAll(messages);
    final present = _items.where(gone.contains).toList();
    if (renumber) {
      final seqs = [for (final m in present) ?m.sequenceId]
        ..sort((a, b) => b.compareTo(a));
      seqs.forEach(expungeSeq);
    }
    _items.removeWhere(gone.contains);
    _hidden.removeAll(gone);
  }
}
