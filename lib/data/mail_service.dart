import 'dart:async';
import 'dart:convert';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';

import 'account_store.dart';
import 'contacts.dart';
import '../l10n/l10n.dart';

enum ConnectionStatus { idle, connecting, connected, error }

enum ListFilter { all, unread, flagged }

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

/// Connessione IMAP/SMTP dell'account attivo e stato della posta.
///
/// Tiene: cartelle, cartella corrente, messaggi caricati (più recenti
/// in cima), ricerca e filtro. Le nuove email arrivano tramite IDLE/polling.
class MailService extends ChangeNotifier {
  MailService(this.account, this._password) : contacts = ContactStore(account);

  static const pageSize = 40;

  final AccountConfig account;
  final String _password;

  /// Rubrica automatica usata per i suggerimenti dei destinatari.
  final ContactStore contacts;

  MailClient? _client;
  StreamSubscription<MailEvent>? _events;
  bool _disposed = false;

  ConnectionStatus status = ConnectionStatus.idle;
  String? errorMessage;

  List<Mailbox> mailboxes = [];
  Mailbox? currentMailbox;

  final List<MimeMessage> _messages = [];
  bool loadingMessages = false;
  bool loadingMore = false;
  int _loadedPages = 0;

  ListFilter filter = ListFilter.all;

  /// Testo cercato sul server; null = nessuna ricerca attiva.
  String? searchQuery;
  MailSearchResult? _searchResult;
  bool searching = false;

  /// Contenuti completi già scaricati, per UID.
  final Map<int, MimeMessage> _contents = {};

  /// Messaggi della cartella corrente, filtrati.
  // Vista filtrata e contatore memorizzati: invalidati a ogni _notify().
  List<MimeMessage>? _filteredCache;
  int? _unreadCache;

  List<MimeMessage> get messages => _filteredCache ??= switch (filter) {
    ListFilter.all => _messages,
    ListFilter.unread => _messages.where((m) => !m.isSeen).toList(),
    ListFilter.flagged => _messages.where((m) => m.isFlagged).toList(),
  };

  bool get hasMore {
    if (searchQuery != null) return _searchResult?.hasMoreResults ?? false;
    final total = currentMailbox?.messagesExists ?? 0;
    return _loadedPages * pageSize < total;
  }

  int get unreadLoaded =>
      _unreadCache ??= _messages.where((m) => !m.isSeen).length;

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
    currentMailbox = mailbox;
    searchQuery = null;
    _searchResult = null;
    _messages.clear();
    _loadedPages = 0;
    loadingMessages = true;
    _notify();
    try {
      await client.stopPollingIfNeeded();
      currentMailbox = await client.selectMailbox(mailbox);
      await _loadPage();
      unawaited(client.startPolling());
    } catch (e) {
      errorMessage = _describe(e);
    } finally {
      loadingMessages = false;
      _notify();
    }
  }

  Future<void> refresh() async {
    final box = currentMailbox;
    if (box != null) await selectMailbox(box);
  }

  Future<void> loadMore() async {
    if (loadingMore || !hasMore) return;
    loadingMore = true;
    _notify();
    try {
      if (searchQuery != null && _searchResult != null) {
        final more = await _client!.searchMessagesNextPage(_searchResult!);
        _messages.addAll(_newestFirst(more));
      } else {
        await _loadPage();
      }
    } catch (e) {
      errorMessage = _describe(e);
    } finally {
      loadingMore = false;
      _notify();
    }
  }

  Future<void> _loadPage() async {
    final box = currentMailbox;
    if (box == null || box.messagesExists == 0) return;
    final page = _loadedPages + 1;
    final fetched = await _client!.fetchMessages(
      mailbox: box,
      count: pageSize,
      page: page,
      fetchPreference: FetchPreference.envelope,
    );
    _loadedPages = page;
    _messages.addAll(_newestFirst(fetched));
    _recordContacts(fetched);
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
    searching = true;
    searchQuery = q;
    _messages.clear();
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
      _searchResult = result;
      _messages.addAll(_newestFirst(result.messages));
    } catch (e) {
      errorMessage = _describe(e);
    } finally {
      searching = false;
      _notify();
    }
  }

  Future<void> clearSearch() async {
    if (searchQuery == null) return;
    await refresh();
  }

  // ---------------------------------------------------------------------------
  // Messaggi

  MimeMessage? cachedContents(MimeMessage m) =>
      m.uid == null ? null : _contents[m.uid!];

  /// Messaggi più grandi di così vengono scaricati senza allegati:
  /// testo e immagini incorporate subito, il resto solo su richiesta.
  static const _fullDownloadLimit = 512 * 1024;

  /// Quanti messaggi aperti tenere in memoria.
  static const _contentsCacheSize = 40;

  final Map<int, Future<MimeMessage>> _inFlight = {};

  /// Scarica il contenuto del messaggio e lo segna come letto.
  /// Gli allegati dei messaggi grandi arrivano dopo, con [downloadPart].
  Future<MimeMessage> fetchContents(MimeMessage message) async {
    final cached = cachedContents(message);
    if (cached != null) return cached;
    final uid = message.uid;
    if (uid != null && _inFlight.containsKey(uid)) return _inFlight[uid]!;

    final future = _client!.fetchMessageContents(
      message,
      markAsSeen: !message.isSeen,
      maxSize: _fullDownloadLimit,
      includedInlineTypes: const [MediaToptype.image],
    );
    if (uid != null) _inFlight[uid] = future;
    try {
      final full = await future;
      if (!message.isSeen) {
        message.isSeen = true;
        _notify();
      }
      if (uid != null) {
        _contents.remove(uid);
        _contents[uid] = full;
        while (_contents.length > _contentsCacheSize) {
          _contents.remove(_contents.keys.first);
        }
      }
      return full;
    } finally {
      if (uid != null) _inFlight.remove(uid);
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

  Future<void> setSeen(MimeMessage m, bool seen) => _guard(() async {
    final seq = MessageSequence.fromMessage(m);
    seen ? await _client!.markSeen(seq) : await _client!.markUnseen(seq);
    m.isSeen = seen;
  });

  Future<void> setFlagged(MimeMessage m, bool flagged) => _guard(() async {
    final seq = MessageSequence.fromMessage(m);
    flagged
        ? await _client!.markFlagged(seq)
        : await _client!.markUnflagged(seq);
    m.isFlagged = flagged;
  });

  /// Sposta nel cestino (o elimina definitivamente se si è già nel cestino).
  Future<void> delete(MimeMessage m) => _guard(() async {
    final inTrash = currentMailbox?.isTrash ?? false;
    await _client!.deleteMessage(m, expunge: inTrash);
    _removeLocal(m);
  });

  Future<void> archive(MimeMessage m) => _guard(() async {
    final archive = _client!.getMailbox(MailboxFlag.archive);
    if (archive == null) {
      throw MailError(tr.errNoArchive);
    }
    await _client!.moveMessage(m, archive);
    _removeLocal(m);
  });

  Future<void> moveTo(MimeMessage m, Mailbox target) => _guard(() async {
    await _client!.moveMessage(m, target);
    _removeLocal(m);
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

  void _removeLocal(MimeMessage m) {
    _messages.removeWhere((x) => _same(x, m));
    if (m.uid != null) _contents.remove(m.uid);
    final box = currentMailbox;
    if (box != null && box.messagesExists > 0) box.messagesExists--;
  }

  // ---------------------------------------------------------------------------
  // Invio

  Future<void> send(OutgoingMessage out) async {
    final client = _client;
    if (client == null) throw MailError(tr.errNotConnected);
    final from = account.address;
    var original = out.original;
    if (out.mode == ComposeMode.forward && original != null) {
      // Per inoltrare servono anche gli allegati, che i messaggi grandi
      // non hanno ancora scaricato.
      original = await client.fetchMessageContents(original);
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
      await client.sendMessage(builder.buildMimeMessage());
      contacts.record([...out.to, ...out.cc, ...out.bcc], sent: true);
      if (original != null && out.mode != ComposeMode.forward) {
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

  // ---------------------------------------------------------------------------
  // Eventi dal server

  void _onEvent(MailEvent event) {
    if (event is MailLoadEvent) {
      if (searchQuery != null) return;
      final m = event.message;
      if (!_messages.any((x) => _same(x, m))) {
        _messages.insert(0, m);
        _recordContacts([m]);
        currentMailbox?.messagesExists++;
        _notify();
      }
    } else if (event is MailVanishedEvent) {
      final seq = event.sequence;
      if (seq == null) return;
      final ids = seq.toList();
      _messages.removeWhere(
        (m) => seq.isUidSequence
            ? ids.contains(m.uid)
            : ids.contains(m.sequenceId),
      );
      _notify();
    } else if (event is MailUpdateEvent) {
      final m = event.message;
      for (final x in _messages) {
        if (_same(x, m)) x.flags = m.flags;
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

  static bool _same(MimeMessage a, MimeMessage b) =>
      a.uid != null ? a.uid == b.uid : a.sequenceId == b.sequenceId;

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
