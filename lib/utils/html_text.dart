import 'dart:math';

import 'package:enough_mail/enough_mail.dart' show MimeMessage;
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

/// Testo leggibile di un'email HTML: gli a capo sono quelli che si vedono,
/// non quelli del codice sorgente.
String htmlToText(String html) {
  final document = html_parser.parse(html);
  final writer = _TextWriter();
  final body = document.body;
  if (body != null) writer.children(body);
  return writer.text;
}

/// Testo semplice di un messaggio (per le citazioni e per l'analisi).
String plainTextOf(MimeMessage m) {
  final plain = m.decodeTextPlainPart();
  if (plain != null && plain.trim().isNotEmpty) {
    return plain
        .replaceAll(RegExp(r'[ \t]*\r?\n'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
  return htmlToText(m.decodeTextHtmlPart() ?? '');
}

/// Cita [text] con `>`, senza spazi tra i livelli (`>> `).
String quoteText(String text) => text
    .split('\n')
    .map(
      (l) => l.isEmpty
          ? '>'
          : l.startsWith('>')
          ? '>$l'
          : '> $l',
    )
    .join('\n');

class _TextWriter {
  final _out = StringBuffer();

  /// A capo e spazi si scrivono solo quando arriva altro testo.
  int _newlines = 0;
  bool _space = false;

  /// Appena scritto il trattino di un elenco: il testo resta sulla riga.
  bool _afterMarker = false;
  int _listDepth = 0;

  String get text => _out.toString().trimRight();

  static const _skipped = {
    'head', 'style', 'script', 'title', 'template', //
  };
  static const _blocks = {
    'address', 'article', 'center', 'dd', 'div', 'dl', 'dt', 'figure', //
    'footer', 'form', 'header', 'main', 'ol', 'section', 'table', 'tr', 'ul',
  };
  static const _paragraphs = {'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'hr'};

  static final _whitespace = RegExp(r'[\s ]+');
  static final _invisible = RegExp('[­͏​﻿]');
  static final _hidden = RegExp(r'display\s*:\s*none', caseSensitive: false);
  static final _noMargin = RegExp(
    r'margin(-bottom)?\s*:\s*0(?![.\d]*[1-9])[a-z]*\s*(;|$)',
    caseSensitive: false,
  );

  void _break(int lines) {
    if (_afterMarker) return;
    _newlines = max(_newlines, lines);
  }

  void _raw(String s) {
    if (_out.isNotEmpty) {
      if (_newlines > 0) {
        _out.write('\n' * min(_newlines, 2));
      } else if (_space) {
        _out.write(' ');
      }
    }
    _out.write(s);
    _newlines = 0;
    _space = false;
    _afterMarker = false;
  }

  void _text(String s) {
    final words = s.replaceAll(_invisible, '').split(_whitespace);
    for (var i = 0; i < words.length; i++) {
      if (i > 0) _space = true;
      if (words[i].isNotEmpty) _raw(words[i]);
    }
  }

  void children(Node parent) => parent.nodes.forEach(_node);

  void _node(Node node) {
    if (node is Text) return _text(node.data);
    if (node is! Element) return;
    final tag = node.localName ?? '';
    final style = node.attributes['style'] ?? '';
    if (_skipped.contains(tag) || _hidden.hasMatch(style)) return;

    if (tag == 'br') {
      _newlines++;
    } else if (tag == 'pre') {
      _break(2);
      final lines = node.text.replaceAll('\r', '').trimRight();
      if (lines.isNotEmpty) _raw(lines);
      _break(2);
    } else if (tag == 'blockquote') {
      final inner = (_TextWriter()..children(node)).text;
      if (inner.isEmpty) return;
      _break(2);
      _raw(quoteText(inner));
      _break(2);
    } else if (tag == 'li') {
      _listItem(node);
    } else if (tag == 'td' || tag == 'th') {
      _space = true;
      children(node);
      _space = true;
    } else if (_paragraphs.contains(tag)) {
      // I paragrafi di Outlook sono righe semplici, senza spazio intorno.
      final tight =
          node.classes.contains('MsoNormal') || _noMargin.hasMatch(style);
      _block(node, tight ? 1 : 2);
    } else if (_blocks.contains(tag)) {
      final list = tag == 'ul' || tag == 'ol';
      if (list) _listDepth++;
      _block(node, 1);
      if (list) _listDepth--;
    } else {
      children(node);
    }
  }

  void _block(Element node, int lines) {
    _break(lines);
    final before = _out.length;
    children(node);
    // Un paragrafo con solo &nbsp; è una riga vuota voluta.
    final spacer =
        _out.length == before &&
        const {'p', 'div'}.contains(node.localName) &&
        node.text.contains(' ');
    if (spacer) _newlines++;
    _break(lines);
  }

  void _listItem(Element node) {
    final list = node.parent;
    final marker = list?.localName == 'ol'
        ? '${list!.children.where((e) => e.localName == 'li').toList().indexOf(node) + 1}.'
        : '-';
    _break(1);
    _raw('${'  ' * max(0, _listDepth - 1)}$marker');
    _space = true;
    _afterMarker = true;
    children(node);
    _afterMarker = false;
    _break(1);
  }
}
