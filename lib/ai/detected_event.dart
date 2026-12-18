import 'package:enough_mail/enough_mail.dart' show MimeMessage;
import 'package:flutter/foundation.dart';

/// Un appuntamento o una scadenza trovati in un'email.
@immutable
class DetectedEvent {
  const DetectedEvent({
    required this.messageKey,
    required this.mailboxPath,
    required this.uid,
    required this.title,
    required this.start,
    required this.hasTime,
    this.end,
    this.quote = '',
    this.attachment = '',
    this.location = '',
    this.isDeadline = false,
    this.ignored = false,
  });

  final String messageKey;

  /// Dove si trovava l'email quando è stata analizzata.
  final String mailboxPath;
  final int? uid;

  final String title;

  /// Ora locale; senza ora ([hasTime] falso) conta solo il giorno.
  final DateTime start;
  final DateTime? end;
  final bool hasTime;

  /// Frase dell'email da cui è stato ricavato; vuota per gli inviti.
  final String quote;

  /// Nome del PDF in cui si trova la frase; vuoto se è nel testo dell'email.
  final String attachment;
  final String location;
  final bool isDeadline;
  final bool ignored;

  bool isOver(DateTime now) => isPast(now, start, end: end, hasTime: hasTime);

  String get id => '$messageKey\u0000${start.toIso8601String()}\u0000$title';

  DetectedEvent ignore() => DetectedEvent(
    messageKey: messageKey,
    mailboxPath: mailboxPath,
    uid: uid,
    title: title,
    start: start,
    end: end,
    hasTime: hasTime,
    quote: quote,
    attachment: attachment,
    location: location,
    isDeadline: isDeadline,
    ignored: true,
  );

  Map<String, dynamic> toJson() => {
    'key': messageKey,
    'box': mailboxPath,
    'uid': uid,
    'title': title,
    'start': start.toIso8601String(),
    'end': end?.toIso8601String(),
    'time': hasTime,
    'quote': quote,
    if (attachment.isNotEmpty) 'attachment': attachment,
    'location': location,
    'deadline': isDeadline,
    'ignored': ignored,
  };

  factory DetectedEvent.fromJson(Map<String, dynamic> j) => DetectedEvent(
    messageKey: j['key'] as String,
    mailboxPath: j['box'] as String,
    uid: j['uid'] as int?,
    title: j['title'] as String,
    start: DateTime.parse(j['start'] as String),
    end: j['end'] == null ? null : DateTime.parse(j['end'] as String),
    hasTime: j['time'] as bool,
    quote: j['quote'] as String? ?? '',
    attachment: j['attachment'] as String? ?? '',
    location: j['location'] as String? ?? '',
    isDeadline: j['deadline'] as bool? ?? false,
    ignored: j['ignored'] as bool? ?? false,
  );
}

/// Chiave di un'email. Il Message-ID resta lo stesso anche se il messaggio
/// cambia cartella; se manca si usano cartella e UID.
String messageKey(MimeMessage m, String mailboxPath) {
  final id = (m.envelope?.messageId ?? m.getHeaderValue('message-id'))?.trim();
  return id == null || id.isEmpty ? '$mailboxPath\u0000${m.uid}' : id;
}

/// Già passato: con l'ora conta la fine (o l'inizio) dell'evento, senza
/// ora conta il giorno, che vale fino a mezzanotte.
bool isPast(
  DateTime now,
  DateTime start, {
  DateTime? end,
  required bool hasTime,
}) => hasTime
    ? (end ?? start).isBefore(now)
    : start.isBefore(DateTime(now.year, now.month, now.day));
