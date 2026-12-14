import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/data/contacts.dart';
import 'package:mail_smart_client/data/sender_logos.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _me = AccountConfig(
  email: 'io@example.com',
  displayName: 'Io',
  loginName: 'io@example.com',
  imapHost: 'imap.example.com',
  imapPort: 993,
  imapSecurity: SocketType.ssl,
  smtpHost: 'smtp.example.com',
  smtpPort: 465,
  smtpSecurity: SocketType.ssl,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'suggerisce chi mi ha scritto e a chi ho scritto, i più usati prima',
    () async {
      final store = ContactStore(_me);
      await store.load();
      store
        ..record([
          const MailAddress('Giulia Rossi', 'giulia.rossi@studio.it'),
        ], sent: false)
        ..record([
          const MailAddress('Giulio Verdi', 'giulio@verdi.it'),
        ], sent: true)
        ..record([
          const MailAddress('Giulio Verdi', 'giulio@verdi.it'),
        ], sent: true)
        ..record([const MailAddress(null, 'noreply@shop.it')], sent: false)
        ..record([const MailAddress('Io', 'io@example.com')], sent: false);

      final s = store.suggest('giul');
      expect(s.map((c) => c.email), [
        'giulio@verdi.it',
        'giulia.rossi@studio.it',
      ]);

      // Ricerca per cognome e per parte dell'indirizzo.
      expect(store.suggest('rossi').single.email, 'giulia.rossi@studio.it');
      // Niente indirizzi automatici né il mio.
      expect(store.suggest('noreply'), isEmpty);
      expect(store.suggest('example'), isEmpty);
      // Esclusione di chi è già tra i destinatari.
      expect(
        store.suggest('giul', exclude: {'giulio@verdi.it'}).single.email,
        'giulia.rossi@studio.it',
      );

      // La rubrica sopravvive al riavvio.
      await store.flush();
      final reloaded = ContactStore(_me);
      await reloaded.load();
      expect(reloaded.suggest('giulio').single.name, 'Giulio Verdi');
    },
  );

  test('dominio del logo: aziende sì, caselle personali no', () {
    expect(SenderLogos.brandDomain('offerte@news.amazon.it'), 'amazon.it');
    expect(SenderLogos.brandDomain('info@mail.bbc.co.uk'), 'bbc.co.uk');
    expect(SenderLogos.brandDomain('mario@gmail.com'), isNull);
    expect(SenderLogos.brandDomain('anna@libero.it'), isNull);
  });
}
