# Invio rapido, layout ridimensionabile, gestione email e sfondi

Approvato il 15/12/2026 (variante A: sfondo su tutta la finestra).

## Perché
Rendere Mail Smart comoda su qualsiasi schermo e nell'uso quotidiano, non solo su quello di chi la sviluppa.

## Cosa
- **Invio**: la finestra di scrittura si chiude subito, la spedizione continua in background. Se fallisce si riapre con testo e allegati. Chiudendo l'app si attende l'invio in corso.
- **Copia in Inviati**: salvata dopo, su una connessione separata. Gmail e Microsoft 365 la salvano da soli.
- **Layout**: colonne trascinabili e ricordate; sotto 1100 px barra laterale a icone; sotto 700 px una colonna sola. Finestra di scrittura ridimensionabile.
- **Barra in alto** e **tasto destro** con gli stessi comandi; Ctrl/Maiusc+clic per la selezione multipla.
- **Trascinamento** su una cartella (sposta) o sul Cestino (elimina), con Annulla. Eliminazione definitiva solo con conferma.
- **Sfondi** disegnati via codice, varianti chiara e scura, scelti dalle Impostazioni.

## Causa dei 30 secondi
`MailClient.sendMessage` attende anche l'APPEND in Inviati, che prima deve chiudere l'IDLE. Se il server non risponde a DONE si attende l'intero `defaultResponseTimeout` (30 s). Riprodotto in `test/send_test.dart`: 30.063 ms contro 113 ms.

## Approcci
- Sfondo: A) tutta la finestra con pannelli sopra (scelto) / B) solo barra laterale e aree vuote (più sobrio, poco visibile).
- Invio: in background (scelto) / attendere solo l'SMTP (la finestra resta bloccata 1-3 s).

## Fuori ambito
Funzioni IA, immagini personali come sfondo, posta in uscita persistente tra un avvio e l'altro.
