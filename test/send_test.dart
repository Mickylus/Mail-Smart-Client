import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/data/mail_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mail_server.dart';

const _out = OutgoingMessage(
  to: [MailAddress('Anna', 'anna@example.com')],
  subject: 'Ciao',
  body: 'Prova',
);

void main() {
  late FakeMailServer server;
  late MailService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    server = FakeMailServer();
    await server.start(inbox: 3);
    service = MailService(server.account, 'pwd');
    await service.connect();
    expect(service.status, ConnectionStatus.connected);
    expect(service.messages, hasLength(3));
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });

  tearDown(() async {
    service.dispose();
    await server.stop();
  });

  for (final answers in [true, false]) {
    test('invio rapido (IDLE ${answers ? 'regolare' : 'bloccato'})', () async {
      server.answersDone = answers;
      final w = Stopwatch()..start();
      await service.send(_out);
      // ignore: avoid_print
      print('send: ${w.elapsedMilliseconds} ms');
      expect(server.sentMails, hasLength(1));
      expect(w.elapsed, lessThan(const Duration(seconds: 3)));
    }, timeout: const Timeout(Duration(seconds: 90)));
  }

  test('la copia in Inviati arriva dopo, e una volta sola', () async {
    await service.send(_out);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(server.folders['Sent'], hasLength(1));
  });

  test('un rifiuto del server diventa un errore leggibile', () async {
    server.rejectMail = true;
    await expectLater(service.send(_out), throwsA(isA<MailError>()));
    expect(server.folders['Sent'], isEmpty);
    expect(MailService.pendingSends, isEmpty);
  });

  test('si invia anche dopo aver cambiato account', () async {
    service.dispose();
    await service.send(_out);
    expect(server.sentMails, hasLength(1));
    service = MailService(server.account, 'pwd');
  });
}
