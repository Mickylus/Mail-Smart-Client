import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/data/content_cache.dart';
import 'package:mail_smart_client/data/mail_service.dart';
import 'package:mail_smart_client/widgets/message_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mail_server.dart';

void main() {
  test('il contenuto di un\'email grande non resta nell\'elenco', () async {
    SharedPreferences.setMockInitialValues({});
    final photo = List.filled(600 * 1024, 7);
    final server = FakeMailServer();
    await server.start();
    addTearDown(server.stop);
    server.folders['INBOX']!.add(
      FakeMessage(
        1,
        'Foto',
        structure:
            '(("TEXT" "HTML" ("CHARSET" "utf-8") NIL NIL "7BIT" 20 1 NIL NIL NIL NIL)'
            '("IMAGE" "JPEG" ("NAME" "p.jpg") "<p>" NIL "BASE64" 819200 NIL '
            '("INLINE" ("FILENAME" "p.jpg")) NIL NIL) '
            '"RELATED" ("BOUNDARY" "B") NIL NIL)',
        parts: {'1': '<img src="cid:p">', '2': base64Encode(photo)},
      ),
    );
    final mail = MailService(server.account, 'pwd');
    addTearDown(mail.dispose);
    await mail.connect();
    final item = mail.loaded.single;
    final full = await mail.fetchContents(item);
    expect(full.decodeTextHtmlPart(), contains('cid:p'));
    expect(cidImage(full, 'p'), hasLength(photo.length));
    expect(full.decodeSubject(), 'Foto');
    expect(ContentCache.sizeOf(full), greaterThan(800000));
    expect(ContentCache.sizeOf(item), 0);
    expect(item.isSeen, isTrue);
  });
}
