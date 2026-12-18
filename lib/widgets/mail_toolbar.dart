import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/palette.dart';
import 'mail_actions.dart';
import 'panels.dart';

/// Barra in alto: comandi sulle email selezionate, ricerca e aggiorna.
class MailToolbar extends StatelessWidget {
  const MailToolbar({
    super.key,
    required this.service,
    required this.actions,
    required this.selection,
    required this.onToggleSidebar,
    required this.onFullScreen,
  });

  final MailService service;
  final MailActions actions;
  final List<MimeMessage> selection;

  /// Null quando la finestra è troppo stretta per la barra laterale intera.
  final VoidCallback? onToggleSidebar;

  /// Apre l'email a schermo intero. Null quando non c'è un'email aperta.
  final VoidCallback? onFullScreen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Panel(
      child: LayoutBuilder(
        builder: (context, box) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              if (onToggleSidebar != null) ...[
                _ToolButton(
                  icon: Icons.menu_rounded,
                  label: l.collapseSidebar,
                  onPressed: onToggleSidebar,
                ),
                const SizedBox(width: 4),
              ],
              _ComposeButton(
                showLabel: box.maxWidth >= 820,
                onPressed: service.isConnected
                    ? () => actions.compose(context, ComposeMode.newMessage)
                    : null,
              ),
              const SizedBox(width: 8),
              MailActionButtons(
                service: service,
                actions: actions,
                selection: selection,
                labels: box.maxWidth >= 1200,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: MailSearchField(service: service),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _ToolButton(
                icon: Icons.open_in_full_rounded,
                label: l.fullScreen,
                onPressed: onFullScreen,
              ),
              _ToolButton(
                icon: Icons.refresh_rounded,
                label: l.refresh,
                onPressed: service.isConnected ? service.refresh : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A schermo intero la barra in alto sparisce: sopra l'email restano solo
/// le sue azioni e i pulsanti per tornare all'elenco.
class ReaderBar extends StatelessWidget {
  const ReaderBar({
    super.key,
    required this.service,
    required this.actions,
    required this.message,
    required this.onExit,
  });

  final MailService service;
  final MailActions actions;
  final MimeMessage message;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, box) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            _ToolButton(
              icon: Icons.arrow_back_rounded,
              label: l.exitFullScreen,
              onPressed: onExit,
            ),
            const _Separator(),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: MailActionButtons(
                  service: service,
                  actions: actions,
                  selection: [message],
                  labels: box.maxWidth >= 1000,
                ),
              ),
            ),
            _ToolButton(
              icon: Icons.close_fullscreen_rounded,
              label: l.exitFullScreen,
              onPressed: onExit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposeButton extends StatelessWidget {
  const _ComposeButton({required this.showLabel, required this.onPressed});

  final bool showLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    const icon = Icon(Icons.edit_outlined, size: 18);
    final style = FilledButton.styleFrom(
      minimumSize: const Size(40, 38),
      padding: EdgeInsets.symmetric(horizontal: showLabel ? 16 : 10),
    );
    return Tooltip(
      message: context.l10n.compose,
      child: showLabel
          ? FilledButton.icon(
              style: style,
              onPressed: onPressed,
              icon: icon,
              label: Text(context.l10n.compose),
            )
          : FilledButton(style: style, onPressed: onPressed, child: icon),
    );
  }
}

/// Rispondi, Inoltra, Archivia… Usati nella barra in alto e, su schermi
/// stretti, nella pagina del messaggio.
class MailActionButtons extends StatelessWidget {
  const MailActionButtons({
    super.key,
    required this.service,
    required this.actions,
    required this.selection,
    this.labels = false,
  });

  final MailService service;
  final MailActions actions;
  final List<MimeMessage> selection;
  final bool labels;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final list = selection;
    final any = list.isNotEmpty;
    final single = list.length == 1 ? list.single : null;
    final anyUnread = list.any((m) => !m.isSeen);
    final allFlagged = any && list.every((m) => m.isFlagged);

    VoidCallback? reply(ComposeMode mode) =>
        single == null ? null : () => actions.compose(context, mode, single);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolButton(
          icon: Icons.reply_rounded,
          label: l.reply,
          showLabel: labels,
          onPressed: reply(ComposeMode.reply),
        ),
        _ToolButton(
          icon: Icons.reply_all_rounded,
          label: l.replyAll,
          onPressed: reply(ComposeMode.replyAll),
        ),
        _ToolButton(
          icon: Icons.forward_rounded,
          label: l.forward,
          showLabel: labels,
          onPressed: reply(ComposeMode.forward),
        ),
        const _Separator(),
        if (service.hasArchive)
          _ToolButton(
            icon: Icons.archive_outlined,
            label: l.archive,
            showLabel: labels,
            onPressed: any && actions.canArchive
                ? () => actions.archive(context, list)
                : null,
          ),
        _ToolButton(
          icon: Icons.delete_outline_rounded,
          label: l.delete,
          showLabel: labels,
          onPressed: any ? () => actions.delete(context, list) : null,
        ),
        Builder(
          builder: (button) => _ToolButton(
            icon: Icons.drive_file_move_outline,
            label: l.moveTo,
            onPressed: !any
                ? null
                : () {
                    final box = button.findRenderObject()! as RenderBox;
                    actions.showMoveMenu(
                      context,
                      box.localToGlobal(Offset(0, box.size.height)),
                      list,
                    );
                  },
          ),
        ),
        const _Separator(),
        _ToolButton(
          icon: anyUnread
              ? Icons.mark_email_read_outlined
              : Icons.mark_email_unread_outlined,
          label: anyUnread ? l.markRead : l.markUnread,
          onPressed: any
              ? () => actions.setSeen(context, list, anyUnread)
              : null,
        ),
        _ToolButton(
          icon: allFlagged ? Icons.star_rounded : Icons.star_outline_rounded,
          label: allFlagged ? l.removeStar : l.addStar,
          color: allFlagged ? MailColors.star : null,
          onPressed: any
              ? () => actions.setFlagged(context, list, !allFlagged)
              : null,
        ),
      ],
    );
  }
}

class _Separator extends StatelessWidget {
  const _Separator();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 22,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    color: context.colors.border,
  );
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.showLabel = false,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool showLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (showLabel) {
      return TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: c.text,
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 19),
        label: Text(label),
      );
    }
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      color: color ?? c.text,
      style: IconButton.styleFrom(
        fixedSize: const Size(36, 38),
        minimumSize: const Size(36, 38),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

/// Ricerca sul server. Si svuota quando la ricerca viene chiusa altrove,
/// per esempio aprendo una cartella.
class MailSearchField extends StatefulWidget {
  const MailSearchField({super.key, required this.service});

  final MailService service;

  @override
  State<MailSearchField> createState() => _MailSearchFieldState();
}

class _MailSearchFieldState extends State<MailSearchField> {
  final _text = TextEditingController();
  String? _last;

  @override
  void initState() {
    super.initState();
    _last = widget.service.searchQuery;
    _text.text = _last ?? '';
    widget.service.addListener(_onService);
  }

  void _onService() {
    final query = widget.service.searchQuery;
    if (query == _last) return;
    if (query == null) _text.clear();
    setState(() => _last = query);
  }

  @override
  void dispose() {
    widget.service.removeListener(_onService);
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const iconBox = BoxConstraints(minWidth: 38, minHeight: 38);
    return TextField(
      controller: _text,
      textInputAction: TextInputAction.search,
      onSubmitted: widget.service.search,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        fillColor: context.colors.background,
        hintText: context.l10n.searchHint,
        hintMaxLines: 1,
        prefixIcon: const Icon(Icons.search_rounded, size: 19),
        prefixIconConstraints: iconBox,
        suffixIconConstraints: iconBox,
        suffixIcon: _last == null
            ? null
            : IconButton(
                tooltip: context.l10n.clearSearch,
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: widget.service.clearSearch,
              ),
      ),
    );
  }
}
