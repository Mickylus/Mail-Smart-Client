import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../data/account_store.dart';
import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/palette.dart';
import 'common.dart';
import 'logo.dart';

IconData mailboxIcon(Mailbox b) {
  if (b.isInbox) return Icons.inbox_rounded;
  if (b.isSent) return Icons.send_rounded;
  if (b.isDrafts) return Icons.edit_note_rounded;
  if (b.isTrash) return Icons.delete_outline_rounded;
  if (b.isJunk) return Icons.report_gmailerrorred_rounded;
  if (b.isArchive) return Icons.archive_outlined;
  if (b.hasFlag(MailboxFlag.flagged)) return Icons.star_outline_rounded;
  if (b.hasFlag(MailboxFlag.all)) return Icons.all_inbox_rounded;
  return Icons.folder_outlined;
}

/// Barra laterale: Scrivi, cartelle del server, funzioni IA (coming soon),
/// account e impostazioni.
class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.service,
    required this.accounts,
    required this.onMailboxSelected,
    required this.onCompose,
    required this.onSettings,
    required this.onAddAccount,
  });

  final MailService service;
  final AccountStore accounts;
  final ValueChanged<Mailbox> onMailboxSelected;
  final VoidCallback onCompose;
  final VoidCallback onSettings;
  final VoidCallback onAddAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 260,
      color: c.sidebar,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: service,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 20, 20),
                child: MailSmartWordmark(color: c.sidebarText),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FilledButton.icon(
                  onPressed: service.isConnected ? onCompose : null,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  label: Text(context.l10n.compose, style: const TextStyle(fontSize: 15)),
                ),
              ),
              const SizedBox(height: 18),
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
                          style: TextStyle(color: c.sidebarMuted, fontSize: 13),
                        ),
                      ),
                    for (final box in service.mailboxes)
                      _NavItem(
                        icon: mailboxIcon(box),
                        label: mailboxLabel(box),
                        selected: box.path == service.currentMailbox?.path,
                        trailing:
                            box.path == service.currentMailbox?.path &&
                                service.unreadLoaded > 0
                            ? '${service.unreadLoaded}'
                            : null,
                        onTap: () => onMailboxSelected(box),
                      ),
                    const SizedBox(height: 18),
                    _SectionLabel(context.l10n.sectionSmart),
                    _NavItem(
                      icon: Icons.event_available_outlined,
                      label: context.l10n.detectedEvents,
                      comingSoon: true,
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
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
  });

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
    final item = Material(
      color: selected ? c.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: comingSoon ? null : onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: dense ? 8 : 11),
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
              if (comingSoon) const ComingSoonBadge(onDark: true),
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
    final padded = Padding(padding: const EdgeInsets.only(bottom: 2), child: item);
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
                color: active ? c.accent : c.sidebarMuted.withValues(alpha: 0.5),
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

/// Stato della connessione + IA locale (coming soon).
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.service});
  final MailService service;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (label, dot) = switch (service.status) {
      ConnectionStatus.connected => (context.l10n.statusConnected, c.accent),
      ConnectionStatus.connecting => (context.l10n.statusConnecting, c.sidebarMuted),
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
          Row(
            children: [
              Icon(
                Icons.memory_rounded,
                size: 15,
                color: c.sidebarMuted.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.l10n.localAi,
                  style: muted.copyWith(
                    color: c.sidebarMuted.withValues(alpha: 0.6),
                  ),
                ),
              ),
              const ComingSoonBadge(onDark: true),
            ],
          ),
        ],
      ),
    );
  }
}
