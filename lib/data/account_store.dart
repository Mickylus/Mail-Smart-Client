import 'dart:convert';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai/event_store.dart';

/// Impostazioni di un account IMAP/SMTP. La password non sta qui:
/// è salvata a parte nel portachiavi del sistema (vedi [AccountStore]).
@immutable
class AccountConfig {
  const AccountConfig({
    required this.email,
    required this.displayName,
    required this.loginName,
    required this.imapHost,
    required this.imapPort,
    required this.imapSecurity,
    required this.smtpHost,
    required this.smtpPort,
    required this.smtpSecurity,
  });

  final String email;

  /// Nome mostrato ai destinatari ("Mario Rossi").
  final String displayName;

  /// Nome utente per il login (di solito coincide con l'email).
  final String loginName;

  final String imapHost;
  final int imapPort;
  final SocketType imapSecurity;
  final String smtpHost;
  final int smtpPort;
  final SocketType smtpSecurity;

  String get id => email.toLowerCase();

  MailAddress get address => MailAddress(displayName, email);

  MailAccount toMailAccount(String password) => MailAccount.fromManualSettings(
    name: email,
    email: email,
    userName: displayName,
    loginName: loginName,
    password: password,
    incomingHost: imapHost,
    incomingPort: imapPort,
    incomingSocketType: imapSecurity,
    outgoingHost: smtpHost,
    outgoingPort: smtpPort,
    outgoingSocketType: smtpSecurity,
    outgoingClientDomain: email.contains('@')
        ? email.split('@').last
        : 'localhost',
  );

  AccountConfig copyWith({String? displayName}) => AccountConfig(
    email: email,
    displayName: displayName ?? this.displayName,
    loginName: loginName,
    imapHost: imapHost,
    imapPort: imapPort,
    imapSecurity: imapSecurity,
    smtpHost: smtpHost,
    smtpPort: smtpPort,
    smtpSecurity: smtpSecurity,
  );

  Map<String, dynamic> toJson() => {
    'email': email,
    'displayName': displayName,
    'loginName': loginName,
    'imapHost': imapHost,
    'imapPort': imapPort,
    'imapSecurity': imapSecurity.name,
    'smtpHost': smtpHost,
    'smtpPort': smtpPort,
    'smtpSecurity': smtpSecurity.name,
  };

  factory AccountConfig.fromJson(Map<String, dynamic> j) {
    SocketType sec(Object? v) => SocketType.values.firstWhere(
      (s) => s.name == v,
      orElse: () => SocketType.ssl,
    );
    return AccountConfig(
      email: j['email'] as String,
      displayName: j['displayName'] as String? ?? '',
      loginName: j['loginName'] as String? ?? j['email'] as String,
      imapHost: j['imapHost'] as String,
      imapPort: j['imapPort'] as int? ?? 993,
      imapSecurity: sec(j['imapSecurity']),
      smtpHost: j['smtpHost'] as String,
      smtpPort: j['smtpPort'] as int? ?? 465,
      smtpSecurity: sec(j['smtpSecurity']),
    );
  }
}

/// Server trovati automaticamente per un indirizzo email.
class DiscoveredServers {
  const DiscoveredServers({
    required this.imapHost,
    required this.imapPort,
    required this.imapSecurity,
    required this.smtpHost,
    required this.smtpPort,
    required this.smtpSecurity,
  });

  final String imapHost;
  final int imapPort;
  final SocketType imapSecurity;
  final String smtpHost;
  final int smtpPort;
  final SocketType smtpSecurity;
}

/// Elenco degli account configurati e account attivo.
///
/// Le impostazioni sono in SharedPreferences, le password in
/// flutter_secure_storage (Portachiavi / Credential Manager / Keystore).
class AccountStore extends ChangeNotifier {
  AccountStore({FlutterSecureStorage? secureStorage})
    : _secure = secureStorage ?? const FlutterSecureStorage();

  static const _accountsKey = 'accounts';
  static const _activeKey = 'active_account';

  final FlutterSecureStorage _secure;
  final List<AccountConfig> _accounts = [];
  String? _activeId;
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<AccountConfig> get accounts => List.unmodifiable(_accounts);
  bool get hasAccounts => _accounts.isNotEmpty;

  AccountConfig? get active {
    for (final a in _accounts) {
      if (a.id == _activeId) return a;
    }
    return _accounts.isEmpty ? null : _accounts.first;
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_accountsKey);
      if (raw != null) {
        final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
        _accounts
          ..clear()
          ..addAll(list.map(AccountConfig.fromJson));
      }
      _activeId = prefs.getString(_activeKey);
    } catch (e) {
      debugPrint('Impossibile leggere gli account: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<String?> passwordFor(AccountConfig account) =>
      _secure.read(key: _pwdKey(account));

  /// Aggiunge (o sostituisce) un account e lo rende attivo.
  Future<void> save(AccountConfig account, String password) async {
    await _secure.write(key: _pwdKey(account), value: password);
    _accounts.removeWhere((a) => a.id == account.id);
    _accounts.add(account);
    _activeId = account.id;
    await _persist();
    notifyListeners();
  }

  Future<void> remove(AccountConfig account) async {
    await _secure.delete(key: _pwdKey(account));
    _accounts.removeWhere((a) => a.id == account.id);
    if (_activeId == account.id) {
      _activeId = _accounts.isEmpty ? null : _accounts.first.id;
    }
    await _persist();
    await EventStore.clear(account.id);
    notifyListeners();
  }

  Future<void> setActive(AccountConfig account) async {
    if (account.id == active?.id) return;
    _activeId = account.id;
    await _persist();
    notifyListeners();
  }

  String _pwdKey(AccountConfig a) => 'pwd_${a.id}';

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _accountsKey,
      jsonEncode(_accounts.map((a) => a.toJson()).toList()),
    );
    if (_activeId == null) {
      await prefs.remove(_activeKey);
    } else {
      await prefs.setString(_activeKey, _activeId!);
    }
  }
}

/// Cerca i server IMAP/SMTP del provider (autoconfig, DNS, database Mozilla).
Future<DiscoveredServers?> discoverServers(String email) async {
  final config = await Discover.discover(email, forceSslConnection: true);
  final imap = config?.preferredIncomingImapServer;
  final smtp = config?.preferredOutgoingSmtpServer;
  if (imap == null || smtp == null) return null;
  return DiscoveredServers(
    imapHost: imap.hostname,
    imapPort: imap.port,
    imapSecurity: imap.socketType,
    smtpHost: smtp.hostname,
    smtpPort: smtp.port,
    smtpSecurity: smtp.socketType,
  );
}
