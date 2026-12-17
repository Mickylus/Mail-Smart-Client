import 'dart:async';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';

import '../data/account_store.dart';
import 'ai_controller.dart';
import 'detected_event.dart';
import 'event_detector.dart';
import 'event_store.dart';
import 'windows.dart';

/// Cerca gli eventi nelle email di un account. Lo condividono l'interfaccia e
/// il controllo in background, così l'archivio degli eventi è uno solo.
class MailAnalyzer {
  MailAnalyzer(this.account, this.password) : events = EventStore(account.id);

  /// I messaggi più grandi di così si scaricano senza allegati.
  static const downloadLimit = 512 * 1024;

  /// I test non devono dipendere dall'alimentazione del computer.
  @visibleForTesting
  static bool Function() onBattery = isOnBattery;

  /// Cambiano se l'utente reinserisce l'account.
  AccountConfig account;
  String password;

  /// Appuntamenti e scadenze trovati nelle email.
  final EventStore events;

  /// Eventi nuovi trovati in background.
  void Function(List<DetectedEvent> events)? onFound;

  final AiController _ai = AiController.instance;
  late final _detector = EventDetector(
    store: events,
    ai: _ai,
    onIdle: _disconnect,
    onBattery: () => !_ai.runOnBattery && onBattery(),
    onFound: (list) => onFound?.call(list),
  );

  MailClient? _client;

  /// Email aperta dall'utente: si analizza subito.
  void open(MimeMessage full, String path) => _detector.open(full, path);

  /// Mette in coda le email di Posta in arrivo ricevute da quando l'IA è
  /// attiva, se l'utente vuole gli eventi all'arrivo.
  void analyzeNew(Iterable<MimeMessage> list, Mailbox box) {
    final since = _ai.enabledSince;
    if (!_ai.isReady || !_ai.onArrival || since == null || !box.isInbox) return;
    for (final m in list) {
      final date = m.decodeDate();
      if (m.uid == null || date == null || date.isBefore(since)) continue;
      _detector.enqueue(
        messageKey(m, box.path),
        box.path,
        () => _fetch(m, box),
      );
    }
  }

  /// Scarica un'email senza segnarla come letta. Usa una connessione a
  /// parte: su quella principale può essere aperta un'altra cartella.
  Future<MimeMessage> _fetch(MimeMessage m, Mailbox box) async {
    try {
      var client = _client;
      if (client == null) {
        client = _client = MailClient(
          account.toMailAccount(password),
          defaultResponseTimeout: const Duration(seconds: 30),
        );
        await client.connect(timeout: const Duration(seconds: 25));
        await client.listMailboxes();
        await client.selectMailbox(box);
      }
      return await client.fetchMessageContents(
        m,
        maxSize: downloadLimit,
        includedInlineTypes: const [MediaToptype.text],
      );
    } catch (_) {
      await _disconnect();
      rethrow;
    }
  }

  Future<void> _disconnect() async {
    final client = _client;
    _client = null;
    try {
      await client?.disconnect();
    } catch (_) {}
  }

  void dispose() {
    _detector.dispose();
    unawaited(_disconnect());
    events.dispose();
  }
}
