import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mail_selection.dart';
import '../data/mail_service.dart';
import '../data/message_window.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import 'common.dart';
import 'mail_actions.dart';
import 'mail_toolbar.dart';

/// Colonna centrale: titolo cartella, ricerca, filtri e lista messaggi.
class MessageListPane extends StatefulWidget {
  const MessageListPane({
    super.key,
    required this.service,
    required this.selection,
    required this.actions,
    this.onOpen,
    this.onDoubleClick,
    this.onMenu,
  });

  final MailService service;
  final MailSelection selection;
  final MailActions actions;

  /// Se presente, il clic apre il messaggio qui invece di selezionarlo.
  final ValueChanged<MimeMessage>? onOpen;

  /// Doppio clic su un'email, già selezionata dal primo.
  final VoidCallback? onDoubleClick;

  /// Se presente (layout stretto) mostra il pulsante che apre il menu.
  final VoidCallback? onMenu;

  @override
  State<MessageListPane> createState() => _MessageListPaneState();
}

class _MessageListPaneState extends State<MessageListPane> {
  final _scroll = ScrollController();
  bool _dragging = false;

  /// Ultimo clic semplice. Il doppio clic si riconosce da qui: con
  /// `onDoubleTap` ogni clic singolo arriverebbe in ritardo.
  (MimeMessage, DateTime)? _lastClick;

  void _tap(MimeMessage m) {
    final open = widget.onOpen;
    if (open != null) return open(m);
    final keys = HardwareKeyboard.instance;
    final toggle = keys.isControlPressed || keys.isMetaPressed;
    final range = keys.isShiftPressed;
    final now = DateTime.now();
    final last = _lastClick;
    _lastClick = toggle || range ? null : (m, now);
    if (_lastClick != null &&
        last != null &&
        sameMessage(last.$1, m) &&
        now.difference(last.$2) < kDoubleTapTimeout) {
      _lastClick = null;
      widget.onDoubleClick?.call();
      return;
    }
    widget.selection.click(
      m,
      widget.service.messages,
      toggle: toggle,
      range: range,
    );
  }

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
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = widget.service;
    return ListenableBuilder(
      listenable: Listenable.merge([s, widget.selection]),
      builder: (context, _) {
        final box = s.currentMailbox;
        final title = s.searchQuery != null
            ? context.l10n.searchResults
            : box == null
            ? context.l10n.mailFallbackTitle
            : mailboxLabel(box);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 10),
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
                          style: headingFont(fontSize: 20, color: c.text),
                        ),
                      ),
                      if (s.unreadLoaded > 0 && s.searchQuery == null)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Text(
                            context.l10n.unreadCount(s.unreadLoaded),
                            style: TextStyle(fontSize: 13, color: c.textMuted),
                          ),
                        ),
                      if (widget.onMenu != null)
                        IconButton(
                          tooltip: context.l10n.refresh,
                          onPressed: s.isConnected ? s.refresh : null,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                    ],
                  ),
                  if (widget.onMenu != null) ...[
                    const SizedBox(height: 10),
                    MailSearchField(service: s),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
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
            if (_dragging && widget.onMenu != null)
              _TrashDropZone(
                onDrop: (list) => widget.actions.delete(context, list),
              ),
          ],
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
          return _DraggableMail(
            targets: widget.selection.targetsFor(m),
            onDragging: (v) {
              if (mounted) setState(() => _dragging = v);
            },
            child: MessageTile(
              message: m,
              selected: widget.selection.contains(m),
              onTap: () => _tap(m),
              onSecondaryTap: (position) => widget.actions.showContextMenu(
                context,
                position,
                widget.selection.targetsFor(m),
                onOpen: () => widget.onOpen != null
                    ? widget.onOpen!(m)
                    : widget.selection.click(m, s.messages),
              ),
            ),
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
        ? c.onAccent
        : disabled
        ? c.textMuted.withValues(alpha: 0.55)
        : c.textMuted;
    return Material(
      color: selected ? c.accent : Colors.transparent,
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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

/// Trascinamento col mouse, o dopo una pressione lunga sui telefoni.
/// Il tocco normale resta libero per scorrere la lista.
class _DraggableMail extends StatelessWidget {
  const _DraggableMail({
    required this.targets,
    required this.onDragging,
    required this.child,
  });

  final List<MimeMessage> targets;
  final ValueChanged<bool> onDragging;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final data = MailDrag(targets);
    final feedback = _DragFeedback(count: targets.length);
    final faded = Opacity(opacity: 0.45, child: child);
    final mobile = switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    if (mobile) {
      return LongPressDraggable<MailDrag>(
        data: data,
        feedback: feedback,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        childWhenDragging: faded,
        onDragStarted: () => onDragging(true),
        onDragEnd: (_) => onDragging(false),
        child: child,
      );
    }
    return _MouseDraggable(
      data: data,
      feedback: feedback,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      childWhenDragging: faded,
      onDragStarted: () => onDragging(true),
      onDragEnd: (_) => onDragging(false),
      child: child,
    );
  }
}

class _MouseDraggable extends Draggable<MailDrag> {
  const _MouseDraggable({
    required super.child,
    required super.feedback,
    super.data,
    super.childWhenDragging,
    super.dragAnchorStrategy,
    super.onDragStarted,
    super.onDragEnd,
  });

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) => ImmediateMultiDragGestureRecognizer(
    supportedDevices: const {PointerDeviceKind.mouse},
    allowedButtonsFilter: (buttons) => buttons == kPrimaryButton,
  )..onStart = onStart;
}

/// Etichetta che segue il puntatore mentre si trascina.
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Transform.translate(
      offset: const Offset(12, 8),
      child: Material(
        color: c.accent,
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mail_outline_rounded, size: 17, color: c.onAccent),
              const SizedBox(width: 8),
              Text(
                context.l10n.dragCount(count),
                style: TextStyle(
                  color: c.onAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Zona "Trascina qui per eliminare", quando il Cestino della barra laterale
/// non è visibile.
class _TrashDropZone extends StatelessWidget {
  const _TrashDropZone({required this.onDrop});

  final ValueChanged<List<MimeMessage>> onDrop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DragTarget<MailDrag>(
      onAcceptWithDetails: (d) => onDrop(d.data.messages),
      builder: (context, over, _) {
        final active = over.isNotEmpty;
        final fg = active ? c.surface : c.danger;
        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: active ? c.danger : c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.danger, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.delete_outline_rounded, color: fg),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  context.l10n.dropToDelete,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      },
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
    this.onSecondaryTap,
  });

  final MimeMessage message;
  final bool selected;
  final VoidCallback onTap;

  /// Tasto destro, con la posizione del puntatore.
  final ValueChanged<Offset>? onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unread = !message.isSeen;
    final sender = senderLabel(message);
    final date = message.decodeDate();
    final hasAttachments = message.body != null && message.hasAttachments();
    final radius = BorderRadius.circular(10);
    Widget status(IconData icon, Color color) => Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Icon(icon, size: 16, color: color),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? c.accent.withValues(alpha: 0.16) : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          onSecondaryTapUp: onSecondaryTap == null
              ? null
              : (d) => onSecondaryTap!(d.globalPosition),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 11, 12, 11),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(right: 7),
                  decoration: BoxDecoration(
                    color: unread ? c.accent : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
                Avatar(name: sender, email: senderEmail(message), size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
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
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                formatEmailDate(date),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: unread ? c.accent : c.textMuted,
                                  fontWeight: unread
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.3,
                                color: unread ? c.text : c.textMuted,
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (message.isAnswered)
                            status(Icons.reply_rounded, c.textMuted),
                          if (hasAttachments)
                            status(Icons.attach_file_rounded, c.textMuted),
                          if (message.isFlagged)
                            status(Icons.star_rounded, MailColors.star),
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
