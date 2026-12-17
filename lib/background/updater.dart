import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show AppExitType;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mail_service.dart';

/// Una versione pubblicata su GitHub, più recente di quella in uso.
@immutable
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.page,
    required this.installer,
    required this.sha256,
  });

  final String version;

  /// Pagina della release, con le novità.
  final Uri page;
  final Uri installer;
  final String sha256;
}

enum UpdateStatus { idle, checking, downloading, failed }

/// Cerca nuove versioni su GitHub Releases e, se l'utente accetta, scarica
/// l'installer, lo verifica e lo avvia. Da solo non installa nulla.
class Updater extends ChangeNotifier {
  Updater({
    Uri? latest,
    Future<Directory> Function()? directory,
    Future<void> Function(String installer)? launch,
    Future<void> Function()? quit,
    bool? installed,
  }) : _latest = latest ?? Uri.parse(_latestUrl),
       _directory = directory ?? getTemporaryDirectory,
       _launch = launch ?? _startInstaller,
       _quit = quit ?? _exit,
       canInstall = installed ?? _hasUninstaller();

  static Updater instance = Updater();

  static const _latestUrl =
      'https://api.github.com/repos/Mickylus/Mail-Smart-Client/releases/latest';
  static const _installerName = 'MailSmart-Setup.exe';
  static const _enabledKey = 'update_check';
  static const _notifiedKey = 'update_notified';
  static const _every = Duration(hours: 24);

  final Uri _latest;
  final Future<Directory> Function() _directory;
  final Future<void> Function(String installer) _launch;
  final Future<void> Function() _quit;

  /// Falso per la versione portatile: lì si apre la pagina da cui scaricarla.
  final bool canInstall;

  /// Versione in uso; vuota se non si conosce.
  String current = '';

  bool _enabled = true;
  bool get enabled => _enabled;

  UpdateStatus _status = UpdateStatus.idle;
  UpdateStatus get status => _status;

  /// Da 0 a 1, durante il download.
  double progress = 0;

  AppUpdate? _available;
  AppUpdate? get available => _available;

  String? _dismissed;

  /// Da proporre all'utente: null dopo "Più tardi", fino al prossimo avvio.
  AppUpdate? get proposed =>
      _available?.version == _dismissed ? null : _available;

  /// Chiamata una volta sola per ogni nuova versione.
  ValueChanged<AppUpdate>? onFound;

  Timer? _timer;

  static bool _hasUninstaller() =>
      File('${File(Platform.resolvedExecutable).parent.path}/unins000.exe')
          .existsSync();

  Future<void> start(
    String version, {
    Duration after = const Duration(seconds: 20),
  }) async {
    // "1.2.0+34": dopo il + c'è solo il numero di build.
    current = version.split('+').first;
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_enabledKey) ?? true;
    notifyListeners();
    _timer = Timer(after, () {
      _automatic();
      _timer = Timer.periodic(_every, (_) => _automatic());
    });
  }

  void _automatic() {
    if (_enabled) unawaited(check());
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
  }

  void dismiss() {
    _dismissed = _available?.version;
    if (_status == UpdateStatus.failed) _status = UpdateStatus.idle;
    notifyListeners();
  }

  /// Vero se [a] è più recente di [b] ("1.10.0" viene dopo "1.9.2").
  static bool isNewer(String a, String b) {
    final x = _numbers(a), y = _numbers(b);
    if (x == null || y == null) return false;
    for (var i = 0; i < 3; i++) {
      if (x[i] != y[i]) return x[i] > y[i];
    }
    return false;
  }

  static List<int>? _numbers(String v) {
    final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)$').firstMatch(v);
    return m == null ? null : [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
  }

  /// Falso se non è stato possibile controllare.
  Future<bool> check() async {
    if (_status == UpdateStatus.checking ||
        _status == UpdateStatus.downloading) {
      return true;
    }
    _set(UpdateStatus.checking);
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await http.getUrl(_latest);
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'MailSmart')
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final json = jsonDecode(
        await response
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 20)),
      );
      _available = _parse(json as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Controllo aggiornamenti non riuscito: $e');
      return false;
    } finally {
      http.close(force: true);
      _set(UpdateStatus.idle);
    }
    final found = _available;
    if (found != null) await _announce(found);
    return true;
  }

  Future<void> _announce(AppUpdate update) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_notifiedKey) == update.version) return;
    await prefs.setString(_notifiedKey, update.version);
    onFound?.call(update);
  }

  AppUpdate? _parse(Map<String, dynamic> j) {
    final tag = j['tag_name'] as String;
    if (!isNewer(tag, current)) return null;
    final asset = (j['assets'] as List)
        .cast<Map<String, dynamic>>()
        .where((a) => a['name'] == _installerName)
        .firstOrNull;
    final digest = asset?['digest'] as String? ?? '';
    // Una release ancora senza installer o impronta non si propone.
    if (!digest.startsWith('sha256:')) return null;
    return AppUpdate(
      version: tag.replaceFirst('v', ''),
      page: Uri.parse(j['html_url'] as String),
      installer: Uri.parse(asset!['browser_download_url'] as String),
      sha256: digest.substring('sha256:'.length),
    );
  }

  /// Scarica e avvia l'installer, poi chiude l'app. L'installer la riapre.
  Future<void> install() async {
    final update = _available;
    if (update == null || _status == UpdateStatus.downloading) return;
    progress = 0;
    _set(UpdateStatus.downloading);
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final dir = Directory('${(await _directory()).path}/mail_smart_update');
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      final file = File('${dir.path}/$_installerName');
      final response = await (await http.getUrl(update.installer)).close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      var received = 0;
      final total = response.contentLength;
      await response
          .timeout(const Duration(seconds: 60))
          .map((chunk) {
            received += chunk.length;
            final now = total > 0 ? received / total : 0.0;
            if (now - progress >= 0.01) {
              progress = now;
              notifyListeners();
            }
            return chunk;
          })
          .pipe(file.openWrite());
      final hash = await sha256.bind(file.openRead()).first;
      if ('$hash' != update.sha256) {
        throw const FormatException('installer diverso da quello pubblicato');
      }
      // Se un invio fallisce si resta aperti: la bozza torna visibile.
      await Future.wait(MailService.pendingSends.toList());
      await _launch(file.path);
    } catch (e) {
      debugPrint('Aggiornamento non riuscito: $e');
      _set(UpdateStatus.failed);
      return;
    } finally {
      http.close(force: true);
    }
    await _quit();
  }

  static Future<void> _startInstaller(String installer) => Process.start(
    installer.replaceAll('/', r'\'),
    // "relaunch" è letto da installer/mail_smart.iss.
    ['/SILENT', '/NORESTART', '/relaunch=1'],
    mode: ProcessStartMode.detached,
  );

  static Future<void> _exit() =>
      ServicesBinding.instance.exitApplication(AppExitType.required);

  void _set(UpdateStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
