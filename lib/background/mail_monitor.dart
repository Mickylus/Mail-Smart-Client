import 'dart:async';
import 'dart:math';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';

import '../ai/detected_event.dart';
import '../ai/mail_analyzer.dart';
import '../data/account_store.dart';
import '../data/mail_service.dart';

/// Controlla la Posta in arrivo di tutti gli account, anche a finestra
/// chiusa e qualunque cartella sia aperta nell'interfaccia.
class MailMonitor {
  MailMonitor(this.accounts, {this.retryAfter = const Duration(seconds: 15)});

  final AccountStore accounts;

  /// Attesa dopo il primo collegamento fallito; poi raddoppia.
  final Duration retryAfter;

  /// Email non letta appena arrivata.
  void Function(AccountConfig account, MimeMessage message, String path)?
  onMail;

  /// Eventi trovati in un'email arrivata in background.
  void Function(AccountConfig account, List<DetectedEvent> events)? onEvents;

  final _analyzers = <String, MailAnalyzer>{};
  final _watches = <String, _InboxWatch>{};

  void start() {
    accounts.addListener(_sync);
    _sync();
  }

  /// L'analizzatore di un account, uno solo per tutta l'app.
  MailAnalyzer analyzerFor(AccountConfig account, String password) =>
      (_analyzers[account.id] ??= MailAnalyzer(account, password)
          ..onFound = (events) => onEvents?.call(
            accounts.accounts.firstWhere(
              (a) => a.id == account.id,
              orElse: () => account,
            ),
            events,
          ))
        ..account = account
        ..password = password;

  void _sync() {
    final current = {for (final a in accounts.accounts) a.id: a};
    for (final id in _watches.keys.toList()) {
      // Reinserire un account può cambiarne server o password.
      if (!identical(_watches[id]!.account, current[id])) {
        _watches.remove(id)!.stop();
      }
    }
    for (final id in _analyzers.keys.toList()) {
      if (!current.containsKey(id)) _analyzers.remove(id)!.dispose();
    }
    for (final a in current.values) {
      if (!_watches.containsKey(a.id)) {
        unawaited((_watches[a.id] = _InboxWatch(this, a)).run());
      }
    }
  }

  void dispose() {
    accounts.removeListener(_sync);
    for (final w in _watches.values) {
      w.stop();
    }
    for (final a in _analyzers.values) {
      a.dispose();
    }
    _watches.clear();
    _analyzers.clear();
  }
}

/// Una connessione ferma sulla Posta in arrivo di un account. Se cade,
/// enough_mail si ricollega da solo e recupera le email perse.
class _InboxWatch {
  _InboxWatch(this.monitor, this.account);

  static const _maxRetry = Duration(minutes: 5);

  final MailMonitor monitor;
  final AccountConfig account;

  MailClient? _client;
  StreamSubscription<MailEvent>? _events;
  bool _stopped = false;
  Timer? _timer;
  Completer<void>? _waiting;

  /// Primo UID nuovo: le email precedenti c'erano già.
  int? _next;

  /// UID delle email già segnalate.
  final _seen = <int>{};

  Future<void> run() async {
    var wait = monitor.retryAfter;
    while (!_stopped) {
      try {
        if (await _connect()) return;
      } catch (e) {
        debugPrint('Controllo di ${account.id} non riuscito: $e');
        await _disconnect();
        // Insistere con una password sbagliata può bloccare l'account.
        if (MailService.isAuthError(e)) wait = const Duration(hours: 1);
      }
      if (_stopped) return;
      final waiting = _waiting = Completer<void>();
      _timer = Timer(wait, waiting.complete);
      await waiting.future;
      if (wait < _maxRetry) {
        wait = Duration(
          milliseconds: min(wait.inMilliseconds * 2, _maxRetry.inMilliseconds),
        );
      }
    }
  }

  /// Falso se la password non è (ancora) disponibile.
  Future<bool> _connect() async {
    final password = await monitor.accounts.passwordFor(account);
    if (_stopped) return true;
    if (password == null) return false;
    final analyzer = monitor.analyzerFor(account, password);
    final client = _client = MailClient(
      account.toMailAccount(password),
      defaultResponseTimeout: const Duration(seconds: 30),
      defaultWriteTimeout: const Duration(seconds: 10),
    );
    await client.connect(timeout: const Duration(seconds: 25));
    final boxes = await client.listMailboxes();
    final inbox = await client.selectMailbox(
      boxes.firstWhere((b) => b.isInbox),
    );
    // Ciò che arriva durante la prima lettura si tiene da parte.
    final early = <MimeMessage>[];
    _events = client.eventStream.listen((e) {
      if (e is! MailLoadEvent) return;
      _next == null
          ? early.add(e.message)
          : _arrived(e.message, inbox, analyzer);
    });
    final recent = inbox.messagesExists == 0
        ? const <MimeMessage>[]
        : await client.fetchMessages(
            mailbox: inbox,
            count: 20,
            fetchPreference: FetchPreference.envelope,
          );
    if (_stopped) {
      unawaited(client.disconnect().catchError((_) {}));
      return true;
    }
    // Alla prima connessione le email presenti sono già "viste". Dopo un
    // tentativo fallito, invece, si avvisa per quelle arrivate nel frattempo.
    final next = _next;
    if (next == null) {
      _next = recent.fold<int>(0, (n, m) => max(n, m.uid ?? 0)) + 1;
    }
    for (final m in next == null ? early : recent) {
      _arrived(m, inbox, analyzer);
    }
    analyzer.analyzeNew(recent, inbox);
    await client.startPolling();
    return true;
  }

  void _arrived(MimeMessage m, Mailbox inbox, MailAnalyzer analyzer) {
    final uid = m.uid;
    // Il server può ripetere un'email già nota, e molte insieme possono
    // arrivare in ordine sparso.
    if (_stopped || uid == null || uid < _next! || !_seen.add(uid)) return;
    analyzer.analyzeNew([m], inbox);
    // Già letta da un altro dispositivo.
    if (!m.isSeen) monitor.onMail?.call(account, m, inbox.path);
  }

  Future<void> _disconnect() async {
    final client = _client;
    _client = null;
    await _events?.cancel();
    _events = null;
    if (client == null) return;
    try {
      await client.stopPollingIfNeeded();
      await client.disconnect();
    } catch (_) {}
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) waiting.complete();
    unawaited(_disconnect());
  }
}
