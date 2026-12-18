import 'package:flutter/material.dart';

import '../ai/ai_controller.dart';
import '../background/desktop.dart';
import '../background/notifier.dart';
import '../data/account_store.dart';
import '../data/sender_logos.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/backgrounds.dart';
import '../theme/palette.dart';
import 'common.dart';
import 'events.dart';
import 'updates.dart';

Future<void> showSettingsDialog(
  BuildContext context, {
  required AccountStore accounts,
  required VoidCallback onAddAccount,
}) {
  Desktop.instance.refreshAutostart();
  return showDialog(
    context: context,
    builder: (_) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: _SettingsView(accounts: accounts, onAddAccount: onAddAccount),
      ),
    ),
  );
}

class _SettingsView extends StatelessWidget {
  const _SettingsView({required this.accounts, required this.onAddAccount});

  final AccountStore accounts;
  final VoidCallback onAddAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeController.instance,
        BackgroundController.instance,
        LocaleController.instance,
        SenderLogos.instance,
        Desktop.instance,
        Notifier.instance,
        AiController.instance,
        accounts,
      ]),
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: c.sidebar,
            padding: const EdgeInsets.fromLTRB(24, 12, 8, 12),
            child: Row(
              children: [
                Icon(Icons.settings_outlined, color: c.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.l10n.settings,
                    style: headingFont(fontSize: 18, color: c.sidebarText),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: c.sidebarText),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Title(context.l10n.appearance),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (mode, label) in [
                        (ThemeMode.system, context.l10n.themeSystem),
                        (ThemeMode.light, context.l10n.themeLight),
                        (ThemeMode.dark, context.l10n.themeDark),
                      ]) ...[
                        Expanded(
                          child: _ThemeOption(
                            mode: mode,
                            label: label,
                            selected: ThemeController.instance.mode == mode,
                          ),
                        ),
                        if (mode != ThemeMode.dark) const SizedBox(width: 10),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),
                  _Title(context.l10n.background),
                  const SizedBox(height: 12),
                  const _BackgroundSettings(),
                  const SizedBox(height: 16),
                  const _ScaleSetting(),
                  const SizedBox(height: 24),
                  _Title(context.l10n.language),
                  const SizedBox(height: 12),
                  SegmentedButton<AppLanguage>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: AppLanguage.system,
                        label: Text(context.l10n.themeSystem),
                      ),
                      const ButtonSegment(
                        value: AppLanguage.it,
                        label: Text('Italiano'),
                      ),
                      const ButtonSegment(
                        value: AppLanguage.en,
                        label: Text('English'),
                      ),
                    ],
                    selected: {LocaleController.instance.language},
                    onSelectionChanged: (s) =>
                        LocaleController.instance.setLanguage(s.first),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: SenderLogos.instance.enabled,
                    onChanged: SenderLogos.instance.setEnabled,
                    title: Text(
                      context.l10n.senderLogos,
                      style: TextStyle(color: c.text),
                    ),
                    subtitle: Text(
                      context.l10n.senderLogosBody,
                      style: TextStyle(color: c.textMuted, fontSize: 12),
                    ),
                  ),
                  if (Desktop.instance.available) ..._background(context),
                  const SizedBox(height: 20),
                  _Title(context.l10n.sectionAccounts),
                  const SizedBox(height: 8),
                  for (final a in accounts.accounts)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Avatar(name: a.displayName, size: 36),
                      title: Text(
                        a.displayName,
                        style: TextStyle(color: c.text),
                      ),
                      subtitle: Text(
                        '${a.email} · ${a.imapHost}',
                        style: TextStyle(color: c.textMuted, fontSize: 12),
                      ),
                      trailing: IconButton(
                        tooltip: context.l10n.removeAccount,
                        icon: const Icon(Icons.logout_rounded),
                        onPressed: () => _confirmRemove(context, a),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onAddAccount();
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.l10n.addAccount),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _Title(context.l10n.localAiTitle),
                  const SizedBox(height: 4),
                  const AiSettings(),
                  for (final label in [
                    context.l10n.aiAnalyzePdfs,
                    context.l10n.aiSummaries,
                  ])
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: false,
                      onChanged: null,
                      title: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              color: c.textMuted.withValues(alpha: 0.7),
                            ),
                          ),
                          const ComingSoonBadge(),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Chiusura, avvio con Windows e notifiche.
  List<Widget> _background(BuildContext context) {
    final l = context.l10n;
    final desktop = Desktop.instance;
    final notifier = Notifier.instance;
    final ai = AiController.instance;
    return [
      const SizedBox(height: 20),
      _Title(l.sectionBackground),
      const SizedBox(height: 12),
      Text(l.onClose, style: TextStyle(color: context.colors.text)),
      const SizedBox(height: 8),
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: true, label: Text(l.onCloseHide)),
          ButtonSegment(value: false, label: Text(l.onCloseQuit)),
        ],
        selected: {desktop.closeToTray},
        onSelectionChanged: (s) => desktop.setCloseToTray(s.first),
      ),
      const SizedBox(height: 8),
      _Switch(
        title: l.autostart,
        body: l.autostartBody,
        value: desktop.autostart,
        onChanged: desktop.setAutostart,
      ),
      const SizedBox(height: 20),
      _Title(l.sectionNotifications),
      const SizedBox(height: 4),
      _Switch(
        title: l.notifyMailSetting,
        body: l.notifyMailSettingBody,
        value: notifier.mailEnabled,
        onChanged: notifier.setMailEnabled,
      ),
      _Switch(
        title: l.notifyEventSetting,
        body: ai.enabled && ai.onArrival
            ? l.notifyEventSettingBody
            : l.notifyEventSettingOff,
        value: notifier.eventsEnabled,
        onChanged: notifier.setEventsEnabled,
      ),
      const SizedBox(height: 20),
      _Title(l.sectionUpdates),
      const SizedBox(height: 4),
      const UpdateSettings(),
    ];
  }

  Future<void> _confirmRemove(BuildContext context, AccountConfig a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.removeAccountTitle(a.email)),
        content: Text(context.l10n.removeAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.remove),
          ),
        ],
      ),
    );
    if (ok == true) {
      await accounts.remove(a);
      if (context.mounted && !accounts.hasAccounts) Navigator.of(context).pop();
    }
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String body;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      title: Text(title, style: TextStyle(color: c.text)),
      subtitle: Text(body, style: TextStyle(color: c.textMuted, fontSize: 12)),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text(
      text,
      style: headingFont(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: c.text,
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.mode,
    required this.label,
    required this.selected,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const light = MailColors.light;
    const dark = MailColors.dark;
    Widget preview(MailColors p) => Row(
      children: [
        Container(width: 14, color: p.sidebar),
        Expanded(child: Container(color: p.background)),
        Expanded(
          child: Container(
            color: p.surface,
            alignment: Alignment.center,
            child: Container(width: 14, height: 6, color: p.accent),
          ),
        ),
      ],
    );

    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? c.accent : c.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => ThemeController.instance.setMode(mode),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 44,
                  child: switch (mode) {
                    ThemeMode.light => preview(light),
                    ThemeMode.dark => preview(dark),
                    ThemeMode.system => Row(
                      children: [
                        Expanded(child: preview(light)),
                        Expanded(child: preview(dark)),
                      ],
                    ),
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: c.text,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nebbia o una foto dell'utente, e trasparenza dei pannelli.
class _BackgroundSettings extends StatelessWidget {
  const _BackgroundSettings();

  // Ascolta da sé: essendo const, il dialogo non lo ricostruirebbe.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: BackgroundController.instance,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final bg = BackgroundController.instance;
    final photo = bg.photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _BackgroundOption(
              label: l.bgMist,
              selected: photo == null,
              onTap: bg.removePhoto,
              child: const BackgroundPreview(),
            ),
            _BackgroundOption(
              label: l.bgPhoto,
              selected: photo != null,
              onTap: () => _pick(context),
              child: photo == null
                  ? ColoredBox(
                      color: c.field,
                      child: Icon(
                        Icons.add_photo_alternate_outlined,
                        color: c.textMuted,
                      ),
                    )
                  : BackgroundPreview(photo: photo),
            ),
          ],
        ),
        if (photo != null)
          TextButton.icon(
            onPressed: () => _pick(context),
            icon: const Icon(Icons.image_outlined, size: 18),
            label: Text(l.bgChangePhoto),
          ),
        const SizedBox(height: 12),
        Text(l.panelTransparency, style: TextStyle(color: c.text)),
        Row(
          children: [
            Expanded(
              child: Slider(
                // Lo slider mostra la trasparenza, si salva l'opacità.
                value: 1 - bg.opacity,
                max: 1 - minPanelOpacity,
                onChanged: (v) => bg.setOpacity(1 - v),
                onChangeEnd: (_) => bg.saveOpacity(),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '${((1 - bg.opacity) * 100).round()}%',
                textAlign: TextAlign.end,
                style: TextStyle(color: c.textMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pick(BuildContext context) async {
    try {
      await BackgroundController.instance.pickPhoto();
    } catch (e) {
      if (context.mounted) showInfo(context, '$e');
    }
  }
}

class _BackgroundOption extends StatelessWidget {
  const _BackgroundOption({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(10);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox(
          width: 120,
          child: Column(
            children: [
              Container(
                height: 72,
                foregroundDecoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: selected ? c.accent : c.border,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: SizedBox.expand(child: child),
                ),
              ),
              const SizedBox(height: 5),
              Text(label, style: TextStyle(fontSize: 12, color: c.text)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ingrandisce o rimpicciolisce tutta l'interfaccia.
class _ScaleSetting extends StatelessWidget {
  const _ScaleSetting();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ThemeController.instance,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n.uiScale, style: TextStyle(color: c.text)),
        const SizedBox(height: 8),
        SegmentedButton<double>(
          showSelectedIcon: false,
          segments: [
            for (final s in uiScales)
              ButtonSegment(value: s, label: Text('${(s * 100).round()}%')),
          ],
          selected: {ThemeController.instance.scale},
          onSelectionChanged: (s) => ThemeController.instance.setScale(s.first),
        ),
      ],
    );
  }
}
