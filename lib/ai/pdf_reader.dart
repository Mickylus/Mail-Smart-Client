import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';
import 'package:pdfrx_engine/pdfrx_engine.dart';

import 'date_finder.dart';

/// I PDF più grandi di così non si analizzano.
const maxPdfBytes = 10 * 1024 * 1024;

/// PDF allegati a un'email. Alcuni programmi li inviano con un tipo generico:
/// in quel caso vale l'estensione.
List<ContentInfo> pdfPartsOf(MimeMessage message) {
  final seen = <String>{};
  return [
    for (final info in [
      ...message.findContentInfo(),
      ...message.findContentInfo(disposition: ContentDisposition.inline),
    ])
      if ((info.mediaType?.text.toLowerCase() == 'application/pdf' ||
              (info.fileName?.trim().toLowerCase().endsWith('.pdf') ??
                  false)) &&
          seen.add(info.fetchId))
        info,
  ];
}

/// Inizio del testo di un PDF, quanto basta per l'analisi. Vuoto se il file è
/// protetto da password, rovinato o fatto solo di immagini.
///
/// È l'unico punto dell'app che conosce `pdfrx_engine`, che legge i file con
/// PDFium in un isolate separato.
Future<String> pdfText(Uint8List bytes) async {
  await pdfrxInitialize();
  PdfDocument? document;
  try {
    document = await PdfDocument.openData(bytes);
    final out = StringBuffer();
    for (final page in document.pages) {
      final text = (await page.loadText())?.fullText.trim() ?? '';
      if (text.isNotEmpty) out.writeln(text.replaceAll(RegExp(r'\r\n?'), '\n'));
      if (out.length >= maxTextLength) break;
    }
    return out.toString().trim();
  } on PdfException catch (e) {
    debugPrint('PDF non leggibile: $e');
    return '';
  } finally {
    await document?.dispose();
  }
}
