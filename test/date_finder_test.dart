import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/date_finder.dart';

/// Giovedì 17 dicembre 2026.
final _sent = DateTime(2026, 12, 17, 10, 30);

List<String> _find(String body, {String subject = '', DateTime? sent}) => [
  for (final d in findDates(subject, body, sent ?? _sent))
    d.hasTime
        ? d.date.toIso8601String().substring(0, 16)
        : d.date.toIso8601String().substring(0, 10),
];

void main() {
  final cases = <String, (String, List<String>)>{
    'data senza anno': (
      'appuntamento di giovedì 14 gennaio alle ore 15:30 presso lo Studio',
      ['2027-01-14T15:30'],
    ),
    'data numerica': ('Scadenza pagamento: 08/01/2027', ['2027-01-08']),
    'anno a due cifre': ('Scadenza: 08/01/27', ['2027-01-08']),
    'formato ISO': ('Scadenza: 2027-01-08', ['2027-01-08']),
    'mese abbreviato': ('Ritiro il 14 gen 2027', ['2027-01-14']),
    'domani e mezza': (
      'ci vediamo domani alle 9 e mezza al bar?',
      ['2026-12-18T09:30'],
    ),
    'lunedì prossimo': (
      'la riunione è fissata per lunedì prossimo alle 11, sala B.',
      ['2026-12-21T11:00'],
    ),
    'giorno senza accento': ('ci vediamo lunedi alle 11', ['2026-12-21T11:00']),
    'giorno e mese senza anno': (
      'incontrarla mercoledì 23/12 alle ore 14:30 a Trento',
      ['2026-12-23T14:30'],
    ),
    'verso le 20': (
      'sabato festeggio, venite verso le 20',
      ['2026-12-19T20:00'],
    ),
    'di pomeriggio': ('domani alle 3 di pomeriggio', ['2026-12-18T15:00']),
    'inglese': (
      'kickoff call on Tuesday, January 5th at 3 PM (CET).\n'
          'The contract must be signed by December 30.',
      ['2027-01-05T15:00', '2026-12-30'],
    ),
    'ora su un\'altra riga': (
      'Data: 03/02/2027\nOra: 10.40\nSede: piano 2',
      ['2027-02-03T10:40'],
    ),
    'più date con la loro ora': (
      'Scritto il 20 gennaio 2027 alle 9:00, orale il 27 gennaio 2027 alle 14:00.',
      ['2027-01-20T09:00', '2027-01-27T14:00'],
    ),
    'partenza e arrivo': (
      'Partenza: 23/12/2026 ore 07:32\nArrivo: 23/12/2026 ore 08:45',
      ['2026-12-23T07:32'],
    ),
    'risposta con citazione': (
      'Perfetto, confermato per le 13!\n\n'
          '> Il 16 dicembre 2026 Luca ha scritto:\n> Pranzo sabato 19 da Gino?',
      ['2026-12-19T13:00'],
    ),
    'prezzo che sembra un\'ora': (
      'Scadenza 08/01/2027\nImporto 12.50 euro',
      ['2027-01-08'],
    ),
    // Niente da trovare.
    'data passata': ('grazie per la cena di sabato 5 dicembre', []),
    'lunedì scorso': ('come detto lunedì scorso', []),
    'tutti i lunedì': ('il corso è ogni lunedì', []),
    'relativo in una citazione': ('ok\n> ci vediamo domani?', []),
    'data impossibile': ('Scadenza 31/02/2027', []),
    'numero di fattura': ('fattura 2026/118, pratica 12.10.2026/4', []),
    'codice': ('Il codice è 120127. Scade tra 10 minuti.', []),
    'frazioni': ('assistenza 24/7, metà 1/2', []),
    'testo vuoto': ('', []),
  };
  cases.forEach((name, c) {
    test(name, () => expect(_find(c.$1), c.$2));
  });

  test('la frase è quella dell\'email', () {
    final d = findDates(
      '',
      'Ciao.\nCi vediamo domani alle 9. A presto!',
      _sent,
    );
    expect(d.single.quote, 'Ci vediamo domani alle 9.');
  });

  test('la stessa data ripetuta conta una volta', () {
    expect(_find('Scade il 08/01/2027.', subject: 'Scadenza 08/01/2027'), [
      '2027-01-08',
    ]);
  });

  test('email enormi: poche date e nessun rallentamento', () {
    final body = [
      for (var i = 0; i < 20000; i++) 'riga $i il ${i % 28 + 1} marzo 2027',
    ].join('\n');
    final sw = Stopwatch()..start();
    expect(findDates('', body, _sent).length, maxDates);
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
