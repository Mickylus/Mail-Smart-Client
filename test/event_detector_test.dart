import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/ai_controller.dart';
import 'package:mail_smart_client/ai/date_classifier.dart';
import 'package:mail_smart_client/ai/event_detector.dart';
import 'package:mail_smart_client/ai/event_store.dart';
import 'package:mail_smart_client/data/mail_service.dart';

import 'support/fake_ai.dart';
import 'support/fake_mail_server.dart';
import 'support/fake_pdf.dart';

MimeMessage _mail(int uid, String subject, {int days = 5, String? body}) =>
    MimeMessage.parseFromText(mailSource(uid, subject, days: days, body: body))
      ..uid = uid;

// "20/1/2027" fra [days] giorni.
String _day(int days) {
  final d = DateTime.now().add(Duration(days: days));
  return '${d.day}/${d.month}/${d.year}';
}

/// Email con un PDF allegato.
MimeMessage _withPdf(String body, Uint8List pdf) => MimeMessage.parseFromText(
  'Subject: Bolletta\r\nMessage-ID: <5@x>\r\nMIME-Version: 1.0\r\n'
  'Content-Type: multipart/mixed; boundary=b\r\n\r\n'
  '--b\r\nContent-Type: text/plain\r\n\r\n$body\r\n'
  '--b\r\nContent-Type: application/pdf; name="luce.pdf"\r\n'
  'Content-Transfer-Encoding: base64\r\n'
  'Content-Disposition: attachment; filename="luce.pdf"\r\n\r\n'
  '${base64Encode(pdf)}\r\n--b--\r\n',
)..uid = 5;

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

  group('PDF allegati', () {
    test('si leggono solo se l\'utente lo vuole', () async {
      final mail = _withPdf(
        'In allegato la bolletta.',
        fakePdf([
          ['Da pagare entro il ${_day(20)}'],
        ]),
      );
      detector.open(mail, 'INBOX');
      await _until(() => store.isAnalyzed('<5@x>'));
      expect(model.subjects, isEmpty);

      await ai.setReadPdfs(true);
      detector.rescan('<5@x>', 'INBOX', () async => mail);
      await _until(() => detector.rescanLeft.value == 0);
      final e = store.eventsFor('<5@x>').single;
      expect(e.attachment, 'luce.pdf');
      expect(e.quote, 'Da pagare entro il ${_day(20)}');

      // Il nome del PDF resta anche dopo un riavvio.
      final reopened = EventStore('mario@example.com');
      await reopened.load();
      expect(reopened.eventsFor('<5@x>').single.attachment, 'luce.pdf');
    });

    test('la stessa data nel testo e nel PDF è un evento solo', () async {
      await ai.setReadPdfs(true);
      detector.open(
        _withPdf(
          'Scade il ${_day(20)}.',
          fakePdf([
            ['Entro il ${_day(20)}', 'Assemblea il ${_day(30)}'],
          ]),
        ),
        'INBOX',
      );
      await _until(() => store.isAnalyzed('<5@x>'));
      expect(store.eventsFor('<5@x>').map((e) => e.attachment), [
        '',
        'luce.pdf',
      ]);
    });

    test('illeggibile: restano gli eventi del testo', () async {
      await ai.setReadPdfs(true);
      detector.open(
        _withPdf('Scade il ${_day(20)}.', Uint8List.fromList([1, 2, 3])),
        'INBOX',
      );
      await _until(() => store.isAnalyzed('<5@x>'));
      expect(store.eventsFor('<5@x>').single.attachment, '');
    });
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

  test('la rilettura vale anche a batteria e per le già analizzate', () async {
    final found = <String>[];
    detector.dispose();
    detector = EventDetector(
      store: store,
      ai: ai,
      onBattery: () => true,
      onFound: (list) => found.addAll(list.map((e) => e.messageKey)),
      retryAfter: const Duration(milliseconds: 50),
    );
    model.kind = DateKind.other;
    detector.open(_mail(1, 'Cena'), 'INBOX');
    await _until(() => store.isAnalyzed('<1@x>'));
    expect(store.eventsFor('<1@x>'), isEmpty);

    model.kind = DateKind.appointment;
    detector
      ..enqueue('<2@x>', 'INBOX', () async => _mail(2, 'nuova'))
      ..rescan('<1@x>', 'INBOX', () async => _mail(1, 'Cena'));
    expect(detector.rescanLeft.value, 1);
    await _until(() => detector.rescanLeft.value == 0);
    expect(store.eventsFor('<1@x>').single.title, 'Evento: Cena');
    expect(store.isAnalyzed('<2@x>'), isFalse);
    expect(found, isEmpty);

    // Ciò che è stato ignorato resta ignorato.
    await store.ignore(store.eventsFor('<1@x>').single);
    detector.rescan('<1@x>', 'INBOX', () async => _mail(1, 'Cena'));
    await _until(() => detector.rescanLeft.value == 0);
    expect(model.subjects, hasLength(3));
    expect(store.eventsFor('<1@x>'), isEmpty);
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

    group('PDF rimasto sul server', () {
      /// Email oltre il limite: si scarica senza allegati.
      FakeMessage big({int? size}) {
        final pdf = base64Encode(
          fakePdf([
            ['Da pagare entro il ${_day(20)}'],
          ]),
        );
        return FakeMessage(
          7,
          'Bolletta',
          structure:
              '(("TEXT" "PLAIN" ("CHARSET" "utf-8") NIL NIL "7BIT" 4 1 NIL NIL NIL NIL)'
              '("APPLICATION" "PDF" ("NAME" "luce.pdf") NIL NIL "BASE64" '
              '${size ?? pdf.length} NIL '
              '("ATTACHMENT" ("FILENAME" "luce.pdf")) NIL NIL) '
              '"MIXED" ("BOUNDARY" "B") NIL NIL)',
          parts: {'1': 'Ciao', '2': pdf, '3': 'x' * 600 * 1024},
        );
      }

      setUp(() => ai.setReadPdfs(true));

      test('si scarica senza segnare l\'email come letta', () async {
        final message = big();
        server.folders['INBOX']!.add(message);
        await mail.refresh();
        await _until(() => mail.events.isAnalyzed('<7@x>'));
        expect(mail.events.eventsFor('<7@x>').single.attachment, 'luce.pdf');
        expect(message.flags, isEmpty);
      });

      test('anche se l\'email è in un\'altra cartella', () async {
        server.folders['Lavoro']!.add(big());
        await mail.selectMailbox(
          mail.mailboxes.firstWhere((b) => b.path == 'Lavoro'),
        );
        await mail.fetchContents(mail.loaded.single);
        await _until(() => mail.events.isAnalyzed('<7@x>'));
        expect(mail.events.eventsFor('<7@x>').single.attachment, 'luce.pdf');
      });

      test('oltre 10 MB non si scarica', () async {
        server.folders['INBOX']!.add(big(size: 15 * 1024 * 1024));
        await mail.refresh();
        await _until(() => mail.events.isAnalyzed('<7@x>'));
        expect(mail.events.eventsFor('<7@x>'), isEmpty);
        expect(server.commands.where((c) => c.contains('[2]')), isEmpty);
      });
    });

    test('rileggendo si trovano gli eventi sfuggiti', () async {
      model.kind = DateKind.other;
      server.folders['INBOX']!.add(
        FakeMessage(2, 'Treno', source: mailSource(2, 'Treno')),
      );
      await _until(() => mail.events.isAnalyzed('<1@x>'));
      model.kind = DateKind.appointment;
      // Da un'altra cartella: si rilegge comunque la Posta in arrivo.
      await mail.selectMailbox(
        mail.mailboxes.firstWhere((b) => b.path == 'Lavoro'),
      );
      await mail.rescanEvents();
      expect(mail.rescanLeft.value, 2);
      await _until(() => mail.rescanLeft.value == 0);
      expect(
        mail.events.upcoming(DateTime.now()).map((e) => e.title),
        unorderedEquals(['Evento: Cena', 'Evento: Treno']),
      );
      expect(server.folders['INBOX']!.every((m) => m.flags.isEmpty), isTrue);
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
