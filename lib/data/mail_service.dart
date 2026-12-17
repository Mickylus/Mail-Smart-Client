import 'dart:async';
import 'dart:convert';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';

import 'account_store.dart';
import 'contacts.dart';
import 'message_window.dart';
import '../ai/ai_controller.dart';
import '../ai/detected_event.dart';
import '../ai/event_detector.dart';
import '../ai/event_store.dart';
import '../l10n/l10n.dart';

enum ConnectionStatus { idle, connecting, connected, error }

enum ListFilter { all, unread, flagged, events }

/// Allegato da inviare (letto dal disco tramite file_selector).
class OutgoingAttachment {
  const OutgoingAttachment({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;
}

/// Che tipo di messaggio si sta scrivendo.
enum ComposeMode { newMessage, reply, replyAll, forward }

/// Messaggio pronto per l'invio.
class OutgoingMessage {
  const OutgoingMessage({
    required this.to,
    this.cc = const [],
    this.bcc = const [],
    required this.subject,
    required this.body,
    this.attachments = const [],
    this.mode = ComposeMode.newMessage,
    this.original,
  });

  final List<MailAddress> to;
  final List<MailAddress> cc;
  final List<MailAddress> bcc;
  final String subject;
  final String body;
  final List<OutgoingAttachment> attachments;
  final ComposeMode mode;

  /// Messaggio a cui si risponde / che si inoltra (contenuto completo).
  final MimeMessage? original;
}

/// Errore mostrabile all'utente.
class MailError implements Exception {
  MailError(this.message, [this.details]);
  final String message;
  final Object? details;

  @override
  String toString() => message;
}

/// Annulla uno spostamento o un'eliminazione.
typedef MailUndo = Future<void> Function();

/// Connessione IMAP/SMTP dell'account attivo e stato della posta.
///
/// Tiene: cartelle, cartella corrente, messaggi caricati (più recenti
/// in cima), ricerca e filtro. Le nuove email arrivano tramite IDLE/polling.
class MailService extends ChangeNotifier {
  MailService(this.account, this._password)
    : contacts = ContactStore(account),
      events = EventStore(account.id) {
    _ai.addListener(_onAi);
    events.addListener(_notify);
    unawaited(events.load());
  }

  static const pageSize = 40;

  final AccountConfig account;
  final String _password;

  /// Rubrica automatica usata per i suggerimenti dei destinatari.
  final ContactStore contacts;

  /// Appuntamenti e scadenze trovati nelle email.
  final EventStore events;
  final AiController _ai = AiController.instance;
  late final _detector = EventDetector(
    store: events,
    ai: _ai,
    onIdle: _closeAnalysis,
  );

  MailClient? _client;
  StreamSubscription<MailEvent>? _events;
  bool _disposed = false;

  ConnectionStatus status = ConnectionStatus.idle;
  String? errorMessage;

  List<Mailbox> mailboxes = [];
  Mailbox? currentMailbox;

  final MessageWindow _window = MessageWindow();

  /// Cambia a ogni apertura di cartella o ricerca: le risposte arrivate
  /// per una vista precedente si scartano.
  int _view = 0;
  bool loadingMessages = false;
  bool loadingMore = false;

  ListFilter filter = ListFilter.all;

  /// Testo cercato sul server; null = nessuna ricerca attiva.
  String? searchQuery;
  MailSearchResult? _searchResult;
  bool searching = false;

  /// Contenuti completi già scaricati. Lo stesso UID esiste in più
  /// cartelle: la chiave comprende anche il percorso.
  final Map<String, MimeMessage> _contents = {};

  String? _contentKey(MimeMessage m) =>
      m.uid == null ? null : '${currentMailbox?.path}\u0000${m.uid}';

  /// Avvisi da mostrare all'utente, non legati a un suo comando.
  ValueChanged<String>? onNotice;

  /// Messaggi della cartella corrente, filtrati.
  // Vista filtrata e contatore memorizzati: invalidati a ogni _notify().
  List<MimeMessage>? _filteredCache;
  int? _unreadCache;

  List<MimeMessage> get messages => _filteredCache ??= switch (filter) {
    ListFilter.all => loaded,
    ListFilter.unread => loaded.where((m) => !m.isSeen).toList(),
    ListFilter.flagged => loaded.where((m) => m.isFlagged).toList(),
    ListFilter.events => loaded.where((m) => eventsOf(m).isNotEmpty).toList(),
  };

  /// Eventi da oggi in poi trovati in un messaggio della cartella aperta.
  List<DetectedEvent> eventsOf(MimeMessage m) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (final e in events.eventsFor(
        messageKey(m, currentMailbox?.path ?? ''),
      ))
        if (!e.start.isBefore(today)) e,
    ];
  }

  /// Messaggi caricati, senza il filtro.
  List<MimeMessage> get loaded => _loadedCache ??= _window.items;
  List<MimeMessage>? _loadedCache;

  bool get hasMore {
    if (searchQuery != null) return _searchResult?.hasMoreResults ?? false;
    return _window.hasOlder;
  }

  int get unreadLoaded =>
      _unreadCache ??= loaded.where((m) => !m.isSeen).length;

  bool get isConnected => status == ConnectionStatus.connected;

  // ---------------------------------------------------------------------------
  // Connessione e cartelle

  /// Verifica le credenziali senza mantenere la connessione.
  /// Lancia [MailError] con un messaggio leggibile se qualcosa non va.
  static Future<void> testCredentials(
    AccountConfig account,
    String password,
  ) async {
    final client = MailClient(account.toMailAccount(password));
    try {
      await client.connect(timeout: const Duration(seconds: 20));
      await client.disconnect();
    } catch (e) {
      throw MailError(_describe(e), e);
    }
  }

  Future<void> connect() async {
    status = ConnectionStatus.connecting;
    errorMessage = null;
    _notify();
    try {
      final client = MailClient(
        account.toMailAccount(_password),
        defaultResponseTimeout: const Duration(seconds: 30),
        defaultWriteTimeout: const Duration(seconds: 10),
      );
      _client = client;
      await client.connect(timeout: const Duration(seconds: 25));
      _events = client.eventStream.listen(_onEvent);
      await contacts.load();
      // La rubrica si riempie dopo qualche secondo, per non rubare banda
      // al primo caricamento della posta.
      unawaited(
        Future<void>.delayed(const Duration(seconds: 8), () {
          if (!_disposed) return contacts.harvest(_password);
        }),
      );
      final boxes = await client.listMailboxes();
      mailboxes = _sortMailboxes(boxes.where((b) => !b.isNotSelectable));
      status = ConnectionStatus.connected;
      _notify();
      final inbox = mailboxes.firstWhere(
        (b) => b.isInbox,
        orElse: () => mailboxes.first,
      );
      await selectMailbox(inbox);
    } catch (e) {
      status = ConnectionStatus.error;
      errorMessage = _describe(e);
      _notify();
    }
  }

  Future<void> retry() async {
    await _teardown();
    await connect();
  }

  Future<void> selectMailbox(Mailbox mailbox) async {
    final client = _client;
    if (client == null) return;
    final view = ++_view;
    currentMailbox = mailbox;
    searchQuery = null;
    _searchResult = null;
    searching = false;
    loadingMore = false;
    _window.clear();
    loadingMessages = true;
    _notify();
    try {
      await client.stopPollingIfNeeded();
      final selected = await client.selectMailbox(mailbox);
      if (view != _view) return;
      currentMailbox = selected;
      await _loadPage(view);
      if (view == _view) unawaited(client.startPolling());
    } catch (e) {
      if (view == _view) errorMessage = _describe(e);
    } finally {
      if (view == _view) {
        loadingMessages = false;
        _notify();
      }
    }
  }

  Future<void> refresh() async {
    final box = currentMailbox;
    if (box != null) await selectMailbox(box);
  }

  Future<void> loadMore() async {
    if (loadingMore || loadingMessages || searching || !hasMore) return;
    final view = _view;
    loadingMore = true;
    _notify();
    try {
      final result = _searchResult;
      if (searchQuery != null && result != null) {
        final more = await _client!.searchMessagesNextPage(result);
        if (view == _view) _window.addPage(_newestFirst(more));
      } else {
        await _loadPage(view);
      }
    } catch (e) {
      if (view == _view) errorMessage = _describe(e);
    } finally {
      if (view == _view) {
        loadingMore = false;
        _notify();
      }
    }
  }

  Future<void> _loadPage(int view) async {
    final box = currentMailbox;
    if (box == null || box.messagesExists == 0) return;
    final range = _window.nextRange(pageSize);
    final fetched = range == null
        ? await _client!.fetchMessages(
            mailbox: box,
            count: pageSize,
            fetchPreference: FetchPreference.envelope,
          )
        : await _client!.fetchMessageSequence(
            MessageSequence.fromRange(range.$1, range.$2),
            mailbox: box,
            fetchPreference: FetchPreference.envelope,
          );
    if (view != _view) return;
    _window.addPage(_newestFirst(fetched));
    _recordContacts(fetched);
    _analyzeNew(_newestFirst(fetched));
  }

  void setFilter(ListFilter f) {
    filter = f;
    _notify();
  }

  // ---------------------------------------------------------------------------
  // Ricerca

  Future<void> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return clearSearch();
    final client = _client;
    if (client == null) return;
    final view = ++_view;
    searching = true;
    loadingMessages = false;
    loadingMore = false;
    searchQuery = q;
    _searchResult = null;
    _window.clear();
    _notify();
    try {
      await client.stopPollingIfNeeded();
      final result = await client.searchMessages(
        MailSearch(
          q,
          SearchQueryType.allTextHeaders,
          pageSize: pageSize,
          fetchPreference: FetchPreference.envelope,
        ),
      );
      if (view != _view) return;
      _searchResult = result;
      _window.addPage(_newestFirst(result.messages));
    } catch (e) {
      if (view == _view) errorMessage = _describe(e);
    } finally {
      if (view == _view) {
        searching = false;
        _notify();
      }
    }
  }

  Future<void> clearSearch() async {
    if (searchQuery == null) return;
    await refresh();
  }

  // ---------------------------------------------------------------------------
  // Messaggi

  MimeMessage? cachedContents(MimeMessage m) => _contents[_contentKey(m)];

  /// Messaggi più grandi di così vengono scaricati senza allegati:
  /// testo e immagini incorporate subito, il resto solo su richiesta.
  static const _fullDownloadLimit = 512 * 1024;

  /// Quanti messaggi aperti tenere in memoria.
  static const _contentsCacheSize = 40;

  final Map<String, Future<MimeMessage>> _inFlight = {};

  /// Scarica il contenuto del messaggio e lo segna come letto.
  /// Gli allegati dei messaggi grandi arrivano dopo, con [downloadPart].
  Future<MimeMessage> fetchContents(MimeMessage message) async {
    final box = currentMailbox;
    final cached = cachedContents(message);
    if (cached != null) {
      if (box != null && _canAnalyze(box)) _detector.open(cached, box.path);
      return cached;
    }
    final key = _contentKey(message);
    if (key != null && _inFlight.containsKey(key)) return _inFlight[key]!;

    final future = _client!.fetchMessageContents(
      message,
      markAsSeen: !message.isSeen,
      maxSize: _fullDownloadLimit,
      includedInlineTypes: const [MediaToptype.image],
    );
    if (key != null) _inFlight[key] = future;
    try {
      final full = await future;
      if (!message.isSeen) {
        message.isSeen = true;
        _notify();
      }
      if (key != null) {
        _contents.remove(key);
        _contents[key] = full;
        while (_contents.length > _contentsCacheSize) {
          _contents.remove(_contents.keys.first);
        }
      }
      if (box != null && _canAnalyze(box)) _detector.open(full, box.path);
      return full;
    } finally {
      if (key != null) _inFlight.remove(key);
    }
  }

  /// Contenuto di un allegato. Prima prova dal messaggio già scaricato,
  /// poi chiede la singola parte al server.
  Future<Uint8List> downloadPart(MimeMessage message, String fetchId) async {
    final full = cachedContents(message) ?? message;
    final local = _partBytes(full.getPart(fetchId));
    if (local != null) return local;
    try {
      final remote = _partBytes(await _client!.fetchMessagePart(full, fetchId));
      if (remote != null) return remote;
    } catch (e) {
      throw MailError(tr.errAttachmentDownload(_describe(e)), e);
    }
    throw MailError(tr.errAttachmentEmpty);
  }

  static Uint8List? _partBytes(MimePart? part) {
    if (part == null || part.mimeData == null) return null;
    try {
      final bytes = part.decodeContentBinary();
      if (bytes != null && bytes.isNotEmpty) return bytes;
    } catch (_) {}
    final text = part.decodeContentText();
    if (text != null && text.isNotEmpty) {
      return Uint8List.fromList(utf8.encode(text));
    }
    return null;
  }

  Future<void> setSeen(List<MimeMessage> list, bool seen) => _guard(() async {
    if (list.isEmpty) return;
    final seq = MessageSequence.fromMessages(list);
    seen ? await _client!.markSeen(seq) : await _client!.markUnseen(seq);
    for (final m in list) {
      m.isSeen = seen;
    }
  });

  Future<void> setFlagged(List<MimeMessage> list, bool flagged) =>
      _guard(() async {
        if (list.isEmpty) return;
        final seq = MessageSequence.fromMessages(list);
        flagged
            ? await _client!.markFlagged(seq)
            : await _client!.markUnflagged(seq);
        for (final m in list) {
          m.isFlagged = flagged;
        }
      });

  /// Da qui l'eliminazione non si può annullare: si è già nel Cestino,
  /// oppure l'account non ne ha uno.
  bool get deletesForever =>
      (currentMailbox?.isTrash ?? false) ||
      _client?.getMailbox(MailboxFlag.trash) == null;

  /// Sposta nel cestino, o elimina per sempre se [deletesForever].
  Future<MailUndo?> delete(List<MimeMessage> list) {
    final expunge = deletesForever;
    return _relocate(
      list,
      (seq) => _client!.deleteMessages(seq, expunge: expunge),
    );
  }

  Future<MailUndo?> archive(List<MimeMessage> list) {
    final archive = _client?.getMailbox(MailboxFlag.archive);
    if (archive == null) throw MailError(tr.errNoArchive);
    return moveTo(list, archive);
  }

  Future<MailUndo?> moveTo(List<MimeMessage> list, Mailbox target) =>
      _relocate(list, (seq) => _client!.moveMessages(seq, target));

  /// Si può spostare la posta in [box]? Non nella cartella già aperta, né
  /// nelle viste del server ("Speciali", "Tutti i messaggi").
  bool canMoveTo(Mailbox box) =>
      box.path != currentMailbox?.path &&
      !box.hasFlag(MailboxFlag.flagged) &&
      !box.hasFlag(MailboxFlag.all);

  /// Le righe spariscono subito; se il server rifiuta, ricompaiono.
  Future<MailUndo?> _relocate(
    List<MimeMessage> list,
    Future<MessagesOperationResult> Function(MessageSequence) op,
  ) async {
    final box = currentMailbox;
    if (list.isEmpty || box == null) return null;
    final view = _view;
    MailUndo? undo;
    await _guard(() async {
      if (_client == null) throw MailError(tr.errNotConnected);
      _window.hide(list);
      _notify();
      try {
        final result = await op(MessageSequence.fromMessages(list));
        for (final m in list) {
          _contents.remove('${box.path}\u0000${m.uid}');
        }
        if (view == _view) {
          _window.removeOwn(
            list,
            renumber: switch (result) {
              MoveResult(:final action) => action == MoveAction.move,
              DeleteResult(:final action) => action == DeleteAction.move,
              _ => false,
            },
          );
        }
        if (result.canUndo) undo = () => _undo(result, box);
      } catch (_) {
        if (view == _view) _window.unhide(list);
        rethrow;
      }
    });
    return undo;
  }

  Future<void> _undo(MessagesOperationResult result, Mailbox box) =>
      _guard(() async {
        final client = _client;
        if (client == null) throw MailError(tr.errNotConnected);
        // La libreria lascia aperta sul server la cartella di partenza:
        // ci si torna prima, così app e server restano d'accordo.
        if (currentMailbox?.path != box.path) await selectMailbox(box);
        try {
          switch (result) {
            case DeleteResult():
              await client.undoDeleteMessages(result);
            case MoveResult():
              await client.undoMoveMessages(result);
          }
        } finally {
          await selectMailbox(box);
        }
      });

  bool get hasArchive => _client?.getMailbox(MailboxFlag.archive) != null;

  // ---------------------------------------------------------------------------
  // Categorie (cartelle personali; su Gmail sono le etichette)

  /// Cartelle di sistema: Posta in arrivo, Inviati, Cestino, ecc.
  List<Mailbox> get systemMailboxes =>
      mailboxes.where(isSystemMailbox).toList();

  /// Cartelle create dall'utente.
  List<Mailbox> get categories =>
      mailboxes.where((b) => !isSystemMailbox(b)).toList();

  Future<void> createCategory(String name) => _mailboxOp(() async {
    await _client!.createMailbox(_cleanName(name));
  });

  Future<void> renameCategory(Mailbox box, String name) => _mailboxOp(() async {
    final imap = _client!.lowLevelIncomingMailClient;
    if (imap is! ImapClient) throw MailError(tr.errNotConnected);
    // Il nuovo nome resta sotto la stessa cartella madre.
    final sep = box.pathSeparator;
    final cut = box.path.lastIndexOf(sep);
    final parent = cut > 0 ? box.path.substring(0, cut + sep.length) : '';
    await imap.renameMailbox(box, '$parent${_cleanName(name)}');
  });

  Future<void> deleteCategory(Mailbox box) => _mailboxOp(() async {
    await _client!.deleteMailbox(box);
  });

  /// Esegue un'operazione sulle cartelle con l'IDLE sospeso, poi ricarica
  /// l'elenco. Se la cartella aperta non esiste più si torna alla Posta in arrivo.
  Future<void> _mailboxOp(Future<void> Function() op) => _guard(() async {
    final client = _client;
    if (client == null) throw MailError(tr.errNotConnected);
    await client.stopPollingIfNeeded();
    try {
      await op();
      final boxes = await client.listMailboxes();
      mailboxes = _sortMailboxes(boxes.where((b) => !b.isNotSelectable));
    } finally {
      unawaited(client.startPolling());
    }
    final current = currentMailbox;
    if (current != null && !mailboxes.any((b) => b.path == current.path)) {
      final inbox = mailboxes.where((b) => b.isInbox).firstOrNull;
      if (inbox != null) unawaited(selectMailbox(inbox));
    }
  });

  static String _cleanName(String name) {
    final n = name.trim();
    if (n.isEmpty) throw MailError(tr.categoryNameEmpty);
    return n;
  }

  // ---------------------------------------------------------------------------
  // Invio

  /// Invii non ancora terminati, di qualsiasi account: l'app aspetta che
  /// finiscano prima di chiudersi.
  static final Set<Future<void>> pendingSends = {};

  /// Termina appena il server SMTP accetta il messaggio. La copia in
  /// "Inviati" viene salvata dopo, senza far aspettare.
  Future<void> send(OutgoingMessage out) {
    final future = _send(out);
    pendingSends.add(future);
    return future.whenComplete(() => pendingSends.remove(future));
  }

  Future<void> _send(OutgoingMessage out) async {
    // L'SMTP non dipende dalla connessione IMAP: si può inviare anche se
    // quella è caduta o se nel frattempo si è cambiato account.
    final client = _client ?? MailClient(account.toMailAccount(_password));
    final from = account.address;
    var original = out.original;
    if (out.mode == ComposeMode.forward &&
        original != null &&
        (original.size ?? _fullDownloadLimit + 1) > _fullDownloadLimit) {
      // Per inoltrare servono anche gli allegati, che i messaggi grandi
      // non hanno ancora scaricato.
      try {
        original = await client.fetchMessageContents(original);
      } catch (e) {
        throw MailError(tr.errSendFailed(_describe(e)), e);
      }
    }

    final MessageBuilder builder;
    switch (out.mode) {
      case ComposeMode.reply:
      case ComposeMode.replyAll:
        builder = MessageBuilder.prepareReplyToMessage(
          original!,
          from,
          replyAll: out.mode == ComposeMode.replyAll,
        );
      case ComposeMode.forward:
        builder = MessageBuilder.prepareForwardMessage(
          original!,
          from: from,
          quoteMessage: false,
        );
      case ComposeMode.newMessage:
        builder = MessageBuilder();
    }

    builder
      ..from = [from]
      ..to = out.to
      ..cc = out.cc.isEmpty ? null : out.cc
      ..bcc = out.bcc.isEmpty ? null : out.bcc
      ..subject = out.subject;
    builder.addTextPlain(out.body, insert: out.mode == ComposeMode.forward);
    for (final a in out.attachments) {
      builder.addBinary(
        a.bytes,
        MediaType.guessFromFileName(a.name),
        filename: a.name,
      );
    }

    try {
      final mime = builder.buildMimeMessage();
      await client.sendMessage(mime, appendToSent: false);
      unawaited(_saveToSent(mime));
      contacts.record([...out.to, ...out.cc, ...out.bcc], sent: true);
      if (original != null && out.mode != ComposeMode.forward) {
        out.original?.isAnswered = true;
        _notify();
        unawaited(
          client
              .markAnswered(MessageSequence.fromMessage(original))
              .catchError((_) {}),
        );
      }
    } catch (e) {
      throw MailError(tr.errSendFailed(_describe(e)), e);
    }
  }

  /// Gmail e Microsoft 365 salvano da soli ciò che passa dal loro SMTP.
  bool get _providerSavesSent {
    final host = account.smtpHost.toLowerCase();
    return host.endsWith('.gmail.com') ||
        host.endsWith('.googlemail.com') ||
        host.endsWith('.office365.com') ||
        host.endsWith('.outlook.com');
  }

  /// Copia in "Inviati" su una connessione a parte. Su quella principale
  /// bisognerebbe interrompere l'ascolto delle nuove email (IDLE), e con un
  /// server che non risponde si resterebbe fermi 30 secondi.
  Future<void> _saveToSent(MimeMessage mime) async {
    if (_providerSavesSent) return;
    final sent = mailboxes.where((b) => b.isSent).firstOrNull;
    if (sent == null) return;
    for (var attempt = 0; attempt < 2; attempt++) {
      final client = MailClient(
        account.toMailAccount(_password),
        defaultResponseTimeout: const Duration(seconds: 30),
        defaultWriteTimeout: const Duration(seconds: 10),
      );
      try {
        await client.connect();
        await client.appendMessage(mime, sent, flags: [MessageFlags.seen]);
        return;
      } catch (e) {
        debugPrint('Copia in Inviati non riuscita: $e');
      } finally {
        unawaited(client.disconnect().catchError((_) {}));
      }
    }
    if (!_disposed) onNotice?.call(tr.sentCopyFailed);
  }

  // ---------------------------------------------------------------------------
  // Appuntamenti e scadenze

  static bool _canAnalyze(Mailbox b) => !b.isJunk && !b.isTrash && !b.isDrafts;

  void _onAi() {
    if (searchQuery == null) _analyzeNew(loaded);
  }

  /// Mette in coda le email di Posta in arrivo ricevute da quando l'IA è
  /// attiva.
  void _analyzeNew(Iterable<MimeMessage> list) {
    final box = currentMailbox;
    final since = _ai.enabledSince;
    if (!_ai.isReady || since == null || box == null || !box.isInbox) return;
    for (final m in list) {
      final date = m.decodeDate();
      if (m.uid == null || date == null || date.isBefore(since)) continue;
      _detector.enqueue(
        messageKey(m, box.path),
        box.path,
        () => _fetchForAnalysis(m, box),
      );
    }
  }

  MailClient? _analysisClient;

  /// Scarica un'email senza segnarla come letta. Usa una connessione a
  /// parte: su quella principale può essere aperta un'altra cartella.
  Future<MimeMessage> _fetchForAnalysis(MimeMessage m, Mailbox box) async {
    try {
      var client = _analysisClient;
      if (client == null) {
        client = _analysisClient = MailClient(
          account.toMailAccount(_password),
          defaultResponseTimeout: const Duration(seconds: 30),
        );
        await client.connect(timeout: const Duration(seconds: 25));
        await client.listMailboxes();
        await client.selectMailbox(box);
      }
      return await client.fetchMessageContents(
        m,
        maxSize: _fullDownloadLimit,
        includedInlineTypes: const [MediaToptype.text],
      );
    } catch (_) {
      await _closeAnalysis();
      rethrow;
    }
  }

  Future<void> _closeAnalysis() async {
    final client = _analysisClient;
    _analysisClient = null;
    try {
      await client?.disconnect();
    } catch (_) {}
  }

  /// Riapre l'email di un evento. Null se è stata spostata o eliminata.
  Future<MimeMessage?> openEventMessage(DetectedEvent event) async {
    final box = mailboxes.where((b) => b.path == event.mailboxPath).firstOrNull;
    if (box == null || event.uid == null) return null;
    if (currentMailbox?.path != box.path || searchQuery != null) {
      await selectMailbox(box);
    }
    if (currentMailbox?.path != box.path) return null;
    bool same(MimeMessage m) => messageKey(m, box.path) == event.messageKey;
    final here = loaded.where(same).firstOrNull;
    if (here != null) return here;
    try {
      final found = await _client!.fetchMessageSequence(
        MessageSequence.fromId(event.uid!, isUid: true),
        mailbox: currentMailbox,
        fetchPreference: FetchPreference.envelope,
      );
      return found.where(same).firstOrNull;
    } catch (e) {
      throw MailError(_describe(e), e);
    }
  }

  // ---------------------------------------------------------------------------
  // Eventi dal server

  void _onEvent(MailEvent event) {
    if (event is MailLoadEvent) {
      if (searchQuery != null) return;
      final m = event.message;
      if (_window.addNew(m)) {
        _recordContacts([m]);
        _analyzeNew([m]);
        _notify();
      }
    } else if (event is MailVanishedEvent) {
      final seq = event.sequence;
      // "Earlier" = già conteggiati quando la cartella è stata aperta.
      if (seq == null || event.isEarlier) return;
      seq.isUidSequence
          ? _window.vanishUids(seq.toList())
          : seq.toList().forEach(_window.expungeSeq);
      _notify();
    } else if (event is MailUpdateEvent) {
      final m = event.message;
      for (final x in loaded) {
        if (sameMessage(x, m)) x.flags = m.flags;
      }
      _notify();
    } else if (event is MailConnectionLostEvent) {
      status = ConnectionStatus.connecting;
      _notify();
    } else if (event is MailConnectionReEstablishedEvent) {
      status = ConnectionStatus.connected;
      _notify();
    }
  }

  // ---------------------------------------------------------------------------

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on MailError {
      rethrow;
    } catch (e) {
      throw MailError(_describe(e), e);
    } finally {
      _notify();
    }
  }

  static List<MimeMessage> _newestFirst(List<MimeMessage> list) =>
      list.reversed.toList();

  static List<Mailbox> _sortMailboxes(Iterable<Mailbox> boxes) {
    int rank(Mailbox b) {
      if (b.isInbox) return 0;
      if (b.isDrafts) return 2;
      if (b.isSent) return 3;
      if (b.isArchive) return 4;
      if (b.isJunk) return 5;
      if (b.isTrash) return 6;
      return 10;
    }

    final list = boxes.toList()
      ..sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        return r != 0
            ? r
            : a.path.toLowerCase().compareTo(b.path.toLowerCase());
      });
    return list;
  }

  static String _describe(Object e) {
    final text = e.toString();
    final lower = text.toLowerCase();
    if (lower.contains('authenticationfailed') ||
        lower.contains('invalid credentials') ||
        lower.contains('authentication failed') ||
        lower.contains('login failed') ||
        lower.contains('[auth')) {
      return tr.errAuth;
    }
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused')) {
      return tr.errUnreachable;
    }
    if (lower.contains('timeout')) {
      return tr.errTimeout;
    }
    if (e is MailException) return e.message ?? text;
    return text;
  }

  void _recordContacts(Iterable<MimeMessage> list) {
    final sent = currentMailbox?.isSent ?? false;
    for (final m in list) {
      contacts.recordMessage(m, fromSentFolder: sent);
    }
  }

  void _notify() {
    _filteredCache = null;
    _loadedCache = null;
    _unreadCache = null;
    if (!_disposed) notifyListeners();
  }

  Future<void> _teardown() async {
    await _events?.cancel();
    _events = null;
    final client = _client;
    _client = null;
    if (client != null) {
      try {
        await client.stopPollingIfNeeded();
        await client.disconnect();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ai.removeListener(_onAi);
    _detector.dispose();
    unawaited(_closeAnalysis());
    events.dispose();
    unawaited(contacts.flush());
    unawaited(_teardown());
    super.dispose();
  }
}

/// Nome leggibile (in italiano) di una cartella.
/// Cartella gestita dal server (non rinominabile né eliminabile da qui).
bool isSystemMailbox(Mailbox b) =>
    b.isInbox ||
    b.isSent ||
    b.isDrafts ||
    b.isTrash ||
    b.isJunk ||
    b.isArchive ||
    b.hasFlag(MailboxFlag.flagged) ||
    b.hasFlag(MailboxFlag.all) ||
    b.path.startsWith('[Gmail]') ||
    b.path.startsWith('[Google Mail]');

/// enough_mail segna come "flagged" anche la cartella \Important di Gmail:
/// la riconosciamo dal nome per non mostrare due volte "Speciali".
final _importantName = RegExp(
  r'(important|wichtig|belangrijk|ważne|importan)',
  caseSensitive: false,
);

bool isImportantMailbox(Mailbox b) =>
    b.hasFlag(MailboxFlag.flagged) && _importantName.hasMatch(b.name);

String mailboxLabel(Mailbox b) {
  if (b.isInbox) return tr.mailboxInbox;
  if (b.isSent) return tr.mailboxSent;
  if (b.isDrafts) return tr.mailboxDrafts;
  if (b.isTrash) return tr.mailboxTrash;
  if (b.isJunk) return tr.mailboxSpam;
  if (b.isArchive) return tr.mailboxArchive;
  if (isImportantMailbox(b)) return tr.mailboxImportant;
  if (b.hasFlag(MailboxFlag.flagged)) return tr.mailboxStarred;
  if (b.hasFlag(MailboxFlag.all)) return tr.mailboxAll;
  return b.name;
}
