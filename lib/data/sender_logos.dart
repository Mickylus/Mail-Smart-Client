import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpClient;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Logo di un mittente: SVG (BIMI) oppure immagine bitmap (icona del sito).
class SenderLogo {
  const SenderLogo({required this.bytes, required this.isSvg});
  final Uint8List bytes;
  final bool isSvg;
}

/// Trova il logo di un dominio con le stesse fonti che usa Gmail:
/// 1. BIMI: record DNS `default._bimi.<dominio>` con l'URL di un logo SVG
///    (letto tramite il DNS pubblico di Google, dns.google);
/// 2. l'icona del sito dal servizio favicon di Google;
/// 3. nessun logo -> l'interfaccia mostra le iniziali.
///
/// I risultati restano in memoria; i domini senza logo vengono ricordati
/// per non riprovare a ogni avvio.
class SenderLogos extends ChangeNotifier {
  SenderLogos._();

  static final instance = SenderLogos._();
  static const _prefsKey = 'show_sender_logos';
  static const _missingKey = 'logo_missing_domains';

  bool _enabled = true;
  bool get enabled => _enabled;

  final Map<String, Future<SenderLogo?>> _cache = {};

  /// Loghi già scaricati, leggibili in modo sincrono (niente sfarfallio).
  final Map<String, SenderLogo> _ready = {};
  Set<String> _missing = {};
  Timer? _saveMissing;
  static final _noLogo = Future<SenderLogo?>.value();
  HttpClient? _http;

  /// Provider di posta personale: il loro logo non dice chi è il mittente.
  static const _personalDomains = {
    'gmail.com',
    'googlemail.com',
    'outlook.com',
    'outlook.it',
    'hotmail.com',
    'hotmail.it',
    'live.com',
    'live.it',
    'msn.com',
    'yahoo.com',
    'yahoo.it',
    'ymail.com',
    'icloud.com',
    'me.com',
    'mac.com',
    'libero.it',
    'virgilio.it',
    'alice.it',
    'tin.it',
    'tim.it',
    'tiscali.it',
    'email.it',
    'inwind.it',
    'fastwebnet.it',
    'aol.com',
    'proton.me',
    'protonmail.com',
    'gmx.com',
    'gmx.it',
    'gmx.de',
    'pec.it',
    'legalmail.it',
    'aruba.it',
  };

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefsKey) ?? true;
      _missing = (prefs.getStringList(_missingKey) ?? []).toSet();
    } catch (_) {}
  }

  Future<void> setEnabled(bool value) async {
    if (value == _enabled) return;
    _enabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (_) {}
  }

  /// Dominio "principale" di un indirizzo: news.amazon.it -> amazon.it,
  /// mail.bbc.co.uk -> bbc.co.uk. Null per i provider personali.
  static String? brandDomain(String email) {
    final at = email.lastIndexOf('@');
    if (at < 0) return null;
    final host = email.substring(at + 1).toLowerCase().trim();
    final labels = host.split('.').where((l) => l.isNotEmpty).toList();
    if (labels.length < 2) return null;
    final secondLevel = {'co', 'com', 'org', 'net', 'gov', 'ac', 'edu', 'gob'};
    final take =
        labels.length >= 3 &&
            labels.last.length == 2 &&
            secondLevel.contains(labels[labels.length - 2])
        ? 3
        : 2;
    final domain = labels.sublist(labels.length - take).join('.');
    if (_personalDomains.contains(domain) || _personalDomains.contains(host)) {
      return null;
    }
    return domain;
  }

  Future<SenderLogo?> logoFor(String email) {
    if (!_enabled || kIsWeb) return _noLogo;
    final domain = brandDomain(email);
    if (domain == null || _missing.contains(domain)) return _noLogo;
    return _cache.putIfAbsent(domain, () => _find(domain));
  }

  /// Logo già in memoria per [email], senza attese; null se non c'è ancora.
  SenderLogo? cachedLogo(String email) {
    if (!_enabled || kIsWeb) return null;
    final domain = brandDomain(email);
    return domain == null ? null : _ready[domain];
  }

  Future<SenderLogo?> _find(String domain) async {
    try {
      final logo = await _bimi(domain) ?? await _favicon(domain);
      if (logo == null) {
        _rememberMissing(domain);
      } else {
        _ready[domain] = logo;
      }
      return logo;
    } catch (e) {
      debugPrint('Logo di $domain non disponibile: $e');
      return null;
    }
  }

  Future<SenderLogo?> _bimi(String domain) async {
    final dns = await _get(
      Uri.https('dns.google', '/resolve', {
        'name': 'default._bimi.$domain',
        'type': 'TXT',
      }),
    );
    if (dns == null) return null;
    final json = jsonDecode(utf8.decode(dns)) as Map<String, dynamic>;
    for (final answer in (json['Answer'] as List? ?? const [])) {
      final data =
          (answer as Map)['data']?.toString().replaceAll('"', '') ?? '';
      if (!data.toLowerCase().contains('v=bimi1')) continue;
      final match = RegExp(
        r'l=(https://[^;\s]+)',
        caseSensitive: false,
      ).firstMatch(data);
      if (match == null) continue;
      final svg = await _get(Uri.parse(match.group(1)!.trim()));
      if (svg != null &&
          utf8.decode(svg, allowMalformed: true).contains('<svg')) {
        return SenderLogo(bytes: svg, isSvg: true);
      }
    }
    return null;
  }

  Future<SenderLogo?> _favicon(String domain) async {
    // Risponde 404 quando Google non ha un'icona per il sito.
    final uri = Uri.https('t2.gstatic.com', '/faviconV2', {
      'client': 'SOCIAL',
      'type': 'FAVICON',
      'fallback_opts': 'TYPE,SIZE,URL',
      'url': 'https://$domain',
      'size': '128',
    });
    final bytes = await _get(uri);
    if (bytes == null || bytes.length < 200) return null;
    return SenderLogo(bytes: bytes, isSvg: false);
  }

  Future<Uint8List?> _get(Uri uri) async {
    final http = _http ??= (HttpClient()
      ..connectionTimeout = const Duration(seconds: 6)
      ..userAgent = 'MailSmart/0.1');
    try {
      final req = await http.getUrl(uri).timeout(const Duration(seconds: 8));
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        await res.drain<void>();
        return null;
      }
      final builder = BytesBuilder(copy: false);
      var total = 0;
      await for (final chunk in res.timeout(const Duration(seconds: 10))) {
        total += chunk.length;
        if (total > 512 * 1024) return null; // logo troppo grande: scartato
        builder.add(chunk);
      }
      return builder.takeBytes();
    } catch (_) {
      return null;
    }
  }

  /// Si salva una volta sola per gruppo di domini: ogni scrittura delle
  /// preferenze riscrive tutto il file e blocca l'interfaccia.
  void _rememberMissing(String domain) {
    _missing.add(domain);
    _saveMissing?.cancel();
    _saveMissing = Timer(const Duration(seconds: 3), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_missingKey, _missing.take(2000).toList());
      } catch (_) {}
    });
  }
}
