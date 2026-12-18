// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get compose => 'Scrivi';

  @override
  String get settings => 'Impostazioni';

  @override
  String get close => 'Chiudi';

  @override
  String get cancel => 'Annulla';

  @override
  String get retry => 'Riprova';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get aiComingSoonTooltip => 'Funzione IA in arrivo';

  @override
  String get unknownSender => '(sconosciuto)';

  @override
  String get noSubject => '(nessun oggetto)';

  @override
  String get yesterday => 'Ieri';

  @override
  String passwordMissing(String email) {
    return 'Password non trovata per $email. Rimuovi e aggiungi di nuovo l\'account.';
  }

  @override
  String get selectMessage => 'Seleziona un messaggio';

  @override
  String get setupHintGmail =>
      'Gmail: attiva la verifica in due passaggi e crea una \"password per le app\" da myaccount.google.com/apppasswords. Usa quella qui sotto.';

  @override
  String get setupHintICloud =>
      'iCloud: genera una \"password specifica per app\" da account.apple.com.';

  @override
  String get setupHintYahoo =>
      'Yahoo: genera una \"password per app\" dalle impostazioni di sicurezza dell\'account.';

  @override
  String get setupHintOutlook =>
      'Outlook.com richiede l\'accesso OAuth di Microsoft, non ancora supportato: con la sola password il login potrebbe essere rifiutato.';

  @override
  String get setupDiscovering => 'Cerco i server di posta…';

  @override
  String get setupDiscoveryFailed =>
      'Non ho trovato i server per questo indirizzo. Inseriscili a mano (li trovi nelle istruzioni del tuo provider).';

  @override
  String setupSigningIn(String host) {
    return 'Accesso a $host…';
  }

  @override
  String get addAccount => 'Aggiungi account';

  @override
  String get setupTitle => 'Collega la tua email';

  @override
  String get setupSubtitle =>
      'Funziona con qualsiasi account IMAP/SMTP: Gmail, iCloud, Yahoo, Libero, Aruba, il dominio della tua azienda…';

  @override
  String get yourName => 'Il tuo nome';

  @override
  String get yourNameHint => 'Come ti vedranno i destinatari';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailInvalid => 'Inserisci un indirizzo email valido';

  @override
  String get passwordLabel => 'Password (o password per le app)';

  @override
  String get showPassword => 'Mostra password';

  @override
  String get hidePassword => 'Nascondi password';

  @override
  String get passwordRequired => 'Inserisci la password';

  @override
  String get manualSetup => 'Configurazione manuale dei server';

  @override
  String get pleaseWait => 'Attendi…';

  @override
  String get signIn => 'Accedi';

  @override
  String get passwordStaysLocal =>
      'La password resta su questo dispositivo, nel portachiavi del sistema.';

  @override
  String get required => 'Obbligatorio';

  @override
  String get invalidPort => 'Porta non valida';

  @override
  String get server => 'Server';

  @override
  String get port => 'Porta';

  @override
  String get security => 'Sicurezza';

  @override
  String get securityNone => 'Nessuna';

  @override
  String get usernameIfDifferent => 'Nome utente (se diverso dall\'email)';

  @override
  String get incomingServer => 'Posta in arrivo (IMAP)';

  @override
  String get outgoingServer => 'Posta in uscita (SMTP)';

  @override
  String get connecting => 'Connessione in corso…';

  @override
  String get sectionSmart => 'Smart';

  @override
  String get sectionAccounts => 'Account';

  @override
  String get detectedEvents => 'Eventi rilevati';

  @override
  String get aiSummaries => 'Riassunti IA';

  @override
  String get statusConnected => 'Connesso';

  @override
  String get statusConnecting => 'Connessione…';

  @override
  String get statusOffline => 'Non connesso';

  @override
  String get mailboxInbox => 'Posta in arrivo';

  @override
  String get mailboxSent => 'Inviati';

  @override
  String get mailboxDrafts => 'Bozze';

  @override
  String get mailboxTrash => 'Cestino';

  @override
  String get mailboxSpam => 'Spam';

  @override
  String get mailboxArchive => 'Archivio';

  @override
  String get mailboxStarred => 'Speciali';

  @override
  String get mailboxAll => 'Tutti i messaggi';

  @override
  String get menu => 'Menu';

  @override
  String get refresh => 'Aggiorna';

  @override
  String get searchHint => 'Cerca nella cartella…';

  @override
  String get clearSearch => 'Annulla ricerca';

  @override
  String get searchResults => 'Risultati';

  @override
  String get mailFallbackTitle => 'Posta';

  @override
  String unreadCount(int count) {
    return '$count non lette';
  }

  @override
  String get filterAll => 'Tutte';

  @override
  String get filterUnread => 'Non lette';

  @override
  String get filterStarred => 'Speciali';

  @override
  String get filterWithEvents => 'Con eventi';

  @override
  String get connectionError => 'Errore di connessione.';

  @override
  String noResults(String query) {
    return 'Nessun risultato per \"$query\".';
  }

  @override
  String get folderEmpty => 'Questa cartella è vuota.';

  @override
  String get noFilterResults =>
      'Nessun messaggio con questo filtro\ntra quelli caricati.';

  @override
  String get loadMore => 'Carica altri';

  @override
  String get reply => 'Rispondi';

  @override
  String get replyAll => 'Rispondi a tutti';

  @override
  String get forward => 'Inoltra';

  @override
  String get markUnread => 'Segna come non letto';

  @override
  String get markedUnread => 'Segnato come non letto';

  @override
  String get addStar => 'Aggiungi a Speciali';

  @override
  String get removeStar => 'Rimuovi da Speciali';

  @override
  String get archive => 'Archivia';

  @override
  String get archived => 'Archiviato';

  @override
  String get delete => 'Elimina';

  @override
  String get deleted => 'Eliminato';

  @override
  String messageDownloadFailed(String error) {
    return 'Impossibile scaricare il messaggio.\n$error';
  }

  @override
  String toLine(String list) {
    return 'A: $list';
  }

  @override
  String ccLine(String list) {
    return 'Cc: $list';
  }

  @override
  String get eventAdd => 'Aggiungi al calendario';

  @override
  String get eventGoogleCalendar => 'Apri in Google Calendar';

  @override
  String get eventCalendarFile => 'File per altri calendari (.ics)';

  @override
  String get eventIgnore => 'Ignora';

  @override
  String get eventOpenMail => 'Apri email';

  @override
  String get eventMailGone => 'L\'email è stata spostata o eliminata.';

  @override
  String get eventCalendarFailed => 'Impossibile aprire Google Calendar.';

  @override
  String saveFailed(String error) {
    return 'Impossibile salvare il file: $error';
  }

  @override
  String get eventsEmpty => 'Nessun evento in programma.';

  @override
  String get eventsRescan => 'Rileggi';

  @override
  String eventsRescanHint(int count) {
    return 'Cerca di nuovo gli eventi nelle ultime $count email della Posta in arrivo';
  }

  @override
  String eventsRescanLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mancano $count email',
      one: 'Manca 1 email',
    );
    return '$_temp0';
  }

  @override
  String get eventsAiOff =>
      'Attiva l\'IA locale per trovare appuntamenti e scadenze nelle email. Gli inviti di calendario vengono letti anche senza.';

  @override
  String get eventsOpenSettings => 'Apri le impostazioni';

  @override
  String get noBody => '(messaggio senza testo)';

  @override
  String savedTo(String path) {
    return 'Salvato in $path';
  }

  @override
  String get save => 'Salva';

  @override
  String get imageUnsupported =>
      'Formato immagine non supportato. Salvala per aprirla.';

  @override
  String get saveAttachment => 'Salva allegato';

  @override
  String get clickToView => 'clic per vedere';

  @override
  String get imageFallbackName => 'immagine';

  @override
  String get attachmentFallbackName => 'allegato';

  @override
  String get messageSent => 'Messaggio inviato';

  @override
  String invalidAddress(String address) {
    return 'Indirizzo non valido: $address';
  }

  @override
  String get needRecipient => 'Inserisci almeno un destinatario.';

  @override
  String get sendWithoutSubject => 'Inviare senza oggetto?';

  @override
  String get send => 'Invia';

  @override
  String get discardTitle => 'Eliminare il messaggio?';

  @override
  String get discardBody => 'Il testo che hai scritto andrà perso.';

  @override
  String get keepWriting => 'Continua a scrivere';

  @override
  String get discard => 'Elimina';

  @override
  String get newMessage => 'Nuovo messaggio';

  @override
  String get recipientHint => 'Nome o indirizzo email';

  @override
  String get ccBcc => 'Cc / Ccn';

  @override
  String get toLabel => 'A';

  @override
  String get ccLabel => 'Cc';

  @override
  String get bccLabel => 'Ccn';

  @override
  String get subjectLabel => 'Oggetto';

  @override
  String get fromLabel => 'Da';

  @override
  String get dateLabel => 'Data';

  @override
  String get bodyHint => 'Scrivi il tuo messaggio…';

  @override
  String get attachFile => 'Allega file';

  @override
  String get sending => 'Invio…';

  @override
  String wroteToTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gli hai scritto $count volte',
      one: 'Gli hai scritto una volta',
    );
    return '$_temp0';
  }

  @override
  String replyHeader(String date, String time, String name) {
    return 'Il $date alle $time, $name ha scritto:';
  }

  @override
  String replyHeaderNoDate(String name) {
    return '$name ha scritto:';
  }

  @override
  String get forwardHeader => '---------- Messaggio inoltrato ----------';

  @override
  String get appearance => 'Aspetto';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get language => 'Lingua';

  @override
  String get senderLogos => 'Loghi dei mittenti';

  @override
  String get senderLogosBody =>
      'Come in Gmail: logo ufficiale (BIMI) o icona del sito. Il dominio del mittente viene inviato ai servizi di Google.';

  @override
  String get removeAccount => 'Rimuovi account';

  @override
  String removeAccountTitle(String email) {
    return 'Rimuovere $email?';
  }

  @override
  String get removeAccountBody =>
      'L\'account viene scollegato da Mail Smart e la password cancellata da questo dispositivo. Le email restano sul server.';

  @override
  String get remove => 'Rimuovi';

  @override
  String get localAiTitle => 'Intelligenza artificiale locale';

  @override
  String localAiBody(String model) {
    return 'Un modello ($model) che gira sul tuo dispositivo: le email non lasciano mai il computer.';
  }

  @override
  String get aiDetectEvents => 'Rileva eventi e scadenze nelle email';

  @override
  String get aiWhen => 'Quando cercare gli eventi';

  @override
  String get aiWhenArrives => 'All\'arrivo';

  @override
  String get aiWhenOpened => 'Quando apro l\'email';

  @override
  String get aiWhenArrivesBody =>
      'Le nuove email in Posta in arrivo si analizzano da sole, in tutti gli account.';

  @override
  String get aiOnBattery => 'Analizza anche a batteria';

  @override
  String get aiOnBatteryBody =>
      'Consuma di più. Se è spento, le nuove email aspettano l\'alimentatore; quella che apri si analizza comunque.';

  @override
  String get aiWhenOpenedBody =>
      'Si analizza solo l\'email che apri. Non arrivano notifiche di eventi.';

  @override
  String get sectionBackground => 'In background';

  @override
  String get onClose => 'Quando chiudo la finestra';

  @override
  String get onCloseHide => 'Resta attiva';

  @override
  String get onCloseQuit => 'Termina';

  @override
  String get autostart => 'Apri all\'avvio di Windows';

  @override
  String get autostartBody =>
      'Parte nascosta, con l\'icona vicino all\'orologio.';

  @override
  String get sectionNotifications => 'Notifiche';

  @override
  String get notifyMailSetting => 'Nuove email';

  @override
  String get notifyMailSettingBody =>
      'Mittente e oggetto, per tutti gli account. Non compaiono mentre usi l\'app.';

  @override
  String get notifyEventSetting => 'Eventi rilevati';

  @override
  String get notifyEventSettingBody =>
      'Quando viene trovato un appuntamento o una scadenza in una nuova email.';

  @override
  String get notifyEventSettingOff =>
      'Serve il rilevamento degli eventi all\'arrivo (vedi IA locale).';

  @override
  String get sectionUpdates => 'Aggiornamenti';

  @override
  String updateAvailable(String version) {
    return 'È uscita Mail Smart $version.';
  }

  @override
  String get updateNow => 'Aggiorna';

  @override
  String get updateDownload => 'Scarica';

  @override
  String get updateLater => 'Più tardi';

  @override
  String get updateNews => 'Novità';

  @override
  String updateDownloading(String percent) {
    return 'Scarico l\'aggiornamento… $percent. Alla fine l\'app si riavvia.';
  }

  @override
  String get updateFailed =>
      'Aggiornamento non riuscito. Controlla la connessione e riprova.';

  @override
  String get updateCheck => 'Cerca nuove versioni';

  @override
  String get updateCheckBody =>
      'Una volta al giorno, su GitHub. Nulla si installa senza il tuo consenso.';

  @override
  String get updateCheckNow => 'Controlla ora';

  @override
  String get updateChecking => 'Controllo in corso…';

  @override
  String get updateCheckFailed =>
      'Controllo non riuscito. Verifica la connessione.';

  @override
  String updateCurrent(String version) {
    return 'Versione in uso: $version';
  }

  @override
  String updateNone(String version) {
    return 'Hai già l\'ultima versione ($version).';
  }

  @override
  String notifyUpdate(String version) {
    return 'È uscita Mail Smart $version';
  }

  @override
  String get notifyUpdateBody => 'Apri l\'app per aggiornarla.';

  @override
  String get trayOpen => 'Apri Mail Smart';

  @override
  String get trayQuit => 'Esci';

  @override
  String notifyManyMails(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuove email',
      one: '1 nuova email',
    );
    return '$_temp0';
  }

  @override
  String notifyEvent(String title) {
    return 'Evento: $title';
  }

  @override
  String notifyDeadline(String title) {
    return 'Scadenza: $title';
  }

  @override
  String notifyMoreEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'e altri $count',
      one: 'e un altro',
    );
    return '$_temp0';
  }

  @override
  String get notifyStillRunning => 'Mail Smart è ancora attiva';

  @override
  String get notifyStillRunningBody =>
      'Ti avvisa delle nuove email. Per chiuderla: tasto destro sull\'icona vicino all\'orologio, poi Esci.';

  @override
  String aiDownloadNeeded(String size) {
    return 'Attivandola si scarica il modello da Hugging Face ($size), una volta sola. Servono circa 2,5 GB di memoria libera.';
  }

  @override
  String aiDownloading(String percent, String size) {
    return 'Download: $percent di $size';
  }

  @override
  String get aiVerifying => 'Controllo del file…';

  @override
  String aiModelReady(String size) {
    return 'Modello scaricato ($size). Le nuove email si analizzano quando il computer è collegato alla corrente, quella aperta sempre.';
  }

  @override
  String get aiDownloadFailed =>
      'Download non riuscito. Controlla la connessione e lo spazio su disco.';

  @override
  String get aiNotSupported =>
      'Per ora serve Windows, con un processore che supporta AVX2 (quasi tutti dal 2013).';

  @override
  String get aiRemoveModel => 'Rimuovi il modello';

  @override
  String aiMemory(String size) {
    return 'RAM: $size';
  }

  @override
  String get aiStatusOn => 'IA locale attiva';

  @override
  String get aiStatusOff => 'IA locale spenta';

  @override
  String get aiAnalyzePdfs => 'Analizza i PDF allegati';

  @override
  String get aiAnalyzePdfsBody =>
      'Cerca eventi e scadenze anche nei PDF, fino a 10 MB. Le scansioni non si possono leggere.';

  @override
  String errAttachmentDownload(String error) {
    return 'Download dell\'allegato non riuscito: $error';
  }

  @override
  String get errAttachmentEmpty =>
      'Il server non ha restituito il contenuto dell\'allegato.';

  @override
  String get errNoArchive => 'Questo account non ha una cartella Archivio.';

  @override
  String get errNotConnected => 'Non connesso al server.';

  @override
  String errSendFailed(String error) {
    return 'Invio non riuscito: $error';
  }

  @override
  String get errAuth =>
      'Email o password non corretti. Con Gmail, iCloud e Yahoo serve una \"password per le app\", non la password normale.';

  @override
  String get errUnreachable =>
      'Impossibile raggiungere il server. Controlla la connessione e l\'indirizzo del server.';

  @override
  String get errTimeout =>
      'Il server non risponde (timeout). Riprova tra poco.';

  @override
  String get mailboxImportant => 'Importanti';

  @override
  String get sectionCategories => 'Categorie';

  @override
  String get newCategory => 'Nuova categoria';

  @override
  String get newCategoryEllipsis => 'Nuova categoria…';

  @override
  String get categoryName => 'Nome';

  @override
  String get categoryNameEmpty => 'Scrivi un nome per la categoria.';

  @override
  String get create => 'Crea';

  @override
  String get rename => 'Rinomina';

  @override
  String get renameCategory => 'Rinomina categoria';

  @override
  String get deleteCategoryBody =>
      'La cartella e i messaggi al suo interno verranno eliminati dal server. Non si può annullare.';

  @override
  String get moveTo => 'Sposta in';

  @override
  String categoryCreated(String name) {
    return 'Categoria \"$name\" creata';
  }

  @override
  String categoryRenamed(String name) {
    return 'Rinominata in \"$name\"';
  }

  @override
  String categoryDeleted(String name) {
    return 'Categoria \"$name\" eliminata';
  }

  @override
  String deleteCategoryTitle(String name) {
    return 'Eliminare \"$name\"?';
  }

  @override
  String movedTo(String name) {
    return 'Spostato in $name';
  }

  @override
  String get sentCopyFailed =>
      'Messaggio inviato, ma non è stato possibile salvarne la copia in Inviati.';

  @override
  String get sendingMessage => 'Invio in corso…';

  @override
  String get undo => 'Annulla';

  @override
  String get markRead => 'Segna come letto';

  @override
  String get markedRead => 'Segnato come letto';

  @override
  String get open => 'Apri';

  @override
  String get collapseSidebar => 'Riduci o espandi la barra laterale';

  @override
  String get fullScreen => 'Schermo intero';

  @override
  String get exitFullScreen => 'Torna all\'elenco (Esc)';

  @override
  String get dropToDelete => 'Trascina qui per eliminare';

  @override
  String get selectionHint =>
      'Usa il tasto destro o la barra in alto per gestirle insieme.';

  @override
  String get clearSelection => 'Deseleziona';

  @override
  String get deleteForeverBody => 'Non si può annullare.';

  @override
  String get deleteForever => 'Elimina per sempre';

  @override
  String get background => 'Sfondo';

  @override
  String get bgMist => 'Nebbia';

  @override
  String get windowMinimize => 'Riduci a icona';

  @override
  String get windowMaximize => 'Ingrandisci';

  @override
  String get windowRestore => 'Ripristina';

  @override
  String get bgPhoto => 'La tua foto';

  @override
  String get bgChangePhoto => 'Scegli un\'altra foto';

  @override
  String get panelTransparency => 'Trasparenza dei pannelli';

  @override
  String get uiScale => 'Dimensione dell\'interfaccia';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count email selezionate',
      one: '1 email selezionata',
    );
    return '$_temp0';
  }

  @override
  String dragCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count email',
      one: '1 email',
    );
    return '$_temp0';
  }

  @override
  String deleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare per sempre $count email?',
      one: 'Eliminare per sempre questa email?',
    );
    return '$_temp0';
  }
}
