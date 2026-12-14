import 'package:flutter/material.dart';

import '../data/account_store.dart';
import '../data/sender_logos.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'common.dart';

Future<void> showSettingsDialog(
  BuildContext context, {
  required AccountStore accounts,
  required VoidCallback onAddAccount,
}) {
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
        LocaleController.instance,
        SenderLogos.instance,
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
                  DropdownButtonFormField<AppStyle>(
                    initialValue: ThemeController.instance.style,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.styleLabel,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    items: [
                      for (final (style, name, hint) in [
                        (
                          AppStyle.classic,
                          context.l10n.styleClassic,
                          context.l10n.styleClassicHint,
                        ),
                        (
                          AppStyle.primer,
                          context.l10n.stylePrimer,
                          context.l10n.stylePrimerHint,
                        ),
                      ])
                        DropdownMenuItem(
                          value: style,
                          child: Row(
                            children: [
                              _StyleSwatch(style: style),
                              const SizedBox(width: 12),
                              Text(
                                name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  hint,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: c.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (s) {
                      if (s != null) ThemeController.instance.setStyle(s);
                    },
                  ),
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
                  Row(
                    children: [
                      Flexible(
                        child: _Title(context.l10n.localAiTitle, muted: true),
                      ),
                      const SizedBox(width: 8),
                      const ComingSoonBadge(),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.localAiBody,
                    style: TextStyle(
                      color: c.textMuted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final label in [
                    context.l10n.aiDetectEvents,
                    context.l10n.aiAnalyzePdfs,
                    context.l10n.aiGoogleCalendar,
                  ])
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: false,
                      onChanged: null,
                      title: Text(
                        label,
                        style: TextStyle(
                          color: c.textMuted.withValues(alpha: 0.7),
                        ),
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

class _Title extends StatelessWidget {
  const _Title(this.text, {this.muted = false});
  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text(
      text,
      style: headingFont(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: muted ? c.textMuted : c.text,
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
    final style = ThemeController.instance.style;
    final light = MailColors.of(style, Brightness.light);
    final dark = MailColors.of(style, Brightness.dark);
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

/// Quattro pallini con i colori chiave dello stile.
class _StyleSwatch extends StatelessWidget {
  const _StyleSwatch({required this.style});
  final AppStyle style;

  @override
  Widget build(BuildContext context) {
    final l = MailColors.of(style, Brightness.light);
    final d = MailColors.of(style, Brightness.dark);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final color in [l.sidebar, l.accent, l.action, d.background])
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: context.colors.divider),
            ),
          ),
      ],
    );
  }
}
