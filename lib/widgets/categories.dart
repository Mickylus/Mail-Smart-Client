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

/// Pulsante della barra di lettura: sposta il messaggio in una categoria
/// (o in un'altra cartella), con la possibilità di crearne una al volo.
class MoveToButton extends StatelessWidget {
  const MoveToButton({
    super.key,
    required this.service,
    required this.message,
    required this.onMoved,
  });

  final MailService service;
  final MimeMessage message;

  /// Chiamato dopo lo spostamento riuscito (chiude il messaggio).
  final VoidCallback onMoved;

  static const _newSentinel = '\u0000new';

  Future<void> _move(BuildContext context, Mailbox target) async {
    final done = context.l10n.movedTo(mailboxLabel(target));
    try {
      await service.moveTo(message, target);
      if (!context.mounted) return;
      showInfo(context, done);
      onMoved();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final current = service.currentMailbox?.path;
    final categories = service.categories
        .where((b) => b.path != current)
        .toList();
    final others = service.systemMailboxes
        .where(
          (b) =>
              b.path != current &&
              !b.hasFlag(MailboxFlag.flagged) &&
              !b.hasFlag(MailboxFlag.all),
        )
        .toList();

    PopupMenuItem<String> item(Mailbox b, IconData icon) => PopupMenuItem(
      value: b.path,
      child: Row(
        children: [
          Icon(icon, size: 18, color: c.textMuted),
          const SizedBox(width: 12),
          Flexible(
            child: Text(mailboxLabel(b), overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );

    return PopupMenuButton<String>(
      tooltip: context.l10n.moveTo,
      icon: const Icon(Icons.drive_file_move_outline),
      itemBuilder: (context) => [
        if (categories.isNotEmpty) ...[
          PopupMenuItem(
            enabled: false,
            height: 32,
            child: Text(
              context.l10n.sectionCategories.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 0.8,
                color: c.textMuted,
              ),
            ),
          ),
          for (final b in categories) item(b, Icons.label_outline_rounded),
          const PopupMenuDivider(),
        ],
        for (final b in others) item(b, Icons.folder_outlined),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: _newSentinel,
          child: Row(
            children: [
              Icon(Icons.add_rounded, size: 18, color: c.accent),
              const SizedBox(width: 12),
              Text(context.l10n.newCategoryEllipsis),
            ],
          ),
        ),
      ],
      onSelected: (path) async {
        if (path == _newSentinel) {
          final created = await createCategory(context, service);
          if (created != null && context.mounted) await _move(context, created);
          return;
        }
        final target = service.mailboxes
            .where((b) => b.path == path)
            .firstOrNull;
        if (target != null) await _move(context, target);
      },
    );
  }
}
