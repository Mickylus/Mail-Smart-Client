import 'dart:async';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/ai_controller.dart';
import 'package:mail_smart_client/ai/date_classifier.dart';
import 'package:mail_smart_client/ai/event_detector.dart';
import 'package:mail_smart_client/ai/event_store.dart';
import 'package:mail_smart_client/data/mail_service.dart';

import 'support/fake_ai.dart';
import 'support/fake_mail_server.dart';

MimeMessage _mail(int uid, String subject, {int days = 5, String? body}) =>
    MimeMessage.parseFromText(mailSource(uid, subject, days: days, body: body))
      ..uid = uid;

Future<void> _until(bool Function() done) async {
  final sw = Stopwatch()..start();
  while (!done()) {
    if (sw.elapsed.inSeconds > 15) fail('non è successo in tempo');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  late FakeClassifier model;
  late AiController ai;
  late EventStore store;
  var battery = false;
  late EventDetector detector;

  setUp(() async {
    model = FakeClassifier();
    ai = await readyAi(model);
    store = EventStore('mario@example.com');
    battery = false;
    detector = EventDetector(
      store: store,
      ai: ai,
      onBattery: () => battery,
      retryAfter: const Duration(milliseconds: 50),
    );
  });
  tearDown(() => detector.dispose());

  test('trova l\'evento, con la frase da cui viene', () async {
    detector.open(_mail(1, 'Cena'), 'INBOX');
    await _until(() => store.isAnalyzed('<1@x>'));
    final e = store.eventsFor('<1@x>').single;
    expect((e.title, e.hasTime, e.start.hour), ('Evento: Cena', true, 10));
    expect(e.quote, startsWith('Ci vediamo il'));
  });

  test('avvisa solo per eventi nuovi trovati in background', () async {
    final found = <String>[];
    detector.dispose();
    detector = EventDetector(
      store: store,
      ai: ai,
      onBattery: () => false,
      onFound: (list) => found.addAll(list.map((e) => e.messageKey)),
    );
    // Aperta dall'utente: la sta già leggendo.
    detector.open(_mail(1, 'Cena'), 'INBOX');
    await _until(() => store.isAnalyzed('<1@x>'));
    // Un promemoria dello stesso evento, poi uno diverso.
    detector
      ..enqueue('<2@x>', 'INBOX', () async => _mail(2, 'Cena'))
      ..enqueue('<3@x>', 'INBOX', () async => _mail(3, 'Treno'));
    await _until(() => store.isAnalyzed('<3@x>'));
    expect(found, ['<3@x>']);
  });

  test('annullati e date qualsiasi non diventano eventi', () async {
    for (final (i, kind) in [DateKind.cancelled, DateKind.other].indexed) {
      model.kind = kind;
      detector.open(_mail(i, 'm$i'), 'INBOX');
      await _until(() => store.isAnalyzed('<$i@x>'));
      expect(store.eventsFor('<$i@x>'), isEmpty);
    }
  });

  test('senza date, o con date ormai passate, il modello non parte', () async {
    detector
      ..open(_mail(1, 'Ciao', body: 'Come stai?'), 'INBOX')
      ..open(_mail(2, 'Vecchia', days: -3), 'INBOX');
    await _until(() => store.isAnalyzed('<1@x>') && store.isAnalyzed('<2@x>'));
    expect(model.subjects, isEmpty);
  });

  test('gli inviti si leggono anche con l\'IA spenta', () async {
    await ai.setEnabled(false);
    final year = DateTime.now().year + 1;
    final invite = MimeMessage.parseFromText(
      'Subject: Invito\r\nMessage-ID: <9@x>\r\nMIME-Version: 1.0\r\n'
      'Content-Type: multipart/mixed; boundary=b\r\n\r\n'
      '--b\r\nContent-Type: text/plain\r\n\r\nCiao\r\n'
      '--b\r\nContent-Type: text/calendar; method=REQUEST\r\n\r\n'
      'BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nSUMMARY:Riunione\r\n'
      'DTSTART:${year}0114T143000Z\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n--b--\r\n',
    );
    detector
      ..open(invite, 'INBOX')
      ..open(_mail(1, 'Cena'), 'INBOX');
    await _until(() => store.isAnalyzed('<9@x>'));
    expect(store.eventsFor('<9@x>').single.title, 'Riunione');
    expect(model.subjects, isEmpty);
    // Attivando l'IA più tardi, l'altra email si potrà ancora analizzare.
    expect(store.isAnalyzed('<1@x>'), isFalse);
  });

  test('se il modello fallisce si può riprovare', () async {
    model.fails = true;
    detector.open(_mail(1, 'Cena'), 'INBOX');
    await _until(() => model.subjects.length == 1);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(store.isAnalyzed('<1@x>'), isFalse);
    model.fails = false;
    detector.open(_mail(1, 'Cena'), 'INBOX');
    await _until(() => store.isAnalyzed('<1@x>'));
  });

  test('l\'email aperta passa davanti a quelle in coda', () async {
    final gate = Completer<MimeMessage>();
    detector
      ..enqueue('<1@x>', 'INBOX', () => gate.future)
      ..enqueue('<2@x>', 'INBOX', () async => _mail(2, 'nuova'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    detector.open(_mail(3, 'aperta'), 'INBOX');
    gate.complete(_mail(1, 'prima'));
    await _until(() => model.subjects.length == 3);
    expect(model.subjects, ['prima', 'aperta', 'nuova']);
  });

  test('a batteria aspettano solo quelle in background', () async {
    battery = true;
    detector
      ..enqueue('<1@x>', 'INBOX', () async => _mail(1, 'nuova'))
      ..open(_mail(2, 'aperta'), 'INBOX');
    await _until(() => store.isAnalyzed('<2@x>'));
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(model.subjects, ['aperta']);
    battery = false;
    await _until(() => store.isAnalyzed('<1@x>'));
  });

  test('chiuso durante un\'analisi, il risultato si scarta', () async {
    final gate = Completer<MimeMessage>();
    detector.enqueue('<1@x>', 'INBOX', () => gate.future);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    detector.dispose();
    store.dispose();
    gate.complete(_mail(1, 'tardi'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(model.subjects, isEmpty);
  });

  group('con la casella di posta', () {
    late FakeMailServer server;
    late MailService mail;

    setUp(() async {
      AiController.instance = ai;
      server = FakeMailServer();
      await server.start();
      server.folders['INBOX']!.add(
        FakeMessage(1, 'Cena', source: mailSource(1, 'Cena')),
      );
      mail = MailService(server.account, 'pwd');
      await mail.connect();
    });
    tearDown(() async {
      mail.dispose();
      await server.stop();
    });

    test('le nuove si analizzano senza segnarle come lette', () async {
      await _until(() => mail.events.isAnalyzed('<1@x>'));
      expect(mail.eventsOf(mail.loaded.single).single.title, 'Evento: Cena');
      expect(server.folders['INBOX']!.single.flags, isEmpty);
      mail.setFilter(ListFilter.events);
      expect(mail.messages, hasLength(1));
    });

    test('dall\'evento si torna all\'email, se c\'è ancora', () async {
      await _until(() => mail.events.isAnalyzed('<1@x>'));
      final e = mail.events.upcoming(DateTime.now()).single;
      await mail.selectMailbox(
        mail.mailboxes.firstWhere((b) => b.path == 'Lavoro'),
      );
      expect((await mail.openEventMessage(e))?.uid, 1);
      server.folders['INBOX']!.clear();
      await mail.refresh();
      expect(await mail.openEventMessage(e), isNull);
    });
  });
}
