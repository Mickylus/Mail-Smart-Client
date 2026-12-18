import 'dart:ui' show AppExitResponse;

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ai/detected_event.dart';
import '../background/mail_monitor.dart';
import '../background/mail_opener.dart';
import '../data/account_store.dart';
import '../data/layout_prefs.dart';
import '../data/mail_selection.dart';
import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/backgrounds.dart';
import '../theme/palette.dart';
import '../widgets/common.dart';
import '../widgets/compose.dart';
import '../widgets/events.dart';
import '../widgets/mail_actions.dart';
import '../widgets/mail_toolbar.dart';
import '../widgets/message_list.dart';
import '../widgets/message_view.dart';
import '../widgets/panels.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/sidebar.dart';
import '../widgets/updates.dart';
import 'setup_screen.dart';

/// Crea la connessione per l'account attivo e la ricrea quando cambia.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.accounts,
    this.monitor,
    this.opener,
  });

  final AccountStore accounts;
  final MailMonitor? monitor;
  final MailOpener? opener;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: accounts,
      builder: (context, _) {
        final active = accounts.active;
        if (active == null) return SetupScreen(store: accounts);
        return _AccountSession(
          key: ValueKey(active.id),
          account: active,
          accounts: accounts,
          monitor: monitor,
          opener: opener,
        );
      },
    );
  }
}

class _AccountSession extends StatefulWidget {
  const _AccountSession({
    super.key,
    required this.account,
    required this.accounts,
    this.monitor,
    this.opener,
  });

  final AccountConfig account;
  final AccountStore accounts;
  final MailMonitor? monitor;
  final MailOpener? opener;

  @override
  State<_AccountSession> createState() => _AccountSessionState();
}

class _AccountSessionState extends State<_AccountSession> {
  MailService? _service;
  String? _error;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _retryIfFailed);
    _start();
  }

  /// All'avvio con Windows la rete può non esserci ancora: si riprova quando
  /// la finestra torna visibile.
  void _retryIfFailed() {
    final service = _service;
    if (service?.status == ConnectionStatus.error) service!.retry();
  }

  Future<void> _start() async {
    final pwd = await widget.accounts.passwordFor(widget.account);
    if (!mounted) return;
    if (pwd == null) {
      setState(
        () => _error = context.l10n.passwordMissing(widget.account.email),
      );
      return;
    }
    final service = MailService(
      widget.account,
      pwd,
      analyzer: widget.monitor?.analyzerFor(widget.account, pwd),
    );
    setState(() => _service = service);
    await service.connect();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _service?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = _service;
    if (service == null) {
      return Scaffold(
        body: _error == null
            ? const Center(child: CircularProgressIndicator())
            : ErrorPanel(message: _error!),
      );
    }
    return _MailHome(
      service: service,
      accounts: widget.accounts,
      opener: widget.opener,
    );
  }
}

/// Layout responsive:
/// - largo (>= 1000px): sidebar + lista + lettura (3 colonne)
/// - stretto: lista con menu laterale; il messaggio si apre in una nuova pagina.
class _MailHome extends StatefulWidget {
  const _MailHome({required this.service, required this.accounts, this.opener});

  final MailService service;
  final AccountStore accounts;
  final MailOpener? opener;

  @override
  State<_MailHome> createState() => _MailHomeState();
}

class _MailHomeState extends State<_MailHome> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _selection = MailSelection();
  late final _actions = MailActions(_s, onGone: _selection.clear);
  late final AppLifecycleListener _lifecycle;
  String? _path;

  /// Si sta trascinando il bordo di una colonna.
  final _resizing = ValueNotifier(false);

  /// L'email aperta occupa tutta la finestra, senza elenco e barra laterale.
  final _fullScreen = ValueNotifier(false);

  MailService get _s => widget.service;

  @override
  void initState() {
    super.initState();
    _s.addListener(_onService);
    _selection.addListener(_onSelection);
    HardwareKeyboard.instance.addHandler(_onKey);
    _s.onNotice = (text) {
      if (mounted) showInfo(context, text);
    };
    _lifecycle = AppLifecycleListener(onExitRequested: _beforeExit);
    widget.opener?.ready.addListener(_openPending);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPending());
  }

  /// Apre l'email di una notifica, appena la posta è pronta.
  void _openPending() {
    if (!mounted ||
        !_s.isConnected ||
        _s.currentMailbox == null ||
        _s.loadingMessages) {
      return;
    }
    final target = widget.opener?.take(_s.account.id);
    if (target == null) return;
    if (target.uid != null) {
      _openMail(() => _s.openMessage(target.path, target.uid, target.key));
      return;
    }
    final inbox = _s.mailboxes.where((b) => b.isInbox).firstOrNull;
    if (inbox != null) _s.selectMailbox(inbox);
  }

  /// Non si chiude l'app a metà di un invio. Se l'invio fallisce si resta
  /// aperti, così la bozza torna visibile.
  Future<AppExitResponse> _beforeExit() async {
    try {
      await Future.wait(MailService.pendingSends.toList());
      return AppExitResponse.exit;
    } catch (_) {
      return AppExitResponse.cancel;
    }
  }

  /// Eliminata, spostata o chiusa l'email aperta, si torna all'elenco.
  void _onSelection() {
    if (_selection.opened == null) _fullScreen.value = false;
  }

  void _toggleFullScreen() =>
      _fullScreen.value = !_fullScreen.value && _selection.opened != null;

  /// Esc esce dallo schermo intero, se sopra non c'è un menu o una finestra.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        !_fullScreen.value ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return false;
    }
    _fullScreen.value = false;
    return true;
  }

  void _onService() {
    // I risultati di una ricerca compaiono nell'elenco.
    if (_s.searching) _fullScreen.value = false;
    final path = _s.currentMailbox?.path;
    if (path != _path) {
      _path = path;
      _selection.clear();
    } else if (!_s.loadingMessages && !_s.searching) {
      _selection.sync(_s.loaded);
    }
    _openPending();
  }

  @override
  void dispose() {
    widget.opener?.ready.removeListener(_openPending);
    _s.removeListener(_onService);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _s.onNotice = null;
    _lifecycle.dispose();
    _selection.dispose();
    _resizing.dispose();
    _fullScreen.dispose();
    super.dispose();
  }

  void _addAccount() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SetupScreen(store: widget.accounts, canCancel: true),
      ),
    );
  }

  void _settings() => showSettingsDialog(
    context,
    accounts: widget.accounts,
    onAddAccount: _addAccount,
  );

  Widget _sidebar({bool inDrawer = false, bool rail = false}) {
    void close() {
      if (inDrawer) _scaffoldKey.currentState?.closeDrawer();
    }

    return Sidebar(
      service: _s,
      accounts: widget.accounts,
      rail: rail,
      onDropMail: (drag, box) => _actions.moveTo(context, drag.messages, box),
      onMailboxSelected: (box) {
        _selection.clear();
        _s.selectMailbox(box);
        close();
      },
      onSettings: () {
        close();
        _settings();
      },
      onEvents: () {
        close();
        showEventsDialog(
          context,
          store: _s.events,
          onOpenMail: _openEvent,
          onSettings: _settings,
        );
      },
      onAddAccount: () {
        close();
        _addAccount();
      },
    );
  }

  /// Torna all'email da cui viene un evento.
  Future<void> _openEvent(DetectedEvent event) =>
      _openMail(() => _s.openEventMessage(event));

  Future<void> _openMail(Future<MimeMessage?> Function() find) async {
    try {
      final m = await find();
      if (!mounted) return;
      if (m == null) {
        showInfo(context, context.l10n.eventMailGone);
      } else if (MediaQuery.sizeOf(context).width >=
              LayoutPrefs.singlePaneBelow &&
          _s.loaded.contains(m)) {
        _selection.click(m, _s.messages);
      } else {
        _openPage(m);
      }
    } catch (e) {
      if (mounted) showInfo(context, '$e');
    }
  }

  void _openPage(MimeMessage m) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (page) {
          final actions = MailActions(
            _s,
            onGone: () => Navigator.of(page).maybePop(),
          );
          return Scaffold(
            backgroundColor: page.colors.surface,
            appBar: AppBar(
              titleSpacing: 0,
              title: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ListenableBuilder(
                  listenable: _s,
                  builder: (_, _) => MailActionButtons(
                    service: _s,
                    actions: actions,
                    selection: [m],
                  ),
                ),
              ),
            ),
            body: MessageView(
              service: _s,
              message: m,
              onCompose: (mode, full) =>
                  openCompose(page, _s, mode: mode, original: full),
            ),
          );
        },
      ),
    );
  }

  Widget _reader() {
    final open = _selection.opened;
    if (open != null) {
      final full = _fullScreen.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (full) ...[
            ListenableBuilder(
              listenable: _s,
              builder: (context, _) => ReaderBar(
                service: _s,
                actions: _actions,
                message: open,
                onExit: _toggleFullScreen,
              ),
            ),
            Divider(height: 1, color: context.colors.divider),
          ],
          // La chiave tiene viva la vista entrando e uscendo dallo schermo
          // intero: non si riscarica l'email.
          Expanded(
            key: ValueKey(open.uid ?? open.sequenceId),
            child: MessageView(
              service: _s,
              message: open,
              centered: full,
              onCompose: (mode, full) =>
                  openCompose(context, _s, mode: mode, original: full),
            ),
          ),
        ],
      );
    }
    return _EmptyReader(
      count: _selection.items.length,
      onClear: _selection.clear,
    );
  }

  ResizeHandle _handle({
    required double width,
    required ValueChanged<double> onResize,
    required VoidCallback onReset,
  }) => ResizeHandle(
    width: width,
    onResize: (v) {
      _resizing.value = true;
      onResize(v);
    },
    onEnd: () {
      _resizing.value = false;
      LayoutPrefs.instance.save();
    },
    onReset: onReset,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const UpdateBanner(),
        Expanded(child: _layout(context)),
      ],
    );
  }

  Widget _layout(BuildContext context) {
    final c = context.colors;
    final prefs = LayoutPrefs.instance;
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= LayoutPrefs.singlePaneBelow) {
          // Ogni pannello ascolta solo ciò che gli serve. Sono creati qui,
          // fuori dal builder delle larghezze: trascinando un bordo cambiano
          // misura senza ricostruirsi.
          final toolbar = ListenableBuilder(
            listenable: Listenable.merge([_s, _selection]),
            builder: (context, _) => MailToolbar(
              service: _s,
              actions: _actions,
              selection: _selection.items,
              onToggleSidebar: box.maxWidth < LayoutPrefs.railBelow
                  ? null
                  : prefs.toggleCollapsed,
              onFullScreen: _selection.opened == null
                  ? null
                  : _toggleFullScreen,
            ),
          );
          Widget sidebarPanel({required bool rail}) =>
              Panel(sidebar: true, child: _sidebar(rail: rail));
          final sidebar = sidebarPanel(rail: false);
          final rail = sidebarPanel(rail: true);
          final list = Panel(
            child: MessageListPane(
              service: _s,
              selection: _selection,
              actions: _actions,
              onDoubleClick: _toggleFullScreen,
            ),
          );
          final reader = Panel(
            child: FreezeWidth(
              frozen: _resizing,
              child: ListenableBuilder(
                listenable: Listenable.merge([_selection, _fullScreen]),
                builder: (context, _) => _reader(),
              ),
            ),
          );
          return Scaffold(
            body: AppBackdrop(
              child: ListenableBuilder(
                listenable: Listenable.merge([prefs, _fullScreen]),
                builder: (context, _) {
                  final w = prefs.widthsFor(box.maxWidth);
                  return Padding(
                    padding: const EdgeInsets.all(panelGap),
                    child: Column(
                      children: [
                        // Nascosta a schermo intero: le azioni sull'email
                        // passano nella sua barra.
                        Visibility(
                          visible: !_fullScreen.value,
                          maintainState: true,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: panelGap),
                            child: toolbar,
                          ),
                        ),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Nascosti ma vivi: tornando indietro l'elenco
                              // è allo stesso punto di prima.
                              Visibility(
                                visible: !_fullScreen.value,
                                maintainState: true,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(
                                      width: w.sidebar,
                                      child: w.rail ? rail : sidebar,
                                    ),
                                    if (w.rail)
                                      const SizedBox(width: panelGap)
                                    else
                                      _handle(
                                        width: w.sidebar,
                                        onResize: prefs.resizeSidebar,
                                        onReset: prefs.resetSidebar,
                                      ),
                                    SizedBox(width: w.list, child: list),
                                    _handle(
                                      width: w.list,
                                      onResize: prefs.resizeList,
                                      onReset: prefs.resetList,
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(child: reader),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        }

        return Scaffold(
          key: _scaffoldKey,
          drawer: Drawer(
            width: 280,
            backgroundColor: c.sidebar,
            child: _sidebar(inDrawer: true),
          ),
          floatingActionButton: ListenableBuilder(
            listenable: _s,
            builder: (context, _) => FloatingActionButton.extended(
              onPressed: _s.isConnected
                  ? () => _actions.compose(context, ComposeMode.newMessage)
                  : null,
              backgroundColor: c.action,
              foregroundColor: c.onAction,
              icon: const Icon(Icons.edit_outlined),
              label: Text(context.l10n.compose),
            ),
          ),
          body: AppBackdrop(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Panel(
                  child: MessageListPane(
                    service: _s,
                    selection: _selection,
                    actions: _actions,
                    onOpen: _openPage,
                    onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyReader extends StatelessWidget {
  const _EmptyReader({required this.count, required this.onClear});

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              count > 1
                  ? Icons.library_add_check_outlined
                  : Icons.mark_email_read_outlined,
              size: 44,
              color: count > 1 ? c.accent : c.border,
            ),
            const SizedBox(height: 12),
            Text(
              count > 1 ? l.selectedCount(count) : l.selectMessage,
              textAlign: TextAlign.center,
              style: headingFont(fontSize: 18, color: c.textMuted),
            ),
            if (count > 1) ...[
              const SizedBox(height: 6),
              Text(
                l.selectionHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textMuted),
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onClear, child: Text(l.clearSelection)),
            ],
          ],
        ),
      ),
    );
  }
}
