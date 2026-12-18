import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'date_classifier.dart';
import 'llama_classifier.dart';
import 'windows.dart';

final _qwen = AiModel(
  name: 'Qwen3.5 2B',
  fileName: 'Qwen3.5-2B-Q4_K_M.gguf',
  url: Uri.parse(
    'https://huggingface.co/unsloth/Qwen3.5-2B-GGUF/resolve/'
    'f6d5376be1edb4d416d56da11e5397a961aca8ae/Qwen3.5-2B-Q4_K_M.gguf',
  ),
  sha256: 'aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223',
  bytes: 1280835840,
);

/// Un modello da scaricare: versione fissa e impronta nota.
@immutable
class AiModel {
  const AiModel({
    required this.name,
    required this.fileName,
    required this.url,
    required this.sha256,
    required this.bytes,
  });

  final String name;
  final String fileName;
  final Uri url;
  final String sha256;
  final int bytes;
}

enum AiStatus { absent, downloading, verifying, ready, error }

/// IA locale: spenta finché non la si attiva dalle Impostazioni. Il modello
/// si scarica una volta sola e resta sul dispositivo.
class AiController extends ChangeNotifier {
  AiController({
    AiModel? model,
    Future<Directory> Function()? directory,
    bool? supported,
    DateClassifier? classifier,
  }) : model = model ?? _qwen,
       _directory = directory ?? _defaultDirectory,
       supported = supported ?? canRunModel() {
    this.classifier = classifier ?? LlamaClassifier(() => _modelPath!);
  }

  static AiController instance = AiController();

  static const _enabledKey = 'ai_enabled';
  static const _sinceKey = 'ai_enabled_since';
  static const _onArrivalKey = 'ai_on_arrival';
  static const _batteryKey = 'ai_on_battery';
  static const _pdfsKey = 'ai_read_pdfs';

  final AiModel model;
  final bool supported;
  final Future<Directory> Function() _directory;
  late final DateClassifier classifier;

  static Future<Directory> _defaultDirectory() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/models');

  bool _enabled = false;
  bool get enabled => _enabled;

  /// Da quando è attiva: le email precedenti si analizzano solo aprendole.
  DateTime? enabledSince;

  bool _onArrival = true;

  /// Vero: cerca gli eventi appena arriva un'email. Falso: solo quando la si
  /// apre.
  bool get onArrival => _onArrival;

  bool _runOnBattery = false;

  /// Vero: le nuove email si analizzano anche senza alimentatore.
  bool get runOnBattery => _runOnBattery;

  bool _readPdfs = false;

  /// Vero: gli eventi si cercano anche nei PDF allegati.
  bool get readPdfs => _readPdfs;

  AiStatus _status = AiStatus.absent;
  AiStatus get status => _status;

  /// Download, da 0 a 1.
  double get progress => (_received / model.bytes).clamp(0, 1);
  int _received = 0;

  bool get isReady => supported && _enabled && _status == AiStatus.ready;

  String? _modelPath;
  HttpClient? _http;
  Future<void>? _running;
  bool _cancelled = false;

  Future<File> _file([String suffix = '']) async =>
      File('${(await _directory()).path}/${model.fileName}$suffix');

  Future<void> load() async {
    if (!supported) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_enabledKey) ?? false;
      enabledSince = DateTime.tryParse(prefs.getString(_sinceKey) ?? '');
      _onArrival = prefs.getBool(_onArrivalKey) ?? true;
      _runOnBattery = prefs.getBool(_batteryKey) ?? false;
      _readPdfs = prefs.getBool(_pdfsKey) ?? false;
      // Il nome definitivo lo prende solo un file già verificato.
      final file = await _file();
      if (await file.exists()) {
        _modelPath = file.path;
        _status = AiStatus.ready;
      }
    } catch (e) {
      debugPrint('IA locale non disponibile: $e');
    }
    notifyListeners();
    // L'app era stata chiusa prima della fine del download.
    if (_enabled && _status == AiStatus.absent) unawaited(download());
  }

  /// Attivandola per la prima volta si scarica il modello.
  Future<void> setEnabled(bool value) async {
    if (!supported || value == _enabled) return;
    if (!value && _running != null) return cancel();
    _enabled = value;
    if (value) enabledSince = DateTime.now();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
    if (value) {
      await prefs.setString(_sinceKey, enabledSince!.toIso8601String());
      if (_status != AiStatus.ready) await download();
    } else {
      await classifier.release();
    }
  }

  Future<void> setOnArrival(bool value) async {
    if (value == _onArrival) return;
    _onArrival = value;
    // Le email arrivate nel frattempo non si analizzano tutte insieme.
    if (value) enabledSince = DateTime.now();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onArrivalKey, value);
    if (value) {
      await prefs.setString(_sinceKey, enabledSince!.toIso8601String());
    }
  }

  Future<void> setRunOnBattery(bool value) async {
    _runOnBattery = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_batteryKey, value);
  }

  Future<void> setReadPdfs(bool value) async {
    _readPdfs = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pdfsKey, value);
  }

  /// Scarica il modello, riprendendo un download interrotto.
  Future<void> download() =>
      _running ??= _download().whenComplete(() => _running = null);

  Future<void> _download() async {
    if (_status == AiStatus.ready) return;
    _cancelled = false;
    _setStatus(AiStatus.downloading);
    final http = _http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    IOSink? sink;
    try {
      final part = await _file('.part');
      await part.parent.create(recursive: true);
      _received = await part.exists() ? await part.length() : 0;
      if (_received < model.bytes) {
        final request = await http.getUrl(model.url);
        if (_received > 0) {
          request.headers.set(HttpHeaders.rangeHeader, 'bytes=$_received-');
        }
        final response = await request.close();
        if (response.statusCode == HttpStatus.ok) {
          _received = 0;
        } else if (response.statusCode != HttpStatus.partialContent) {
          throw HttpException('HTTP ${response.statusCode}');
        }
        sink = part.openWrite(
          mode: _received == 0 ? FileMode.write : FileMode.append,
        );
        var shown = progress;
        await sink.addStream(
          response.timeout(const Duration(seconds: 60)).map((chunk) {
            _received += chunk.length;
            if (progress - shown >= 0.005 || shown == 0) {
              shown = progress;
              notifyListeners();
            }
            return chunk;
          }),
        );
        await sink.close();
        sink = null;
      }
      if (_cancelled) return;
      _setStatus(AiStatus.verifying);
      final hash = await _hashOf(part.path);
      if (_cancelled) return;
      if (hash != model.sha256) {
        // Se è solo incompleto si può riprendere, altrimenti è da buttare.
        if (await part.length() >= model.bytes) await part.delete();
        throw const FormatException('modello incompleto o diverso');
      }
      final file = await part.rename((await _file()).path);
      _modelPath = file.path;
      _setStatus(AiStatus.ready);
    } catch (e) {
      if (_cancelled) return;
      debugPrint('Modello non scaricato: $e');
      _setStatus(AiStatus.error);
    } finally {
      try {
        await sink?.close();
      } catch (_) {}
      http.close(force: true);
      _http = null;
    }
  }

  /// Statico: un isolate non può ricevere il controller.
  static Future<String> _hashOf(String path) => Isolate.run(
    () async => '${await sha256.bind(File(path).openRead()).first}',
  );

  /// Ferma il download. Ciò che è già arrivato resta, per riprendere.
  Future<void> cancel() async {
    _cancelled = true;
    _http?.close(force: true);
    await _running;
    _setStatus(AiStatus.absent);
    await setEnabled(false);
  }

  /// Cancella il modello dal disco e spegne la funzione.
  Future<void> remove() async {
    await cancel();
    await classifier.release();
    _modelPath = null;
    _received = 0;
    for (final suffix in ['', '.part']) {
      final file = await _file(suffix);
      if (await file.exists()) await file.delete();
    }
  }

  void _setStatus(AiStatus value) {
    _status = value;
    notifyListeners();
  }
}
