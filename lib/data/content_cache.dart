import 'package:enough_mail/enough_mail.dart';

/// Contenuti delle ultime email aperte, per riaprirle subito.
///
/// Il limite è sul peso, non solo sul numero: bastano poche email con foto o
/// allegati per occupare gigabyte.
class ContentCache {
  ContentCache({this.maxCount = 40, this.maxBytes = 48 * 1024 * 1024});

  final int maxCount;
  final int maxBytes;

  /// Dalla meno usata alla più recente.
  final _items = <String, ({MimeMessage message, int bytes})>{};

  int get length => _items.length;
  int get bytes => _items.values.fold(0, (sum, e) => sum + e.bytes);

  MimeMessage? operator [](String? key) {
    final item = _items.remove(key);
    if (item == null) return null;
    return (_items[key!] = item).message;
  }

  /// Da richiamare anche quando a un messaggio si aggiunge un allegato. Un
  /// messaggio che da solo supera il limite non si conserva.
  void put(String key, MimeMessage message) {
    _items.remove(key);
    final size = sizeOf(message);
    if (size > maxBytes) return;
    _items[key] = (message: message, bytes: size);
    var total = bytes;
    while (_items.length > maxCount || total > maxBytes) {
      total -= _items.remove(_items.keys.first)!.bytes;
    }
  }

  void remove(String key) => _items.remove(key);

  /// Ogni parte conserva una copia del proprio testo, oltre a quella del
  /// messaggio intero: si contano tutte.
  static int sizeOf(MimeMessage message) => message.allPartsFlat.fold(
    0,
    (sum, part) => sum + (part.mimeData?.size ?? 0),
  );
}

/// Copia di un'email dell'elenco, in cui scaricare il contenuto. Con i messaggi
/// grandi enough_mail scrive le parti nell'oggetto che riceve: usando quello
/// dell'elenco resterebbero in memoria finché la cartella è aperta.
MimeMessage envelopeOf(MimeMessage m) => MimeMessage()
  ..uid = m.uid
  ..sequenceId = m.sequenceId
  ..guid = m.guid
  ..modSequence = m.modSequence
  ..size = m.size
  ..flags = m.flags == null ? null : [...m.flags!]
  ..internalDate = m.internalDate
  ..envelope = m.envelope
  ..headers = m.headers == null ? null : [...m.headers!];
