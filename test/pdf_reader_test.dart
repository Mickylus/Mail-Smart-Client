import 'dart:convert';
import 'dart:typed_data';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/date_finder.dart';
import 'package:mail_smart_client/ai/pdf_reader.dart';

import 'support/fake_pdf.dart';

void main() {
  test('legge il testo di tutte le pagine, riga per riga', () async {
    final text = await pdfText(
      fakePdf([
        ['Bolletta luce', 'Da pagare entro il 20/01/2027'],
        ['Seconda pagina'],
      ]),
    );
    expect(text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty), [
      'Bolletta luce',
      'Da pagare entro il 20/01/2027',
      'Seconda pagina',
    ]);
  });

  test('di un PDF lungo legge solo l\'inizio', () async {
    final page = [for (var i = 0; i < 50; i++) 'riga $i ${'x' * 60}'];
    final text = await pdfText(fakePdf([for (var i = 0; i < 20; i++) page]));
    expect(text.length, inInclusiveRange(maxTextLength, maxTextLength * 2));
  });

  test('protetto, rovinato o senza testo: vuoto, nessun errore', () async {
    expect(
      await pdfText(
        fakePdf([
          ['segreto'],
        ], locked: true),
      ),
      '',
    );
    expect(await pdfText(Uint8List.fromList(utf8.encode('non un PDF'))), '');
    expect(await pdfText(Uint8List(0)), '');
    expect(await pdfText(fakePdf([[]])), '');
  });

  test('riconosce i PDF anche con un tipo generico', () {
    String part(String type, String name) =>
        '--b\r\nContent-Type: $type; name="$name"\r\n'
        'Content-Disposition: attachment; filename="$name"\r\n\r\nx\r\n';
    final message = MimeMessage.parseFromText(
      'Subject: x\r\nMIME-Version: 1.0\r\n'
      'Content-Type: multipart/mixed; boundary=b\r\n\r\n'
      '--b\r\nContent-Type: text/plain\r\n\r\nCiao\r\n'
      '${part('application/pdf', 'documento')}'
      '${part('application/octet-stream', 'Fattura.PDF')}'
      '${part('application/zip', 'foto.zip')}--b--\r\n',
    );
    expect(pdfPartsOf(message).map((p) => p.fileName), [
      'documento',
      'Fattura.PDF',
    ]);
  });
}
