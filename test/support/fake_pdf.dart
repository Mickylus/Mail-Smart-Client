import 'dart:convert';
import 'dart:typed_data';

/// PDF minimo ma valido, con una pagina per ogni elenco di righe. Con [locked]
/// chiede una password che nessuno conosce.
Uint8List fakePdf(List<List<String>> pages, {bool locked = false}) {
  final objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Count ${pages.length} /Kids '
        '[${[for (var i = 0; i < pages.length; i++) '${4 + i * 2} 0 R'].join(' ')}] >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  for (final (i, lines) in pages.indexed) {
    final content =
        'BT /F1 12 Tf 14 TL 50 780 Td '
        '${lines.map((l) => '(${l.replaceAllMapped(RegExp(r'[()\\]'), (m) => '\\${m[0]}')}) Tj T*').join(' ')} ET';
    objects
      ..add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 3 0 R >> >> /Contents ${5 + i * 2} 0 R >>',
      )
      ..add('<< /Length ${content.length} >>\nstream\n$content\nendstream');
  }
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final (i, o) in objects.indexed) {
    offsets.add(out.length);
    out.write('${i + 1} 0 obj\n$o\nendobj\n');
  }
  final xref = out.length;
  out.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    out.write('${'$o'.padLeft(10, '0')} 00000 n \n');
  }
  final hex = 'ab' * 32;
  final encrypt = locked
      ? '/ID [<${'01' * 16}> <${'01' * 16}>] /Encrypt '
            '<< /Filter /Standard /V 1 /R 2 /P -4 /O <$hex> /U <$hex> >> '
      : '';
  out.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R $encrypt>>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return latin1.encode(out.toString());
}
