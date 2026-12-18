import 'dart:async';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../ai/ai_controller.dart';
import '../data/account_store.dart';
import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import 'categories.dart';
import 'common.dart';
import 'logo.dart';
import 'mail_actions.dart';

/// Ogni quanto si aggiorna la RAM mostrata sotto lo stato dell'IA.
const _ramEvery = Duration(seconds: 2);

/// Barra laterale: Scrivi, cartelle del server, funzioni IA (coming soon),
/// account e impostazioni.
class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.service,
    required this.accounts,
    required this.onMailboxSelected,
    required this.onSettings,
    required this.onEvents,
    required this.onAddAccount,
    this.onDropMail,
    this.rail = false,
  });

  /// Email trascinate su una cartella.
  final void Function(MailDrag drag, Mailbox target)? onDropMail;

  /// Solo icone, per finestre strette.
  final bool rail;

  final MailService service;
  final AccountStore accounts;
  final ValueChanged<Mailbox> onMailboxSelected;
  final VoidCallback onSettings;

  /// Apre l'elenco degli eventi rilevati.
  final VoidCallback onEvents;
  final VoidCallback onAddAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget mailboxItem(Mailbox box, {Widget? menu}) {
      final selected = box.path == service.currentMailbox?.path;
      Widget item(bool over) => _NavItem(
        rail: rail,
        dropping: over,
        icon: mailboxIcon(box),
        label: mailboxLabel(box),
        selected: selected,
        trailing: selected && service.unreadLoaded > 0
            ? '${service.unreadLoaded}'
            : null,
        menu: rail ? null : menu,
        onTap: () => onMailboxSelected(box),
      );
      return DragTarget<MailDrag>(
        onWillAcceptWithDetails: (_) =>
            onDropMail != null && service.canMoveTo(box),
        onAcceptWithDetails: (d) => onDropMail?.call(d.data, box),
        builder: (context, over, _) => item(over.isNotEmpty),
      );
    }

    return SafeArea(
      child: ListenableBuilder(
        listenable: service,
        builder: (context, _) => rail
            ? Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(10),
                      children: [
                        for (final box in service.systemMailboxes)
                          mailboxItem(box),
                        const SizedBox(height: 12),
                        for (final box in service.categories) mailboxItem(box),
                        const SizedBox(height: 12),
                        _NavItem(
                          rail: true,
                          icon: Icons.event_available_outlined,
                          label: context.l10n.detectedEvents,
                          onTap: onEvents,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: _NavItem(
                      rail: true,
                      icon: Icons.settings_outlined,
                      label: context.l10n.settings,
                      onTap: onSettings,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
                    child: MailSmartWordmark(color: c.sidebarText),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        if (service.status == ConnectionStatus.connecting &&
                            service.mailboxes.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              context.l10n.connecting,
                              style: TextStyle(
                                color: c.sidebarMuted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        for (final box in service.systemMailboxes)
                          mailboxItem(box),
                        if (service.isConnected) ...[
                          const SizedBox(height: 18),
                          _SectionLabel(
                            context.l10n.sectionCategories,
                            action: IconButton(
                              tooltip: context.l10n.newCategory,
                              visualDensity: VisualDensity.compact,
                              iconSize: 18,
                              color: c.sidebarMuted,
                              onPressed: () => createCategory(context, service),
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ),
                          for (final box in service.categories)
                            mailboxItem(
                              box,
                              menu: _CategoryMenu(
                                onRename: () =>
                                    renameCategory(context, service, box),
                                onDelete: () =>
                                    deleteCategory(context, service, box),
                                color: box.path == service.currentMailbox?.path
                                    ? c.onAccent
                                    : c.sidebarMuted,
                              ),
                            ),
                        ],
                        const SizedBox(height: 18),
                        _SectionLabel(context.l10n.sectionSmart),
                        _NavItem(
                          icon: Icons.event_available_outlined,
                          label: context.l10n.detectedEvents,
                          trailing: _upcomingLabel(service),
                          onTap: onEvents,
                        ),
                        _NavItem(
                          icon: Icons.auto_awesome_outlined,
                          label: context.l10n.aiSummaries,
                          comingSoon: true,
                        ),
                        const SizedBox(height: 18),
                        _SectionLabel(context.l10n.sectionAccounts),
                        for (final a in accounts.accounts)
                          _AccountItem(
                            account: a,
                            active: a.id == accounts.active?.id,
                            onTap: () => accounts.setActive(a),
                          ),
                        _NavItem(
                          icon: Icons.add_rounded,
                          label: context.l10n.addAccount,
                          onTap: onAddAccount,
                          dense: true,
                        ),
                      ],
                    ),
                  ),
                  _StatusCard(service: service),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                    child: _NavItem(
                      icon: Icons.settings_outlined,
                      label: context.l10n.settings,
                      onTap: onSettings,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.action});
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final label = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: context.colors.sidebarMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
    if (action == null) return label;
    return Row(
      children: [
        Expanded(child: label),
        Padding(
          padding: const EdgeInsets.only(right: 4, bottom: 4),
          child: action,
        ),
      ],
    );
  }
}

/// Menu "⋮" di una categoria: Rinomina, Elimina.
class _CategoryMenu extends StatelessWidget {
  const _CategoryMenu({
    required this.onRename,
    required this.onDelete,
    required this.color,
  });

  final VoidCallback onRename;
  final VoidCallback onDelete;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 24,
      child: PopupMenuButton<int>(
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: Icon(Icons.more_vert_rounded, color: color),
        onSelected: (v) => v == 0 ? onRename() : onDelete(),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 0,
            child: Row(
              children: [
                const Icon(Icons.drive_file_rename_outline, size: 18),
                const SizedBox(width: 12),
                Text(context.l10n.rename),
              ],
            ),
          ),
          PopupMenuItem(
            value: 1,
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: context.colors.danger,
                ),
                const SizedBox(width: 12),
                Text(
                  context.l10n.delete,
                  style: TextStyle(color: context.colors.danger),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.trailing,
    this.onTap,
    this.comingSoon = false,
    this.dense = false,
    this.menu,
    this.rail = false,
    this.dropping = false,
  });

  final bool rail;

  /// Ci sono email trascinate sopra.
  final bool dropping;

  /// Azioni extra a destra (es. menu della categoria).
  final Widget? menu;

  final IconData icon;
  final String label;
  final bool selected;
  final String? trailing;
  final VoidCallback? onTap;
  final bool comingSoon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected
        ? c.onAccent
        : comingSoon
        ? c.sidebarMuted.withValues(alpha: 0.6)
        : c.sidebarText;
    if (rail) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Tooltip(
          message: label,
          child: Material(
            color: selected
                ? c.accent
                : dropping
                ? c.accent.withValues(alpha: 0.45)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onTap,
              child: SizedBox(
                height: 42,
                child: Icon(icon, size: 20, color: fg),
              ),
            ),
          ),
        ),
      );
    }
    final item = Material(
      color: selected
          ? c.accent
          : dropping
          ? c.accent.withValues(alpha: 0.45)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: comingSoon ? null : onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: dense ? 7 : 9,
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (comingSoon) ...[
                const SizedBox(width: 6),
                const ComingSoonBadge(onDark: true),
              ],
              ?menu,
              if (trailing != null)
                Text(
                  trailing!,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final padded = Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: item,
    );
    return comingSoon
        ? Tooltip(message: context.l10n.aiComingSoonTooltip, child: padded)
        : padded;
  }
}

class _AccountItem extends StatelessWidget {
  const _AccountItem({
    required this.account,
    required this.active,
    required this.onTap,
  });

  final AccountConfig account;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? c.accent
                    : c.sidebarMuted.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                account.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? c.sidebarText : c.sidebarMuted,
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stato della connessione e dell'IA locale.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.service});
  final MailService service;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (label, dot) = switch (service.status) {
      ConnectionStatus.connected => (context.l10n.statusConnected, c.action),
      ConnectionStatus.connecting => (
        context.l10n.statusConnecting,
        c.sidebarMuted,
      ),
      ConnectionStatus.error => (context.l10n.statusOffline, c.danger),
      ConnectionStatus.idle => (context.l10n.statusOffline, c.sidebarMuted),
    };
    final muted = TextStyle(color: c.sidebarMuted, fontSize: 12, height: 1.4);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.sidebarCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.sidebarMuted.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: c.sidebarText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            service.account.imapHost,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
          const SizedBox(height: 10),
          ListenableBuilder(
            listenable: AiController.instance,
            builder: (context, _) => Row(
              children: [
                Icon(Icons.memory_rounded, size: 15, color: c.sidebarMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    AiController.instance.isReady
                        ? context.l10n.aiStatusOn
                        : context.l10n.aiStatusOff,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ),
<<<<<<< HEAD
                const SizedBox(width: 8),
                Flexible(child: _RamUsage(style: muted)),
=======
                _RamUsage(style: muted),
>>>>>>> 6ea2c771121003623adab5253b4cc4662a01df9e
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// RAM usata dall'app (modello compreso, quando lavora), aggiornata ogni
/// [_ramEvery].
class _RamUsage extends StatefulWidget {
  const _RamUsage({required this.style});

  final TextStyle style;

  @override
  State<_RamUsage> createState() => _RamUsageState();
}

class _RamUsageState extends State<_RamUsage> {
  late final Timer _timer;
  int _rss = ProcessInfo.currentRss;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      _ramEvery,
      (_) => setState(() => _rss = ProcessInfo.currentRss),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
<<<<<<< HEAD
  Widget build(BuildContext context) => Text(
    context.l10n.aiMemory(formatBytes(_rss)),
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.fade,
    style: widget.style,
  );
=======
  Widget build(BuildContext context) =>
      Text(context.l10n.aiMemory(formatBytes(_rss)), style: widget.style);
>>>>>>> 6ea2c771121003623adab5253b4cc4662a01df9e
}

/// Quanti eventi sono in programma; null se nessuno.
String? _upcomingLabel(MailService service) {
  final count = service.events.upcoming(DateTime.now()).length;
  return count == 0 ? null : '$count';
}
