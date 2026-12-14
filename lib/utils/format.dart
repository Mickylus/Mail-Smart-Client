const _monthsShort = [
  'gen',
  'feb',
  'mar',
  'apr',
  'mag',
  'giu',
  'lug',
  'ago',
  'set',
  'ott',
  'nov',
  'dic',
];

const _monthsLong = [
  'gennaio',
  'febbraio',
  'marzo',
  'aprile',
  'maggio',
  'giugno',
  'luglio',
  'agosto',
  'settembre',
  'ottobre',
  'novembre',
  'dicembre',
];

const _weekdaysLong = [
  'lunedì',
  'martedì',
  'mercoledì',
  'giovedì',
  'venerdì',
  'sabato',
  'domenica',
];

const _weekdaysShort = ['lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom'];

String _two(int n) => n.toString().padLeft(2, '0');

/// 09:30
String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// Data compatta per la lista email: "14:05", "Ieri", "22 nov".
String formatEmailDate(DateTime d) {
  final now = DateTime.now();
  final diff = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return formatTime(d);
  if (diff == 1) return 'Ieri';
  return '${d.day} ${_monthsShort[d.month - 1]}';
}

/// "venerdì 28 novembre"
String formatDayLong(DateTime d) =>
    '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_monthsLong[d.month - 1]}';

/// "ven 28 nov"
String formatDayShort(DateTime d) =>
    '${_weekdaysShort[d.weekday - 1]} ${d.day} ${_monthsShort[d.month - 1]}';

/// "VEN"
String weekdayShort(DateTime d) => _weekdaysShort[d.weekday - 1].toUpperCase();

/// "NOV"
String monthShort(DateTime d) => _monthsShort[d.month - 1].toUpperCase();

/// "248 KB"
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
