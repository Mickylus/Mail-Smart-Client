import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/data/mail_selection.dart';
import 'package:mail_smart_client/data/message_window.dart';

MimeMessage _m(int seq) => MimeMessage()
  ..sequenceId = seq
  ..uid = seq * 10;

List<MimeMessage> _page(int from, int to) => [
  for (var i = from; i >= to; i--) _m(i),
];

void main() {
  group('MessageWindow', () {
    late MessageWindow w;
    List<int?> uids() => w.items.map((m) => m.uid).toList();
    List<int?> seqs() => w.items.map((m) => m.sequenceId).toList();
    setUp(() => w = MessageWindow()..addPage(_page(10, 6)));

    test('EXPUNGE rinumera i messaggi più recenti', () {
      w.expungeSeq(7);
      expect(uids(), [100, 90, 80, 60]);
      expect(seqs(), [9, 8, 7, 6]);
      // Un secondo EXPUNGE 7 ora è quello con UID 80.
      w.expungeSeq(7);
      expect(uids(), [100, 90, 60]);
    });

    test('un EXPUNGE sotto la finestra sposta la pagina successiva', () {
      expect(w.nextRange(3), (3, 5));
      w.expungeSeq(2);
      expect(w.nextRange(3), (2, 4));
    });

    test('VANISHED per UID, caricati e non', () {
      w.vanishUids([80, 20]);
      expect(uids(), [100, 90, 70, 60]);
      expect(seqs(), [8, 7, 6, 5]);
      expect(w.nextRange(10), (1, 4));
    });

    test('spostamento nostro: rinumera solo con MOVE', () {
      final two = w.items.sublist(1, 3);
      w.hide(two);
      expect(uids(), [100, 70, 60]);
      w.unhide(two);
      expect(uids(), hasLength(5));
      w.removeOwn(two, renumber: true);
      expect(seqs(), [8, 7, 6]);
    });

    test('niente duplicati né messaggi già eliminati', () {
      w.addPage([_m(6), _m(5), _m(4)..isDeleted = true]);
      expect(uids(), [100, 90, 80, 70, 60, 50]);
      expect(w.addNew(_m(10)), isFalse);
      expect(w.nextRange(40), (1, 3));
    });
  });

  group('MailSelection', () {
    final list = _page(5, 1);
    late MailSelection s;
    List<int?> sel() => s.items.map((m) => m.sequenceId).toList();
    setUp(() => s = MailSelection());

    test('clic, Ctrl+clic, Maiusc+clic', () {
      s.click(list[1], list);
      expect(s.opened, same(list[1]));
      s.click(list[3], list, range: true);
      expect(sel(), [4, 3, 2]);
      expect(s.opened, isNull);
      s.click(list[0], list, range: true);
      expect(sel(), [5, 4]);
      s.click(list[4], list, toggle: true);
      expect(sel(), [5, 4, 1]);
      s.click(list[0], list, toggle: true);
      expect(sel(), [4, 1]);
    });

    test('il tasto destro fuori dalla selezione agisce solo su quella', () {
      s.click(list[0], list);
      s.click(list[1], list, toggle: true);
      expect(s.targetsFor(list[0]), hasLength(2));
      expect(s.targetsFor(list[4]), [list[4]]);
    });

    test('dopo un aggiornamento restano solo i messaggi presenti', () {
      s.click(list[0], list);
      s.click(list[1], list, toggle: true);
      final fresh = _m(5);
      s.sync([fresh]);
      expect(s.opened, same(fresh));
    });
  });
}
