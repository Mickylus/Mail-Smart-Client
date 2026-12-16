import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/data/sender_logos.dart';
import 'package:mail_smart_client/main.dart';
import 'package:mail_smart_client/theme/app_theme.dart';
import 'package:mail_smart_client/theme/backgrounds.dart';
import 'package:mail_smart_client/widgets/message_list.dart';
import 'package:mail_smart_client/widgets/panels.dart';
import 'package:mail_smart_client/widgets/sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'support/fake_mail_server.dart';

/// Conta le scritture: su Windows ognuna riscrive tutto il file.
class _CountingStore extends InMemorySharedPreferencesStore {
  _CountingStore() : super.empty();
  int writes = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    writes++;
    return super.setValue(valueType, key, value);
  }
}

void main() {
  testWidgets('i domini senza logo si salvano con una scrittura sola', (
    tester,
  ) async {
    final store = _CountingStore();
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = store;
    // Nei test ogni richiesta HTTP risponde 400: nessun logo trovato.
    await Future.wait([
      for (var i = 0; i < 20; i++)
        SenderLogos.instance.logoFor('info@azienda$i.it'),
    ]);
    await tester.pump(const Duration(seconds: 10));
    expect(store.writes, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('logo_missing_domains'), hasLength(20));
  });

  testWidgets('lo sfondo diventa un\'immagine e segue le modifiche', (
    tester,
  ) async {
    addTearDown(() => BackgroundController.instance.set(AppBackground.waves));
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: const AppBackdrop(child: SizedBox()),
      ),
    );
    Future<void> render() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
    }

    await render();
    expect(find.byType(RawImage), findsOneWidget);

    // Cambiando sfondo non deve restare visibile quello vecchio.
    await BackgroundController.instance.set(AppBackground.contours);
    await tester.pump();
    expect(find.byType(RawImage), findsNothing);
    await render();
    expect(find.byType(RawImage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ridimensionare le colonne non ricostruisce i pannelli', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = FakeMailServer();
    final store = AccountStore();
    await tester.runAsync(() async {
      await SenderLogos.instance.setEnabled(false);
      await server.start(inbox: 5);
      await store.save(server.account, 'pwd');
    });
    await tester.pumpWidget(MailSmartApp(accounts: store));
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(MessageTile), findsNWidgets(5));

    // I pannelli lasciano intravedere lo sfondo.
    for (final m in tester.widgetList<Material>(
      find.descendant(
        of: find.byType(Panel),
        matching: find.byWidgetPredicate(
          (w) => w is Material && w.clipBehavior == Clip.antiAlias,
        ),
      ),
    )) {
      expect(m.color!.a, lessThan(1));
    }

    final rebuilt = <Type>[];
    debugOnRebuildDirtyWidget = (e, _) => rebuilt.add(e.widget.runtimeType);
    final before = tester.getSize(find.byType(MessageListPane)).width;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ResizeHandle).last),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(12, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pump();
    debugOnRebuildDirtyWidget = null;

    expect(
      tester.getSize(find.byType(MessageListPane)).width,
      greaterThan(before),
    );
    expect(rebuilt, isNot(contains(Sidebar)));
    expect(rebuilt, isNot(contains(MessageListPane)));
    expect(rebuilt, isNot(contains(MessageTile)));

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(server.stop);
    await tester.pump(const Duration(seconds: 60));
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
