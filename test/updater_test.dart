import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/background/updater.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late HttpServer server;
  late Directory dir;
  late Map<String, dynamic> release;
  late List<String> launched;
  var quits = 0;
  final content = List.generate(5000, (i) => i % 251);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('updater');
    launched = [];
    quits = 0;
    server = await HttpServer.bind('localhost', 0);
    release = {
      'tag_name': 'v1.10.0',
      'html_url': 'https://example.com/v1.10.0',
      'assets': [
        {
          'name': 'MailSmart-Setup.exe',
          'digest': 'sha256:${sha256.convert(content)}',
          'browser_download_url': 'http://localhost:${server.port}/setup',
        },
      ],
    };
    server.listen((r) {
      if (r.uri.path == '/setup') {
        r.response.add(content);
      } else {
        r.response.write(jsonEncode(release));
      }
      r.response.close();
    });
  });
  tearDown(() async {
    await server.close(force: true);
    dir.deleteSync(recursive: true);
  });

  Updater updater(String current) => Updater(
    latest: Uri.parse('http://localhost:${server.port}/latest'),
    directory: () async => dir,
    launch: (path) async => launched.add(path),
    quit: () async => quits++,
    installed: true,
  )..current = current;

  test('confronta le versioni come numeri', () {
    expect(Updater.isNewer('v1.10.0', '1.9.2'), isTrue);
    expect(Updater.isNewer('v1.9.2', '1.10.0'), isFalse);
    expect(Updater.isNewer('v1.0.0', '1.0.0'), isFalse);
    expect(Updater.isNewer('v2.0.0-beta', '1.0.0'), isFalse);
    expect(Updater.isNewer('v2.0.0', ''), isFalse);
  });

  test('propone la nuova versione e avvisa una volta sola', () async {
    final u = updater('1.9.2');
    final found = <String>[];
    u.onFound = (x) => found.add(x.version);
    expect(await u.check(), isTrue);
    expect(u.proposed!.version, '1.10.0');
    u.dismiss();
    expect((u.proposed, u.available!.version), (null, '1.10.0'));
    await u.check();
    expect(found, ['1.10.0']);
  });

  test('già aggiornata, o release senza installer: nessuna proposta', () async {
    final u = updater('1.10.0');
    expect(await u.check(), isTrue);
    expect(u.available, isNull);
    release['assets'] = <Object>[];
    final old = updater('1.0.0');
    expect(await old.check(), isTrue);
    expect(old.available, isNull);
  });

  test('senza rete il controllo fallisce senza rompere nulla', () async {
    final u = updater('1.0.0');
    await server.close(force: true);
    expect(await u.check(), isFalse);
    expect((u.available, u.status), (null, UpdateStatus.idle));
  });

  test('scarica, verifica, avvia l\'installer e chiude', () async {
    final u = updater('1.0.0');
    await u.check();
    await u.install();
    expect(File(launched.single).readAsBytesSync(), content);
    expect(quits, 1);
  });

  test('un installer alterato non si avvia', () async {
    (release['assets'] as List).first['digest'] = 'sha256:${'0' * 64}';
    final u = updater('1.0.0');
    await u.check();
    await u.install();
    expect(launched, isEmpty);
    expect((quits, u.status), (0, UpdateStatus.failed));
  });
}
