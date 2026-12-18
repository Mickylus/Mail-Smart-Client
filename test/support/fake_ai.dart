import 'dart:io';

import 'package:mail_smart_client/ai/ai_controller.dart';
import 'package:mail_smart_client/ai/date_classifier.dart';
import 'package:mail_smart_client/ai/date_finder.dart';
import 'package:mail_smart_client/ai/mail_analyzer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Classificatore finto: tutto è un appuntamento, salvo diversa indicazione.
class FakeClassifier implements DateClassifier {
  final subjects = <String>[];
  final bodies = <String>[];
  DateKind kind = DateKind.appointment;
  bool fails = false;

  @override
  Future<List<DateLabel>> classify({
    required String subject,
    required String body,
    required List<FoundDate> dates,
  }) async {
    subjects.add(subject);
    bodies.add(body);
    if (fails) throw StateError('modello rotto');
    return [for (final _ in dates) (kind: kind, title: 'Evento: $subject')];
  }

  @override
  Future<void> release() async {}
}

/// IA attiva e con il modello già "scaricato". Chiama
/// [SharedPreferences.setMockInitialValues]: va creata prima del resto.
Future<AiController> readyAi(FakeClassifier classifier) async {
  MailAnalyzer.onBattery = () => false;
  final dir = Directory.systemTemp.createTempSync('fake_ai');
  File('${dir.path}/m.gguf').writeAsStringSync('x');
  SharedPreferences.setMockInitialValues({
    'ai_enabled': true,
    'ai_enabled_since': DateTime(2020).toIso8601String(),
  });
  final ai = AiController(
    model: AiModel(
      name: 'Finto',
      fileName: 'm.gguf',
      url: Uri.parse('http://localhost/'),
      sha256: '',
      bytes: 1,
    ),
    directory: () async => dir,
    supported: true,
    classifier: classifier,
  );
  await ai.load();
  return ai;
}

/// Testo completo di un'email con una data fra [days] giorni.
String mailSource(int uid, String subject, {int days = 5, String? body}) {
  final d = DateTime.now().add(Duration(days: days));
  return [
    'From: Anna <anna@example.com>',
    'To: mario@example.com',
    'Subject: $subject',
    'Date: Mon, 14 Dec 2026 10:00:00 +0000',
    'Message-ID: <$uid@x>',
    'Content-Type: text/plain; charset=utf-8',
    '',
    body ?? 'Ci vediamo il ${d.day}/${d.month}/${d.year} alle 10:00.',
    '',
  ].join('\r\n');
}
