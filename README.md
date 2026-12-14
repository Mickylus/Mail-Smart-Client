# Mail Smart

Client email in Flutter per account IMAP/SMTP (Gmail, iCloud, Yahoo, Libero, Aruba, domini aziendali…).
Le funzioni di intelligenza artificiale locale (rilevamento eventi, analisi PDF, Google Calendar) sono in arrivo e nell'app compaiono in grigio con l'etichetta "Coming soon".

## Cosa fa

- Accesso con email e password, con ricerca automatica dei server e configurazione manuale come alternativa
- Più account, da cambiare dalla barra laterale
- Cartelle del server (Posta in arrivo, Inviati, Bozze, Archivio, Spam, Cestino e cartelle personali)
- Lista con caricamento progressivo, filtri Tutte / Non lette / Speciali, ricerca sul server
- Nuove email in tempo reale (IMAP IDLE, oppure controllo periodico)
- Lettura di email HTML e di testo, link cliccabili, download degli allegati
- Scrivi, Rispondi, Rispondi a tutti, Inoltra, con allegati
- Archivia, Elimina, Speciale, Segna come non letto
- Tema chiaro (palette Taupe) e tema scuro (palette Graphite), oppure quello del sistema

Le password stanno nel portachiavi del sistema (`flutter_secure_storage`), le altre impostazioni in `shared_preferences`.

## Avvio

```bash
flutter pub get
flutter run -d windows   # oppure macos, linux, android, ios
```

Su **Windows** serve la Modalità sviluppatore, perché i plugin usano collegamenti simbolici:
`start ms-settings:developers` → attiva "Modalità sviluppatore".

La versione **web** non è supportata: IMAP e SMTP hanno bisogno di connessioni TCP dirette, che il browser non permette.

## Password per le app

Gmail, iCloud e Yahoo non accettano la password normale da client IMAP esterni:

- **Gmail:** attiva la verifica in due passaggi, poi crea una password su https://myaccount.google.com/apppasswords
- **iCloud:** account.apple.com → Accesso e sicurezza → Password specifiche per le app
- **Yahoo:** Sicurezza dell'account → Genera password per app

Outlook.com / Hotmail richiedono l'accesso OAuth di Microsoft, non ancora supportato.

## Struttura

```
lib/
  data/account_store.dart   account salvati, password nel portachiavi, ricerca automatica dei server
  data/mail_service.dart    connessione IMAP/SMTP (enough_mail), cartelle, messaggi, invio
  screens/                  accesso (setup_screen) e schermata principale (home_screen)
  widgets/                  barra laterale, lista, lettura, scrittura, impostazioni
  theme/                    palette chiara/scura (palette.dart) e tema Material (app_theme.dart)
```
