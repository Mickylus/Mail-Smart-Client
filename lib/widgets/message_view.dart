import 'dart:convert';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/mail_service.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import 'common.dart';

/// Testo semplice di un messaggio (per citazioni nelle risposte).
String plainTextOf(MimeMessage m) {
  final plain = m.decodeTextPlainPart();
  if (plain != null && plain.trim().isNotEmpty) return plain.trim();
  final html = m.decodeTextHtmlPart();
  if (html == null) return '';
  return html
      .replaceAll(RegExp(r'<(style|script)[^>]*>[\s\S]*?</\1>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<br\s*/?>|</p>|</div>|</tr>|</h\d>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

/// Sostituisce le immagini incorporate (`src="cid:..."`) con data URI,
/// così il visualizzatore HTML le mostra senza scaricare nulla.
String inlineCidImages(String html, MimeMessage message) {
  return html.replaceAllMapped(
    RegExp(r'''(src\s*=\s*["']?)cid:([^"'\s>]+)''', caseSensitive: false),
    (m) {
      final cid = Uri.decodeComponent(m.group(2)!);
      final part = message.getPartWithContentId(cid);
      final bytes = part?.decodeContentBinary();
      if (part == null || bytes == null || bytes.isEmpty) return m.group(0)!;
      final type = part.getHeaderContentType()?.mediaType.text ?? 'image/png';
      return '${m.group(1)}data:$type;base64,${base64Encode(bytes)}';
    },
  );
}

/// Allegati veri + file "in linea" che non sono testo (es. foto incollate).
List<ContentInfo> attachmentsOf(MimeMessage message) {
  final seen = <String>{};
  final result = <ContentInfo>[];
  for (final info in [
    ...message.findContentInfo(),
    ...message.findContentInfo(disposition: ContentDisposition.inline),
  ]) {
    if (info.isText) continue;
    if (seen.add(info.fetchId)) result.add(info);
  }
  return result;
}

String addressesLabel(List<MailAddress>? list) =>
    (list ?? []).map((a) {
      final n = a.personalName?.trim();
      return (n == null || n.isEmpty) ? a.email : '$n <${a.email}>';
    }).join(', ');

/// Pannello di lettura di un messaggio.
class MessageView extends StatefulWidget {
  const MessageView({
    super.key,
    required this.service,
    required this.message,
    required this.onCompose,
    required this.onClosed,
    this.showToolbar = true,
  });

  final MailService service;
  final MimeMessage message;

  /// Apre l'editor per rispondere / inoltrare. Riceve il contenuto completo.
  final void Function(ComposeMode mode, MimeMessage full) onCompose;

  /// Chiamato quando il messaggio esce dalla cartella (eliminato, archiviato).
  final VoidCallback onClosed;
  final bool showToolbar;

  @override
  State<MessageView> createState() => _MessageViewState();
}

class _MessageViewState extends State<MessageView> {
  late Future<MimeMessage> _full;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MessageView old) {
    super.didUpdateWidget(old);
    if (!identical(old.message, widget.message)) _load();
  }

  void _load() {
    _full = widget.service.fetchContents(widget.message);
  }

  Future<void> _run(Future<void> Function() action, {String? done, bool closes = false}) async {
    try {
      await action();
      if (!mounted) return;
      if (done != null) showInfo(context, done);
      if (closes) widget.onClosed();
      setState(() {});
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = widget.service;
    final m = widget.message;
    return ColoredBox(
      color: c.surface,
      child: FutureBuilder<MimeMessage>(
        future: _full,
        builder: (context, snap) {
          final full = snap.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.showToolbar)
                _Toolbar(
                  enabled: full != null,
                  flagged: m.isFlagged,
                  hasArchive: s.hasArchive,
                  onReply: () => widget.onCompose(ComposeMode.reply, full!),
                  onReplyAll: () => widget.onCompose(ComposeMode.replyAll, full!),
                  onForward: () => widget.onCompose(ComposeMode.forward, full!),
                  onUnread: () => _run(
                    () => s.setSeen(m, false),
                    done: 'Segnato come non letto',
                    closes: true,
                  ),
                  onFlag: () => _run(() => s.setFlagged(m, !m.isFlagged)),
                  onArchive: () => _run(() => s.archive(m), done: 'Archiviato', closes: true),
                  onDelete: () => _run(() => s.delete(m), done: 'Eliminato', closes: true),
                ),
              Expanded(
                child: snap.hasError
                    ? ErrorPanel(
                        message: 'Impossibile scaricare il messaggio.\n${snap.error}',
                        onRetry: () => setState(_load),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(32, 24, 32, 40),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 860),
                            child: _Content(
                              envelope: m,
                              full: full,
                              service: s,
                              onReply: full == null
                                  ? null
                                  : () => widget.onCompose(ComposeMode.reply, full),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.enabled,
    required this.flagged,
    required this.hasArchive,
    required this.onReply,
    required this.onReplyAll,
    required this.onForward,
    required this.onUnread,
    required this.onFlag,
    required this.onArchive,
    required this.onDelete,
  });

  final bool enabled;
  final bool flagged;
  final bool hasArchive;
  final VoidCallback onReply;
  final VoidCallback onReplyAll;
  final VoidCallback onForward;
  final VoidCallback onUnread;
  final VoidCallback onFlag;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.divider))),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: enabled ? onReply : null,
            icon: const Icon(Icons.reply_rounded, size: 18),
            label: const Text('Rispondi'),
          ),
          OutlinedButton.icon(
            onPressed: enabled ? onReplyAll : null,
            icon: const Icon(Icons.reply_all_rounded, size: 18),
            label: const Text('Rispondi a tutti'),
          ),
          OutlinedButton.icon(
            onPressed: enabled ? onForward : null,
            icon: const Icon(Icons.forward_rounded, size: 18),
            label: const Text('Inoltra'),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Segna come non letto',
            onPressed: onUnread,
            icon: const Icon(Icons.mark_email_unread_outlined),
          ),
          IconButton(
            tooltip: flagged ? 'Rimuovi da Speciali' : 'Aggiungi a Speciali',
            onPressed: onFlag,
            icon: Icon(
              flagged ? Icons.star_rounded : Icons.star_outline_rounded,
              color: flagged ? c.accent : null,
            ),
          ),
          if (hasArchive)
            IconButton(
              tooltip: 'Archivia',
              onPressed: onArchive,
              icon: const Icon(Icons.archive_outlined),
            ),
          IconButton(
            tooltip: 'Elimina',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.envelope,
    required this.full,
    required this.service,
    required this.onReply,
  });

  final MimeMessage envelope;
  final MimeMessage? full;
  final MailService service;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final msg = full ?? envelope;
    final sender = senderLabel(msg);
    final fromEmail = msg.from?.firstOrNull?.email ?? '';
    final date = msg.decodeDate();
    final to = addressesLabel(msg.to);
    final cc = addressesLabel(msg.cc);
    final muted = TextStyle(fontSize: 13, color: c.textMuted, height: 1.4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(
          subjectLabel(msg),
          style: headingFont(fontSize: 28, color: c.text).copyWith(height: 1.2),
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Avatar(name: sender, email: senderEmail(msg), size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sender,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.text),
                  ),
                  if (fromEmail.isNotEmpty && fromEmail != sender)
                    SelectableText(fromEmail, style: muted),
                  if (to.isNotEmpty) SelectableText('A: $to', style: muted),
                  if (cc.isNotEmpty) SelectableText('Cc: $cc', style: muted),
                ],
              ),
            ),
            if (date != null)
              Text('${formatDayShort(date)}, ${formatTime(date)}', style: muted),
          ],
        ),
        const SizedBox(height: 20),
        const AiComingSoonCard(
          icon: Icons.event_available_outlined,
          title: 'Eventi rilevati dall\'IA locale',
          description:
              'Presto Mail Smart troverà date e appuntamenti in questa email '
              'e nei PDF allegati, per aggiungerli al calendario con un clic.',
        ),
        const SizedBox(height: 22),
        if (full == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          _Body(message: full!),
          _Attachments(message: full!, service: service),
          const SizedBox(height: 28),
          if (onReply != null)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: onReply,
                icon: const Icon(Icons.reply_rounded, size: 18),
                label: const Text('Rispondi'),
              ),
            ),
        ],
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.message});
  final MimeMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final html = message.decodeTextHtmlPart();
    if (html != null && html.trim().isNotEmpty) {
      // Le email HTML sono pensate per sfondo bianco: nel tema scuro le
      // mostriamo su un foglio chiaro per non perdere colori e contrasto.
      final dark = Theme.of(context).brightness == Brightness.dark;
      return Container(
        width: double.infinity,
        padding: dark ? const EdgeInsets.all(20) : EdgeInsets.zero,
        decoration: dark
            ? BoxDecoration(
                color: const Color(0xFFFBFAF7),
                borderRadius: BorderRadius.circular(14),
              )
            : null,
        child: SelectionArea(
          child: HtmlWidget(
            inlineCidImages(html, message),
            textStyle: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: dark ? const Color(0xFF262425) : c.text,
            ),
            onTapUrl: (url) async {
              final uri = Uri.tryParse(url);
              if (uri == null) return false;
              return launchUrl(uri, mode: LaunchMode.externalApplication);
            },
          ),
        ),
      );
    }
    final text = message.decodeTextPlainPart() ?? '';
    return SelectableText(
      text.trim().isEmpty ? '(messaggio senza testo)' : text.trim(),
      style: TextStyle(fontSize: 15, height: 1.6, color: c.text),
    );
  }
}

class _Attachments extends StatelessWidget {
  const _Attachments({required this.message, required this.service});
  final MimeMessage message;
  final MailService service;

  @override
  Widget build(BuildContext context) {
    final infos = attachmentsOf(message);
    if (infos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final info in infos)
            _AttachmentChip(info: info, message: message, service: service),
        ],
      ),
    );
  }
}

class _AttachmentChip extends StatefulWidget {
  const _AttachmentChip({
    required this.info,
    required this.message,
    required this.service,
  });

  final ContentInfo info;
  final MimeMessage message;
  final MailService service;

  @override
  State<_AttachmentChip> createState() => _AttachmentChipState();
}

class _AttachmentChipState extends State<_AttachmentChip> {
  bool _busy = false;
  Future<Uint8List>? _bytes;

  bool get _isImage => widget.info.isImage;

  String get _name {
    final n = widget.info.fileName?.trim();
    if (n != null && n.isNotEmpty) return n;
    final sub = widget.info.mediaType?.text.split('/').last ?? 'bin';
    return _isImage ? 'immagine.$sub' : 'allegato.$sub';
  }

  @override
  void initState() {
    super.initState();
    // Le immagini si scaricano subito per mostrare l'anteprima.
    if (_isImage) _bytes = _load();
  }

  Future<Uint8List> _load() =>
      _bytes ??= widget.service.downloadPart(widget.message, widget.info.fetchId);

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final bytes = await _load();
      String path;
      if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
        final loc = await getSaveLocation(suggestedName: _name);
        if (loc == null) return; // annullato
        path = loc.path;
      } else {
        final dir = await getApplicationDocumentsDirectory();
        path = '${dir.path}${Platform.pathSeparator}$_name';
      }
      await File(path).writeAsBytes(bytes);
      if (mounted) showInfo(context, 'Salvato in $path');
    } catch (e) {
      _bytes = null; // al prossimo tentativo riprova dal server
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview() async {
    final c = context.colors;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w600, color: c.text)),
                  ),
                  IconButton(
                    tooltip: 'Salva',
                    icon: const Icon(Icons.download_rounded),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _save();
                    },
                  ),
                  IconButton(
                    tooltip: 'Chiudi',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                maxScale: 6,
                child: FutureBuilder<Uint8List>(
                  future: _load(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('${snap.error}', style: TextStyle(color: c.text)),
                      );
                    }
                    if (!snap.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return Image.memory(
                      snap.data!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Formato immagine non supportato. Salvala per aprirla.',
                            style: TextStyle(color: c.text)),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumb(MailColors c) {
    final ext = _name.contains('.') ? _name.split('.').last.toUpperCase() : 'FILE';
    final badge = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.strong, borderRadius: BorderRadius.circular(10)),
      child: Text(
        ext.length > 4 ? ext.substring(0, 4) : ext,
        style: TextStyle(color: c.onStrong, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
    if (!_isImage || _bytes == null) return badge;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 40,
        height: 40,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snap) => snap.hasData
              ? Image.memory(snap.data!, fit: BoxFit.cover, errorBuilder: (_, _, _) => badge)
              : badge,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = widget.info.size;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _busy ? null : (_isImage ? _preview : _save),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _thumb(c),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text),
                    ),
                    Text(
                      [if (size != null) formatBytes(size), if (_isImage) 'clic per vedere'].join(' · '),
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2),
              _busy
                  ? const SizedBox(
                      width: 40,
                      height: 40,
                      child: Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Salva allegato',
                      onPressed: _save,
                      icon: Icon(Icons.download_rounded, color: c.textMuted),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
