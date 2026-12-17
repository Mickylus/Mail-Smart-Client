import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/ai_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final content = Uint8List.fromList([
    for (var i = 0; i < 300000; i++) i % 251,
  ]);
  late Directory dir;
  late HttpServer server;
  final ranges = <String?>[];

  /// Dopo quanti byte il server chiude la connessione; null = mai.
  int? cutAfter;

  /// Se vero, invia metà file e poi resta in attesa.
  var stall = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = await Directory.systemTemp.createTemp('ai_test');
    ranges.clear();
    cutAfter = null;
    stall = false;
    server = await HttpServer.bind('localhost', 0);
    server.listen((r) async {
      final range = r.headers.value('range');
      ranges.add(range);
      final from = range == null
          ? 0
          : int.parse(RegExp(r'\d+').firstMatch(range)![0]!);
      final rest = content.sublist(from);
      r.response
        ..statusCode = from > 0 ? 206 : 200
        ..contentLength = rest.length;
      try {
        if (cutAfter != null || stall) {
          final socket = await r.response.detachSocket();
          socket.add(rest.sublist(0, cutAfter ?? rest.length ~/ 2));
          await socket.flush();
          if (!stall) socket.destroy();
          return;
        }
        r.response.add(rest);
        await r.response.close();
      } catch (_) {}
    });
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  AiController controller({String? hash}) => AiController(
    model: AiModel(
      name: 'Prova',
      fileName: 'prova.gguf',
      url: Uri.parse('http://localhost:${server.port}/prova.gguf'),
      sha256: hash ?? '${sha256.convert(content)}',
      bytes: content.length,
    ),
    directory: () async => dir,
    supported: true,
  );
  File file(String name) => File('${dir.path}/$name');

  test('spenta all\'inizio; attivandola scarica e verifica', () async {
    final ai = controller();
    await ai.load();
    expect((ai.enabled, ai.status), (false, AiStatus.absent));
    await ai.setEnabled(true);
    expect((ai.status, ai.isReady), (AiStatus.ready, true));
    expect(await file('prova.gguf').readAsBytes(), content);

    // Al riavvio il modello c'è già.
    final again = controller();
    await again.load();
    expect(again.isReady, isTrue);
    expect(again.enabledSince, isNotNull);
    expect(ranges, hasLength(1));
  });

  test('un download interrotto riprende da dove era arrivato', () async {
    cutAfter = 100000;
    final ai = controller();
    await ai.setEnabled(true);
    expect((ai.status, ai.isReady), (AiStatus.error, false));

    cutAfter = null;
    final got = await file('prova.gguf.part').length();
    expect(got, greaterThan(0));
    await ai.download();
    expect(ai.status, AiStatus.ready);
    expect(ranges.last, 'bytes=$got-');
    expect(await file('prova.gguf').readAsBytes(), content);
  });

  test('file diverso da quello atteso: scartato', () async {
    final ai = controller(hash: 'a' * 64);
    await ai.setEnabled(true);
    expect((ai.status, ai.isReady), (AiStatus.error, false));
    expect(dir.listSync(), isEmpty);
  });

  test('annullare ferma il download e spegne la funzione', () async {
    stall = true;
    final ai = controller();
    final done = ai.setEnabled(true);
    while (ai.progress == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await ai.cancel();
    await done;
    expect((ai.enabled, ai.status), (false, AiStatus.absent));
  });

  test('app chiusa durante il download: al riavvio riprende', () async {
    SharedPreferences.setMockInitialValues({'ai_enabled': true});
    await file('prova.gguf.part').writeAsBytes(content.sublist(0, 1000));
    final ai = controller();
    await ai.load();
    expect(ai.status, AiStatus.downloading);
    await ai.download();
    expect(ranges, ['bytes=1000-']);
    expect(ai.isReady, isTrue);
  });

  test('spegnere l\'interruttore ferma il download', () async {
    stall = true;
    final ai = controller();
    final done = ai.setEnabled(true);
    while (ai.progress == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await ai.setEnabled(false);
    await done.timeout(const Duration(seconds: 5));
    expect((ai.enabled, ai.status), (false, AiStatus.absent));
  });

  test('rimuovere cancella i file e spegne la funzione', () async {
    final ai = controller();
    await ai.setEnabled(true);
    await ai.remove();
    expect((ai.enabled, ai.status), (false, AiStatus.absent));
    expect(dir.listSync(), isEmpty);
  });
}
