import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/detected_event.dart';
import 'package:mail_smart_client/background/notifier.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_ai.dart';

const _account = AccountConfig(
  email: 'mario@example.com',
  displayName: 'Mario',
  loginName: 'mario@example.com',
  imapHost: 'localhost',
  imapPort: 1,
  imapSecurity: SocketType.ssl,
  smtpHost: 'localhost',
  smtpPort: 1,
  smtpSecurity: SocketType.ssl,
);

DetectedEvent _event(String title, {bool deadline = false}) => DetectedEvent(
  messageKey: '<1@x>',
  mailboxPath: 'INBOX',
  uid: 1,
  title: title,
  start: DateTime(2026, 12, 23, 20),
  hasTime: true,
  isDeadline: deadline,
);

void main() {
  late List<Toast> shown;
  late Notifier notifier;
  var foreground = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    shown = [];
    foreground = false;
    notifier = Notifier(
      show: (t) async => shown.add(t),
      isForeground: () async => foreground,
      groupFor: const Duration(milliseconds: 20),
    );
  });

  void arrive(int count) {
    for (var i = 1; i <= count; i++) {
      notifier.mailArrived(
        _account,
        MimeMessage.parseFromText(mailSource(i, 'Oggetto $i'))..uid = i,
        'INBOX',
      );
    }
  }

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 80));

  test('una notifica per email, con mittente e oggetto', () async {
    arrive(3);
    await wait();
    expect(shown.map((t) => t.body), ['Oggetto 1', 'Oggetto 2', 'Oggetto 3']);
    expect(shown.first.title, 'Anna');
    final target = shown.first.target!;
    expect((target.path, target.uid, target.key), ('INBOX', 1, '<1@x>'));
  });

  test('molte insieme diventano una sola', () async {
    arrive(4);
    await wait();
    expect(shown.single.title, contains('4'));
    expect(shown.single.target!.uid, isNull);
  });

  test('con l\'app in primo piano le email non avvisano', () async {
    foreground = true;
    arrive(1);
    await wait();
    expect(shown, isEmpty);
  });

  test('i due interruttori sono separati e si ricordano', () async {
    await notifier.setMailEnabled(false);
    arrive(1);
    await notifier.eventsFound(_account, [_event('Cena')]);
    await wait();
    expect(shown.single.title, contains('Cena'));

    await notifier.setEventsEnabled(false);
    await notifier.eventsFound(_account, [_event('Cena')]);
    expect(shown, hasLength(1));

    final again = Notifier(show: (_) async {}, isForeground: () async => false);
    await again.load();
    expect((again.mailEnabled, again.eventsEnabled), (false, false));
  });

  test('evento: titolo, data e ora; gli altri si contano', () async {
    await notifier.eventsFound(_account, [
      _event('Bolletta', deadline: true),
      _event('Cena'),
      _event('Treno'),
    ]);
    expect(shown.single.title, contains('Bolletta'));
    expect(shown.single.body, allOf(contains('23'), contains('20:00')));
    expect(shown.single.body, contains('2'));
  });
}
