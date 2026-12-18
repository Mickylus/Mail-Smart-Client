import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart' show SocketType;
import 'package:mail_smart_client/data/account_store.dart';

class FakeMessage {
  FakeMessage(
    this.uid,
    this.subject, {
    Set<String>? flags,
    this.source,
    this.structure,
    this.parts = const {},
  }) : flags = flags ?? {};
  int uid;
  final String subject;
  final Set<String> flags;

  /// Messaggio completo (intestazioni e testo), se serve leggerlo.
  final String? source;

  /// BODYSTRUCTURE e parti (codificate) di un'email grande, che l'app scarica
  /// un pezzo alla volta.
  final String? structure;
  final Map<String, String> parts;

  int get size =>
      structure == null ? 100 : parts.values.fold(0, (n, p) => n + p.length);
}

/// Server IMAP + SMTP minimo, in chiaro su localhost, per i test.
class FakeMailServer {
  final folders = <String, List<FakeMessage>>{
    'INBOX': [],
    'Sent': [],
    'Trash': [],
    'Archive': [],
    'Lavoro': [],
  };
  static const _special = {
    'Sent': r'\Sent',
    'Trash': r'\Trash',
    'Archive': r'\Archive',
  };

  /// Se false, il server non risponde mai a DONE (IDLE bloccato).
  bool answersDone = true;

  /// Se true, l'SMTP rifiuta il messaggio.
  bool rejectMail = false;

  /// Se true, gli spostamenti falliscono.
  bool rejectMove = false;

  final sentMails = <String>[];
  final commands = <String>[];
  int _nextUid = 1000;

  late ServerSocket _imap;
  late ServerSocket _smtp;
  final _sockets = <Socket>[];

  /// Connessioni in ascolto (IDLE), con la cartella aperta.
  final _idling = <Socket, String?>{};

  /// Quante email della Posta in arrivo conosce ogni connessione: come un
  /// server vero, le altre si annunciano alla prossima occasione.
  final _known = <Socket, int>{};

  void _announce(Socket c) {
    final count = folders['INBOX']!.length;
    if (_idling[c] != 'INBOX' || count <= (_known[c] ?? 0)) return;
    _known[c] = count;
    c.write('* $count EXISTS\r\n');
  }

  /// Arriva una nuova email in Posta in arrivo.
  FakeMessage deliver(String subject, {Set<String>? flags, String? source}) {
    final m = FakeMessage(_nextUid++, subject, flags: flags, source: source);
    folders['INBOX']!.add(m);
    _idling.keys.toList().forEach(_announce);
    return m;
  }

  /// Connessioni in ascolto sulla Posta in arrivo.
  int get listening => _idling.values.where((b) => b == 'INBOX').length;

  AccountConfig get account => AccountConfig(
    email: 'mario@example.com',
    displayName: 'Mario Rossi',
    loginName: 'mario@example.com',
    imapHost: 'localhost',
    imapPort: _imap.port,
    imapSecurity: SocketType.plainNoStartTls,
    smtpHost: 'localhost',
    smtpPort: _smtp.port,
    smtpSecurity: SocketType.plainNoStartTls,
  );

  Future<void> start({int inbox = 0}) async {
    for (var i = 1; i <= inbox; i++) {
      folders['INBOX']!.add(FakeMessage(i, 'msg $i'));
    }
    _imap = await ServerSocket.bind('localhost', 0);
    _smtp = await ServerSocket.bind('localhost', 0);
    _imap.listen(_onImap);
    _smtp.listen(_onSmtp);
  }

  Future<void> stop() async {
    for (final s in _sockets) {
      s.destroy();
    }
    await _imap.close();
    await _smtp.close();
  }

  Stream<String> _lines(Socket s) {
    _sockets.add(s);
    s.done.ignore();
    return s
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .handleError((_) {});
  }

  void _onSmtp(Socket c) {
    c.write('220 fake ESMTP\r\n');
    StringBuffer? data;
    _lines(c).listen((l) {
      if (data != null) {
        if (l == '.') {
          sentMails.add(data.toString());
          data = null;
          c.write('250 queued\r\n');
        } else {
          data!.writeln(l);
        }
      } else if (l.startsWith('EHLO')) {
        c.write('250-fake\r\n250 AUTH PLAIN LOGIN\r\n');
      } else if (l.startsWith('AUTH')) {
        c.write('235 ok\r\n');
      } else if (l.startsWith('MAIL') && rejectMail) {
        c.write('550 rejected\r\n');
      } else if (l == 'DATA') {
        data = StringBuffer();
        c.write('354 go\r\n');
      } else {
        c.write('250 ok\r\n');
      }
    });
  }

  static String _unquote(String s) => s.trim().replaceAll('"', '');

  static List<int> _ids(String set, List<int> all) {
    final out = <int>[];
    for (final part in set.split(',')) {
      final r = part.split(':');
      int v(String s) => s == '*' ? (all.isEmpty ? 0 : all.last) : int.parse(s);
      final a = v(r.first), b = v(r.last);
      out.addAll(
        all.where((i) => i >= (a < b ? a : b) && i <= (a < b ? b : a)),
      );
    }
    return out;
  }

  void _onImap(Socket c) {
    c.write('* OK fake IMAP ready\r\n');
    String? selected;
    String? idleTag;
    String? appendTag;
    String? appendBox;
    var literalLeft = 0;
    List<FakeMessage> box() => folders[selected] ?? [];

    c.done.whenComplete(() => _idling.remove(c)).ignore();
    _lines(c).listen((l) {
      if (appendTag != null) {
        literalLeft -= utf8.encode(l).length + 2;
        if (literalLeft <= 0) {
          folders[appendBox]!.add(FakeMessage(_nextUid++, 'appended'));
          c.write('$appendTag OK APPEND done\r\n');
          appendTag = null;
        }
        return;
      }
      if (l.isEmpty) return;
      commands.add(l);
      if (l == 'DONE') {
        _idling.remove(c);
        if (answersDone) c.write('$idleTag OK IDLE done\r\n');
        return;
      }
      final sp = l.indexOf(' ');
      final tag = l.substring(0, sp);
      var cmd = l.substring(sp + 1);
      final uid = cmd.toUpperCase().startsWith('UID ');
      if (uid) cmd = cmd.substring(4);
      final verb = cmd.split(' ').first.toUpperCase();
      final args = cmd.length > verb.length
          ? cmd.substring(verb.length + 1)
          : '';
      void ok([String text = 'done']) => c.write('$tag OK $text\r\n');

      /// Messaggi indicati da un insieme di UID o numeri di sequenza.
      List<FakeMessage> pick(String set) {
        final b = box();
        if (uid) {
          final ids = _ids(set, b.map((m) => m.uid).toList());
          return b.where((m) => ids.contains(m.uid)).toList();
        }
        final ids = _ids(set, [for (var i = 1; i <= b.length; i++) i]);
        return [for (final i in ids) b[i - 1]];
      }

      switch (verb) {
        case 'CAPABILITY':
          c.write('* CAPABILITY IMAP4rev1 IDLE MOVE UIDPLUS UNSELECT\r\n');
          ok();
        case 'LOGIN':
          ok('[CAPABILITY IMAP4rev1 IDLE MOVE UIDPLUS UNSELECT] logged in');
        case 'LIST':
          for (final f in folders.keys) {
            c.write(
              '* LIST (\\HasNoChildren ${_special[f] ?? ''}) "/" "$f"\r\n',
            );
          }
          ok();
        case 'SELECT':
          selected = _unquote(args.split(' (').first);
          if (selected == 'INBOX') _known[c] = box().length;
          c
            ..write('* ${box().length} EXISTS\r\n')
            ..write('* 0 RECENT\r\n')
            ..write('* FLAGS (\\Seen \\Flagged \\Deleted \\Answered)\r\n')
            ..write('* OK [UIDVALIDITY 1] ok\r\n')
            ..write('* OK [UIDNEXT ${_nextUid + 1}] ok\r\n');
          ok('[READ-WRITE] selected');
        case 'UNSELECT' || 'CLOSE':
          selected = null;
          ok();
        case 'IDLE':
          idleTag = tag;
          _idling[c] = selected;
          c.write('+ idling\r\n');
          _announce(c);
        case 'FETCH':
          final set = args.split(' ').first;
          for (final m in pick(set)) {
            final seq = box().indexOf(m) + 1;
            final source = m.source;
            if (source != null && args.contains('[]')) {
              if (!args.contains('PEEK')) m.flags.add(r'\Seen');
              c.write(
                '* $seq FETCH (UID ${m.uid} FLAGS (${m.flags.join(' ')}) '
                'BODY[] {${utf8.encode(source).length}}\r\n$source)\r\n',
              );
              continue;
            }
            if (args.contains('(BODYSTRUCTURE)')) {
              c.write(
                '* $seq FETCH (UID ${m.uid} BODYSTRUCTURE ${m.structure})\r\n',
              );
              continue;
            }
            if (args.contains('BODY')) {
              if (!args.contains('PEEK')) m.flags.add(r'\Seen');
              final header = 'Subject: ${m.subject}\r\n\r\n';
              c.write('* $seq FETCH (UID ${m.uid} FLAGS ()');
              for (final id in RegExp(r'\[(\w+)\]').allMatches(args)) {
                final part = id[1] == 'HEADER' ? header : m.parts[id[1]]!;
                c.write(' BODY[${id[1]}] {${part.length}}\r\n$part');
              }
              c.write(')\r\n');
              continue;
            }
            c.write(
              '* $seq FETCH (UID ${m.uid} FLAGS (${m.flags.join(' ')}) '
              'RFC822.SIZE ${m.size} ENVELOPE ("Mon, 14 Dec 2026 10:00:00 +0000" '
              '"${m.subject}" (("Anna" NIL "anna" "example.com")) NIL NIL '
              '(("Mario" NIL "mario" "example.com")) NIL NIL NIL '
              '"<${m.uid}@x>"))\r\n',
            );
          }
          ok();
        case 'STORE':
          final parts = args.split(' ');
          final set = parts.first;
          final names = RegExp(r'\\\w+').allMatches(args).map((m) => m[0]!);
          for (final m in pick(set)) {
            parts[1].startsWith('-')
                ? m.flags.removeAll(names)
                : m.flags.addAll(names);
          }
          ok();
        case 'MOVE':
          if (rejectMove) {
            c.write('$tag NO cannot move\r\n');
            return;
          }
          final i = args.indexOf(' ');
          final target = _unquote(args.substring(i));
          final moved = pick(args.substring(0, i));
          final from = moved.map((m) => m.uid).join(',');
          final seqs = [for (final m in moved) box().indexOf(m) + 1];
          box().removeWhere(moved.contains);
          for (final m in moved) {
            m.uid = _nextUid++;
            folders[target]!.add(m);
          }
          final to = moved.map((m) => m.uid).join(',');
          c.write('* OK [COPYUID 1 $from $to] moved\r\n');
          for (final s in seqs.reversed) {
            c.write('* $s EXPUNGE\r\n');
          }
          ok();
        case 'EXPUNGE':
          box().removeWhere((m) => m.flags.contains(r'\Deleted'));
          ok();
        case 'APPEND':
          appendTag = tag;
          appendBox = _unquote(args.split(' (').first);
          literalLeft = int.parse(RegExp(r'\{(\d+)\}').firstMatch(l)![1]!);
          c.write('+ ready\r\n');
        default:
          ok();
      }
    });
  }
}
