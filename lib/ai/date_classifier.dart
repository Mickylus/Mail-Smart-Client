import 'date_finder.dart';

enum DateKind { appointment, deadline, cancelled, other }

/// Cosa rappresenta una data trovata nell'email, e un titolo per l'evento.
typedef DateLabel = ({DateKind kind, String title});

/// Decide quali date sono impegni. Le date arrivano già calcolate.
abstract class DateClassifier {
  /// Un'etichetta per ognuna delle [dates], nello stesso ordine.
  Future<List<DateLabel>> classify({
    required String subject,
    required String body,
    required List<FoundDate> dates,
  });

  /// Libera la memoria; alla prossima richiesta il modello si ricarica.
  Future<void> release();
}
