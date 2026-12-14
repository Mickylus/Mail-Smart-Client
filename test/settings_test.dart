import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/l10n/l10n.dart';
import 'package:mail_smart_client/theme/app_theme.dart';
import 'package:mail_smart_client/theme/palette.dart';
import 'package:mail_smart_client/widgets/settings_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  for (final size in const [Size(1440, 900), Size(400, 860)]) {
    testWidgets(
      'Le impostazioni si aprono e lo stile si cambia (${size.width.toInt()}px)',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        addTearDown(() => ThemeController.instance.setStyle(AppStyle.classic));

        final store = AccountStore();
        await store.load();
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: supportedAppLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showSettingsDialog(
                    context,
                    accounts: store,
                    onAddAccount: () {},
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Apre il menu a tendina e sceglie Primer.
        await tester.tap(find.byType(DropdownButtonFormField<AppStyle>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Primer').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(ThemeController.instance.style, AppStyle.primer);
      },
    );
  }
}
