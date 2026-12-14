import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../data/account_store.dart';
import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../widgets/common.dart';
import '../widgets/compose.dart';
import '../widgets/message_list.dart';
import '../widgets/message_view.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/sidebar.dart';
import 'setup_screen.dart';

/// Crea la connessione per l'account attivo e la ricrea quando cambia.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.accounts});

  final AccountStore accounts;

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
  });

  final AccountConfig account;
  final AccountStore accounts;

  @override
  State<_AccountSession> createState() => _AccountSessionState();
}

class _AccountSessionState extends State<_AccountSession> {
  MailService? _service;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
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
    final service = MailService(widget.account, pwd);
    setState(() => _service = service);
    await service.connect();
  }

  @override
  void dispose() {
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
    return _MailHome(service: service, accounts: widget.accounts);
  }
}

/// Layout responsive:
/// - largo (>= 1000px): sidebar + lista + lettura (3 colonne)
/// - stretto: lista con menu laterale; il messaggio si apre in una nuova pagina.
class _MailHome extends StatefulWidget {
  const _MailHome({required this.service, required this.accounts});

  final MailService service;
  final AccountStore accounts;

  @override
  State<_MailHome> createState() => _MailHomeState();
}

class _MailHomeState extends State<_MailHome> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  MimeMessage? _selected;

  MailService get _s => widget.service;

  void _compose([
    ComposeMode mode = ComposeMode.newMessage,
    MimeMessage? original,
  ]) {
    openCompose(context, _s, mode: mode, original: original);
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

  Widget _sidebar({bool closeOnTap = false}) {
    void close() {
      if (closeOnTap) Navigator.of(context).maybePop();
    }

    return Sidebar(
      service: _s,
      accounts: widget.accounts,
      onMailboxSelected: (box) {
        setState(() => _selected = null);
        _s.selectMailbox(box);
        close();
      },
      onCompose: () {
        close();
        _compose();
      },
      onSettings: () {
        close();
        _settings();
      },
      onAddAccount: () {
        close();
        _addAccount();
      },
    );
  }

  void _open(MimeMessage m, {required bool wide}) {
    if (wide) {
      setState(() => _selected = m);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          appBar: AppBar(),
          body: MessageView(
            service: _s,
            message: m,
            onCompose: (mode, full) =>
                openCompose(pageContext, _s, mode: mode, original: full),
            onClosed: () => Navigator.of(pageContext).maybePop(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        if (wide) {
          final selected = _selected;
          return Scaffold(
            body: Row(
              children: [
                _sidebar(),
                SizedBox(
                  width: constraints.maxWidth >= 1300 ? 420 : 360,
                  child: MessageListPane(
                    service: _s,
                    selected: selected,
                    onSelect: (m) => _open(m, wide: true),
                  ),
                ),
                VerticalDivider(width: 1, color: c.divider),
                Expanded(
                  child: selected == null
                      ? _EmptyReader()
                      : MessageView(
                          key: ValueKey(selected.uid ?? selected.sequenceId),
                          service: _s,
                          message: selected,
                          onCompose: _compose,
                          onClosed: () => setState(() => _selected = null),
                        ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          key: _scaffoldKey,
          drawer: Drawer(
            width: 280,
            backgroundColor: c.sidebar,
            child: _sidebar(closeOnTap: true),
          ),
          floatingActionButton: ListenableBuilder(
            listenable: _s,
            builder: (context, _) => FloatingActionButton.extended(
              onPressed: _s.isConnected ? _compose : null,
              backgroundColor: c.strong,
              foregroundColor: c.onStrong,
              icon: Icon(Icons.edit_outlined, color: c.accent),
              label: Text(context.l10n.compose),
            ),
          ),
          body: SafeArea(
            child: MessageListPane(
              service: _s,
              selected: null,
              onSelect: (m) => _open(m, wide: false),
              onMenu: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyReader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mark_email_read_outlined, size: 48, color: c.border),
            const SizedBox(height: 12),
            Text(
              context.l10n.selectMessage,
              style: headingFont(fontSize: 18, color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
