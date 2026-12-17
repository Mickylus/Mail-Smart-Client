# Background, notifiche e momento del rilevamento

Approvato il 17/12/2026.

## Perché
Non perdere email e scadenze senza dover tenere l'app davanti.

## Cosa
- **Rilevamento eventi**: nelle impostazioni dell'IA si sceglie "All'arrivo" (predefinito) o "Quando apro l'email".
- **Chiusura**: la X nasconde l'app nell'area di notifica (predefinito) oppure la termina, secondo le impostazioni. Un clic sull'icona riapre; il menu ha "Apri" ed "Esci". La prima volta un avviso spiega che l'app è ancora attiva.
- **Avvio con Windows**: spento all'inizio. L'app parte nascosta. La disinstallazione toglie anche l'avvio automatico.
- **Notifica email**: mittente e oggetto; un clic apre l'email. Se ne arrivano molte insieme, una sola riassuntiva. Non compare con l'app in primo piano.
- **Notifica evento**: titolo, data e ora; un clic apre l'email. Solo con il rilevamento "All'arrivo".
- Le due notifiche hanno interruttori separati, entrambi accesi.
- Gli avvisi valgono per **tutti gli account**, non solo per quello attivo.

## Regole
- Si avvisa solo per la Posta in arrivo, per email non lette arrivate mentre l'app è attiva. Dopo una caduta di rete o una sospensione si recuperano quelle perse.
- Senza rete all'avvio si riprova da soli.
- Una sola copia dell'app: riaprirla mostra quella già attiva.
- "Esci" aspetta gli invii in corso. Se un invio fallisce la finestra torna visibile con la bozza.
- Un clic su una notifica non deve far perdere un'email che si sta scrivendo.
- Passando a "All'arrivo" non si analizza la posta vecchia.
- A batteria la ricerca automatica degli eventi resta in pausa, salvo scelta diversa.
- Solo Windows: altrove queste opzioni non compaiono.

## Aggiunte richieste durante i lavori
- **Aggiornamenti**: una volta al giorno l'app chiede a GitHub l'ultima versione. Se è più recente mostra una striscia con "Aggiorna", "Novità" e "Più tardi" (e una notifica, una volta per versione). "Aggiorna" scarica l'installer, ne verifica lo SHA-256, lo avvia e chiude l'app, che poi si riapre. La versione portatile apre la pagina di download. Si può disattivare.
- **Analisi a batteria**: interruttore nelle impostazioni dell'IA, spento all'inizio.

## Approcci
- **Finestra, icona e avvio automatico**
  - A) Codice nel runner C++ già personalizzato, con un canale verso Dart (scelto): nessuna dipendenza in più, e l'avvio nascosto va comunque gestito lì.
  - B) `window_manager`, `tray_manager`, `launch_at_startup`, `windows_single_instance`: meno codice nostro, ma quattro pacchetti da tenere aggiornati.
- **Notifiche**
  - A) `flutter_local_notifications_windows` (scelto): notifiche vere di Windows, il clic dice quale è stata premuta. È solo la parte Windows: le altre piattaforme non cambiano.
  - B) Fumetti dell'icona: nessun pacchetto, ma il clic non dice quale notifica era.
- **Controllo della posta**
  - A) Una connessione per account sempre ferma sulla Posta in arrivo, separata da quella dell'interfaccia (scelto): funziona qualunque cartella sia aperta.
  - B) Riusare la connessione dell'interfaccia: una in meno, ma non vede la Posta in arrivo quando si guarda un'altra cartella.

## Fuori ambito
Notifiche sugli altri sistemi, promemoria prima di un evento, orari di silenzio, scelta per singolo account.
