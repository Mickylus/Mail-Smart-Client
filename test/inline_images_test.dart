import 'dart:convert';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/widgets/message_view.dart';

void main() {
  test('le immagini incorporate si leggono dal messaggio', () {
    final message = MimeMessage.parseFromText(
      'Subject: Foto\r\nMIME-Version: 1.0\r\n'
      'Content-Type: multipart/related; boundary=b\r\n\r\n'
      '--b\r\nContent-Type: text/html\r\n\r\n<img src="cid:foto%40x">\r\n'
      '--b\r\nContent-Type: image/png\r\nContent-ID: <foto@x>\r\n'
      'Content-Transfer-Encoding: base64\r\n\r\n'
      '${base64Encode([1, 2, 3, 4])}\r\n--b--\r\n',
    );
    expect(cidImage(message, 'foto%40x'), [1, 2, 3, 4]);
    expect(cidImage(message, 'foto@x'), [1, 2, 3, 4]);
    expect(cidImage(message, 'manca'), isNull);
  });
}
