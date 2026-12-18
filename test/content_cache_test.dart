import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/data/content_cache.dart';

MimeMessage _mail(int size) => MimeMessage.parseFromText(
  'Subject: x\r\nContent-Type: text/plain\r\n\r\n${'a' * size}\r\n',
);

void main() {
  test('tiene le più recenti entro il peso massimo', () {
    final cache = ContentCache(maxBytes: 10000);
    for (var i = 0; i < 5; i++) {
      cache.put('$i', _mail(4000));
    }
    expect(cache.bytes, lessThanOrEqualTo(10000));
    expect(cache['4'], isNotNull);
    expect(cache['0'], isNull);
  });

  test('riaprire un\'email la tiene in memoria più a lungo', () {
    final cache = ContentCache(maxCount: 2);
    cache
      ..put('a', _mail(1))
      ..put('b', _mail(1));
    expect(cache['a'], isNotNull);
    cache.put('c', _mail(1));
    expect(cache['a'], isNotNull);
    expect(cache['b'], isNull);
  });

  test('un\'email oltre il limite non si conserva', () {
    final cache = ContentCache(maxBytes: 10000)..put('a', _mail(100));
    cache.put('foto', _mail(20000));
    expect(cache['foto'], isNull);
    expect(cache['a'], isNotNull);
  });

  test('conta gli allegati scaricati dopo', () {
    final cache = ContentCache(maxBytes: 10000);
    final m = _mail(100);
    cache.put('a', m);
    m.setPart('2', MimePart()..mimeData = _mail(20000).mimeData);
    cache.put('a', m);
    expect(cache['a'], isNull);
  });
}
