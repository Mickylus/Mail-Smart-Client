import 'package:flutter/material.dart';

import '../data/account_store.dart';
import 'desktop.dart';

/// Un'email indicata da una notifica. Senza [uid] vale tutta la Posta in
/// arrivo dell'account.
@immutable
class MailTarget {
  const MailTarget(this.accountId, {this.path = '', this.uid, this.key = ''});

  final String accountId;
  final String path;
  final int? uid;
  final String key;

  Map<String, dynamic> toJson() => {
    'account': accountId,
    'path': path,
    'uid': uid,
    'key': key,
  };

  factory MailTarget.fromJson(Map<String, dynamic> j) => MailTarget(
    j['account'] as String,
    path: j['path'] as String? ?? '',
    uid: j['uid'] as int?,
    key: j['key'] as String? ?? '',
  );
}

/// Porta all'email di una notifica: attiva l'account giusto e lascia la
/// destinazione in [ready], da dove la prende la schermata della posta.
///
/// Se sopra c'è una finestra di dialogo o si sta scrivendo un'email aspetta
/// che si chiuda, per non perdere ciò che è stato scritto.
class MailOpener extends NavigatorObserver {
  MailOpener(this.accounts);

  final AccountStore accounts;
  final ready = ValueNotifier<MailTarget?>(null);

  MailTarget? _waiting;
  final _blocking = <Route<dynamic>>{};

  void open(MailTarget target) {
    Desktop.instance.show();
    ready.value = null;
    _waiting = target;
    _tryOpen();
  }

  /// La destinazione per questo account, una volta sola.
  MailTarget? take(String accountId) {
    final target = ready.value;
    if (target == null || target.accountId != accountId) return null;
    ready.value = null;
    return target;
  }

  Future<void> _tryOpen() async {
    final target = _waiting;
    if (target == null || _blocking.isNotEmpty) return;
    _waiting = null;
    final account = accounts.accounts
        .where((a) => a.id == target.accountId)
        .firstOrNull;
    if (account == null) return;
    navigator?.popUntil((r) => r.isFirst);
    await accounts.setActive(account);
    ready.value = target;
  }

  static bool _blocks(Route<dynamic>? r) =>
      r is PopupRoute || (r is PageRoute && r.fullscreenDialog);

  void _gone(Route<dynamic>? route) {
    if (!_blocking.remove(route) || _waiting == null) return;
    // Il Navigator non si può usare mentre sta avvisando gli osservatori.
    Future.microtask(_tryOpen);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_blocks(route)) _blocking.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _gone(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _gone(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null && _blocks(newRoute)) _blocking.add(newRoute);
    _gone(oldRoute);
  }
}
