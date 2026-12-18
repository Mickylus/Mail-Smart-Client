# Mail Smart

A Flutter email client for IMAP/SMTP accounts: Gmail, iCloud, Yahoo, Libero, Aruba, company domains and so on.
The app is available in **English** and **Italian**.

Local AI finds appointments and deadlines in your emails, on your computer (Windows only for now, off by default). It can also read attached PDFs. Summaries and writing help are not built yet: they show up greyed out with a "Coming soon" label.

## Features

- Sign in with email and password. Server settings are discovered automatically, and you can enter them by hand instead.
- Multiple accounts, switched from the sidebar.
- Server folders: Inbox, Sent, Drafts, Archive, Spam, Trash and your own folders.
- Message list with infinite scroll, All / Unread / Starred filters and server-side search.
- New mail arrives in real time through IMAP IDLE, or through periodic polling if the server doesn't support IDLE.
- Reads HTML and plain-text messages, including inline (`cid:`) images and clickable links.
- Attachments: image thumbnails, a full-size preview, and saving to disk.
- Compose, Reply, Reply all and Forward, with attachments.
- **Recipient suggestions** while you type. They come from people who have written to you or whom you have written to, ranked by how often and how recently.
- **Sender logos**, like Gmail's: the brand's BIMI logo when it publishes one, otherwise its website icon. Personal addresses (gmail.com, icloud.com…) keep their initials.
- **Toolbar and right-click menu** with the same commands: reply, forward, archive, delete, move, mark as read or unread, star. Ctrl+click and Shift+click select several messages.
- **Drag and drop** messages onto a sidebar folder to move them, or onto Trash to delete them. Moves and deletions can be undone; deleting forever asks first.
- **Resizable layout**: drag the edges between columns (double-click to reset) and the corner of the compose window. Sizes are remembered. Narrow windows switch to an icon sidebar, then to a single column.
- **Full-screen reading**: double-click an email, or use the button in the top bar, to hide the list, the sidebar and the top bar; the email keeps its own actions above it. Esc goes back.
- **Interface size**: from 80% to 150%, under Settings → Appearance.
- **Own title bar** (Windows): no system title bar; minimize, maximize and close sit in a thin bar that blends with the background. Drag it to move the window, double-click to maximize.
- **Background**: the built-in "Mist" gradient (light and dark) or a photo of your own, under Settings → Background. A slider sets how transparent the panels are.
- **Categories**: create, rename and delete your own folders from the sidebar (on Gmail they are labels), and move a message into one with "Move to" or by dragging it. "Move to → New category…" creates the category and moves the message in one step.
- **Primer** style: blue accent, green primary buttons, dark ink sidebar, Mona Sans font, tight corners.
- **Detected events** (local AI): appointments and deadlines found in your emails, each with the sentence it came from. Add them to Google Calendar, save an `.ics` file for other calendars, or ignore them. They are listed under "Detected events" in the sidebar, and a filter shows only the messages that have them. Calendar invitations are read even with AI turned off.
- **Runs in the background** (Windows): closing the window keeps the app next to the clock, or quits it, whichever you pick in Settings. It can also start hidden with Windows.
- **Notifications** (Windows) for new emails and detected events, in every account. Each kind has its own switch, and clicking one opens the email.
- **Updates** (Windows): when a new version is released, the app offers to download and install it. The portable version opens the download page instead.
- Light theme, dark theme, or follow the system.
- Language: System, English or Italiano. "System" picks Italian on Italian systems and English everywhere else.

## Privacy

- Passwords are kept in the system keychain (`flutter_secure_storage`). Other settings and the contact list are kept in `shared_preferences`, on the device only.
- To find sender logos, the app sends the **sender's domain** (never the full address) to Google services: `dns.google` for the BIMI record and `t2.gstatic.com` for website icons. You can turn this off in Settings → Sender logos.
- Local AI runs entirely on your computer: no email text is sent anywhere. Turning it on downloads the model once from Hugging Face (`huggingface.co`).
- "Open in Google Calendar" opens a page in your browser with the event's title, date and place already filled in, so those go to Google. It only happens when you click it.
- Detected events are stored on the device and deleted when you remove the account.
- Notifications show the sender and subject, or the event title and date. Windows may keep them in its notification center and, depending on its settings, show them on the lock screen.
- To look for updates, the app asks GitHub (`api.github.com`) for the latest release once a day. Nothing about you or your emails is sent. You can turn this off in Settings → Updates.

## Performance

- Sending closes the compose window right away and continues in the background. If it fails, the draft reopens with its text and attachments. The copy in Sent is saved afterwards on a separate connection.
- Opening a message downloads its text and inline images, plus any part up to 512 KB. Larger attachments are fetched only when you open or save them, so a message with a 20 MB PDF opens right away.
- The last opened messages are kept in memory: up to 40, and up to 48 MB in total, so emails full of photos are downloaded again instead of piling up. Opening the same message twice at once triggers only one download.
- The background is a few gradients, cheap to draw; a photo is decoded at screen size, not at full resolution.
- Each panel rebuilds only when its own data changes. While you drag a column edge, the open message keeps its width and is laid out again when you release.
- Message HTML is prepared once per message, not on every redraw.
- Image thumbnails are decoded at a reduced size, and images inside an email at the size they are shown. Images over 3 MB are not preloaded.
- Sender logos are cached per domain, both in memory and across launches for domains that have no logo.
- Recipient suggestions are built from the contacts history. The full scan of Inbox and Sent runs at most every 12 hours, starts a few seconds after launch, and uses a separate connection.

## Local AI

Turn it on in Settings → Local artificial intelligence. You need Windows, a processor with AVX2 (most since 2013), 1.2 GB of disk space and about 2.5 GB of free memory.

- The model is [Qwen3.5 2B](https://huggingface.co/unsloth/Qwen3.5-2B-GGUF) (Apache 2.0), run on the processor by llama.cpp through [`llamadart`](https://pub.dev/packages/llamadart). The download is pinned to one version and checked with SHA-256.
- Dates are found and calculated by the app's own rules, in Italian and English. The model only decides whether each date is an appointment, a deadline or neither, and suggests a title. It can still get that wrong, so check an event before adding it.
- You choose when it looks for events: as soon as an email reaches the Inbox of any account, or only when you open one. On arrival, it covers emails received after you turn it on, and waits for the charger when the computer is on battery, unless you turn on "Analyze on battery too". Analyzing never marks an email as read.
- It can also look inside attached PDFs: turn on "Analyze attached PDFs" (off by default). It reads the beginning of each PDF up to 10 MB, on your computer. Scanned documents, which contain only images, and password-protected files are skipped. Emails already analyzed are not read again, except with "Scan again".
- "Scan again" in the "Detected events" list looks at the last 40 Inbox emails once more, including those already analyzed. Events you ignored stay ignored.
- Events that are already over are not suggested: with a time, once it has passed (or its end, if known); without a time, from the next day.
- The status card at the bottom of the sidebar shows how much RAM the app is using, model included while it works.
- The model is unloaded from memory after two minutes without work.

## Getting started

```bash
flutter pub get
flutter run -d windows   # or macos, linux, android, ios
```

On **Windows**:

- Turn on Developer Mode, because the plugins use symbolic links. Run `start ms-settings:developers` and switch on "Developer Mode".
- Install Visual Studio with the "Desktop development with C++" workload.
- If CMake complains that the cache was created in a different directory, run `flutter clean` and then `flutter pub get`.

The **web** build is not supported. IMAP and SMTP need direct TCP connections, which browsers don't allow.

## App passwords

Gmail, iCloud and Yahoo reject your normal password from third-party IMAP clients. Create an app password instead:

- **Gmail:** turn on 2-Step Verification, then create a password at https://myaccount.google.com/apppasswords
- **iCloud:** account.apple.com → Sign-In and Security → App-Specific Passwords
- **Yahoo:** Account Security → Generate app password

Outlook.com and Hotmail require Microsoft OAuth sign-in, which is not supported yet.

## Translations

Strings live in ARB files and are compiled with `gen-l10n` (see `l10n.yaml`):

```
lib/l10n/app_en.arb   English (template)
lib/l10n/app_it.arb   Italian
```

To add a language:

1. Copy `app_en.arb` to `app_<code>.arb` and translate it.
2. Add the locale to `supportedAppLocales` and `AppLanguage` in `lib/l10n/l10n.dart`.
3. Run `flutter gen-l10n`. `flutter run` also runs it automatically.

## Project structure

```
lib/
  ai/ai_controller.dart     local AI on/off, model download and verification
  ai/date_finder.dart       dates and times in email text (Italian and English)
  ai/llama_classifier.dart  local model: which dates are events, and their title
  ai/event_detector.dart    analysis queue: the open email first, then new ones
  ai/event_store.dart       detected events, per account
  ai/pdf_reader.dart        text of attached PDFs (PDFium)
  ai/calendar.dart          reads invitations, writes .ics files and Google Calendar links
  ai/mail_analyzer.dart     analysis of one account, shared by the window and the background check
  background/mail_monitor.dart  watches the Inbox of every account
  background/notifier.dart  Windows notifications
  background/mail_opener.dart  opens the email behind a notification
  background/desktop.dart   tray icon, closing, start with Windows (native side: windows/runner/desktop.cpp)
  background/updater.dart   checks GitHub Releases, downloads and starts the installer
  data/account_store.dart   saved accounts, passwords in the keychain, server discovery
  data/mail_service.dart    IMAP/SMTP connection (enough_mail), folders, messages, sending, caching
  data/message_window.dart  loaded messages, kept in step with the server
  data/mail_selection.dart  selected messages
  data/layout_prefs.dart    column and window sizes
  data/contacts.dart        contact history and recipient suggestions
  data/sender_logos.dart    sender logos (BIMI + website icons) with caching
  l10n/                     translations (ARB files, generated code, language setting)
  screens/                  sign-in (setup_screen) and main screen (home_screen)
  widgets/                  sidebar, message list, reader, composer, settings
  theme/                    light/dark palettes (palette.dart), backgrounds (backgrounds.dart) and Material theme (app_theme.dart)
  utils/format.dart         localized dates and file sizes
```

## Tests

```bash
flutter test
```

The tests cover account storage, the sign-in screen in both languages, the themes, suggestion ranking and brand-domain detection. Sending, moving, deleting, undo and the main screen at several window sizes run against a small fake IMAP/SMTP server (`test/support/fake_mail_server.dart`).

`test/llama_classifier_test.dart` uses the real model and is skipped by default. To run it, build the Windows app, then:

```powershell
$env:AI_MODEL = "C:\path\to\Qwen3.5-2B-Q4_K_M.gguf"
$env:LLAMADART_BACKEND_MODULE_DIR = "$PWD\build\windows\x64\runner\Release"
flutter test test/llama_classifier_test.dart
```

## Releasing

On GitHub, open Actions → "Pubblica versione" → Run workflow and choose `patch`, `minor` or `major`. The workflow runs the tests, builds the Windows app and publishes a release with the installer, a portable zip and checksums. The version number comes from the latest `vX.Y.Z` tag, not from `pubspec.yaml`.

## License

Released under the [MIT License](LICENSE).
