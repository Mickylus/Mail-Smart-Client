import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/palette.dart';
import 'common.dart';

/// Chiede un nome; restituisce null se l'utente annulla.
Future<String?> _askName(
  BuildContext context, {
  required String title,
  required String action,
  String initial = '',
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) {
      void submit() {
        final name = controller.text.trim();
        if (name.isNotEmpty) Navigator.pop(ctx, name);
      }

      return AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 360,
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(labelText: ctx.l10n.categoryName),
            onSubmitted: (_) => submit(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.cancel),
          ),
          FilledButton(onPressed: submit, child: Text(action)),
        ],
      );
    },
  ).whenComplete(controller.dispose);
}

Future<void> _run(
  BuildContext context,
  Future<void> Function() op,
  String done,
) async {
  try {
    await op();
    if (context.mounted) showInfo(context, done);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Crea una categoria e la restituisce (per "Sposta in → Nuova categoria").
Future<Mailbox?> createCategory(
  BuildContext context,
  MailService service,
) async {
  final l10n = context.l10n;
  final name = await _askName(
    context,
    title: l10n.newCategory,
    action: l10n.create,
  );
  if (name == null || !context.mounted) return null;
  await _run(
    context,
    () => service.createCategory(name),
    l10n.categoryCreated(name),
  );
  return service.categories.where((b) => b.name == name).firstOrNull;
}

Future<void> renameCategory(
  BuildContext context,
  MailService service,
  Mailbox box,
) async {
  final l10n = context.l10n;
  final name = await _askName(
    context,
    title: l10n.renameCategory,
    action: l10n.rename,
    initial: box.name,
  );
  if (name == null || name == box.name || !context.mounted) return;
  await _run(
    context,
    () => service.renameCategory(box, name),
    l10n.categoryRenamed(name),
  );
}

Future<void> deleteCategory(
  BuildContext context,
  MailService service,
  Mailbox box,
) async {
  final l10n = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.l10n.deleteCategoryTitle(box.name)),
      content: SizedBox(width: 360, child: Text(ctx.l10n.deleteCategoryBody)),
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
          child: Text(ctx.l10n.delete),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  await _run(
    context,
    () => service.deleteCategory(box),
    l10n.categoryDeleted(box.name),
  );
}

/// Voci del menu "Sposta in": il valore è la [Mailbox] scelta, oppure
/// [newCategoryChoice] per crearne una.
List<PopupMenuEntry<Object>> moveMenuItems(
  BuildContext context,
  MailService service,
) {
  final c = context.colors;
  final categories = service.categories.where(service.canMoveTo).toList();
  final others = service.systemMailboxes.where(service.canMoveTo);

  PopupMenuItem<Object> item(Object value, IconData icon, String label) =>
      PopupMenuItem(
        value: value,
        height: 38,
        child: Row(
          children: [
            Icon(icon, size: 18, color: c.textMuted),
            const SizedBox(width: 12),
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      );

  return [
    if (categories.isNotEmpty) ...[
      PopupMenuItem(
        enabled: false,
        height: 32,
        child: Text(
          context.l10n.sectionCategories,
          style: TextStyle(fontSize: 12, color: c.textMuted),
        ),
      ),
      for (final b in categories)
        item(b, Icons.label_outline_rounded, mailboxLabel(b)),
      const PopupMenuDivider(),
    ],
    for (final b in others) item(b, mailboxIcon(b), mailboxLabel(b)),
    const PopupMenuDivider(),
    item(
      newCategoryChoice,
      Icons.add_rounded,
      context.l10n.newCategoryEllipsis,
    ),
  ];
}

const newCategoryChoice = '\u0000new';

IconData mailboxIcon(Mailbox b) {
  if (b.isInbox) return Icons.inbox_rounded;
  if (b.isSent) return Icons.send_rounded;
  if (b.isDrafts) return Icons.edit_note_rounded;
  if (b.isTrash) return Icons.delete_outline_rounded;
  if (b.isJunk) return Icons.report_gmailerrorred_rounded;
  if (b.isArchive) return Icons.archive_outlined;
  if (isImportantMailbox(b)) return Icons.label_important_outline_rounded;
  if (b.hasFlag(MailboxFlag.flagged)) return Icons.star_outline_rounded;
  if (b.hasFlag(MailboxFlag.all)) return Icons.all_inbox_rounded;
  if (!isSystemMailbox(b)) return Icons.label_outline_rounded;
  return Icons.folder_outlined;
}
