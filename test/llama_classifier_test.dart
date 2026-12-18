// Prova con il modello vero: lenta, si avvia solo indicando il file.
//   $env:AI_MODEL = 'C:\...\Qwen3.5-2B-Q4_K_M.gguf'; flutter test test/llama_classifier_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/date_classifier.dart';
import 'package:mail_smart_client/ai/date_finder.dart';
import 'package:mail_smart_client/ai/llama_classifier.dart';
import 'package:mail_smart_client/ai/pdf_reader.dart';

import 'support/fake_pdf.dart';

void main() {
  final path = Platform.environment['AI_MODEL'];

  test(
    'il modello vero distingue impegni e date qualsiasi',
    () async {
      final model = LlamaClassifier(() => path!);
      final sent = DateTime(2026, 12, 17);
      Future<DateLabel> ask(String subject, String body) async {
        final sw = Stopwatch()..start();
        final dates = findDates(subject, body, sent);
        final labels = await model.classify(
          subject: subject,
          body: body,
          dates: dates,
        );
        expect(labels, hasLength(dates.length));
        // ignore: avoid_print
        print('${sw.elapsedMilliseconds} ms: $labels');
        return labels.first;
      }

      final visit = await ask(
        'Esito prenotazione CUP',
        'Prestazione: visita oculistica\nData: 03/02/2027\nOra: 10.40',
      );
      expect(visit.kind, DateKind.appointment);
      expect(visit.title, isNotEmpty);

      final bill = await ask(
        'La tua bolletta è disponibile',
        'Importo: 84,20 €\nScadenza pagamento: 08/01/2027',
      );
      expect(bill.kind, DateKind.deadline);

      // Bolletta in PDF piena di cifre: il testo supera il contesto.
      final pdf = await pdfText(
        fakePdf([
          [
            'Importo da pagare: 84,20 euro',
            'Scadenza pagamento: 08/01/2027',
            for (var i = 2; i < 6; i++) 'Rata $i: scadenza 08/0$i/2027',
            for (var i = 0; i < 150; i++)
              '${i}83 1.${i}47,92 0,0${i}318 7${i}.264,15 2${i}9,07 4418${i}0',
          ],
        ]),
      );
      expect(pdf.length, greaterThan(maxTextLength));
      final dense = await ask(
        'La tua bolletta',
        pdf.substring(0, maxTextLength),
      );
      expect(dense.kind, DateKind.deadline);

      final off = await ask(
        'Annullamento riunione',
        'La riunione di martedì 22 dicembre alle 10 è annullata.',
      );
      expect(off.kind, DateKind.cancelled);

      // Dopo il rilascio si ricarica da solo.
      await model.release();
      final again = await ask('Cena', 'Ci vediamo domani alle 20 da Gino?');
      expect(again.kind, DateKind.appointment);
      await model.release();
    },
    skip: path == null ? 'serve AI_MODEL' : false,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
