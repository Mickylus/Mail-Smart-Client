import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart' show MimeMessage;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications_windows/flutter_local_notifications_windows.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai/detected_event.dart';
import '../data/account_store.dart';
import '../l10n/l10n.dart';
import '../utils/format.dart';
import 'desktop.dart';
import 'mail_opener.dart';

/// Una notifica di sistema. [target] è ciò che si apre con un clic.
typedef Toast = ({String title, String body, String from, MailTarget? target});

/// Notifiche di nuove email ed eventi trovati, con i due interruttori delle
/// Impostazioni.
class Notifier extends ChangeNotifier {
  Notifier({
    Future<void> Function(Toast toast)? show,
    Future<bool> Function()? isForeground,
    this.groupFor = const Duration(seconds: 2),
  }) : _show = show ?? WindowsToasts.instance.show,
       _isForeground = isForeground ?? (() => Desktop.instance.isForeground());

  static Notifier instance = Notifier();

  static const _mailKey = 'notify_mail';
  static const _eventsKey = 'notify_events';

  /// Oltre questo numero di email insieme, una sola notifica riassuntiva.
  static const maxSingle = 3;

  final Future<void> Function(Toast toast) _show;
  final Future<bool> Function() _isForeground;

  /// Quanto aspettare altre email prima di avvisare.
  final Duration groupFor;

  bool _mail = true, _events = true;
  bool get mailEnabled => _mail;
  bool get eventsEnabled => _events;

  final _pending =
      <({AccountConfig account, MimeMessage message, String path})>[];
  Timer? _timer;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _mail = prefs.getBool(_mailKey) ?? true;
      _events = prefs.getBool(_eventsKey) ?? true;
    } catch (_) {}
  }

  Future<void> setMailEnabled(bool value) {
    _mail = value;
    return _save(_mailKey, value);
  }

  Future<void> setEventsEnabled(bool value) {
    _events = value;
    return _save(_eventsKey, value);
  }

  Future<void> _save(String key, bool value) async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  void mailArrived(AccountConfig account, MimeMessage message, String path) {
    if (!_mail) return;
    _pending.add((account: account, message: message, path: path));
    if (!(_timer?.isActive ?? false)) _timer = Timer(groupFor, _flush);
  }

  Future<void> _flush() async {
    final list = _pending.toList();
    _pending.clear();
    // Con l'app davanti le email si vedono già arrivare nell'elenco.
    if (!_mail || await _isForeground()) return;
    if (list.length > maxSingle) {
      final senders = {for (final p in list) _sender(p.message)};
      final ids = {for (final p in list) p.account.id};
      return _try((
        title: tr.notifyManyMails(list.length),
        body: [...senders.take(3), if (senders.length > 3) '…'].join(', '),
        from: ids.length == 1 ? list.first.account.email : '',
        target: MailTarget(list.last.account.id),
      ));
    }
    for (final (:account, :message, :path) in list) {
      final subject = message.decodeSubject()?.trim() ?? '';
      await _try((
        title: _sender(message),
        body: subject.isEmpty ? tr.noSubject : subject,
        from: account.email,
        target: MailTarget(
          account.id,
          path: path,
          uid: message.uid,
          key: messageKey(message, path),
        ),
      ));
    }
  }

  /// Gli eventi sono di una stessa email.
  Future<void> eventsFound(
    AccountConfig account,
    List<DetectedEvent> events,
  ) async {
    if (!_events || events.isEmpty) return;
    final e = events.first;
    final day = formatDayShort(e.start);
    final when = e.hasTime ? '$day, ${formatTime(e.start)}' : day;
    await _try((
      title: e.isDeadline
          ? tr.notifyDeadline(e.title)
          : tr.notifyEvent(e.title),
      body: events.length == 1
          ? when
          : '$when · ${tr.notifyMoreEvents(events.length - 1)}',
      from: account.email,
      target: MailTarget(
        account.id,
        path: e.mailboxPath,
        uid: e.uid,
        key: e.messageKey,
      ),
    ));
  }

  /// La prima volta che la X nasconde la finestra.
  Future<void> stillRunning() => _try((
    title: tr.notifyStillRunning,
    body: tr.notifyStillRunningBody,
    from: '',
    target: null,
  ));

  /// Nuova versione dell'app: se è in primo piano c'è già la striscia.
  Future<void> updateFound(String version) async {
    if (await _isForeground()) return;
    await _try((
      title: tr.notifyUpdate(version),
      body: tr.notifyUpdateBody,
      from: '',
      target: null,
    ));
  }

  Future<void> _try(Toast toast) async {
    try {
      await _show(toast);
    } catch (e) {
      debugPrint('Notifica non mostrata: $e');
    }
  }

  static String _sender(MimeMessage m) {
    final from = m.from?.firstOrNull;
    final name = from?.personalName?.trim() ?? '';
    return name.isEmpty ? from?.email ?? tr.unknownSender : name;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Notifiche di Windows.
class WindowsToasts {
  WindowsToasts._();
  static final instance = WindowsToasts._();

  /// Ripetuti in installer/mail_smart.iss, che li cancella dal registro.
  static const _appId = 'Mickylus.MailSmart';
  static const _guid = '7d0b1c52-5a0e-4c55-9b0c-2f6f4b8a91e3';

  final _plugin = FlutterLocalNotificationsWindows();
  bool _ready = false;
  int _id = DateTime.now().millisecondsSinceEpoch ~/ 1000 % 1000000;

  /// [onClick] riceve null se la notifica non porta a un'email.
  Future<void> init(void Function(MailTarget? target) onClick) async {
    if (!Platform.isWindows) return;
    void clicked(String? payload) {
      MailTarget? target;
      try {
        if (payload != null && payload.isNotEmpty) {
          target = MailTarget.fromJson(
            jsonDecode(payload) as Map<String, dynamic>,
          );
        }
      } catch (e) {
        debugPrint('Notifica non riconosciuta: $e');
      }
      onClick(target);
    }

    try {
      final exe = File(Platform.resolvedExecutable).parent.path;
      _ready = await _plugin.initialize(
        settings: WindowsInitializationSettings(
          appName: 'Mail Smart',
          appUserModelId: _appId,
          guid: _guid,
          iconPath: '$exe\\data\\app_icon.ico',
          groupName: 'mail',
        ),
        onDidReceiveNotificationResponse: (r) => clicked(r.payload),
      );
      // Il clic su una vecchia notifica riapre l'app chiusa: in quel caso
      // arriva comunque a onDidReceiveNotificationResponse.
    } catch (e) {
      debugPrint('Notifiche non disponibili: $e');
    }
  }

  Future<void> show(Toast toast) async {
    if (!_ready) return;
    await _plugin.show(
      id: _id++,
      title: _clean(toast.title),
      body: _clean(toast.body),
      payload: toast.target == null ? '' : jsonEncode(toast.target!.toJson()),
      notificationDetails: WindowsNotificationDetails(
        subtitle: toast.from.isEmpty ? null : _clean(toast.from),
      ),
    );
  }

  /// I caratteri di controllo renderebbero la notifica un XML non valido. Le
  /// parentesi graffe servono a Windows per i segnaposto.
  static String _clean(String s) {
    final text = s
        .replaceAll(RegExp(r'[\u0000-\u001F￾￿]+'), ' ')
        .replaceAll('{', '(')
        .replaceAll('}', ')');
    return text.length > 200 ? '${text.substring(0, 200)}…' : text;
  }
}
