import 'package:enough_mail/enough_mail.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../data/contacts.dart';
import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import 'common.dart';
import 'message_view.dart';

/// Apre l'editor: dialogo su schermi larghi, pagina intera su mobile.
/// Restituisce true se il messaggio è stato inviato.
Future<bool> openCompose(
  BuildContext context,
  MailService service, {
  ComposeMode mode = ComposeMode.newMessage,
  MimeMessage? original,
}) async {
  final view = ComposeView(service: service, mode: mode, original: original);
  final wide = MediaQuery.sizeOf(context).width >= 760;
  final bool? sent;
  if (wide) {
    sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
          child: view,
        ),
      ),
    );
  } else {
    sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => Scaffold(body: SafeArea(child: view)),
      ),
    );
  }
  if (sent == true && context.mounted) {
    showInfo(context, context.l10n.messageSent);
  }
  return sent == true;
}

class ComposeView extends StatefulWidget {
  const ComposeView({
    super.key,
    required this.service,
    required this.mode,
    this.original,
  });

  final MailService service;
  final ComposeMode mode;
  final MimeMessage? original;

  @override
  State<ComposeView> createState() => _ComposeViewState();
}

class _ComposeViewState extends State<ComposeView> {
  final _to = TextEditingController();
  final _cc = TextEditingController();
  final _bcc = TextEditingController();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  final _attachments = <OutgoingAttachment>[];
  bool _showCc = false;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  void _prefill() {
    final o = widget.original;
    if (o == null) return;
    final me = widget.service.account.address;
    String join(List<MailAddress>? l) =>
        (l ?? []).map((a) => a.email).join(', ');

    switch (widget.mode) {
      case ComposeMode.reply:
      case ComposeMode.replyAll:
        final b = MessageBuilder.prepareReplyToMessage(
          o,
          me,
          replyAll: widget.mode == ComposeMode.replyAll,
        );
        _to.text = join(b.to);
        _cc.text = join(b.cc);
        _showCc = _cc.text.isNotEmpty;
        _subject.text = b.subject ?? '';
        final date = o.decodeDate();
        final who = senderLabel(o);
        final header = date == null
            ? tr.replyHeaderNoDate(who)
            : tr.replyHeader(formatDayLong(date), formatTime(date), who);
        final quoted = plainTextOf(o).split('\n').map((l) => '> $l').join('\n');
        _body.text = '\n\n$header\n$quoted';
      case ComposeMode.forward:
        final b = MessageBuilder.prepareForwardMessage(
          o,
          from: me,
          quoteMessage: false,
        );
        _subject.text = b.subject ?? '';
        final date = o.decodeDate();
        final t = tr;
        _body.text =
            '\n\n${t.forwardHeader}\n'
            '${t.fromLabel}: ${addressesLabel(o.from)}\n'
            '${date == null ? '' : '${t.dateLabel}: ${formatDayLong(date)}, ${formatTime(date)}\n'}'
            '${t.subjectLabel}: ${subjectLabel(o)}\n'
            '${t.toLabel}: ${addressesLabel(o.to)}\n\n'
            '${plainTextOf(o)}';
      case ComposeMode.newMessage:
        break;
    }
  }

  @override
  void dispose() {
    for (final c in [_to, _cc, _bcc, _subject, _body]) {
      c.dispose();
    }
    super.dispose();
  }

  static final _emailRe = RegExp(r'^[^@\s<>]+@[^@\s<>]+\.[^@\s<>]+$');

  /// `a@b.it, Mario <m@x.it>` -> indirizzi. Lancia se uno non è valido.
  List<MailAddress> _parse(String text) {
    final out = <MailAddress>[];
    for (final raw in text.split(RegExp(r'[,;\n]'))) {
      final t = raw.trim();
      if (t.isEmpty) continue;
      final m = RegExp(r'^(.*)<([^>]+)>$').firstMatch(t);
      final name = m?.group(1)?.trim().replaceAll('"', '');
      final email = (m?.group(2) ?? t).trim();
      if (!_emailRe.hasMatch(email)) {
        throw MailError(context.l10n.invalidAddress(t));
      }
      out.add(MailAddress((name == null || name.isEmpty) ? null : name, email));
    }
    return out;
  }

  Future<void> _attach() async {
    final files = await openFiles();
    for (final f in files) {
      final bytes = await f.readAsBytes();
      setState(
        () => _attachments.add(OutgoingAttachment(name: f.name, bytes: bytes)),
      );
    }
  }

  Future<void> _send() async {
    setState(() => _error = null);
    try {
      final to = _parse(_to.text);
      if (to.isEmpty) throw MailError(context.l10n.needRecipient);
      final msg = OutgoingMessage(
        to: to,
        cc: _parse(_cc.text),
        bcc: _parse(_bcc.text),
        subject: _subject.text.trim(),
        body: _body.text,
        attachments: List.of(_attachments),
        mode: widget.mode,
        original: widget.original,
      );
      if (msg.subject.isEmpty) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(context.l10n.sendWithoutSubject),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(context.l10n.send),
              ),
            ],
          ),
        );
        if (ok != true) return;
      }
      setState(() => _sending = true);
      await widget.service.send(msg);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _close() async {
    final dirty =
        _body.text.trim().isNotEmpty && widget.mode == ComposeMode.newMessage ||
        _attachments.isNotEmpty;
    if (dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.discardTitle),
          content: Text(context.l10n.discardBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.keepWriting),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.discard),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    if (mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = switch (widget.mode) {
      ComposeMode.newMessage => context.l10n.newMessage,
      ComposeMode.reply || ComposeMode.replyAll => context.l10n.reply,
      ComposeMode.forward => context.l10n.forward,
    };
    return ColoredBox(
      color: c.surface,
      child: Column(
        children: [
          Container(
            color: c.sidebar,
            padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: headingFont(fontSize: 17, color: c.sidebarText),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.close,
                  onPressed: _sending ? null : _close,
                  icon: Icon(Icons.close_rounded, color: c.sidebarText),
                ),
              ],
            ),
          ),
          _RecipientField(
            label: context.l10n.toLabel,
            controller: _to,
            contacts: widget.service.contacts,
            hint: context.l10n.recipientHint,
            autofocus:
                widget.mode == ComposeMode.newMessage ||
                widget.mode == ComposeMode.forward,
            trailing: _showCc
                ? null
                : TextButton(
                    onPressed: () => setState(() => _showCc = true),
                    child: Text(context.l10n.ccBcc),
                  ),
          ),
          if (_showCc) ...[
            _RecipientField(
              label: context.l10n.ccLabel,
              controller: _cc,
              contacts: widget.service.contacts,
            ),
            _RecipientField(
              label: context.l10n.bccLabel,
              controller: _bcc,
              contacts: widget.service.contacts,
            ),
          ],
          _Field(label: context.l10n.subjectLabel, controller: _subject),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: TextField(
                controller: _body,
                autofocus:
                    widget.mode == ComposeMode.reply ||
                    widget.mode == ComposeMode.replyAll,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                style: TextStyle(fontSize: 15, height: 1.5, color: c.text),
                decoration: InputDecoration(
                  hintText: context.l10n.bodyHint,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          if (_attachments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in _attachments)
                      InputChip(
                        avatar: const Icon(Icons.attach_file_rounded, size: 16),
                        label: Text(
                          '${a.name} · ${formatBytes(a.bytes.length)}',
                        ),
                        onDeleted: () => setState(() => _attachments.remove(a)),
                      ),
                  ],
                ),
              ),
            ),
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_error!, style: TextStyle(color: c.text)),
            ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 16, 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: context.l10n.attachFile,
                  onPressed: _sending ? null : _attach,
                  icon: const Icon(Icons.attach_file_rounded),
                ),
                Tooltip(
                  message: context.l10n.aiComingSoonTooltip,
                  child: Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome_outlined, size: 18),
                        SizedBox(width: 6),
                        ComingSoonBadge(),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.onAction,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _sending ? context.l10n.sending : context.l10n.send,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.divider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: TextStyle(color: c.textMuted, fontSize: 14),
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(color: c.text, fontSize: 14),
              decoration: const InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Campo destinatari con suggerimenti dalla rubrica automatica.
/// Accetta più indirizzi separati da virgola: i suggerimenti riguardano
/// solo quello che si sta scrivendo (dopo l'ultima virgola).
class _RecipientField extends StatefulWidget {
  const _RecipientField({
    required this.label,
    required this.controller,
    required this.contacts,
    this.hint,
    this.trailing,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final ContactStore contacts;
  final String? hint;
  final Widget? trailing;
  final bool autofocus;

  @override
  State<_RecipientField> createState() => _RecipientFieldState();
}

class _RecipientFieldState extends State<_RecipientField> {
  final _focus = FocusNode();
  static final _separator = RegExp(r'[,;]');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// Testo prima dell'indirizzo che si sta scrivendo ("a@x.it, ").
  static String _prefix(String text) {
    final i = text.lastIndexOf(_separator);
    return i < 0 ? '' : '${text.substring(0, i + 1).trimRight()} ';
  }

  /// Indirizzo che si sta scrivendo.
  static String _token(String text) {
    final i = text.lastIndexOf(_separator);
    return text.substring(i + 1).trim();
  }

  /// Indirizzi già inseriti, da non suggerire di nuovo.
  static Set<String> _already(String text) {
    final emails = RegExp(r'[^\s<>,;]+@[^\s<>,;]+');
    return emails
        .allMatches(_prefix(text))
        .map((m) => m.group(0)!.toLowerCase())
        .toSet();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.divider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              widget.label,
              style: TextStyle(color: c.textMuted, fontSize: 14),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => RawAutocomplete<Contact>(
                textEditingController: widget.controller,
                focusNode: _focus,
                optionsBuilder: (value) {
                  final token = _token(value.text);
                  if (token.isEmpty) return const Iterable<Contact>.empty();
                  return widget.contacts.suggest(
                    token,
                    exclude: _already(value.text),
                  );
                },
                displayStringForOption: (contact) =>
                    '${_prefix(widget.controller.text)}${contact.email}, ',
                fieldViewBuilder: (context, controller, focusNode, onSubmit) =>
                    TextField(
                      controller: controller,
                      focusNode: focusNode,
                      autofocus: widget.autofocus,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(color: c.text, fontSize: 14),
                      onSubmitted: (_) => onSubmit(),
                      decoration: InputDecoration(
                        hintText: widget.hint,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                optionsViewBuilder: (context, onSelected, options) {
                  final highlighted = AutocompleteHighlightedOption.of(context);
                  final list = options.toList();
                  return Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      color: c.surface,
                      elevation: 8,
                      shadowColor: Colors.black45,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: 300,
                          maxWidth: constraints.maxWidth.clamp(260, 460),
                        ),
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          shrinkWrap: true,
                          itemCount: list.length,
                          itemBuilder: (context, i) {
                            final contact = list[i];
                            final hasName =
                                contact.name != null &&
                                contact.name!.isNotEmpty;
                            return Material(
                              color: i == highlighted
                                  ? c.accent.withValues(alpha: 0.22)
                                  : Colors.transparent,
                              child: InkWell(
                                onTap: () => onSelected(contact),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Avatar(
                                        name: contact.name ?? contact.email,
                                        email: contact.email,
                                        size: 32,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              hasName
                                                  ? contact.name!
                                                  : contact.email,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: c.text,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (hasName)
                                              Text(
                                                contact.email,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: c.textMuted,
                                                  fontSize: 12,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (contact.sent > 0)
                                        Tooltip(
                                          message: context.l10n.wroteToTimes(
                                            contact.sent,
                                          ),
                                          child: Icon(
                                            Icons.north_east_rounded,
                                            size: 14,
                                            color: c.textMuted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          ?widget.trailing,
        ],
      ),
    );
  }
}
