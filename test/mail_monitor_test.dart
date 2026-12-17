import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/ai_controller.dart';
import 'package:mail_smart_client/ai/detected_event.dart';
import 'package:mail_smart_client/ai/mail_analyzer.dart';
import 'package:mail_smart_client/background/mail_monitor.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_ai.dart';
import 'support/fake_mail_server.dart';

Future<void> _until(bool Function() done) async {
  final sw = Stopwatch()..start();
  while (!done()) {
    if (sw.elapsed.inSeconds > 15) fail('non è successo in tempo');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// Il tempo perché arrivi qualcosa che non dovrebbe arrivare.
Future<void> _quiet() =>
    Future<void>.delayed(const Duration(milliseconds: 400));

AccountConfig _account(FakeMailServer server, String email) => AccountConfig(
  email: email,
  displayName: email,
  loginName: email,
  imapHost: 'localhost',
  imapPort: server.account.imapPort,
  imapSecurity: server.account.imapSecurity,
  smtpHost: 'localhost',
  smtpPort: server.account.smtpPort,
  smtpSecurity: server.account.smtpSecurity,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeMailServer work, home;
  late AccountStore accounts;
  late MailMonitor monitor;
  late List<String> mails;
  late List<String> events;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    work = FakeMailServer();
    home = FakeMailServer();
    await work.start(inbox: 3);
    await home.start(inbox: 2);
    accounts = AccountStore();
    mails = [];
    events = [];
    monitor =
        MailMonitor(accounts, retryAfter: const Duration(milliseconds: 100))
          ..onMail = (a, m, _) {
            mails.add('${a.id}: ${m.decodeSubject()}');
          }
          ..onEvents = (AccountConfig a, List<DetectedEvent> list) {
            events.add('${a.id}: ${list.map((e) => e.title).join(', ')}');
          };
  });
  tearDown(() async {
    monitor.dispose();
    await work.stop();
    await home.stop();
  });

  test('avvisa per tutti gli account, non per le email già presenti', () async {
    final a = _account(work, 'a@x.it'), b = _account(home, 'b@x.it');
    await accounts.save(a, 'pwd');
    await accounts.save(b, 'pwd');
    expect(accounts.active!.id, b.id);
    monitor.start();
    await _until(() => work.listening == 1 && home.listening == 1);
    expect(mails, isEmpty);

    work.deliver('lavoro');
    home.deliver('casa');
    await _until(() => mails.length == 2);
    expect(mails, unorderedEquals(['${a.id}: lavoro', '${b.id}: casa']));
    // Una sola volta, e senza segnare nulla come letto.
    work.deliver('altra');
    await _until(() => mails.length == 3);
    await _quiet();
    expect(mails, hasLength(3));
    expect(work.folders['INBOX']!.every((m) => m.flags.isEmpty), isTrue);
  });

  test('molte email insieme arrivano tutte, una volta sola', () async {
    await accounts.save(_account(work, 'a@x.it'), 'pwd');
    monitor.start();
    await _until(() => work.listening == 1);
    for (var i = 1; i <= 8; i++) {
      work.deliver('n$i');
    }
    await _until(() => mails.length >= 8);
    await _quiet();
    expect(mails.toSet(), hasLength(8));
    expect(mails, hasLength(8));
  });

  test('le email già lette altrove non avvisano', () async {
    await accounts.save(_account(work, 'a@x.it'), 'pwd');
    monitor.start();
    await _until(() => work.listening == 1);
    work.deliver('letta', flags: {r'\Seen'});
    work.deliver('nuova');
    await _until(() => mails.isNotEmpty);
    await _quiet();
    expect(mails.single, endsWith('nuova'));
  });

  test('un account rimosso non si controlla più', () async {
    final a = _account(work, 'a@x.it');
    await accounts.save(a, 'pwd');
    monitor.start();
    await _until(() => work.listening == 1);
    await accounts.remove(a);
    await _until(() => work.listening == 0);
    work.deliver('tardi');
    await _quiet();
    expect(mails, isEmpty);
  });

  test('senza rete riprova da solo', () async {
    final down = FakeMailServer();
    await down.start();
    final a = _account(down, 'a@x.it');
    await down.stop();
    await accounts.save(a, 'pwd');
    monitor.start();
    await _quiet();
    // Lo stesso account torna raggiungibile.
    await accounts.save(_account(work, 'a@x.it'), 'pwd');
    await _until(() => work.listening == 1);
    work.deliver('eccomi');
    await _until(() => mails.isNotEmpty);
  });

  test('a batteria si aspetta, salvo scelta diversa', () async {
    final before = AiController.instance;
    addTearDown(() => AiController.instance = before);
    for (final allowed in [false, true]) {
      final ai = AiController.instance = await readyAi(FakeClassifier());
      MailAnalyzer.onBattery = () => true;
      await ai.setRunOnBattery(allowed);
      final analyzer = MailAnalyzer(_account(work, 'a@x.it'), 'pwd');
      final found = <String>[];
      analyzer.onFound = (list) => found.addAll(list.map((e) => e.title));
      final box = Mailbox(
        encodedName: 'INBOX',
        encodedPath: 'INBOX',
        pathSeparator: '/',
        flags: [MailboxFlag.inbox],
      );
      final m = work.deliver('Cena', source: mailSource(1, 'Cena'));
      analyzer.analyzeNew([
        MimeMessage.parseFromText(mailSource(1, 'Cena'))
          ..uid = m.uid
          ..sequenceId = work.folders['INBOX']!.length,
      ], box);
      if (allowed) {
        await _until(() => found.isNotEmpty);
      } else {
        await _quiet();
        expect(found, isEmpty);
      }
      analyzer.dispose();
    }
  });

  for (final onArrival in [true, false]) {
    test(
      'eventi ${onArrival ? 'all\'arrivo' : 'solo aprendo l\'email'}',
      () async {
        final before = AiController.instance;
        addTearDown(() => AiController.instance = before);
        final ai = AiController.instance = await readyAi(FakeClassifier());
        await ai.setOnArrival(onArrival);
        ai.enabledSince = DateTime(2020);
        await accounts.save(_account(work, 'a@x.it'), 'pwd');
        monitor.start();
        await _until(() => work.listening == 1);
        work.deliver('Cena', source: mailSource(1000, 'Cena'));
        await _until(() => mails.isNotEmpty);
        if (onArrival) {
          await _until(() => events.isNotEmpty);
          expect(events.single, endsWith('Evento: Cena'));
          expect(work.folders['INBOX']!.last.flags, isEmpty);
        } else {
          await _quiet();
          expect(events, isEmpty);
        }
      },
    );
  }
}
