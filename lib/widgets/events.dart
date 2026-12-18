import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ai/ai_controller.dart';
import '../ai/calendar.dart';
import '../ai/detected_event.dart';
import '../ai/event_store.dart';
import '../ai/mail_analyzer.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import 'common.dart';

/// Scheda di un evento: titolo, data, frase dell'email e cosa farne.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.store,
    this.onOpenMail,
  });

  final DetectedEvent event;
  final EventStore store;

  /// Apre l'email da cui viene; null se è già quella aperta.
  final VoidCallback? onOpenMail;

  Future<void> _google(BuildContext context) async {
    final ok = await launchUrl(
      googleCalendarUri(event),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!ok && context.mounted) {
      showInfo(context, context.l10n.eventCalendarFailed);
    }
  }

  Future<void> _file(BuildContext context) async {
    final l = context.l10n;
    final location = await getSaveLocation(
      suggestedName: 'evento.ics',
      acceptedTypeGroups: [
        XTypeGroup(label: l.eventCalendarFile, extensions: const ['ics']),
      ],
    );
    if (location == null) return;
    try {
      await File(location.path).writeAsString(buildIcs(event));
      if (context.mounted) showInfo(context, l.savedTo(location.path));
    } catch (e) {
      if (context.mounted) showInfo(context, l.saveFailed('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            event.isDeadline
                ? Icons.alarm_rounded
                : Icons.event_available_outlined,
            size: 20,
            color: c.accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: headingFont(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    eventDateLabel(event),
                    if (event.location.isNotEmpty) event.location,
                  ].join(' · '),
                  style: TextStyle(fontSize: 13, color: c.text),
                ),
                if (event.quote.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '“${event.quote}”',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: c.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
                if (event.attachment.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.attach_file_rounded,
                        size: 14,
                        color: c.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event.attachment,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.textMuted),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    MenuAnchor(
                      menuChildren: [
                        MenuItemButton(
                          leadingIcon: const Icon(Icons.open_in_new_rounded),
                          onPressed: () => _google(context),
                          child: Text(l.eventGoogleCalendar),
                        ),
                        MenuItemButton(
                          leadingIcon: const Icon(Icons.save_alt_rounded),
                          onPressed: () => _file(context),
                          child: Text(l.eventCalendarFile),
                        ),
                      ],
                      builder: (context, menu, _) => OutlinedButton.icon(
                        onPressed: () =>
                            menu.isOpen ? menu.close() : menu.open(),
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                          size: 18,
                        ),
                        label: Text(l.eventAdd),
                      ),
                    ),
                    if (onOpenMail != null)
                      TextButton(
                        onPressed: onOpenMail,
                        child: Text(l.eventOpenMail),
                      ),
                    TextButton(
                      onPressed: () => store.ignore(event),
                      child: Text(l.eventIgnore),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Elenco dei prossimi eventi trovati nelle email dell'account.
Future<void> showEventsDialog(
  BuildContext context, {
  required EventStore store,
  required Future<void> Function() onRescan,
  required ValueListenable<int> rescanLeft,
  required ValueChanged<DetectedEvent> onOpenMail,
  required VoidCallback onSettings,
}) => showDialog(
  context: context,
  builder: (dialog) {
    final c = dialog.colors;
    final l = dialog.l10n;
    final ai = AiController.instance;
    void closeThen(VoidCallback action) {
      Navigator.of(dialog).pop();
      action();
    }

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: ListenableBuilder(
          listenable: Listenable.merge([store, ai]),
          builder: (context, _) {
            final events = store.upcoming(DateTime.now());
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.detectedEvents,
                          style: headingFont(fontSize: 18, color: c.text),
                        ),
                      ),
                      // Senza modello si troverebbero solo gli inviti.
                      if (ai.isReady)
                        _RescanButton(onRescan: onRescan, left: rescanLeft),
                      IconButton(
                        tooltip: l.close,
                        onPressed: () => Navigator.of(dialog).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                if (ai.supported && !ai.isReady)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.eventsAiOff,
                          style: TextStyle(color: c.textMuted, height: 1.4),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: () => closeThen(onSettings),
                          child: Text(l.eventsOpenSettings),
                        ),
                      ],
                    ),
                  ),
                if (events.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    child: Text(
                      l.eventsEmpty,
                      style: TextStyle(color: c.textMuted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 14),
                      itemCount: events.length,
                      itemBuilder: (context, i) => EventCard(
                        key: ValueKey(events[i].id),
                        event: events[i],
                        store: store,
                        onOpenMail: () =>
                            closeThen(() => onOpenMail(events[i])),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  },
);

/// Cerca di nuovo gli eventi nelle ultime email; mentre lavora dice quante ne
/// mancano.
class _RescanButton extends StatefulWidget {
  const _RescanButton({required this.onRescan, required this.left});

  final Future<void> Function() onRescan;
  final ValueListenable<int> left;

  @override
  State<_RescanButton> createState() => _RescanButtonState();
}

class _RescanButtonState extends State<_RescanButton> {
  /// Si sta leggendo l'elenco delle email.
  bool _starting = false;

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      await widget.onRescan();
    } catch (e) {
      if (mounted) showInfo(context, '$e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ValueListenableBuilder(
      valueListenable: widget.left,
      builder: (context, left, _) {
        final busy = _starting || left > 0;
        return Tooltip(
          message: l.eventsRescanHint(MailAnalyzer.rescanCount),
          child: TextButton.icon(
            onPressed: busy ? null : _start,
            icon: busy
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 18),
            label: Text(left > 0 ? l.eventsRescanLeft(left) : l.eventsRescan),
          ),
        );
      },
    );
  }
}

/// Sezione "IA locale" delle Impostazioni.
class AiSettings extends StatelessWidget {
  const AiSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final ai = AiController.instance;
    final muted = TextStyle(color: c.textMuted, fontSize: 13, height: 1.4);
    return ListenableBuilder(
      listenable: ai,
      builder: (context, _) {
        final size = formatBytes(ai.model.bytes);
        final percent = '${(ai.progress * 100).floor()}%';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.localAiBody(ai.model.name), style: muted),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: ai.enabled,
              onChanged: ai.supported ? ai.setEnabled : null,
              title: Text(l.aiDetectEvents, style: TextStyle(color: c.text)),
              subtitle: Text(
                !ai.supported
                    ? l.aiNotSupported
                    : switch (ai.status) {
                        AiStatus.absent => l.aiDownloadNeeded(size),
                        AiStatus.downloading => l.aiDownloading(percent, size),
                        AiStatus.verifying => l.aiVerifying,
                        AiStatus.ready => l.aiModelReady(size),
                        AiStatus.error => l.aiDownloadFailed,
                      },
                style: TextStyle(
                  color: ai.status == AiStatus.error ? c.danger : c.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
            if (ai.status == AiStatus.downloading ||
                ai.status == AiStatus.verifying) ...[
              LinearProgressIndicator(
                value: ai.status == AiStatus.downloading ? ai.progress : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: ai.cancel, child: Text(l.cancel)),
              ),
            ],
            if (ai.status == AiStatus.error)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: ai.download, child: Text(l.retry)),
              ),
            if (ai.enabled) ...[
              const SizedBox(height: 4),
              Text(l.aiWhen, style: TextStyle(color: c.text)),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: true, label: Text(l.aiWhenArrives)),
                  ButtonSegment(value: false, label: Text(l.aiWhenOpened)),
                ],
                selected: {ai.onArrival},
                onSelectionChanged: (s) => ai.setOnArrival(s.first),
              ),
              const SizedBox(height: 6),
              Text(
                ai.onArrival ? l.aiWhenArrivesBody : l.aiWhenOpenedBody,
                style: TextStyle(color: c.textMuted, fontSize: 12),
              ),
              if (ai.onArrival)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: ai.runOnBattery,
                  onChanged: ai.setRunOnBattery,
                  title: Text(l.aiOnBattery, style: TextStyle(color: c.text)),
                  subtitle: Text(
                    l.aiOnBatteryBody,
                    style: TextStyle(color: c.textMuted, fontSize: 12),
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: ai.readPdfs,
                onChanged: ai.setReadPdfs,
                title: Text(l.aiAnalyzePdfs, style: TextStyle(color: c.text)),
                subtitle: Text(
                  l.aiAnalyzePdfsBody,
                  style: TextStyle(color: c.textMuted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (ai.status == AiStatus.ready)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: ai.remove,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l.aiRemoveModel),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// "14 gen 2027, 15:30", oppure solo il giorno.
String eventDateLabel(DetectedEvent e) => e.hasTime
    ? '${formatDayShort(e.start)}, ${formatTime(e.start)}'
    : formatDayShort(e.start);
