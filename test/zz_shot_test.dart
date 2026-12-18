import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/ai/ai_controller.dart';
import 'package:mail_smart_client/data/account_store.dart';
import 'package:mail_smart_client/data/sender_logos.dart';
import 'package:mail_smart_client/l10n/l10n.dart';
import 'package:mail_smart_client/main.dart';
import 'package:mail_smart_client/widgets/message_list.dart';
import 'support/fake_ai.dart';
import 'support/fake_mail_server.dart';

const out = 'C:/Users/valia/AppData/Local/Temp/claude/s/627676602178/scratchpad';
const fonts = 'C:/Users/valia/AppData/Roaming/com.example/mail_smart_client';
Future<void> font(String name, List<String> files) async {
  final l = FontLoader(name);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

void main() {
  testWidgets('shot', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    final server = FakeMailServer();
    final store = AccountStore();
    final key = GlobalKey();
    await tester.runAsync(() async {
      await font('MaterialIcons', ['C:/Flutter/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
      final files = Directory(fonts).listSync().map((f) => f.path).where((p) => p.contains('MonaSans_')).toList();
      final reg = files.firstWhere((f) => f.contains('regular'));
      final semi = files.firstWhere((f) => f.contains('_600'));
      for (final n in ['regular', '500']) { await font('MonaSans_$n', [reg]); }
      for (final n in ['600', '700']) { await font('MonaSans_$n', [semi]); }
      AiController.instance = await readyAi(FakeClassifier());
      await LocaleController.instance.setLanguage(AppLanguage.it);
      await SenderLogos.instance.setEnabled(false);
      await server.start();
      for (var i = 1; i < 8; i++) {
        server.folders['INBOX']!.add(FakeMessage(i, 'Riunione di progetto $i', source: mailSource(i, 'Riunione di progetto $i')));
      }
      await store.save(server.account, 'pwd');
    });
    Future<void> settle() async {
      for (var i = 0; i < 14; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await tester.pumpWidget(RepaintBoundary(key: key, child: MailSmartApp(accounts: store)));
    await settle();
    await tester.tap(find.byType(MessageTile).at(1));
    await settle();
    await tester.runAsync(() async {
      final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final png = await (await b.toImage()).toByteData(format: ui.ImageByteFormat.png);
      File('$out/app.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    tester.view.reset();
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(server.stop);
    await tester.pump(const Duration(seconds: 60));
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
