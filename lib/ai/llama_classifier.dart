import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:llamadart/llamadart.dart';

import 'date_classifier.dart';
import 'date_finder.dart';

/// Classificatore che usa un modello GGUF sul dispositivo (llama.cpp).
/// È l'unico punto dell'app che conosce `llamadart`, che esegue il modello
/// in un isolate separato.
class LlamaClassifier implements DateClassifier {
  LlamaClassifier(this._modelPath);

  final String Function() _modelPath;

  /// Il modello occupa circa 2 GB di memoria: dopo un po' si scarica.
  static const _idle = Duration(minutes: 2);

  static const _contextSize = 4096;

  LlamaEngine? _engine;
  Timer? _idleTimer;

  /// Una richiesta alla volta; anche il rilascio aspetta il suo turno.
  Future<void> _last = Future.value();

  Future<T> _exclusive<T>(Future<T> Function() action) {
    final result = _last.then((_) => action());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  @override
  Future<List<DateLabel>> classify({
    required String subject,
    required String body,
    required List<FoundDate> dates,
  }) => _exclusive(() async {
    _idleTimer?.cancel();
    try {
      final engine = _engine ??= await LlamaEngine.load(
        LlamaModel(ModelSource.path(_modelPath())),
        params: LlamaCppModelParams(
          contextSize: _contextSize,
          device: ComputeDevice.cpu,
          gpuLayers: 0,
          // Metà dei processori: il resto del computer deve restare fluido.
          numberOfThreads: max(1, min(6, Platform.numberOfProcessors ~/ 2)),
        ),
      );
      final maxTokens = 80 * dates.length + 40;
      final prompt = await _fit(
        engine,
        _contextSize - maxTokens - 256,
        body,
        (body) => _prompt(subject, body, dates),
      );
      return await engine.createStructuredJson(
        [LlamaChatMessage.fromText(role: LlamaChatRole.user, text: prompt)],
        output: LlamaStructuredOutput.jsonSchema(
          schema: _schema(dates.length),
          decoder: (json) => [
            for (var i = 1; i <= dates.length; i++)
              (
                kind: DateKind.values.byName(
                  (json['$i'] as Map)['kind'] as String,
                ),
                title: ((json['$i'] as Map)['title'] as String).trim(),
              ),
          ],
        ),
        params: GenerationParams(maxTokens: maxTokens, temp: 0),
        enableThinking: false,
      );
    } finally {
      _idleTimer = Timer(_idle, release);
    }
  });

  @override
  Future<void> release() => _exclusive(() async {
    _idleTimer?.cancel();
    final engine = _engine;
    _engine = null;
    await engine?.dispose();
  });

  /// Accorcia [body] finché la richiesta sta in [limit] token. Ogni cifra è un
  /// token: una bolletta ne occupa molti più di una lettera.
  static Future<String> _fit(
    LlamaEngine engine,
    int limit,
    String body,
    String Function(String body) build,
  ) async {
    var text = body;
    while (true) {
      final prompt = build(text);
      final count = await engine.getTokenCount(prompt);
      if (count <= limit || text.isEmpty) return prompt;
      text = text.substring(0, text.length * limit * 9 ~/ (count * 10));
    }
  }

  static String _prompt(String subject, String body, List<FoundDate> dates) {
    final list = [
      for (final (i, d) in dates.indexed)
        '${i + 1}. ${d.date.toIso8601String().substring(0, d.hasTime ? 16 : 10).replaceFirst('T', ' ')}'
            ' - "${d.quote}"',
    ].join('\n');
    return 'In questa email sono state trovate delle date future. Per ognuna scegli "kind":\n'
        '- "appointment": appuntamento, riunione, viaggio, evento a cui partecipare\n'
        '- "deadline": scadenza, pagamento, consegna\n'
        '- "cancelled": appuntamento annullato o spostato ad altra data\n'
        '- "other": la data non è un impegno\n'
        'e scrivi "title": un titolo breve e concreto, nella lingua dell\'email.\n\n'
        'Oggetto: $subject\nTesto:\n$body\n\nDate trovate:\n$list';
  }

  static Map<String, dynamic> _schema(int count) => {
    'type': 'object',
    'properties': {
      for (var i = 1; i <= count; i++)
        '$i': {
          'type': 'object',
          'properties': {
            'kind': {
              'type': 'string',
              'enum': [for (final k in DateKind.values) k.name],
            },
            'title': {'type': 'string', 'maxLength': 60},
          },
          'required': ['kind', 'title'],
          'additionalProperties': false,
        },
    },
    'required': [for (var i = 1; i <= count; i++) '$i'],
    'additionalProperties': false,
  };
}
