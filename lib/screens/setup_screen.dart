import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../data/account_store.dart';
import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../widgets/logo.dart';

/// Aggiunta di un account IMAP/SMTP.
///
/// Flusso: email + password -> ricerca automatica dei server -> verifica
/// login -> salvataggio. Se la ricerca fallisce si apre la configurazione
/// manuale.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.store, this.canCancel = false});

  final AccountStore store;
  final bool canCancel;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _login = TextEditingController();
  final _imapHost = TextEditingController();
  final _imapPort = TextEditingController(text: '993');
  final _smtpHost = TextEditingController();
  final _smtpPort = TextEditingController(text: '465');
  SocketType _imapSec = SocketType.ssl;
  SocketType _smtpSec = SocketType.ssl;

  bool _advanced = false;
  bool _busy = false;
  bool _obscure = true;
  String? _status;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _password,
      _login,
      _imapHost,
      _imapPort,
      _smtpHost,
      _smtpPort,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _providerHint {
    final domain = _email.text.split('@').last.toLowerCase();
    if (domain == 'gmail.com' || domain == 'googlemail.com') {
      return context.l10n.setupHintGmail;
    }
    if (domain == 'icloud.com' || domain == 'me.com' || domain == 'mac.com') {
      return context.l10n.setupHintICloud;
    }
    if (domain.startsWith('yahoo.')) {
      return context.l10n.setupHintYahoo;
    }
    if (domain == 'outlook.com' ||
        domain == 'hotmail.com' ||
        domain == 'live.com' ||
        domain.startsWith('outlook.')) {
      return context.l10n.setupHintOutlook;
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!_advanced || _imapHost.text.trim().isEmpty) {
        setState(() => _status = context.l10n.setupDiscovering);
        final found = await discoverServers(email);
        if (found == null) {
          setState(() {
            _advanced = true;
            _error = context.l10n.setupDiscoveryFailed;
          });
          return;
        }
        _imapHost.text = found.imapHost;
        _imapPort.text = '${found.imapPort}';
        _imapSec = found.imapSecurity;
        _smtpHost.text = found.smtpHost;
        _smtpPort.text = '${found.smtpPort}';
        _smtpSec = found.smtpSecurity;
      }

      final account = AccountConfig(
        email: email,
        displayName: _name.text.trim().isEmpty
            ? email.split('@').first
            : _name.text.trim(),
        loginName: _login.text.trim().isEmpty ? email : _login.text.trim(),
        imapHost: _imapHost.text.trim(),
        imapPort: int.parse(_imapPort.text.trim()),
        imapSecurity: _imapSec,
        smtpHost: _smtpHost.text.trim(),
        smtpPort: int.parse(_smtpPort.text.trim()),
        smtpSecurity: _smtpSec,
      );

      setState(() => _status = context.l10n.setupSigningIn(account.imapHost));
      await MailService.testCredentials(account, _password.text);
      await widget.store.save(account, _password.text);
      if (mounted && widget.canCancel) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hint = _providerHint;
    return Scaffold(
      backgroundColor: c.background,
      appBar: widget.canCancel
          ? AppBar(
              backgroundColor: c.background,
              title: Text(context.l10n.addAccount),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!widget.canCancel) ...[
                      Center(
                        child: MailSmartWordmark(color: c.text, logoSize: 44),
                      ),
                      const SizedBox(height: 32),
                    ],
                    Text(
                      context.l10n.setupTitle,
                      style: headingFont(fontSize: 26, color: c.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.setupSubtitle,
                      style: TextStyle(color: c.textMuted, height: 1.4),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: context.l10n.yourName,
                        hintText: context.l10n.yourNameHint,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: context.l10n.emailLabel,
                      ),
                      validator: (v) =>
                          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(v?.trim() ?? '')
                          ? null
                          : context.l10n.emailInvalid,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _busy ? null : _submit(),
                      decoration: InputDecoration(
                        labelText: context.l10n.passwordLabel,
                        suffixIcon: IconButton(
                          tooltip: _obscure
                              ? context.l10n.showPassword
                              : context.l10n.hidePassword,
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) => (v ?? '').isEmpty
                          ? context.l10n.passwordRequired
                          : null,
                    ),
                    if (hint != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: c.text,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                hint,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: c.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _advanced = !_advanced),
                        icon: Icon(
                          _advanced
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                        ),
                        label: Text(context.l10n.manualSetup),
                      ),
                    ),
                    if (_advanced) _advancedFields(),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _error!,
                          style: TextStyle(color: c.text, height: 1.4),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: _busy
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: c.onAction,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    _status ?? context.l10n.pleaseWait,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              context.l10n.signIn,
                              style: const TextStyle(fontSize: 15),
                            ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.passwordStaysLocal,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _advancedFields() {
    final c = context.colors;
    String? required(String? v) =>
        (v ?? '').trim().isEmpty ? context.l10n.required : null;
    String? port(String? v) {
      final p = int.tryParse(v?.trim() ?? '');
      return (p == null || p <= 0 || p > 65535)
          ? context.l10n.invalidPort
          : null;
    }

    Widget server(
      String title,
      TextEditingController host,
      TextEditingController portCtrl,
      SocketType sec,
      ValueChanged<SocketType> onSec,
    ) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w600, color: c.text),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: host,
            decoration: InputDecoration(labelText: context.l10n.server),
            validator: _advanced ? required : null,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 110,
                child: TextFormField(
                  controller: portCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: context.l10n.port),
                  validator: _advanced ? port : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<SocketType>(
                  initialValue: sec,
                  decoration: InputDecoration(labelText: context.l10n.security),
                  items: [
                    const DropdownMenuItem(
                      value: SocketType.ssl,
                      child: Text('SSL/TLS'),
                    ),
                    const DropdownMenuItem(
                      value: SocketType.starttls,
                      child: Text('STARTTLS'),
                    ),
                    DropdownMenuItem(
                      value: SocketType.plain,
                      child: Text(context.l10n.securityNone),
                    ),
                  ],
                  onChanged: (v) => onSec(v ?? SocketType.ssl),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _login,
          decoration: InputDecoration(
            labelText: context.l10n.usernameIfDifferent,
          ),
        ),
        const SizedBox(height: 16),
        server(
          context.l10n.incomingServer,
          _imapHost,
          _imapPort,
          _imapSec,
          (v) => setState(() => _imapSec = v),
        ),
        const SizedBox(height: 16),
        server(
          context.l10n.outgoingServer,
          _smtpHost,
          _smtpPort,
          _smtpSec,
          (v) => setState(() => _smtpSec = v),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
