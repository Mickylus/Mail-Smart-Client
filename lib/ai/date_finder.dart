import 'dart:math';

/// Una data futura trovata nel testo di un'email.
class FoundDate {
  const FoundDate(this.date, {required this.hasTime, required this.quote});

  /// Ora locale; mezzanotte se l'ora non è scritta ([hasTime] falso).
  final DateTime date;
  final bool hasTime;

  /// La frase dell'email da cui viene la data.
  final String quote;
}

/// Oltre questi limiti il resto dell'email si ignora.
const maxTextLength = 6000;
const maxDates = 5;

// Mesi e giorni si riconoscono dalle prime tre lettere: nelle due lingue
// non ci sono doppioni.
const _months = {
  'gen': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'mag': 5, 'giu': 6, //
  'lug': 7, 'ago': 8, 'set': 9, 'ott': 10, 'nov': 11, 'dic': 12,
  'jan': 1, 'may': 5, 'jun': 6, 'jul': 7, 'aug': 8, 'sep': 9, //
  'oct': 10, 'dec': 12,
};
const _weekdays = {
  'lun': 1, 'mar': 2, 'mer': 3, 'gio': 4, 'ven': 5, 'sab': 6, 'dom': 7, //
  'mon': 1, 'tue': 2, 'wed': 3, 'thu': 4, 'fri': 5, 'sat': 6, 'sun': 7,
};

const _month =
    '(gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|'
    'ottobre|novembre|dicembre|january|february|march|april|may|june|july|'
    'august|september|october|november|december|'
    r'(?:gen|feb|mar|apr|mag|giu|lug|ago|sett?|ott|nov|dic|jan|jun|jul|aug|'
    r'sept?|oct|dec)\b\.?)';
const _weekday =
    '(luned[iì]|marted[iì]|mercoled[iì]|gioved[iì]|venerd[iì]|sabato|domenica|'
    'monday|tuesday|wednesday|thursday|friday|saturday|sunday)';

RegExp _re(String s) => RegExp(s, caseSensitive: false);

final _iso = _re(r'(?<![\d/.-])(20\d\d)-(\d\d)-(\d\d)(?![\d/-])');
final _numeric = _re(
  r'(?<![\d/.-])(\d{1,2})([/.-])(\d{1,2})\2(20\d\d|\d\d)(?![\d/]|[.-]\d)',
);
final _dayMonth = _re(
  '(?:$_weekday,?\\s+)?(?<!\\d)(\\d{1,2})(?:°|st|nd|rd|th)?\\s+(?:of\\s+)?$_month(?:,?\\s+(20\\d\\d))?',
);
final _monthDay = _re(
  '(?:$_weekday,?\\s+)?\\b$_month\\s+(\\d{1,2})(?:st|nd|rd|th)?(?![\\d:])(?:,?\\s+(20\\d\\d))?',
);

/// "23/12" da solo è ambiguo: serve una parola che lo presenti come data.
final _shortNumeric = _re(
  '(?:$_weekday|\\b(?:il|entro|del|al|dal|giorno|data|scadenza|on|by))[:,]?\\s+'
  r'(\d{1,2})/(\d{1,2})(?![\d/])',
);
final _weekdayDay = _re('$_weekday\\s+(\\d{1,2})(?![\\d:/.]\\d|\\d)');
final _relative = _re(r'\b(oggi|domani|dopodomani|today|tomorrow)\b');
final _weekdayOnly = _re(
  '(\\b(?:ogni|tutti i|tutte le|every|last)\\s+)?$_weekday(\\s+scors[oa])?',
);

const _at =
    r'\b(?:alle|all|dalle|per le|verso le|entro le|ore|ora|orario|time|at|h)\b';
final _amPm = _re(r'\b(\d{1,2})(?:[:.](\d\d))?\s*([ap])\.?m\b');
final _colon = _re(r'(?<![\d:/])([01]?\d|2[0-3]):([0-5]\d)(?![\d/])');

/// Con il punto ("10.40") o senza minuti serve "alle", "ore"…: altrimenti
/// potrebbe essere un prezzo.
final _spoken = _re(
  '$_at[:.]?\\s*([01]?\\d|2[0-3])(?:\\.([0-5]\\d))?(?![\\d:/]|\\.\\d)'
  r"(\s+e\s+mezz[ao])?(\s+(?:di|del|della)\s+(?:pomeriggio|sera))?",
);

(int, int)? _timeIn(String s) {
  final m = _amPm.firstMatch(s);
  if (m != null) {
    final hour = int.parse(m[1]!);
    if (hour >= 1 && hour <= 12) {
      final pm = m[3]!.toLowerCase() == 'p';
      return (hour % 12 + (pm ? 12 : 0), int.parse(m[2] ?? '0'));
    }
  }
  final colon = _colon.firstMatch(s);
  if (colon != null) return (int.parse(colon[1]!), int.parse(colon[2]!));
  final spoken = _spoken.firstMatch(s);
  if (spoken == null) return null;
  var hour = int.parse(spoken[1]!);
  if (spoken[4] != null && hour < 12) hour += 12;
  return (hour, spoken[3] != null ? 30 : int.parse(spoken[2] ?? '0'));
}

int? _monthOf(String s) => _months[s.substring(0, 3).toLowerCase()];
int? _weekdayOf(String? s) =>
    s == null ? null : _weekdays[s.substring(0, 3).toLowerCase()];

/// Null se il giorno non esiste (31/02).
DateTime? _valid(int y, int m, int d) {
  final x = DateTime(y, m, d);
  return x.month == m && x.day == d ? x : null;
}

/// Trova le date da [sent] in poi scritte in [subject] e [body], in italiano
/// o in inglese. I conti (anno mancante, "lunedì prossimo") li fa qui il
/// codice: un modello piccolo li sbaglia.
List<FoundDate> findDates(String subject, String body, DateTime sent) {
  final today = DateTime(sent.year, sent.month, sent.day);
  final text = '$subject\n$body';
  final limited = text.substring(0, min(text.length, maxTextLength));

  /// Senza anno vale l'anno in corso, o il prossimo se la data è già passata
  /// da un pezzo. Il giorno della settimana, se c'è, toglie il dubbio.
  DateTime? infer(int month, int day, String? year, [int? weekday]) {
    if (year != null) {
      return _valid(
        int.parse(year) + (year.length == 2 ? 2000 : 0),
        month,
        day,
      );
    }
    final now = _valid(today.year, month, day);
    final next = _valid(today.year + 1, month, day);
    if (weekday != null) {
      if (now?.weekday == weekday) return now;
      if (next?.weekday == weekday) return next;
    }
    if (now == null) return next;
    return today.difference(now).inDays > 60 ? next : now;
  }

  final out = <FoundDate>[];
  for (final raw in limited.split(RegExp(r'(?<=[.!?])\s+|\n'))) {
    if (out.length >= maxDates) break;
    final quoted = raw.trimLeft().startsWith('>');
    final sentence = raw.replaceFirst(RegExp(r'^[>\s]+'), '').trim();
    if (sentence.isEmpty) continue;

    // Ciò che è già stato letto si copre con spazi: le posizioni restano.
    var rest = sentence;
    final hits = <(int, int, DateTime)>[];
    void take(RegExp re, DateTime? Function(RegExpMatch) toDate) {
      for (final m in re.allMatches(rest)) {
        final date = toDate(m);
        if (date != null) hits.add((m.start, m.end, date));
      }
      rest = rest.replaceAllMapped(re, (m) => ' ' * m[0]!.length);
    }

    take(
      _iso,
      (m) => _valid(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)),
    );
    take(_numeric, (m) => infer(int.parse(m[3]!), int.parse(m[1]!), m[4]));
    take(
      _dayMonth,
      (m) => infer(_monthOf(m[3]!)!, int.parse(m[2]!), m[4], _weekdayOf(m[1])),
    );
    take(
      _monthDay,
      (m) => infer(_monthOf(m[2]!)!, int.parse(m[3]!), m[4], _weekdayOf(m[1])),
    );
    take(
      _shortNumeric,
      (m) => infer(int.parse(m[3]!), int.parse(m[2]!), null, _weekdayOf(m[1])),
    );
    if (hits.isEmpty) {
      take(_weekdayDay, (m) {
        // "sabato 19": il primo mese in cui il 19 è sabato.
        for (var i = 0; i < 3; i++) {
          final x =
              _valid(today.year, today.month + i, int.parse(m[2]!)) ??
              _valid(today.year + 1, today.month + i - 12, int.parse(m[2]!));
          if (x != null &&
              !x.isBefore(today) &&
              x.weekday == _weekdayOf(m[1])) {
            return x;
          }
        }
        return null;
      });
    }
    // In una citazione "domani" è riferito a un'altra email.
    if (hits.isEmpty && !quoted) {
      take(_relative, (m) {
        final days = switch (m[1]!.toLowerCase()) {
          'oggi' || 'today' => 0,
          'dopodomani' => 2,
          _ => 1,
        };
        return DateTime(today.year, today.month, today.day + days);
      });
      if (hits.isEmpty) {
        take(_weekdayOnly, (m) {
          if (m[1] != null || m[3] != null) return null;
          final ahead = (_weekdayOf(m[2])! - today.weekday + 6) % 7 + 1;
          return DateTime(today.year, today.month, today.day + ahead);
        });
      }
    }

    // L'arrivo di un viaggio non è un secondo impegno.
    if (out.isNotEmpty && _arrival.hasMatch(sentence)) continue;

    hits.sort((a, b) => a.$1.compareTo(b.$1));
    for (var i = 0; i < hits.length && out.length < maxDates; i++) {
      final (_, end, date) = hits[i];
      if (date.isBefore(today)) continue;
      // Più date nella frase: l'ora è quella scritta dopo ciascuna.
      final time = _timeIn(
        hits.length == 1
            ? rest
            : rest.substring(
                end,
                i + 1 < hits.length ? hits[i + 1].$1 : rest.length,
              ),
      );
      final found = FoundDate(
        time == null
            ? date
            : DateTime(date.year, date.month, date.day, time.$1, time.$2),
        hasTime: time != null,
        quote: sentence.substring(0, min(sentence.length, 300)),
      );
      final same = out.indexWhere(
        (o) =>
            o.date == found.date ||
            (DateTime(o.date.year, o.date.month, o.date.day) == date &&
                (!o.hasTime || !found.hasTime)),
      );
      if (same < 0) {
        out.add(found);
      } else if (found.hasTime && !out[same].hasTime) {
        out[same] = found;
      }
    }
  }

  // Una sola data senza ora e una sola ora nel resto dell'email ("Ora: 10.40").
  if (out.length == 1 && !out.single.hasTime) {
    final times = {
      for (final line in limited.split('\n'))
        if (_spoken.hasMatch(line)) ?_timeIn(line),
    };
    if (times.length == 1) {
      final d = out.single.date;
      final (hour, minute) = times.single;
      return [
        FoundDate(
          DateTime(d.year, d.month, d.day, hour, minute),
          hasTime: true,
          quote: out.single.quote,
        ),
      ];
    }
  }
  return out;
}

final _arrival = _re(r'^(?:arrivo|arrival|arr\.)');
