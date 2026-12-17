# IA locale ed eventi rilevati: piano

> **Per chi esegue:** usare superpowers:executing-plans, un'attività alla volta. Ogni attività: prima il test che fallisce, poi il codice, poi `flutter analyze` e `flutter test`.

**Obiettivo:** trovare appuntamenti e scadenze nelle email, sul computer dell'utente, e portarli in calendario con un clic.

**Architettura:** il codice trova e calcola le date; un modello locale le classifica e propone un titolo. Una coda per account analizza l'email aperta per prima e poi le nuove. I risultati stanno in un archivio per account, che alimenta lettura, barra laterale e filtro.

**Tecnologie:** Flutter, enough_mail, `llamadart` 0.31.0 (versione esatta).

**Spec:** ../specs/2026-12-17-local-ai-events-design.md

## Vincoli
- Unica dipendenza nuova: `llamadart: 0.31.0`, usata solo in `lib/ai/llama_classifier.dart`.
- Modello: `unsloth/Qwen3.5-2B-GGUF`, file `Qwen3.5-2B-Q4_K_M.gguf`, SHA-256 `aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223`.
- Testi in `app_en.arb` e `app_it.arb`, poi `flutter gen-l10n`. Commenti in italiano, come nel resto del codice.
- L'analisi non segna mai un'email come letta.
- I test non scaricano e non avviano il modello: usano un classificatore finto.

## Casi da non dimenticare
1. Account cambiato o rimosso durante un'analisi: il risultato si scarta, niente errori (attività 5).
2. Download interrotto, disco pieno o file rovinato: si può riprovare, il file non valido non si usa mai (attività 4).
3. Date impossibili come "31/02/2027" o numeri di fattura "12.10.2026/4": nessun evento (attività 1).
4. Email enormi o con decine di date: testo e numero di date limitati (attività 1 e 5).
5. Email spostata o eliminata dopo l'analisi: l'evento resta, aprirlo mostra un avviso e non un errore (attività 6).

## Attività

### 1. Date nel testo
**File:** `lib/ai/date_finder.dart`, `test/date_finder_test.dart`
**Produce:** `class FoundDate { DateTime date; bool hasTime; String quote; }`, `List<FoundDate> findDates(String subject, String body, DateTime sent)` (al massimo 5, in ordine di comparsa).
- [x] Test con le email della prova: date complete, senza anno, "domani", "lunedì prossimo", "23/12", "verso le 20", AM/PM, "10.40".
- [x] Partenza e arrivo dello stesso viaggio in righe vicine: solo la partenza.
- [x] Date passate, impossibili, codici e testo senza date: lista vuota.
- [x] "martedì 5 gennaio" scritto a dicembre: anno dopo.

### 2. Evento, inviti e calendario
**File:** `lib/ai/detected_event.dart`, `lib/ai/calendar.dart`, `test/calendar_test.dart`
**Produce:** `DetectedEvent` (`id`, `messageKey`, `mailboxPath`, `uid`, `subject`, `title`, `start`, `end?`, `hasTime`, `quote`, `location`, `ignored`, `toJson`/`fromJson`, `copyWith`), `String messageKey(MimeMessage, String path)` (Message-ID, altrimenti cartella + UID), `List<IcsEntry> parseIcs(String)`, `String buildIcs(DetectedEvent)`, `Uri googleCalendarUri(DetectedEvent)`.
- [x] `parseIcs`: righe spezzate, `DTSTART` in UTC, con `TZID` e solo data; `METHOD:CANCEL` e `STATUS:CANCELLED` ignorati; testo rovinato = lista vuota.
- [x] `buildIcs`: caratteri speciali protetti, righe CRLF; un evento senza ora dura tutto il giorno.
- [x] `googleCalendarUri`: `action=TEMPLATE`, titolo e date corretti, un'ora di durata se manca la fine. La frase dell'email non si invia.

### 3. Archivio
**File:** `lib/ai/event_store.dart`, `test/event_store_test.dart`; modifica `lib/data/account_store.dart` (pulizia in `remove`)
**Produce:** `class EventStore extends ChangeNotifier`: `EventStore(String accountId)`, `load()`, `isAnalyzed(key)`, `save(key, events)`, `ignore(id)`, `eventsFor(key)`, `List<DetectedEvent> upcoming(DateTime now)`, `static Future<void> clear(String accountId)`.
- [x] Un ignorato resta ignorato dopo un riavvio; `upcoming` è ordinato e senza ignorati; rimosso l'account non resta nulla.
- [x] Massimo 2000 email ricordate; eventi passati da oltre 30 giorni eliminati.

### 4. Modello: scaricare, verificare, rimuovere
**File:** `lib/ai/ai_controller.dart`, `test/ai_controller_test.dart`
**Produce:** `AiController.instance` (`ChangeNotifier`): `enabled`, `status` (`absent`, `downloading`, `verifying`, `ready`, `error`), `progress`, `supported` (solo Windows), `load()`, `setEnabled(bool)`, `download()`, `cancel()`, `remove()`, `modelPath`.
- [x] Test con un server HTTP locale: download, ripresa con `Range`, hash errato = file cancellato ed errore, annullamento, rimozione.

### 5. Classificatore e coda
**File:** `lib/ai/date_classifier.dart` (interfaccia), `lib/ai/llama_classifier.dart`, `lib/ai/event_detector.dart`, `test/event_detector_test.dart`; modifica `lib/data/mail_service.dart`, `test/support/fake_mail_server.dart` (testo dei messaggi)
**Produce:** `abstract class DateClassifier { Future<List<DateLabel>> classify({subject, body, dates}); Future<void> release(); }`; `EventDetector.analyze(MimeMessage full, String path, {bool urgent})`.
- [x] Verificare nel sorgente di `llamadart` che il modello giri in un isolate separato; altrimenti crearne uno.
- [x] Inviti `.ics` senza modello; senza date il modello non parte; `cancelled` e `other` non diventano eventi.
- [x] Testo limitato a 6000 caratteri. Errore del modello: l'email non risulta analizzata.
- [x] L'email aperta passa davanti; a batteria si fermano solo quelle in background.
- [x] Le nuove email si scaricano con `markAsSeen: false`: il test controlla che il server non riceva `\Seen`.
- [x] Modello rilasciato dopo 2 minuti di inattività.

### 6. Interfaccia
**File:** `lib/widgets/events.dart`, `test/events_ui_test.dart`; modifica `message_view.dart`, `message_list.dart`, `sidebar.dart`, `settings_dialog.dart`, `home_screen.dart`, `main.dart`, testi
- [x] Scheda nell'email con titolo, data, frase, **Aggiungi al calendario** (Google Calendar / file `.ics`) e **Ignora**; niente se non ci sono eventi.
- [x] "Eventi rilevati" nella barra laterale con numero e finestra con l'elenco; un clic apre l'email.
- [x] Filtro "Con eventi".
- [x] Impostazioni: interruttore, peso, avanzamento, annulla, rimuovi. PDF e riassunti restano "Coming soon"; Google Calendar sparisce, perché non serve più collegarlo.

### 7. Verifica, README e sito
- [x] `flutter analyze`, `flutter test`, `flutter build windows --release`; modello vero provato con `test/llama_classifier_test.dart`.
- [ ] Prova a mano nell'app installata, con un account vero.
- [x] README: funzione, download da Hugging Face, cosa va a Google, requisiti.
- [x] Sito (`website/index.html`, `website/js/i18n.js`): eventi disponibili, riassunti e PDF ancora in arrivo, peso del download, FAQ. Italiano e inglese allineati.
