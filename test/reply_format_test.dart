import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mail_smart_client/data/mail_service.dart';
import 'package:mail_smart_client/l10n/l10n.dart';
import 'package:mail_smart_client/theme/app_theme.dart';
import 'package:mail_smart_client/utils/html_text.dart';
import 'package:mail_smart_client/widgets/compose.dart';
import 'package:mail_smart_client/widgets/message_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mail_server.dart';

MimeMessage _mail(String type, String body) => MimeMessage.parseFromText(
  'From: Anna <anna@example.com>\r\nTo: mario@example.com\r\n'
  'Subject: Prova\r\nContent-Type: $type; charset=utf-8\r\n\r\n$body',
);

String _fromHtml(String html) => plainTextOf(_mail('text/html', html));

void main() {
  test('il codice HTML non lascia tracce nel testo', () {
    expect(
      _fromHtml('''
<html>
  <head>
    <title>Newsletter</title>
    <!--[if mso]><xml><o:x>96</o:x></xml><![endif]-->
    <style>p { color: red }</style>
  </head>
  <body>
    <div style="display:none">anteprima nascosta</div>
    <table>
      <tr>
        <td>
          <p>Ciao Mario,<br>
          perch&eacute; non ci vediamo l&#8217;ora
          prossima?</p>
        </td>
      </tr>
    </table>
    <ul>
      <li>Uno</li>
      <li><p>Due</p></li>
    </ul>
    <p>Vedi <a href="https://x.it">il <b>documento</b></a>.</p>
  </body>
</html>'''),
      'Ciao Mario,\nperché non ci vediamo l’ora prossima?\n\n'
      '- Uno\n- Due\n\nVedi il documento.',
    );
  });

  test('righe vuote di Gmail e di Outlook', () {
    expect(
      _fromHtml('<div>Uno</div><div><br></div><div>Due</div><div>Tre</div>'),
      'Uno\n\nDue\nTre',
    );
    expect(
      _fromHtml(
        '<p class="MsoNormal">Uno</p>\n<p class="MsoNormal">Due</p>\n'
        '<p class="MsoNormal"><o:p>&nbsp;</o:p></p>\n'
        '<p class="MsoNormal">Tre</p>',
      ),
      'Uno\nDue\n\nTre',
    );
  });

  test('citazioni dentro citazioni', () {
    final text = _fromHtml(
      '<div>Ok</div><blockquote>Prima<br>Dopo'
      '<blockquote>Vecchia</blockquote></blockquote>',
    );
    expect(text, 'Ok\n\n> Prima\n> Dopo\n>\n>> Vecchia');
    expect(quoteText('a\n\n> b'), '> a\n>\n>> b');
  });

  test('il testo semplice perde i ritorni a capo Windows', () {
    expect(
      plainTextOf(_mail('text/plain', 'Uno  \r\n\r\n\r\n\r\nDue\r\n')),
      'Uno\n\nDue',
    );
  });

  testWidgets('la risposta si apre col cursore in cima', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    final server = FakeMailServer();
    await tester.runAsync(server.start);
    final service = MailService(server.account, 'pwd');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: supportedAppLocales,
        home: Scaffold(
          body: ComposeView(
            service: service,
            mode: ComposeMode.reply,
            original: _mail('text/html', '<p>Ciao</p>\n  <p>Mario</p>'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final body = tester
        .widgetList<TextField>(find.byType(TextField))
        .last
        .controller!;
    expect(body.text, endsWith(':\n> Ciao\n>\n> Mario'));
    expect(body.selection, const TextSelection.collapsed(offset: 0));

    await tester.pumpWidget(const SizedBox());
    service.dispose();
    await tester.runAsync(server.stop);
    await tester.pump(const Duration(seconds: 60));
  });
}
