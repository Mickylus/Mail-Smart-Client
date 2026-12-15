import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/data/mail_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mail_server.dart';

void main() {
  late FakeMailServer server;
  late MailService service;

  Future<void> start(int inbox) async {
    SharedPreferences.setMockInitialValues({});
    server = FakeMailServer();
    await server.start(inbox: inbox);
    service = MailService(server.account, 'pwd');
    await service.connect();
    expect(service.errorMessage, isNull);
    addTearDown(() async {
      service.dispose();
      await server.stop();
    });
  }

  List<String?> subjects() =>
      service.messages.map((m) => m.decodeSubject()).toList();

  test('elimina più email nel Cestino e Annulla le riporta', () async {
    await start(5);
    final undo = await service.delete(service.messages.sublist(0, 2));
    expect(subjects(), ['msg 3', 'msg 2', 'msg 1']);
    expect(server.folders['Trash'], hasLength(2));

    await undo!();
    expect(server.folders['Trash'], isEmpty);
    expect(subjects(), hasLength(5));
    expect(subjects(), containsAll(['msg 5', 'msg 4']));
  });

  test('Annulla funziona anche dopo aver cambiato cartella', () async {
    await start(3);
    final work = service.mailboxes.firstWhere((b) => b.name == 'Lavoro');
    final undo = await service.moveTo([service.messages.first], work);
    expect(server.folders['Lavoro'], hasLength(1));
    await service.selectMailbox(work);
    await undo!();
    expect(server.folders['Lavoro'], isEmpty);
    expect(service.currentMailbox!.isInbox, isTrue);
    expect(subjects(), contains('msg 3'));
  });

  test('se il server rifiuta, le email ricompaiono', () async {
    await start(3);
    server.rejectMove = true;
    await expectLater(
      service.delete(service.messages.sublist(0, 2)),
      throwsA(isA<MailError>()),
    );
    expect(subjects(), ['msg 3', 'msg 2', 'msg 1']);
  });

  test('dopo un’eliminazione la pagina successiva non salta email', () async {
    await start(100);
    expect(service.messages, hasLength(40));
    await service.delete(service.messages.sublist(0, 10));
    while (service.hasMore) {
      await service.loadMore();
    }
    expect(subjects(), [for (var i = 90; i >= 1; i--) 'msg $i']);
  });

  test('nel Cestino l’eliminazione è definitiva', () async {
    await start(2);
    await service.delete(service.messages);
    expect(service.deletesForever, isFalse);
    await service.selectMailbox(service.mailboxes.firstWhere((b) => b.isTrash));
    expect(service.deletesForever, isTrue);
    expect(await service.delete([service.messages.first]), isNull);
    expect(server.folders['Trash'], hasLength(1));
    expect(service.messages, hasLength(1));
  });

  test(
    'cambio rapido di cartella: niente email della cartella prima',
    () async {
      await start(30);
      server.folders['Lavoro']!.add(FakeMessage(1, 'lavoro'));
      final work = service.mailboxes.firstWhere((b) => b.name == 'Lavoro');
      final inbox = service.mailboxes.firstWhere((b) => b.isInbox);
      final a = service.selectMailbox(inbox);
      final b = service.selectMailbox(work);
      await Future.wait([a, b]);
      expect(service.currentMailbox!.name, 'Lavoro');
      expect(subjects(), ['lavoro']);
    },
  );

  test('letto e stella su più email', () async {
    await start(3);
    await service.setSeen(service.messages, true);
    await service.setFlagged([service.messages.first], true);
    expect(service.unreadLoaded, 0);
    expect(
      server.folders['INBOX']!.every((m) => m.flags.contains(r'\Seen')),
      isTrue,
    );
    expect(server.folders['INBOX']!.last.flags, contains(r'\Flagged'));
  });
}
