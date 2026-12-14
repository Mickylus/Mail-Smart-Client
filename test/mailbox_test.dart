import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/data/mail_service.dart';

Mailbox _box(String path, List<MailboxFlag> flags) => Mailbox(
  encodedName: path.split('/').last,
  encodedPath: path,
  flags: flags,
  pathSeparator: '/',
);

void main() {
  test('Gmail: Importanti e Speciali non si confondono', () {
    final starred = _box('[Gmail]/Speciali', [MailboxFlag.flagged]);
    // enough_mail trasforma \Important in "flagged".
    final important = _box('[Gmail]/Importanti', [MailboxFlag.flagged]);

    expect(isImportantMailbox(important), isTrue);
    expect(isImportantMailbox(starred), isFalse);
    expect(mailboxLabel(important), isNot(mailboxLabel(starred)));
  });

  test('le cartelle personali sono categorie, quelle di sistema no', () {
    expect(isSystemMailbox(_box('INBOX', [MailboxFlag.inbox])), isTrue);
    expect(
      isSystemMailbox(_box('[Gmail]/Tutti i messaggi', [MailboxFlag.all])),
      isTrue,
    );
    expect(isSystemMailbox(_box('Lavoro', [])), isFalse);
    expect(isSystemMailbox(_box('Lavoro/Clienti', [])), isFalse);
  });
}
