import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../background/updater.dart';
import '../l10n/l10n.dart';
import '../theme/palette.dart';

Future<void> _openPage(AppUpdate update) =>
    launchUrl(update.page, mode: LaunchMode.externalApplication);

/// Striscia in cima alla posta quando è uscita una nuova versione.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final updater = Updater.instance;
    final c = context.colors;
    final l = context.l10n;
    return ListenableBuilder(
      listenable: updater,
      builder: (context, _) {
        final update = updater.proposed;
        if (update == null) return const SizedBox.shrink();
        final busy = updater.status == UpdateStatus.downloading;
        final failed = updater.status == UpdateStatus.failed;
        return Material(
          color: c.surface,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  failed
                      ? l.updateFailed
                      : busy
                      ? l.updateDownloading(
                          '${(updater.progress * 100).floor()}%',
                        )
                      : l.updateAvailable(update.version),
                  style: TextStyle(color: failed ? c.danger : c.text),
                ),
                if (!busy)
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: updater.dismiss,
                        child: Text(l.updateLater),
                      ),
                      if (updater.canInstall)
                        TextButton(
                          onPressed: () => _openPage(update),
                          child: Text(l.updateNews),
                        ),
                      FilledButton(
                        onPressed: updater.canInstall
                            ? updater.install
                            : () => _openPage(update),
                        child: Text(
                          failed
                              ? l.retry
                              : updater.canInstall
                              ? l.updateNow
                              : l.updateDownload,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Versione in uso e controllo degli aggiornamenti, nelle Impostazioni.
class UpdateSettings extends StatefulWidget {
  const UpdateSettings({super.key});

  @override
  State<UpdateSettings> createState() => _UpdateSettingsState();
}

class _UpdateSettingsState extends State<UpdateSettings> {
  /// Esito di "Controlla ora": null se non è stato ancora premuto.
  bool? _checked;

  Future<void> _check() async {
    final ok = await Updater.instance.check();
    if (mounted) setState(() => _checked = ok);
  }

  @override
  Widget build(BuildContext context) {
    final updater = Updater.instance;
    final c = context.colors;
    final l = context.l10n;
    return ListenableBuilder(
      listenable: updater,
      builder: (context, _) {
        final update = updater.available;
        final checking = updater.status == UpdateStatus.checking;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: updater.enabled,
              onChanged: updater.setEnabled,
              title: Text(l.updateCheck, style: TextStyle(color: c.text)),
              subtitle: Text(
                l.updateCheckBody,
                style: TextStyle(color: c.textMuted, fontSize: 12),
              ),
            ),
            Text(
              update != null
                  ? l.updateAvailable(update.version)
                  : checking
                  ? l.updateChecking
                  : switch (_checked) {
                      true => l.updateNone(updater.current),
                      false => l.updateCheckFailed,
                      null => l.updateCurrent(updater.current),
                    },
              style: TextStyle(color: c.textMuted, fontSize: 13),
            ),
            TextButton(
              onPressed: checking
                  ? null
                  : update != null
                  ? () => _openPage(update)
                  : _check,
              child: Text(update != null ? l.updateNews : l.updateCheckNow),
            ),
          ],
        );
      },
    );
  }
}
