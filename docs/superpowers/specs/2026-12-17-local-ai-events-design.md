# IA locale: motore ed eventi rilevati

Approvato il 17/12/2026. Modello: Qwen3.5 2B (vedi "Prova dei modelli").

## Perché
Non perdere appuntamenti e scadenze sepolti nelle email, senza rinunciare alla privacy: l'app e il sito promettono che le email non lasciano il computer.

## Cosa
- **Attivazione**: IA spenta all'inizio. Nelle Impostazioni si attiva, si vede quanto pesa il download e si può rimuovere il modello.
- **Email aperta**: al posto del riquadro "Coming soon", una scheda per ogni evento, con titolo, data, ora se scritta, e la frase da cui è stato ricavato. Pulsanti **Aggiungi al calendario** e **Ignora**. Senza eventi non compare nulla.
- **Barra laterale**: "Eventi rilevati" elenca i prossimi eventi, ognuno collegato alla sua email.
- **Elenco**: il filtro "Con eventi" mostra i messaggi caricati che hanno eventi non ignorati.
- **Calendario**: apre Google Calendar già compilato nel browser, oppure salva un file `.ics`. Nulla parte senza un clic.
- **Inviti**: gli allegati `text/calendar` si leggono direttamente, senza IA. Funzionano anche senza modello.
- **Analisi in background**: solo le email nuove in Posta in arrivo dell'account attivo. L'email aperta ha la precedenza.

## Regole
- L'analisi non segna mai le email come lette.
- Le date e le ore le trova e le calcola il codice, con regole in italiano e inglese. Il modello riceve l'elenco e per ogni data dice solo se è un appuntamento, una scadenza, un impegno annullato o altro, e propone un titolo. Senza date future il modello non parte.
- L'analisi in background si ferma quando il portatile è a batteria. L'email aperta si analizza comunque.
- L'interfaccia non si blocca mai: il modello gira fuori dal thread della UI e si scarica dalla memoria quando non serve.
- Il testo delle email non è fidato. Il modello può solo riempire uno schema fisso (tipo e titolo) e non può avviare azioni.
- La frase mostrata è quella in cui il codice ha trovato la data. Le date inesistenti o precedenti all'invio si scartano.
- Un evento ignorato non ricompare. Ogni email si analizza una volta sola, anche dopo un riavvio.
- Gli eventi restano sul dispositivo e si cancellano quando si rimuove l'account.
- Il file del modello si verifica con SHA-256 prima dell'uso. Un download interrotto riprende.

## Approcci
- **Motore**
  - A) Pacchetto `llamadart` (scelto): licenza MIT, llama.cpp integrato, CPU e Vulkan su Windows, uscita vincolata a uno schema JSON. Contro: progetto giovane, API che cambiano spesso. Si fissa la versione e lo si isola dietro una nostra interfaccia.
  - B) `llama-server.exe` incluso nell'installer: lo stesso motore, ma con un processo e una porta locale da gestire, e non adatto ad Android e iOS.
  - C) Ollama: poco codice, ma l'utente deve installare un altro programma.
- **Chi trova le date**
  - A) Il codice trova le date, il modello le classifica (scelto): date mai inventate, risposte brevi. Contro: una data scritta in un modo non previsto sfugge.
  - B) Il modello fa tutto: copre più modi di scrivere, ma con un modello piccolo inventa (vedi sotto).
- **Google Calendar**
  - A) Link già compilato + `.ics` (scelto): nessun accesso all'account Google.
  - B) API di Google: aggiunge senza passare dal browser, ma richiede OAuth e la verifica dell'app. Senza verifica il limite è di 100 utenti.
- **Quali email**
  - A) Tutte le nuove, in background, con filtro sulle date (scelto).
  - B) Solo quelle aperte: più leggero, ma non avvisa di ciò che non si è letto.

## Prova dei modelli
Email finte, su Intel Core Ultra 7 255H, solo CPU, 6 thread. Gruppo 1: 14 email, usate anche per scrivere le regole sulle date. Gruppo 2: 12 email più insidiose, scritte dopo e senza ritoccare le regole.

| Modello (Q4_K_M) | Chi trova le date | Gruppo | Perfette | Giusti | Inventati | Persi | Mediana | RAM di picco |
|---|---|---|---|---|---|---|---|---|
| Qwen3.5 0.8B | modello | 1 | 0/14 | 1 | 67 | 12 | 5,7 s | 1,2 GB |
| Qwen3.5 0.8B | codice | 1 | 11/14 | 12 | 2 | 1 | 0,9 s | 1,3 GB |
| Qwen3.5 2B | modello | 1 | 6/14 | 6 | 8 | 7 | 3,9 s | 2,0 GB |
| **Qwen3.5 2B** | **codice** | 1 | 12/14 | 13 | 2 | 0 | 1,7 s | 2,4 GB |
| **Qwen3.5 2B** | **codice** | 2 | 8/12 | 7 | 3 | 2 | 1,7 s | 2,4 GB |

**Scelta: Qwen3.5 2B con le date trovate dal codice** (1,2 GB, Apache 2.0). Il modello da 0,8B è più veloce, ma scambia iscrizioni e scadenze.

Errori da correggere nel codice, non nel modello:
- "23/12" senza anno e "verso le 20" non riconosciuti.
- Due orari consecutivi dello stesso viaggio (partenza e arrivo) diventano due eventi.

Errori del modello, accettati nella prima versione perché c'è "Ignora": una riunione spostata tenuta anche con la vecchia data, la data di uscita di un prodotto, la scadenza di una garanzia.

Non provati: Qwen3.5 4B, Gemma 4 E2B, Llama 3.2 3B e, per il metodo scelto, Vulkan. Sono 26 email finte: bastano a scegliere, non a stimare la precisione sulle email vere. I tempi sono di un processore recente: su un PC più vecchio saranno più alti.

## Testi da aggiornare
- Le Impostazioni citano Llama: va indicato il modello scelto.
- README e sito: cosa fa l'IA, cosa si scarica e da dove (Hugging Face), e che il clic su Google Calendar invia quell'evento a Google.

## Fuori ambito
Riassunti, analisi dei PDF e aiuto nella scrittura: restano "Coming soon" e arrivano dopo, in quest'ordine. Fuori anche notifiche di sistema, email arrivate prima dell'attivazione (salvo quando si aprono) e account non attivi.
