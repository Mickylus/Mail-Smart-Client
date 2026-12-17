import 'dart:async';

import 'package:enough_mail/enough_mail.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../background/desktop.dart';
import '../data/contacts.dart';
import '../data/layout_prefs.dart';
import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import '../utils/html_text.dart';
import 'common.dart';
import 'message_view.dart';

/// Quello che si è scritto, per riaprire l'editor se l'invio fallisce.
class ComposeDraft {
  const ComposeDraft({
    required this.to,
    required this.cc,
    required this.bcc,
    required this.subject,
    required this.body,
    required this.attachments,
    this.error,
  });

  final String to, cc, bcc, subject, body;
  final List<OutgoingAttachment> attachments;

  /// Perché l'invio precedente non è riuscito.
  final String? error;

  ComposeDraft withError(String error) => ComposeDraft(
    to: to,
    cc: cc,
    bcc: bcc,
    subject: subject,
    body: body,
    attachments: attachments,
    error: error,
  );
}

typedef _ComposeResult = ({OutgoingMessage message, ComposeDraft draft});

/// Apre l'editor: finestra ridimensionabile su schermi larghi, pagina intera
/// su mobile. Con "Invia" si chiude subito e la spedizione prosegue da sola;
/// se non riesce, l'editor si riapre con tutto il contenuto.
Future<void> openCompose(
  BuildContext context,
  MailService service, {
  ComposeMode mode = ComposeMode.newMessage,
  MimeMessage? original,
  ComposeDraft? draft,
}) async {
  final root = Navigator.of(context, rootNavigator: true).context;
  final view = ComposeView(
    service: service,
    mode: mode,
    original: original,
    draft: draft,
  );
  final wide = MediaQuery.sizeOf(root).width >= 760;
  final _ComposeResult? result;
  if (wide) {
    result = await showDialog<_ComposeResult>(
      context: root,
      barrierDismissible: false,
      builder: (_) => _ResizableDialog(child: view),
    );
  } else {
    result = await Navigator.of(root).push<_ComposeResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => Scaffold(body: SafeArea(child: view)),
      ),
    );
  }
  if (result == null || !root.mounted) return;
  final sent = result;
  showInfo(root, tr.sendingMessage);
  try {
    await service.send(sent.message);
    if (root.mounted) showInfo(root, tr.messageSent);
  } catch (e) {
    if (!root.mounted) return;
    // La finestra può essere stata nascosta durante l'invio.
    unawaited(Desktop.instance.show());
    ScaffoldMessenger.of(root).hideCurrentSnackBar();
    unawaited(
      openCompose(
        root,
        service,
        mode: mode,
        original: original,
        draft: sent.draft.withError('$e'),
      ),
    );
  }
}

/// Finestra centrata che si allarga trascinando l'angolo in basso a destra.
class _ResizableDialog extends StatelessWidget {
  const _ResizableDialog({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final prefs = LayoutPrefs.instance;
    return ListenableBuilder(
      listenable: prefs,
      child: child,
      builder: (context, child) {
        final screen = MediaQuery.sizeOf(context);
        final size = Size(
          prefs.compose.width.clamp(0, screen.width - 48),
          prefs.compose.height.clamp(0, screen.height - 48),
        );
        return Dialog(
          insetPadding: const EdgeInsets.all(24),
          clipBehavior: Clip.antiAlias,
          child: SizedBox.fromSize(
            size: size,
            child: Stack(
              children: [
                Positioned.fill(child: child!),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeDownRight,
                    child: GestureDetector(
                      key: const ValueKey('compose-resize'),
                      behavior: HitTestBehavior.opaque,
                      // La finestra è centrata: cresce da entrambi i lati.
                      onPanUpdate: (d) => prefs.resizeCompose(
                        Size(
                          size.width + d.delta.dx * 2,
                          size.height + d.delta.dy * 2,
                        ),
                      ),
                      onPanEnd: (_) => prefs.save(),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          Icons.south_east_rounded,
                          size: 13,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ComposeView extends StatefulWidget {
  const ComposeView({
    super.key,
    required this.service,
    required this.mode,
    this.original,
    this.draft,
  });

  final MailService service;
  final ComposeMode mode;
  final MimeMessage? original;
  final ComposeDraft? draft;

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
  String? _error;
  String? _initialBody;

  @override
  void initState() {
    super.initState();
    _prefill();
    // Una bozza riaperta contiene già il lavoro dell'utente.
    _initialBody = widget.draft == null ? _body.text : null;
  }

  void _prefill() {
    final d = widget.draft;
    if (d != null) {
      _to.text = d.to;
      _cc.text = d.cc;
      _bcc.text = d.bcc;
      _showCc = d.cc.isNotEmpty || d.bcc.isNotEmpty;
      _subject.text = d.subject;
      _body.text = d.body;
      _attachments.addAll(d.attachments);
      _error = d.error;
      return;
    }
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
        _startWith('\n\n$header\n${quoteText(plainTextOf(o))}');
      case ComposeMode.forward:
        final b = MessageBuilder.prepareForwardMessage(
          o,
          from: me,
          quoteMessage: false,
        );
        _subject.text = b.subject ?? '';
        final date = o.decodeDate();
        final t = tr;
        _startWith(
          '\n\n${t.forwardHeader}\n'
          '${t.fromLabel}: ${addressesLabel(o.from)}\n'
          '${date == null ? '' : '${t.dateLabel}: ${formatDayLong(date)}, ${formatTime(date)}\n'}'
          '${t.subjectLabel}: ${subjectLabel(o)}\n'
          '${t.toLabel}: ${addressesLabel(o.to)}\n\n'
          '${plainTextOf(o)}',
        );
      case ComposeMode.newMessage:
        break;
    }
  }

  /// Testo già pronto sotto il cursore: senza una posizione esplicita il
  /// campo lo metterebbe in fondo, dopo tutta la citazione.
  void _startWith(String text) => _body.value = TextEditingValue(
    text: text,
    selection: const TextSelection.collapsed(offset: 0),
  );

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
      if (!mounted) return;
      final _ComposeResult result = (
        message: msg,
        draft: ComposeDraft(
          to: _to.text,
          cc: _cc.text,
          bcc: _bcc.text,
          subject: _subject.text,
          body: _body.text,
          attachments: List.of(_attachments),
        ),
      );
      Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _close() async {
    final dirty = _body.text != _initialBody || _attachments.isNotEmpty;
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
    if (mounted) Navigator.of(context).pop();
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
                  onPressed: _close,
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
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
            padding: const EdgeInsets.fromLTRB(10, 10, 24, 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: context.l10n.attachFile,
                  onPressed: _attach,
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
                  onPressed: _send,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(context.l10n.send),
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
