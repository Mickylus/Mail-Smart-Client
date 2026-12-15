import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/palette.dart';
import 'categories.dart';
import 'common.dart';
import 'compose.dart';

/// Email in corso di trascinamento.
class MailDrag {
  const MailDrag(this.messages);
  final List<MimeMessage> messages;
}

/// I comandi sulle email, condivisi da barra in alto, tasto destro e
/// trascinamento: stesse conferme, stessi avvisi, stesso "Annulla".
class MailActions {
  const MailActions(this.service, {this.onGone});

  final MailService service;

  /// Chiamato quando le email lasciano la cartella o vanno chiuse.
  final VoidCallback? onGone;

  /// Contesto che resta valido anche se riga, menu o pagina spariscono.
  static BuildContext _root(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).context;

  Future<void> _run(
    BuildContext context,
    Future<MailUndo?> Function() op, {
    String? done,
    bool gone = false,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final undoLabel = context.l10n.undo;
    try {
      final future = op();
      // Le righe spariscono subito: si chiude subito anche la lettura.
      if (gone) onGone?.call();
      final undo = await future;
      if (done == null || !messenger.mounted) return;
      showInfoOn(
        messenger,
        done,
        action: undo == null
            ? null
            : SnackBarAction(
                label: undoLabel,
                onPressed: () async {
                  try {
                    await undo();
                  } catch (e) {
                    if (messenger.mounted) showInfoOn(messenger, '$e');
                  }
                },
              ),
      );
    } catch (e) {
      if (messenger.mounted) showInfoOn(messenger, '$e');
    }
  }

  Future<void> delete(BuildContext context, List<MimeMessage> list) async {
    if (list.isEmpty) return;
    if (service.deletesForever) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.l10n.deleteForeverTitle(list.length)),
          content: Text(ctx.l10n.deleteForeverBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ctx.colors.danger,
                foregroundColor: ctx.colors.surface,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.l10n.deleteForever),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    await _run(
      context,
      () => service.delete(list),
      done: context.l10n.deleted,
      gone: true,
    );
  }

  Future<void> archive(BuildContext context, List<MimeMessage> list) => _run(
    context,
    () => service.archive(list),
    done: context.l10n.archived,
    gone: true,
  );

  Future<void> moveTo(
    BuildContext context,
    List<MimeMessage> list,
    Mailbox target,
  ) => target.isTrash
      ? delete(context, list)
      : _run(
          context,
          () => service.moveTo(list, target),
          done: context.l10n.movedTo(mailboxLabel(target)),
          gone: true,
        );

  Future<void> setSeen(
    BuildContext context,
    List<MimeMessage> list,
    bool seen,
  ) => _run(
    context,
    () async {
      await service.setSeen(list, seen);
      return null;
    },
    done: seen ? context.l10n.markedRead : context.l10n.markedUnread,
    gone: !seen,
  );

  Future<void> setFlagged(
    BuildContext context,
    List<MimeMessage> list,
    bool flagged,
  ) => _run(context, () async {
    await service.setFlagged(list, flagged);
    return null;
  });

  /// Nuovo messaggio, risposta o inoltro. Per gli ultimi due serve il
  /// contenuto completo: si scarica, se non c'è già.
  Future<void> compose(
    BuildContext context,
    ComposeMode mode, [
    MimeMessage? original,
  ]) async {
    final root = _root(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final full = original == null
          ? null
          : await service.fetchContents(original);
      if (root.mounted) {
        await openCompose(root, service, mode: mode, original: full);
      }
    } catch (e) {
      if (messenger.mounted) showInfoOn(messenger, '$e');
    }
  }

  /// Menu del tasto destro su una o più email.
  Future<void> showContextMenu(
    BuildContext context,
    Offset position,
    List<MimeMessage> list, {
    VoidCallback? onOpen,
  }) async {
    final l = context.l10n;
    final c = context.colors;
    // La riga può sparire mentre il menu è aperto.
    final root = _root(context);
    final single = list.length == 1 ? list.single : null;
    final anyUnread = list.any((m) => !m.isSeen);
    final allFlagged = list.every((m) => m.isFlagged);

    PopupMenuItem<VoidCallback> item(
      IconData icon,
      String label,
      VoidCallback run, {
      Color? color,
    }) => PopupMenuItem(
      value: run,
      height: 38,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? c.textMuted),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color ?? c.text, fontSize: 14),
            ),
          ),
        ],
      ),
    );

    final run = await showMenu<VoidCallback>(
      context: root,
      position: _menuPosition(root, position),
      items: [
        if (single != null) ...[
          if (onOpen != null) item(Icons.drafts_outlined, l.open, onOpen),
          item(
            Icons.reply_rounded,
            l.reply,
            () => compose(root, ComposeMode.reply, single),
          ),
          item(
            Icons.reply_all_rounded,
            l.replyAll,
            () => compose(root, ComposeMode.replyAll, single),
          ),
          item(
            Icons.forward_rounded,
            l.forward,
            () => compose(root, ComposeMode.forward, single),
          ),
        ] else
          PopupMenuItem(
            enabled: false,
            height: 32,
            child: Text(
              l.selectedCount(list.length),
              style: TextStyle(fontSize: 12, color: c.textMuted),
            ),
          ),
        const PopupMenuDivider(),
        item(
          anyUnread
              ? Icons.mark_email_read_outlined
              : Icons.mark_email_unread_outlined,
          anyUnread ? l.markRead : l.markUnread,
          () => setSeen(root, list, anyUnread),
        ),
        item(
          allFlagged ? Icons.star_rounded : Icons.star_outline_rounded,
          allFlagged ? l.removeStar : l.addStar,
          () => setFlagged(root, list, !allFlagged),
        ),
        const PopupMenuDivider(),
        item(
          Icons.drive_file_move_outline,
          '${l.moveTo}…',
          () => showMoveMenu(root, position, list),
        ),
        if (canArchive)
          item(Icons.archive_outlined, l.archive, () => archive(root, list)),
        item(
          Icons.delete_outline_rounded,
          service.deletesForever ? l.deleteForever : l.delete,
          () => delete(root, list),
          color: c.danger,
        ),
      ],
    );
    run?.call();
  }

  bool get canArchive =>
      service.hasArchive && !(service.currentMailbox?.isArchive ?? false);

  static RelativeRect _menuPosition(BuildContext context, Offset global) {
    final overlay =
        Navigator.of(
              context,
              rootNavigator: true,
            ).overlay!.context.findRenderObject()!
            as RenderBox;
    return RelativeRect.fromRect(
      overlay.globalToLocal(global) & Size.zero,
      Offset.zero & overlay.size,
    );
  }

  /// Elenco delle cartelle di destinazione, con "Nuova categoria…".
  Future<void> showMoveMenu(
    BuildContext context,
    Offset position,
    List<MimeMessage> list,
  ) async {
    final root = _root(context);
    final target = await showMenu<Object>(
      context: root,
      position: _menuPosition(root, position),
      items: moveMenuItems(context, service),
    );
    if (target == null || !root.mounted) return;
    final box = target is Mailbox
        ? target
        : await createCategory(root, service);
    if (box != null && root.mounted) await moveTo(root, list, box);
  }
}
