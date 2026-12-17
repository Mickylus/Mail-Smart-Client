import 'dart:convert';

import 'detected_event.dart';

/// Un evento letto da un invito `.ics`.
class IcsEntry {
  const IcsEntry({
    required this.title,
    required this.start,
    required this.hasTime,
    this.end,
    this.location = '',
  });

  final String title;
  final DateTime start;
  final DateTime? end;
  final bool hasTime;
  final String location;
}

typedef _Property = ({String name, Map<String, String> params, String value});

/// Legge gli eventi di un invito. Annullati o illeggibili: lista vuota.
List<IcsEntry> parseIcs(String ics) {
  final zones = <String, List<_ZoneRule>>{};
  final out = <IcsEntry>[];
  var cancelled = false;
  String? zoneId;
  List<_Property>? event;
  List<_Property>? rule;
  final raw = <List<_Property>>[];

  // Le righe lunghe proseguono in quella dopo, che inizia con uno spazio.
  final lines = ics
      .replaceAll(RegExp(r'\r?\n[ \t]'), '')
      .split(RegExp(r'\r?\n'));
  var nested = 0;
  for (final line in lines) {
    final p = _property(line);
    if (p == null) continue;
    final value = p.value.toUpperCase();
    switch (p.name) {
      case 'METHOD':
        cancelled = cancelled || value == 'CANCEL';
      case 'TZID' when event == null:
        zoneId = p.value;
      case 'BEGIN' when value == 'VEVENT':
        event = [];
      case 'BEGIN' when value == 'STANDARD' || value == 'DAYLIGHT':
        rule = [];
      // Un promemoria (VALARM) dentro l'evento ha campi suoi.
      case 'BEGIN' when event != null:
        nested++;
      case 'END' when value == 'VEVENT':
        if (event != null) raw.add(event);
        event = null;
        nested = 0;
      case 'END' when value == 'STANDARD' || value == 'DAYLIGHT':
        final r = rule == null ? null : _ZoneRule.from(rule);
        if (r != null && zoneId != null) (zones[zoneId] ??= []).add(r);
        rule = null;
      case 'END' when event != null:
        nested--;
      default:
        if (nested == 0) (event ?? rule)?.add(p);
    }
  }
  if (cancelled) return const [];

  for (final props in raw) {
    _Property? get(String name) =>
        props.where((p) => p.name == name).firstOrNull;
    if (get('STATUS')?.value.toUpperCase() == 'CANCELLED') continue;
    final start = _dateTime(get('DTSTART'), zones);
    if (start == null) continue;
    final end = _dateTime(get('DTEND'), zones);
    out.add(
      IcsEntry(
        title: _unescape(get('SUMMARY')?.value ?? ''),
        start: start.$1,
        hasTime: start.$2,
        end: end != null && end.$1.isAfter(start.$1) ? end.$1 : null,
        location: _unescape(get('LOCATION')?.value ?? ''),
      ),
    );
  }
  return out;
}

_Property? _property(String line) {
  // I due punti dentro un parametro tra virgolette non separano il valore.
  final m = RegExp(r'^([\w-]+)((?:;[^=;:]+=(?:"[^"]*"|[^;:]*))*):(.*)$')
      .firstMatch(line);
  if (m == null) return null;
  return (
    name: m[1]!.toUpperCase(),
    params: {
      for (final p in RegExp(r';([^=;:]+)=("[^"]*"|[^;:]*)').allMatches(m[2]!))
        p[1]!.toUpperCase(): p[2]!.replaceAll('"', ''),
    },
    value: m[3]!.trim(),
  );
}

final _stamp = RegExp(r'^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)?(Z)?)?$');

/// Data in ora locale, e se ha un'ora.
(DateTime, bool)? _dateTime(_Property? p, Map<String, List<_ZoneRule>> zones) {
  final m = p == null ? null : _stamp.firstMatch(p.value);
  if (m == null) return null;
  int n(int i) => int.parse(m[i] ?? '0');
  if (m[4] == null) return (DateTime(n(1), n(2), n(3)), false);
  final utc = DateTime.utc(n(1), n(2), n(3), n(4), n(5));
  if (m[7] != null) return (utc.toLocal(), true);
  final rules = zones[p!.params['TZID']];
  if (rules == null || rules.isEmpty) {
    return (DateTime(n(1), n(2), n(3), n(4), n(5)), true);
  }
  return (utc.subtract(_offsetAt(utc, rules)).toLocal(), true);
}

/// Scostamento da UTC in vigore all'ora (del fuso) [wall].
Duration _offsetAt(DateTime wall, List<_ZoneRule> rules) {
  _ZoneRule? best;
  DateTime? since;
  for (final r in rules) {
    for (final year in [wall.year - 1, wall.year]) {
      final from = r.startIn(year);
      if (from == null || from.isAfter(wall)) continue;
      if (since == null || from.isAfter(since)) {
        since = from;
        best = r;
      }
    }
  }
  return (best ?? rules.first).offset;
}

/// Ora solare o legale di un fuso (sezione VTIMEZONE).
class _ZoneRule {
  _ZoneRule(this.offset, this.first, this.month, this.week, this.weekday);

  final Duration offset;
  final DateTime first;

  /// Regola annuale: per esempio l'ultima (-1) domenica (7) di marzo (3).
  final int? month, week, weekday;

  static const _days = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

  static _ZoneRule? from(List<_Property> props) {
    String value(String name) =>
        props.where((p) => p.name == name).firstOrNull?.value ?? '';
    final o = RegExp(r'^([+-])(\d\d)(\d\d)').firstMatch(value('TZOFFSETTO'));
    final s = _stamp.firstMatch(value('DTSTART'));
    if (o == null || s == null) return null;
    final offset = Duration(hours: int.parse(o[2]!), minutes: int.parse(o[3]!));
    final rrule = value('RRULE');
    final day = RegExp(r'BYDAY=(-?\d)([A-Z]{2})').firstMatch(rrule);
    return _ZoneRule(
      o[1] == '-' ? -offset : offset,
      DateTime.utc(
        int.parse(s[1]!),
        int.parse(s[2]!),
        int.parse(s[3]!),
        int.parse(s[4] ?? '0'),
        int.parse(s[5] ?? '0'),
      ),
      int.tryParse(RegExp(r'BYMONTH=(\d+)').firstMatch(rrule)?[1] ?? ''),
      int.tryParse(day?[1] ?? ''),
      day == null ? null : _days.indexOf(day[2]!) + 1,
    );
  }

  DateTime? startIn(int year) {
    final m = month, w = week, d = weekday;
    if (year < first.year) return null;
    if (m == null || w == null || d == null) return first;
    final DateTime day;
    if (w > 0) {
      final x = DateTime.utc(year, m);
      day = DateTime.utc(year, m, 1 + (d - x.weekday + 7) % 7 + 7 * (w - 1));
    } else {
      final x = DateTime.utc(year, m + 1, 0);
      day = DateTime.utc(
        year,
        m,
        x.day - (x.weekday - d + 7) % 7 + 7 * (w + 1),
      );
    }
    return day.add(Duration(hours: first.hour, minutes: first.minute));
  }
}

String _unescape(String s) => s
    .replaceAllMapped(
      RegExp(r'\\(.)'),
      (m) => m[1] == 'n' || m[1] == 'N' ? ' ' : m[1]!,
    )
    .trim();

String _escape(String s) => s
    .replaceAllMapped(RegExp(r'[\;,]'), (m) => '\\${m[0]}')
    .replaceAll(RegExp(r'\r?\n'), r'\n');

String _two(int n) => '$n'.padLeft(2, '0');
String _day(DateTime d) => '${d.year}${_two(d.month)}${_two(d.day)}';
String _utc(DateTime d) {
  final u = d.toUtc();
  return '${_day(u)}T${_two(u.hour)}${_two(u.minute)}00Z';
}

/// Inizio e fine nel formato dei calendari. Senza fine: un'ora, o il giorno
/// intero se manca l'ora.
(String, String) _range(DetectedEvent e) {
  final s = e.start;
  if (!e.hasTime) {
    return (_day(s), _day(e.end ?? DateTime(s.year, s.month, s.day + 1)));
  }
  return (_utc(s), _utc(e.end ?? s.add(const Duration(hours: 1))));
}

/// File da aprire con Outlook, Calendario di Apple e simili.
String buildIcs(DetectedEvent e) {
  final (start, end) = _range(e);
  final type = e.hasTime ? '' : ';VALUE=DATE';
  // Identificativo stabile, senza riportare il Message-ID dell'email.
  final uid = base64Url
      .encode(utf8.encode('${e.title}$start'))
      .replaceAll('=', '');
  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Mail Smart//IT',
    'BEGIN:VEVENT',
    'UID:$uid@mail-smart',
    'DTSTAMP:${_utc(DateTime.now())}',
    'DTSTART$type:$start',
    'DTEND$type:$end',
    'SUMMARY:${_escape(e.title)}',
    if (e.location.isNotEmpty) 'LOCATION:${_escape(e.location)}',
    'END:VEVENT',
    'END:VCALENDAR',
    '',
  ].map(_fold).join('\r\n');
}

/// Le righe oltre i 75 byte si spezzano (RFC 5545).
String _fold(String line) {
  final out = StringBuffer();
  var bytes = 0;
  for (final rune in line.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (bytes + size > 74) {
      out.write('\r\n ');
      bytes = 1;
    }
    out.write(char);
    bytes += size;
  }
  return out.toString();
}

/// Pagina di Google Calendar con l'evento già compilato. Contiene solo
/// titolo, data e luogo: il testo dell'email non si invia.
Uri googleCalendarUri(DetectedEvent e) {
  final (start, end) = _range(e);
  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': e.title,
    'dates': '$start/$end',
    if (e.location.isNotEmpty) 'location': e.location,
  });
}
