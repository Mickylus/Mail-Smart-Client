import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/detected_event.dart';
import 'package:mail_smart_client/ai/event_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

DetectedEvent _event(String key, DateTime start, [String title = 'Evento']) =>
    DetectedEvent(
      messageKey: key,
      mailboxPath: 'INBOX',
      uid: 1,
      title: title,
      start: start,
      hasTime: true,
    );

void main() {
  final now = DateTime.now();
  DateTime inDays(int n) => DateTime(now.year, now.month, now.day + n, 10);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ordine, doppioni e passati', () async {
    final s = EventStore('a');
    await s.save('1', [_event('1', inDays(9)), _event('1', inDays(-1))]);
    await s.save('2', [_event('2', inDays(3), 'Primo')]);
    await s.save('3', [_event('3', inDays(9), 'EVENTO')]);
    expect(s.upcoming(now).map((e) => e.title), ['Primo', 'Evento']);
  });

  test('gli eventi di oggi già finiti non si propongono', () {
    final at = DateTime(2027, 3, 10, 15);
    DateTime h(int hour) => DateTime(2027, 3, 10, hour);
    expect(isPast(at, h(9), hasTime: true), isTrue);
    expect(isPast(at, h(14), end: h(16), hasTime: true), isFalse);
    expect(isPast(at, h(18), hasTime: true), isFalse);
    // Senza ora vale tutto il giorno.
    expect(isPast(at, DateTime(2027, 3, 10), hasTime: false), isFalse);
    expect(isPast(at, DateTime(2027, 3, 9), hasTime: false), isTrue);
  });

  test(
    'un ignorato resta ignorato, anche dopo riavvio e nuova analisi',
    () async {
      final s = EventStore('a');
      final e = _event('1', inDays(2));
      await s.save('1', [e]);
      await s.ignore(e);
      expect(s.eventsFor('1'), isEmpty);

      final again = EventStore('a');
      await again.load();
      expect(again.isAnalyzed('1'), isTrue);
      expect(again.upcoming(now), isEmpty);
      await again.save('1', [_event('1', inDays(2), 'Altro titolo')]);
      expect(again.upcoming(now), isEmpty);
    },
  );

  test(
    'account rimosso: non resta nulla, nemmeno da un\'analisi in corso',
    () async {
      final s = EventStore('b');
      await s.save('1', [_event('1', inDays(2))]);
      await EventStore.clear('b');
      await s.save('2', [_event('2', inDays(2))]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);

      // Riaggiunto, funziona di nuovo.
      final fresh = EventStore('b');
      await fresh.save('3', [_event('3', inDays(2))]);
      expect(prefs.getKeys(), {'events_b'});
    },
  );

  test('limiti: eventi vecchi e troppe email', () async {
    final s = EventStore('c');
    await s.save('evento', [_event('evento', inDays(2))]);
    await s.save('vecchio', [_event('vecchio', inDays(-40))]);
    expect(s.eventsFor('vecchio'), isEmpty);
    for (var i = 0; i < 2005; i++) {
      await s.save('m$i', const []);
    }
    expect(s.isAnalyzed('evento'), isTrue);
    expect(s.isAnalyzed('m0'), isFalse);
    expect(s.isAnalyzed('m2004'), isTrue);
  });

  test('archivio rovinato: si riparte da zero', () async {
    SharedPreferences.setMockInitialValues({'events_d': '{rotto'});
    final s = EventStore('d');
    await s.load();
    expect(s.upcoming(now), isEmpty);
  });
}
