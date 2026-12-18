import 'dart:async';
import 'dart:math';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';

import '../utils/html_text.dart';
import 'ai_controller.dart';

import 'calendar.dart';
import 'date_classifier.dart';
import 'date_finder.dart';
import 'detected_event.dart';
import 'event_store.dart';
import 'windows.dart';

typedef _Job = ({
  String key,
  String path,
  bool urgent,
  bool again,
  Future<MimeMessage> Function() load,
});

/// Analizza le email una alla volta: prima quella aperta, poi quelle da
/// rileggere, poi le nuove.
class EventDetector {
  EventDetector({
    required this.store,
    required this.ai,
    this.onIdle,
    this.onFound,
    this.onBattery = isOnBattery,
    this.retryAfter = const Duration(minutes: 1),
  });

  final EventStore store;
  final AiController ai;

  /// Chiamata quando non c'è più nulla in coda.
  final Future<void> Function()? onIdle;

  /// Eventi nuovi in un'email analizzata in background, non in quella aperta.
  final ValueChanged<List<DetectedEvent>>? onFound;
  final bool Function() onBattery;

  /// Ogni quanto ricontrollare se è tornata l'alimentazione.
  final Duration retryAfter;

  final List<_Job> _queue = [];
  bool _running = false;
  bool _disposed = false;
  Timer? _retry;

  /// Quante email chieste con [rescan] restano da analizzare.
  final rescanLeft = ValueNotifier(0);

  void _countRescan([int current = 0]) {
    if (!_disposed) {
      rescanLeft.value = current + _queue.where((j) => j.again).length;
    }
  }

  /// Email aperta dall'utente: passa davanti alle altre.
  void open(MimeMessage full, String path) {
    final key = messageKey(full, path);
    final again = _queue.any((j) => j.key == key && j.again);
    _queue.removeWhere((j) => j.key == key);
    _queue.insert(0, (
      key: key,
      path: path,
      urgent: true,
      again: again,
      load: () async => full,
    ));
    unawaited(_run());
  }

  /// Email nuova, da scaricare e analizzare in background.
  void enqueue(String key, String path, Future<MimeMessage> Function() load) {
    if (_queue.any((j) => j.key == key)) return;
    _queue.add((key: key, path: path, urgent: false, again: false, load: load));
    unawaited(_run());
  }

  /// Email da analizzare di nuovo su richiesta dell'utente, quindi anche a
  /// batteria e senza notifiche.
  void rescan(String key, String path, Future<MimeMessage> Function() load) {
    if (_disposed || _queue.any((j) => j.key == key && j.again)) return;
    _queue.removeWhere((j) => j.key == key);
    final firstNew = _queue.indexWhere((j) => !j.urgent);
    _queue.insert(firstNew < 0 ? _queue.length : firstNew, (
      key: key,
      path: path,
      urgent: true,
      again: true,
      load: load,
    ));
    _countRescan();
    unawaited(_run());
  }

  Future<void> _run() async {
    if (_running || _disposed) return;
    _running = true;
    try {
      await store.load();
      while (_queue.isNotEmpty && !_disposed) {
        if (!_queue.first.urgent && onBattery()) {
          _retry?.cancel();
          _retry = Timer(retryAfter, _run);
          break;
        }
        final job = _queue.removeAt(0);
        if (!job.again && store.isAnalyzed(job.key)) continue;
        _countRescan(job.again ? 1 : 0);
        try {
          await _analyze(job);
        } catch (e) {
          // Non risulta analizzata: si riprova alla prossima occasione.
          debugPrint('Analisi non riuscita: $e');
        }
        _countRescan();
      }
      await onIdle?.call();
    } finally {
      _running = false;
    }
    // Arrivata un'email durante la chiusura della connessione.
    if (_queue.isNotEmpty && !(_retry?.isActive ?? false)) unawaited(_run());
  }

  Future<void> _analyze(_Job job) async {
    final message = await job.load();
    if (_disposed) return;
    // Si propone solo ciò che non è ancora passato.
    final now = DateTime.now();
    final uid = message.uid;

    final invites = [
      for (final e in _invitesIn(message))
        if (!isPast(now, e.start, end: e.end, hasTime: e.hasTime)) e,
    ];
    final subject = message.decodeSubject()?.trim() ?? '';
    if (invites.isNotEmpty) {
      return _save(job, [
        for (final e in invites)
          DetectedEvent(
            messageKey: job.key,
            mailboxPath: job.path,
            uid: uid,
            title: e.title.isEmpty ? subject : e.title,
            start: e.start,
            end: e.end,
            hasTime: e.hasTime,
            location: e.location,
          ),
      ]);
    }

    if (!ai.isReady) return;
    final text = plainTextOf(message);
    final body = text.substring(0, min(text.length, maxTextLength));
    final dates = [
      for (final d in findDates(
        subject,
        body,
        message.decodeDate()?.toLocal() ?? now,
      ))
        if (!isPast(now, d.date, hasTime: d.hasTime)) d,
    ];
    final labels = dates.isEmpty
        ? const <DateLabel>[]
        : await ai.classifier.classify(
            subject: subject,
            body: body,
            dates: dates,
          );
    if (_disposed) return;
    await _save(job, [
      for (final (i, label) in labels.indexed)
        if (label.kind == DateKind.appointment ||
            label.kind == DateKind.deadline)
          DetectedEvent(
            messageKey: job.key,
            mailboxPath: job.path,
            uid: uid,
            title: label.title.isEmpty ? subject : label.title,
            start: dates[i].date,
            hasTime: dates[i].hasTime,
            quote: dates[i].quote,
            isDeadline: label.kind == DateKind.deadline,
          ),
    ]);
  }

  Future<void> _save(_Job job, List<DetectedEvent> found) async {
    // Un invito e il suo promemoria parlano dello stesso evento.
    final known = {
      for (final e in store.upcoming(DateTime.now()))
        (e.start, e.title.toLowerCase()),
    };
    final fresh = [
      for (final e in found)
        if (known.add((e.start, e.title.toLowerCase()))) e,
    ];
    await store.save(job.key, found);
    if (!job.urgent && !_disposed && fresh.isNotEmpty) onFound?.call(fresh);
  }

  static List<IcsEntry> _invitesIn(MimeMessage message) {
    final out = <IcsEntry>[];
    void visit(MimePart part) {
      for (final p in part.parts ?? const <MimePart>[]) {
        visit(p);
      }
      final type = part.getHeaderContentType()?.mediaType.text.toLowerCase();
      if (type != 'text/calendar' && type != 'application/ics') return;
      final text = part.decodeContentText();
      // Lo stesso invito è spesso sia nel testo sia come allegato.
      for (final e in text == null ? const <IcsEntry>[] : parseIcs(text)) {
        if (!out.any((o) => o.start == e.start && o.title == e.title)) {
          out.add(e);
        }
      }
    }

    visit(message);
    return out;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _queue.clear();
    _retry?.cancel();
    rescanLeft.dispose();
  }
}
