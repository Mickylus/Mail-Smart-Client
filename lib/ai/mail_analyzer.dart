import 'dart:async';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';

import '../data/account_store.dart';
import '../data/content_cache.dart';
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
    loadPart: _fetchPart,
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

  /// Quante email si rileggono con [rescan].
  static const rescanCount = 40;

  /// Quante email chieste con [rescan] restano da analizzare.
  ValueListenable<int> get rescanLeft => _detector.rescanLeft;

  /// Cerca di nuovo gli eventi nelle ultime [rescanCount] email della Posta
  /// in arrivo, anche se già analizzate. Finisce quando sono in coda.
  Future<void> rescan() async {
    final client = MailClient(
      account.toMailAccount(password),
      defaultResponseTimeout: const Duration(seconds: 30),
    );
    try {
      await client.connect(timeout: const Duration(seconds: 25));
      final boxes = await client.listMailboxes();
      final inbox = await client.selectMailbox(
        boxes.firstWhere((b) => b.isInbox),
      );
      if (inbox.messagesExists == 0) return;
      final recent = await client.fetchMessages(
        mailbox: inbox,
        count: rescanCount,
        fetchPreference: FetchPreference.envelope,
      );
      for (final m in recent.reversed) {
        if (m.uid == null) continue;
        _detector.rescan(
          messageKey(m, inbox.path),
          inbox.path,
          () => _fetch(m, inbox),
        );
      }
    } finally {
      unawaited(client.disconnect().catchError((_) {}));
    }
  }

  /// Scarica un'email senza segnarla come letta. Usa una connessione a
  /// parte: su quella principale può essere aperta un'altra cartella.
  Future<MimeMessage> _fetch(MimeMessage m, Mailbox box) async {
    try {
      final client = await _open(box.path);
      return await client.fetchMessageContents(
        envelopeOf(m),
        maxSize: downloadLimit,
        includedInlineTypes: const [MediaToptype.text],
      );
    } catch (_) {
      await _disconnect();
      rethrow;
    }
  }

  /// Connessione a parte, con la cartella [path] aperta.
  Future<MailClient> _open(String path) async {
    var client = _client;
    if (client == null) {
      client = _client = MailClient(
        account.toMailAccount(password),
        defaultResponseTimeout: const Duration(seconds: 30),
      );
      await client.connect(timeout: const Duration(seconds: 25));
      await client.listMailboxes();
    }
    if (client.selectedMailbox?.path != path) {
      await client.selectMailbox(
        client.mailboxes!.firstWhere((b) => b.path == path),
      );
    }
    return client;
  }

  /// Scarica un allegato rimasto sul server. Non usa
  /// [MailClient.fetchMessagePart], che segna l'email come letta.
  Future<Uint8List?> _fetchPart(
    MimeMessage m,
    String path,
    String fetchId,
  ) async {
    final uid = m.uid;
    if (uid == null) return null;
    try {
      final imap = (await _open(path)).lowLevelIncomingMailClient as ImapClient;
      final result = await imap.uidFetchMessage(
        uid,
        '(BODY.PEEK[$fetchId])',
        responseTimeout: const Duration(minutes: 2),
      );
      final part = result.messages.firstOrNull?.getPart(fetchId);
      if (part == null) return null;
      // Con la struttura del messaggio la parte sa come decodificarsi. In un
      // messaggio a sé, perché il PDF non resti in memoria con l'email.
      (MimeMessage()..body = m.body).setPart(fetchId, part);
      return part.decodeContentBinary();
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
