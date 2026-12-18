# Analisi IA dei PDF allegati: piano

**Obiettivo:** trovare appuntamenti e scadenze anche nei PDF allegati, sul computer dell'utente.

**Architettura:** `pdf_reader.dart` trova i PDF di un'email e ne estrae il testo. `EventDetector` lo passa alle stesse regole sulle date e allo stesso modello usati per le email. `MailAnalyzer` scarica i PDF che non sono arrivati con il messaggio.

**Spec:** ../specs/2026-12-18-pdf-analysis-design.md

## Vincoli
- Unica dipendenza nuova: `pdfrx_engine`, usata solo in `lib/ai/pdf_reader.dart`.
- L'analisi non segna mai un'email come letta: le parti si chiedono con `BODY.PEEK` (`MailClient.fetchMessagePart` usa `BODY`).
- Testi in `app_en.arb` e `app_it.arb`, poi `flutter gen-l10n`. Il sito non si tocca.

## Casi da non dimenticare
1. PDF rovinato o con password: si salta, gli eventi del testo restano.
2. Connessione caduta durante il download: l'email non risulta analizzata.
3. PDF inviato come `application/octet-stream` con nome `.pdf`: si legge.
4. Email aperta da una cartella diversa da Posta in arrivo: il PDF si scarica da quella cartella.
5. Stessa data nel testo e nel PDF: un evento solo.

## Attività
### 1. Testo dei PDF
**File:** `lib/ai/pdf_reader.dart`, `test/pdf_reader_test.dart`, `test/support/fake_pdf.dart`
**Produce:** `List<ContentInfo> pdfPartsOf(MimeMessage)`, `Future<String> pdfText(Uint8List)` (vuoto se illeggibile), `maxPdfBytes`.

### 2. Analisi
**File:** `event_detector.dart`, `mail_analyzer.dart`, `ai_controller.dart`, `detected_event.dart`, relativi test
**Produce:** `AiController.readPdfs` / `setReadPdfs(bool)`, `DetectedEvent.attachment` (nome del PDF, vuoto per il testo), `EventDetector(loadPart: …)`.

### 3. Interfaccia e documentazione
**File:** `widgets/events.dart`, `widgets/settings_dialog.dart`, ARB, `README.md`
Interruttore sotto quelli dell'IA, nome del PDF nella scheda, voce "Coming soon" tolta.

### 4. Verifica
`flutter analyze`, `flutter test`, `flutter build windows` con `pdfium.dll` nella cartella dell'app.
