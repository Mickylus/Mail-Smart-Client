import '../l10n/l10n.dart';

/// Nomi di mesi e giorni nelle due lingue dell'app.
class _Names {
  const _Names(
    this.monthsShort,
    this.monthsLong,
    this.weekdaysShort,
    this.weekdaysLong,
  );
  final List<String> monthsShort;
  final List<String> monthsLong;
  final List<String> weekdaysShort;
  final List<String> weekdaysLong;
}

const _it = _Names(
  [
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
  ],
  [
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
  ],
  ['lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom'],
  [
    'lunedì',
    'martedì',
    'mercoledì',
    'giovedì',
    'venerdì',
    'sabato',
    'domenica',
  ],
);

const _en = _Names(
  [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ],
  [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ],
  ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ],
);

bool get _isIt => LocaleController.instance.resolved.languageCode == 'it';
_Names get _n => _isIt ? _it : _en;

String _two(int n) => n.toString().padLeft(2, '0');

/// 09:30
String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// Data compatta per la lista: "14:05", "Ieri" / "Yesterday", "22 nov" / "Nov 22".
String formatEmailDate(DateTime d) {
  final local = d.toLocal();
  final now = DateTime.now();
  final diff = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(local.year, local.month, local.day)).inDays;
  if (diff == 0) return formatTime(local);
  if (diff == 1) return tr.yesterday;
  final month = _n.monthsShort[local.month - 1];
  final dayMonth = _isIt ? '${local.day} $month' : '$month ${local.day}';
  return local.year == now.year ? dayMonth : '$dayMonth ${local.year}';
}

/// "venerdì 28 novembre" / "Friday, November 28"
String formatDayLong(DateTime d) {
  final l = d.toLocal();
  final wd = _n.weekdaysLong[l.weekday - 1];
  final m = _n.monthsLong[l.month - 1];
  return _isIt ? '$wd ${l.day} $m' : '$wd, $m ${l.day}';
}

/// "ven 28 nov" / "Fri, Nov 28"
String formatDayShort(DateTime d) {
  final l = d.toLocal();
  final wd = _n.weekdaysShort[l.weekday - 1];
  final m = _n.monthsShort[l.month - 1];
  return _isIt ? '$wd ${l.day} $m' : '$wd, $m ${l.day}';
}

/// "248 KB"
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  if (bytes < 1024 * 1024 * 1024) {
    // Da 100 MB in su il decimale non dice nulla e occupa spazio.
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(mb < 100 ? 1 : 0)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}
