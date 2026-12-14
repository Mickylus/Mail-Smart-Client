import 'dart:async';
import 'dart:convert';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_store.dart';

/// Una persona con cui c'è stato uno scambio di email.
class Contact {
  Contact({
    required this.email,
    this.name,
    this.received = 0,
    this.sent = 0,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.fromMillisecondsSinceEpoch(0);

  final String email;
  String? name;

  /// Email ricevute da questa persona.
  int received;

  /// Email che le ho scritto (pesano di più nei suggerimenti).
  int sent;
  DateTime lastSeen;

  String get label =>
      (name == null || name!.isEmpty) ? email : '$name <$email>';

  double get score {
    final days = DateTime.now().difference(lastSeen).inDays.clamp(0, 3650);
    final recency = 1 / (1 + days / 30);
    return sent * 3 + received + recency * 5;
  }

  Map<String, dynamic> toJson() => {
    'e': email,
    if (name != null) 'n': name,
    'r': received,
    's': sent,
    't': lastSeen.millisecondsSinceEpoch,
  };

  factory Contact.fromJson(Map<String, dynamic> j) => Contact(
    email: j['e'] as String,
    name: j['n'] as String?,
    received: j['r'] as int? ?? 0,
    sent: j['s'] as int? ?? 0,
    lastSeen: DateTime.fromMillisecondsSinceEpoch(j['t'] as int? ?? 0),
  );
}

/// Rubrica automatica di un account, costruita dalle intestazioni delle email
/// (mittenti della posta ricevuta, destinatari della posta inviata).
/// Resta sul dispositivo, in SharedPreferences.
class ContactStore {
  ContactStore(this.account);

  final AccountConfig account;
  final Map<String, Contact> _byEmail = {};
  Timer? _saveTimer;
  bool _loaded = false;

  static const _maxContacts = 3000;
  static const _harvestEvery = Duration(hours: 12);

  String get _key => 'contacts_${account.id}';
  String get _harvestKey => 'contacts_harvest_${account.id}';

  int get length => _byEmail.length;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      for (final j in (jsonDecode(raw) as List).cast<Map<String, dynamic>>()) {
        final c = Contact.fromJson(j);
        _byEmail[c.email.toLowerCase()] = c;
      }
    } catch (e) {
      debugPrint('Rubrica non leggibile: $e');
    }
  }

  static final _spaces = RegExp(r'\s+');
  static final _emailSeparators = RegExp(r'[.@_\-+]');
  static final _automated = RegExp(
    r'(no-?reply|do-?not-?reply|mailer-daemon|postmaster|bounce|notifications?@|noreply)',
    caseSensitive: false,
  );

  /// Registra degli indirizzi. [sent] = sono destinatari di una mia email.
  void record(
    Iterable<MailAddress>? addresses, {
    required bool sent,
    DateTime? date,
  }) {
    if (addresses == null) return;
    final me = account.email.toLowerCase();
    for (final a in addresses) {
      final email = a.email.trim();
      final key = email.toLowerCase();
      if (key.isEmpty || !key.contains('@') || key == me) continue;
      if (!sent && _automated.hasMatch(key)) continue;
      final c = _byEmail.putIfAbsent(key, () => Contact(email: email));
      final name = a.personalName?.trim().replaceAll('"', '');
      if (name != null && name.isNotEmpty && name.toLowerCase() != key) {
        c.name = name;
      }
      sent ? c.sent++ : c.received++;
      final when = date ?? DateTime.now();
      if (when.isAfter(c.lastSeen)) c.lastSeen = when;
    }
    _scheduleSave();
  }

  /// Registra mittente (ricevuta) o destinatari (inviata) di un messaggio.
  void recordMessage(MimeMessage m, {required bool fromSentFolder}) {
    final date = m.decodeDate();
    if (fromSentFolder) {
      record([...?m.to, ...?m.cc, ...?m.bcc], sent: true, date: date);
    } else {
      record(m.from, sent: false, date: date);
    }
  }

  /// Contatti che corrispondono a [query] (email o nome), i più usati prima.
  List<Contact> suggest(
    String query, {
    int limit = 6,
    Set<String> exclude = const {},
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final matches = <(int, Contact)>[];
    for (final c in _byEmail.values) {
      if (exclude.contains(c.email.toLowerCase())) continue;
      final email = c.email.toLowerCase();
      final name = c.name?.toLowerCase() ?? '';
      int rank;
      if (email.startsWith(q) || name.startsWith(q)) {
        rank = 0;
      } else if (name.split(_spaces).any((w) => w.startsWith(q)) ||
          email.split(_emailSeparators).any((w) => w.startsWith(q))) {
        rank = 1;
      } else if (email.contains(q) || name.contains(q)) {
        rank = 2;
      } else {
        continue;
      }
      matches.add((rank, c));
    }
    matches.sort((a, b) {
      final r = a.$1.compareTo(b.$1);
      return r != 0 ? r : b.$2.score.compareTo(a.$2.score);
    });
    return matches.take(limit).map((m) => m.$2).toList();
  }

  /// Riempie la rubrica leggendo le intestazioni delle ultime email di
  /// Posta in arrivo e Inviati, con una connessione separata (così non
  /// disturba la cartella aperta). Lo fa al massimo ogni 12 ore.
  Future<void> harvest(String password, {int perFolder = 300}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_harvestKey);
      if (last != null &&
          DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last)) <
              _harvestEvery &&
          _byEmail.isNotEmpty) {
        return;
      }
      final client = MailClient(account.toMailAccount(password));
      await client.connect(timeout: const Duration(seconds: 25));
      try {
        final boxes = await client.listMailboxes();
        for (final box in boxes) {
          final sent = box.isSent;
          if (!sent && !box.isInbox) continue;
          final selected = await client.selectMailbox(box);
          if (selected.messagesExists == 0) continue;
          final messages = await client.fetchMessages(
            mailbox: selected,
            count: perFolder,
            fetchPreference: FetchPreference.envelope,
          );
          for (final m in messages) {
            recordMessage(m, fromSentFolder: sent);
          }
        }
      } finally {
        await client.disconnect();
      }
      await prefs.setInt(_harvestKey, DateTime.now().millisecondsSinceEpoch);
      await _save();
    } catch (e) {
      debugPrint('Raccolta contatti non riuscita: $e');
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), _save);
  }

  Future<void> _save() async {
    _saveTimer?.cancel();
    var list = _byEmail.values.toList();
    if (list.length > _maxContacts) {
      list.sort((a, b) => b.score.compareTo(a.score));
      list = list.take(_maxContacts).toList();
      _byEmail
        ..clear()
        ..addEntries(list.map((c) => MapEntry(c.email.toLowerCase(), c)));
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode(list.map((c) => c.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Rubrica non salvata: $e');
    }
  }

  Future<void> flush() => _save();

  @visibleForTesting
  Future<void> clearForTest() async {
    _byEmail.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
