import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/calendar.dart';
import 'package:mail_smart_client/ai/detected_event.dart';

DetectedEvent _event({
  String title = 'Dentista',
  DateTime? start,
  bool hasTime = true,
  String location = '',
}) => DetectedEvent(
  messageKey: '<1@x>',
  mailboxPath: 'INBOX',
  uid: 1,
  title: title,
  start: start ?? DateTime.utc(2027, 1, 14, 14, 30).toLocal(),
  hasTime: hasTime,
  quote: 'frase privata',
  location: location,
);

String _ics(String event, {String head = ''}) =>
    'BEGIN:VCALENDAR\r\n${head}BEGIN:VEVENT\r\n$event\r\nEND:VEVENT\r\nEND:VCALENDAR';

const _newYork =
    'BEGIN:VTIMEZONE\r\nTZID:America/New_York\r\n'
    'BEGIN:DAYLIGHT\r\nTZOFFSETFROM:-0500\r\nTZOFFSETTO:-0400\r\n'
    'DTSTART:19700308T020000\r\nRRULE:FREQ=YEARLY;BYMONTH=3;BYDAY=2SU\r\nEND:DAYLIGHT\r\n'
    'BEGIN:STANDARD\r\nTZOFFSETFROM:-0400\r\nTZOFFSETTO:-0500\r\n'
    'DTSTART:19701101T020000\r\nRRULE:FREQ=YEARLY;BYMONTH=11;BYDAY=1SU\r\nEND:STANDARD\r\n'
    'END:VTIMEZONE\r\n';

void main() {
  group('inviti', () {
    test('ora UTC, righe spezzate e caratteri protetti', () {
      final e = parseIcs(
        _ics(
          'SUMMARY:Riunione\\, sala\r\n  B\r\nLOCATION:Via Roma 1\; Trento\r\n'
          'DTSTART:20270114T143000Z\r\nDTEND:20270114T153000Z',
        ),
      ).single;
      expect(e.title, 'Riunione, sala B');
      expect(e.location, 'Via Roma 1; Trento');
      expect(e.start.toUtc(), DateTime.utc(2027, 1, 14, 14, 30));
      expect(e.end!.toUtc(), DateTime.utc(2027, 1, 14, 15, 30));
      expect(e.hasTime, isTrue);
    });

    test('fuso orario, con e senza ora legale', () {
      DateTime start(String stamp) =>
          parseIcs(_ics('DTSTART;TZID=America/New_York:$stamp', head: _newYork))
              .single
              .start
              .toUtc();
      expect(start('20270114T090000'), DateTime.utc(2027, 1, 14, 14));
      expect(start('20270714T090000'), DateTime.utc(2027, 7, 14, 13));
      // Il cambio d'ora è il 14 marzo 2027.
      expect(start('20270313T090000'), DateTime.utc(2027, 3, 13, 14));
      expect(start('20270315T090000'), DateTime.utc(2027, 3, 15, 13));
    });

    test('giornata intera', () {
      final e = parseIcs(_ics('DTSTART;VALUE=DATE:20270108')).single;
      expect((e.start, e.hasTime), (DateTime(2027, 1, 8), false));
    });

    test('il promemoria non sostituisce i dati dell\'evento', () {
      final e = parseIcs(
        _ics(
          'SUMMARY:Vero\r\nDTSTART:20270114T143000Z\r\n'
          'BEGIN:VALARM\r\nSUMMARY:Avviso\r\nEND:VALARM\r\nLOCATION:Qui',
        ),
      ).single;
      expect((e.title, e.location), ('Vero', 'Qui'));
    });

    test('annullati o rovinati: niente', () {
      const start = 'DTSTART:20270114T143000Z';
      expect(parseIcs(_ics(start, head: 'METHOD:CANCEL\r\n')), isEmpty);
      expect(parseIcs(_ics('$start\r\nSTATUS:CANCELLED')), isEmpty);
      expect(parseIcs(_ics('DTSTART:domani')), isEmpty);
      expect(parseIcs('non è un calendario'), isEmpty);
    });
  });

  group('file .ics', () {
    test('si rilegge uguale', () {
      final e = _event(
        title: 'Cena, da "Gino"; ${'à' * 80}',
        location: 'Trento',
      );
      final ics = buildIcs(e);
      expect(ics.split('\r\n').every((l) => l.length <= 75), isTrue);
      final back = parseIcs(ics).single;
      expect(back.title, e.title);
      expect(back.start, e.start);
      expect(back.end, e.start.add(const Duration(hours: 1)));
      expect(back.location, 'Trento');
    });

    test('senza ora dura tutto il giorno', () {
      final ics = buildIcs(
        _event(start: DateTime(2027, 1, 31), hasTime: false),
      );
      expect(ics, contains('DTSTART;VALUE=DATE:20270131'));
      expect(ics, contains('DTEND;VALUE=DATE:20270201'));
    });
  });

  test('Google Calendar: titolo e date, mai la frase dell\'email', () {
    final uri = googleCalendarUri(_event(title: 'A & B'));
    expect(uri.host, 'calendar.google.com');
    expect(uri.queryParameters, {
      'action': 'TEMPLATE',
      'text': 'A & B',
      'dates': '20270114T143000Z/20270114T153000Z',
    });
  });
}
