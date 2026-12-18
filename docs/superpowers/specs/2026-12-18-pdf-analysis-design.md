# Analisi IA dei PDF allegati

Approvato il 18/12/2026.

## Perché
Non perdere le scadenze e gli appuntamenti scritti solo in un PDF allegato: bollette, convocazioni, biglietti.

## Cosa
- L'interruttore "Analizza i PDF allegati" nelle Impostazioni diventa attivabile. Parte spento e compare solo con l'IA locale accesa.
- Gli eventi trovati nei PDF compaiono nelle stesse schede, con la frase di origine e il nome del PDF.
- Vale per le email aperte, quelle nuove e quelle rilette con "Rileggi", con le regole attuali su batteria e "già letta".

## Regole
- I PDF si leggono sul computer e non vengono inviati a nessun servizio.
- Si saltano i PDF oltre 10 MB. Di ogni PDF si analizza solo la prima parte del testo (`maxTextLength`, come per le email).
- I PDF protetti da password o illeggibili si ignorano: l'email si analizza comunque.
- Se il server non risponde, l'email non risulta analizzata e si riprova.
- Lo stesso evento nel testo e nel PDF compare una volta sola; vale quello del testo.
- Le email già analizzate non si rileggono da sole: per le ultime 40 c'è "Rileggi".

## Approcci
- **A) `pdfrx_engine` (scelto):** PDFium, licenza MIT, legge il testo in un isolate e include la libreria nativa.
- **B) `syncfusion_flutter_pdf`:** solo Dart, ma con licenza commerciale.
- **C) Il modello legge le pagine come immagini:** coprirebbe le scansioni, ma serve un modello con la visione e molto più tempo.
- **Testo dell'email e PDF**: si classificano separatamente, uno alla volta (scelto). Unirli supererebbe il contesto del modello e toglierebbe la certezza su quale file contiene la data.

## Fuori ambito
OCR delle scansioni, anteprima dei PDF nell'app, riassunti dei PDF. Il sito non si modifica: lo aggiorna l'utente (`AI_Rules.md`).
