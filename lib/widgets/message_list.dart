import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';

import '../data/mail_service.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import 'common.dart';

/// Colonna centrale: titolo cartella, ricerca, filtri e lista messaggi.
class MessageListPane extends StatefulWidget {
  const MessageListPane({
    super.key,
    required this.service,
    required this.selected,
    required this.onSelect,
    this.onMenu,
  });

  final MailService service;
  final MimeMessage? selected;
  final ValueChanged<MimeMessage> onSelect;

  /// Se presente (layout stretto) mostra il pulsante che apre il menu.
  final VoidCallback? onMenu;

  @override
  State<MessageListPane> createState() => _MessageListPaneState();
}

class _MessageListPaneState extends State<MessageListPane> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
        widget.service.loadMore();
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = widget.service;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final box = s.currentMailbox;
        final title = s.searchQuery != null
            ? context.l10n.searchResults
            : box == null
            ? context.l10n.mailFallbackTitle
            : mailboxLabel(box);
        return ColoredBox(
          color: c.background,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (widget.onMenu != null) ...[
                          IconButton(
                            tooltip: context.l10n.menu,
                            onPressed: widget.onMenu,
                            icon: Icon(Icons.menu_rounded, color: c.text),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: headingFont(fontSize: 26, color: c.text),
                          ),
                        ),
                        if (s.unreadLoaded > 0 && s.searchQuery == null)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              context.l10n.unreadCount(s.unreadLoaded),
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textMuted,
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: context.l10n.refresh,
                          onPressed: s.isConnected ? s.refresh : null,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextField(
                        controller: _search,
                        textInputAction: TextInputAction.search,
                        onSubmitted: s.search,
                        decoration: InputDecoration(
                          hintText: context.l10n.searchHint,
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: s.searchQuery != null
                              ? IconButton(
                                  tooltip: context.l10n.clearSearch,
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _search.clear();
                                    s.clearSearch();
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final f in ListFilter.values)
                          _FilterChip(
                            label: switch (f) {
                              ListFilter.all => context.l10n.filterAll,
                              ListFilter.unread => context.l10n.filterUnread,
                              ListFilter.flagged => context.l10n.filterStarred,
                            },
                            selected: s.filter == f,
                            onTap: () => s.setFilter(f),
                          ),
                        Tooltip(
                          message: context.l10n.aiComingSoonTooltip,
                          child: _FilterChip(
                            label: context.l10n.filterWithEvents,
                            disabled: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildList(context, s)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, MailService s) {
    final c = context.colors;
    if (s.status == ConnectionStatus.error) {
      return ErrorPanel(
        message: s.errorMessage ?? context.l10n.connectionError,
        onRetry: s.retry,
      );
    }
    if (s.loadingMessages ||
        s.searching ||
        s.status == ConnectionStatus.connecting && s.messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final list = s.messages;
    if (list.isEmpty) {
      return Center(
        child: Text(
          s.searchQuery != null
              ? context.l10n.noResults(s.searchQuery!)
              : s.filter == ListFilter.all
              ? context.l10n.folderEmpty
              : context.l10n.noFilterResults,
          textAlign: TextAlign.center,
          style: TextStyle(color: c.textMuted),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: s.refresh,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
        itemCount: list.length + 1,
        itemBuilder: (context, i) {
          if (i == list.length) {
            if (s.loadingMore) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (s.hasMore) {
              return Center(
                child: TextButton(
                  onPressed: s.loadMore,
                  child: Text(context.l10n.loadMore),
                ),
              );
            }
            return const SizedBox(height: 24);
          }
          final m = list[i];
          final sel = widget.selected;
          final isSelected =
              sel != null &&
              (m.uid != null
                  ? m.uid == sel.uid
                  : m.sequenceId == sel.sequenceId);
          return MessageTile(
            message: m,
            selected: isSelected,
            onTap: () => widget.onSelect(m),
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    this.selected = false,
    this.onTap,
    this.disabled = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected
        ? c.onStrong
        : disabled
        ? c.textMuted.withValues(alpha: 0.55)
        : c.textMuted;
    return Material(
      color: selected ? c.strong : Colors.transparent,
      shape: StadiumBorder(
        side: selected
            ? BorderSide.none
            : BorderSide(
                color: disabled ? c.border.withValues(alpha: 0.5) : c.border,
              ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: disabled ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (disabled) ...[
                Icon(Icons.auto_awesome_outlined, size: 14, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: fg,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Riga della lista: avatar, mittente, data, oggetto, icone stato.
class MessageTile extends StatelessWidget {
  const MessageTile({
    super.key,
    required this.message,
    required this.selected,
    required this.onTap,
  });

  final MimeMessage message;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unread = !message.isSeen;
    final sender = senderLabel(message);
    final date = message.decodeDate();
    final hasAttachments = message.body != null && message.hasAttachments();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? c.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: selected ? c.accent : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Avatar(name: sender, email: senderEmail(message)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (unread)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: c.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              sender,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color: c.text,
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (date != null)
                            Text(
                              formatEmailDate(date),
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textMuted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              subjectLabel(message),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.3,
                                color: unread ? c.text : c.textMuted,
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (hasAttachments)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.attach_file_rounded,
                                size: 16,
                                color: c.textMuted,
                              ),
                            ),
                          if (message.isFlagged)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.star_rounded,
                                size: 17,
                                color: c.accent,
                              ),
                            ),
                          if (message.isAnswered)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.reply_rounded,
                                size: 16,
                                color: c.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
