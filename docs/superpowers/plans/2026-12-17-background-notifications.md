# Background e notifiche: piano

**Goal:** Mail Smart resta attiva a finestra chiusa e avvisa di email ed eventi di tutti gli account.

**Architecture:** Un `MailMonitor` creato in `main` tiene per ogni account una connessione sulla Posta in arrivo e un `MailAnalyzer` (estratto da `MailService`, che lo riusa). `Desktop` parla con il runner C++ per finestra, icona e avvio automatico. `Notifier` mostra le notifiche, `MailOpener` porta all'email cliccata.

**Tech Stack:** Flutter 3.50.3, enough_mail, flutter_local_notifications_windows, Win32.

**Spec:** [design](../specs/2026-12-17-background-notifications-design.md)

## Global Constraints
- Testi in italiano e inglese (`app_it.arb`, `app_en.arb`).
- Solo Windows; altrove e nei test senza canale nativo tutto resta inattivo.
- L'analisi e il controllo non segnano mai le email come lette.

## Review Focus
- Rete assente all'avvio automatico: si riprova da soli.
- Account rimosso o password cambiata mentre è controllato: la connessione si chiude o si rifà.
- Clic su una notifica mentre si scrive un'email: la bozza resta, l'email si apre dopo.
- Stesso evento in invito e promemoria: una sola notifica.
- Email già letta da un altro dispositivo: nessuna notifica.

## Task 1: Quando rilevare
- [ ] `AiController.onArrival` (bool, predefinito true) e `setOnArrival(bool)`; riaccendendolo `enabledSince` diventa adesso. Test in `ai_controller_test.dart`.
- [ ] `lib/ai/mail_analyzer.dart`: `MailAnalyzer(account, password)` con `events`, `open`, `analyzeNew(list, box)`, `onFound`. `MailService(account, pwd, {MailAnalyzer? analyzer})`.
- [ ] `EventDetector.onFound(MimeMessage, List<DetectedEvent>)`: solo email in background, solo eventi non già noti. Test in `event_detector_test.dart`.

## Task 2: Controllo di tutti gli account
- [ ] `lib/background/mail_monitor.dart`: `MailMonitor(accounts)`, `start()`, `analyzerFor(account, password)`, `onMail`, `onEvents`. Test in `mail_monitor_test.dart`: avvisa per un account non attivo, non per le email già presenti o lette, riprova senza rete, smette dopo la rimozione.

## Task 3: Finestra, icona, avvio
- [ ] Runner: `--background`, `--quit`, copia unica, icona, chiusura nascosta, chiave `Run`.
- [ ] `lib/background/desktop.dart`: `Desktop` con `closeToTray`, `autostart`, `show()`, `isForeground()`. Test con un canale finto.
- [ ] Installer: chiude l'app e toglie l'avvio automatico alla disinstallazione.

## Task 4: Notifiche
- [ ] `lib/background/notifier.dart`: raggruppa per 2 secondi; fino a 3 email una notifica ciascuna, oltre una riassuntiva. Test in `notifier_test.dart`.
- [ ] `lib/background/mail_opener.dart`: destinazione in attesa finché c'è una finestra di dialogo sopra. Test nell'app con due account.

## Task 5: Impostazioni e documenti
- [ ] Sezioni nelle Impostazioni, testi, README e sito.

## Task 6: Verifica
- [ ] `flutter analyze`, `flutter test`, build release e prova reale di X, icona, copia unica, avvio nascosto, uscita e notifiche.
