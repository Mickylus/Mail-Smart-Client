// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get compose => 'Compose';

  @override
  String get settings => 'Settings';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get retry => 'Try again';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get aiComingSoonTooltip => 'AI feature coming soon';

  @override
  String get unknownSender => '(unknown)';

  @override
  String get noSubject => '(no subject)';

  @override
  String get yesterday => 'Yesterday';

  @override
  String passwordMissing(String email) {
    return 'Password not found for $email. Remove the account and add it again.';
  }

  @override
  String get selectMessage => 'Select a message';

  @override
  String get setupHintGmail =>
      'Gmail: turn on 2-Step Verification and create an \"app password\" at myaccount.google.com/apppasswords. Use it below.';

  @override
  String get setupHintICloud =>
      'iCloud: generate an \"app-specific password\" at account.apple.com.';

  @override
  String get setupHintYahoo =>
      'Yahoo: generate an \"app password\" in your account security settings.';

  @override
  String get setupHintOutlook =>
      'Outlook.com requires Microsoft OAuth sign-in, which isn\'t supported yet: signing in with just a password may be refused.';

  @override
  String get setupDiscovering => 'Looking for mail servers…';

  @override
  String get setupDiscoveryFailed =>
      'Couldn\'t find the servers for this address. Enter them manually (your provider\'s help pages list them).';

  @override
  String setupSigningIn(String host) {
    return 'Signing in to $host…';
  }

  @override
  String get addAccount => 'Add account';

  @override
  String get setupTitle => 'Connect your email';

  @override
  String get setupSubtitle =>
      'Works with any IMAP/SMTP account: Gmail, iCloud, Yahoo, Libero, Aruba, your company domain…';

  @override
  String get yourName => 'Your name';

  @override
  String get yourNameHint => 'How recipients will see you';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailInvalid => 'Enter a valid email address';

  @override
  String get passwordLabel => 'Password (or app password)';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get passwordRequired => 'Enter your password';

  @override
  String get manualSetup => 'Manual server settings';

  @override
  String get pleaseWait => 'Please wait…';

  @override
  String get signIn => 'Sign in';

  @override
  String get passwordStaysLocal =>
      'Your password stays on this device, in the system keychain.';

  @override
  String get required => 'Required';

  @override
  String get invalidPort => 'Invalid port';

  @override
  String get server => 'Server';

  @override
  String get port => 'Port';

  @override
  String get security => 'Security';

  @override
  String get securityNone => 'None';

  @override
  String get usernameIfDifferent => 'Username (if different from the email)';

  @override
  String get incomingServer => 'Incoming mail (IMAP)';

  @override
  String get outgoingServer => 'Outgoing mail (SMTP)';

  @override
  String get connecting => 'Connecting…';

  @override
  String get sectionSmart => 'Smart';

  @override
  String get sectionAccounts => 'Accounts';

  @override
  String get detectedEvents => 'Detected events';

  @override
  String get aiSummaries => 'AI summaries';

  @override
  String get statusConnected => 'Connected';

  @override
  String get statusConnecting => 'Connecting…';

  @override
  String get statusOffline => 'Not connected';

  @override
  String get mailboxInbox => 'Inbox';

  @override
  String get mailboxSent => 'Sent';

  @override
  String get mailboxDrafts => 'Drafts';

  @override
  String get mailboxTrash => 'Trash';

  @override
  String get mailboxSpam => 'Spam';

  @override
  String get mailboxArchive => 'Archive';

  @override
  String get mailboxStarred => 'Starred';

  @override
  String get mailboxAll => 'All mail';

  @override
  String get menu => 'Menu';

  @override
  String get refresh => 'Refresh';

  @override
  String get searchHint => 'Search this folder…';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get searchResults => 'Results';

  @override
  String get mailFallbackTitle => 'Mail';

  @override
  String unreadCount(int count) {
    return '$count unread';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterUnread => 'Unread';

  @override
  String get filterStarred => 'Starred';

  @override
  String get filterWithEvents => 'With events';

  @override
  String get connectionError => 'Connection error.';

  @override
  String noResults(String query) {
    return 'No results for \"$query\".';
  }

  @override
  String get folderEmpty => 'This folder is empty.';

  @override
  String get noFilterResults => 'No loaded messages\nmatch this filter.';

  @override
  String get loadMore => 'Load more';

  @override
  String get reply => 'Reply';

  @override
  String get replyAll => 'Reply all';

  @override
  String get forward => 'Forward';

  @override
  String get markUnread => 'Mark as unread';

  @override
  String get markedUnread => 'Marked as unread';

  @override
  String get addStar => 'Add to Starred';

  @override
  String get removeStar => 'Remove from Starred';

  @override
  String get archive => 'Archive';

  @override
  String get archived => 'Archived';

  @override
  String get delete => 'Delete';

  @override
  String get deleted => 'Deleted';

  @override
  String messageDownloadFailed(String error) {
    return 'Couldn\'t download the message.\n$error';
  }

  @override
  String toLine(String list) {
    return 'To: $list';
  }

  @override
  String ccLine(String list) {
    return 'Cc: $list';
  }

  @override
  String get eventAdd => 'Add to calendar';

  @override
  String get eventGoogleCalendar => 'Open in Google Calendar';

  @override
  String get eventCalendarFile => 'File for other calendars (.ics)';

  @override
  String get eventIgnore => 'Ignore';

  @override
  String get eventOpenMail => 'Open email';

  @override
  String get eventMailGone => 'The email has been moved or deleted.';

  @override
  String get eventCalendarFailed => 'Couldn\'t open Google Calendar.';

  @override
  String saveFailed(String error) {
    return 'Couldn\'t save the file: $error';
  }

  @override
  String get eventsEmpty => 'No upcoming events.';

  @override
  String get eventsRescan => 'Scan again';

  @override
  String eventsRescanHint(int count) {
    return 'Looks for events again in the last $count emails of the Inbox';
  }

  @override
  String eventsRescanLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emails left',
      one: '1 email left',
    );
    return '$_temp0';
  }

  @override
  String get eventsAiOff =>
      'Turn on local AI to find appointments and deadlines in your emails. Calendar invitations are read even without it.';

  @override
  String get eventsOpenSettings => 'Open settings';

  @override
  String get noBody => '(this message has no text)';

  @override
  String savedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String get save => 'Save';

  @override
  String get imageUnsupported =>
      'Unsupported image format. Save it to open it.';

  @override
  String get saveAttachment => 'Save attachment';

  @override
  String get clickToView => 'click to view';

  @override
  String get imageFallbackName => 'image';

  @override
  String get attachmentFallbackName => 'attachment';

  @override
  String get messageSent => 'Message sent';

  @override
  String invalidAddress(String address) {
    return 'Invalid address: $address';
  }

  @override
  String get needRecipient => 'Add at least one recipient.';

  @override
  String get sendWithoutSubject => 'Send without a subject?';

  @override
  String get send => 'Send';

  @override
  String get discardTitle => 'Discard this message?';

  @override
  String get discardBody => 'What you\'ve written will be lost.';

  @override
  String get keepWriting => 'Keep writing';

  @override
  String get discard => 'Discard';

  @override
  String get newMessage => 'New message';

  @override
  String get recipientHint => 'Name or email address';

  @override
  String get ccBcc => 'Cc / Bcc';

  @override
  String get toLabel => 'To';

  @override
  String get ccLabel => 'Cc';

  @override
  String get bccLabel => 'Bcc';

  @override
  String get subjectLabel => 'Subject';

  @override
  String get fromLabel => 'From';

  @override
  String get dateLabel => 'Date';

  @override
  String get bodyHint => 'Write your message…';

  @override
  String get attachFile => 'Attach file';

  @override
  String get sending => 'Sending…';

  @override
  String wroteToTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You wrote to them $count times',
      one: 'You wrote to them once',
    );
    return '$_temp0';
  }

  @override
  String replyHeader(String date, String time, String name) {
    return 'On $date at $time, $name wrote:';
  }

  @override
  String replyHeaderNoDate(String name) {
    return '$name wrote:';
  }

  @override
  String get forwardHeader => '---------- Forwarded message ----------';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get senderLogos => 'Sender logos';

  @override
  String get senderLogosBody =>
      'Like Gmail: official logo (BIMI) or the website icon. The sender\'s domain is sent to Google\'s services.';

  @override
  String get removeAccount => 'Remove account';

  @override
  String removeAccountTitle(String email) {
    return 'Remove $email?';
  }

  @override
  String get removeAccountBody =>
      'The account is disconnected from Mail Smart and its password deleted from this device. Your emails stay on the server.';

  @override
  String get remove => 'Remove';

  @override
  String get localAiTitle => 'Local artificial intelligence';

  @override
  String localAiBody(String model) {
    return 'A model ($model) running on your device: your emails never leave your computer.';
  }

  @override
  String get aiDetectEvents => 'Detect events and deadlines in emails';

  @override
  String get aiWhen => 'When to look for events';

  @override
  String get aiWhenArrives => 'On arrival';

  @override
  String get aiWhenOpened => 'When I open the email';

  @override
  String get aiWhenArrivesBody =>
      'New Inbox messages are analyzed on their own, in every account.';

  @override
  String get aiOnBattery => 'Analyze on battery too';

  @override
  String get aiOnBatteryBody =>
      'Uses more power. When off, new emails wait for the charger; the one you open is analyzed anyway.';

  @override
  String get aiWhenOpenedBody =>
      'Only the email you open is analyzed. You won\'t get event notifications.';

  @override
  String get sectionBackground => 'In the background';

  @override
  String get onClose => 'When I close the window';

  @override
  String get onCloseHide => 'Keep running';

  @override
  String get onCloseQuit => 'Quit';

  @override
  String get autostart => 'Open when Windows starts';

  @override
  String get autostartBody => 'Starts hidden, with an icon next to the clock.';

  @override
  String get sectionNotifications => 'Notifications';

  @override
  String get notifyMailSetting => 'New emails';

  @override
  String get notifyMailSettingBody =>
      'Sender and subject, for every account. Not shown while you\'re using the app.';

  @override
  String get notifyEventSetting => 'Detected events';

  @override
  String get notifyEventSettingBody =>
      'When an appointment or a deadline is found in a new email.';

  @override
  String get notifyEventSettingOff =>
      'Needs event detection on arrival (see Local AI).';

  @override
  String get sectionUpdates => 'Updates';

  @override
  String updateAvailable(String version) {
    return 'Mail Smart $version is available.';
  }

  @override
  String get updateNow => 'Update';

  @override
  String get updateDownload => 'Download';

  @override
  String get updateLater => 'Later';

  @override
  String get updateNews => 'What\'s new';

  @override
  String updateDownloading(String percent) {
    return 'Downloading the update… $percent. The app will restart when it\'s done.';
  }

  @override
  String get updateFailed =>
      'The update didn\'t work. Check your connection and try again.';

  @override
  String get updateCheck => 'Check for new versions';

  @override
  String get updateCheckBody =>
      'Once a day, on GitHub. Nothing is installed without your consent.';

  @override
  String get updateCheckNow => 'Check now';

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateCheckFailed => 'Couldn\'t check. Verify your connection.';

  @override
  String updateCurrent(String version) {
    return 'Current version: $version';
  }

  @override
  String updateNone(String version) {
    return 'You already have the latest version ($version).';
  }

  @override
  String notifyUpdate(String version) {
    return 'Mail Smart $version is available';
  }

  @override
  String get notifyUpdateBody => 'Open the app to update it.';

  @override
  String get trayOpen => 'Open Mail Smart';

  @override
  String get trayQuit => 'Quit';

  @override
  String notifyManyMails(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new emails',
      one: '1 new email',
    );
    return '$_temp0';
  }

  @override
  String notifyEvent(String title) {
    return 'Event: $title';
  }

  @override
  String notifyDeadline(String title) {
    return 'Deadline: $title';
  }

  @override
  String notifyMoreEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more',
      one: 'and 1 more',
    );
    return '$_temp0';
  }

  @override
  String get notifyStillRunning => 'Mail Smart is still running';

  @override
  String get notifyStillRunningBody =>
      'It will let you know about new emails. To quit: right-click the icon next to the clock, then Quit.';

  @override
  String aiDownloadNeeded(String size) {
    return 'Turning this on downloads the model from Hugging Face ($size), once. It needs about 2.5 GB of free memory.';
  }

  @override
  String aiDownloading(String percent, String size) {
    return 'Downloading: $percent of $size';
  }

  @override
  String get aiVerifying => 'Checking the file…';

  @override
  String aiModelReady(String size) {
    return 'Model downloaded ($size). New emails are analyzed while the computer is plugged in; the open one always is.';
  }

  @override
  String get aiDownloadFailed =>
      'Download failed. Check your connection and disk space.';

  @override
  String get aiNotSupported =>
      'For now it needs Windows and a processor with AVX2 (most since 2013).';

  @override
  String get aiRemoveModel => 'Remove the model';

  @override
  String aiMemory(String size) {
    return 'RAM: $size';
  }

  @override
  String get aiStatusOn => 'Local AI on';

  @override
  String get aiStatusOff => 'Local AI off';

  @override
  String get aiAnalyzePdfs => 'Analyze attached PDFs';

  @override
  String get aiAnalyzePdfsBody =>
      'Also looks for events and deadlines in PDFs, up to 10 MB. Scanned documents can\'t be read.';

  @override
  String errAttachmentDownload(String error) {
    return 'Couldn\'t download the attachment: $error';
  }

  @override
  String get errAttachmentEmpty =>
      'The server didn\'t return the attachment\'s content.';

  @override
  String get errNoArchive => 'This account has no Archive folder.';

  @override
  String get errNotConnected => 'Not connected to the server.';

  @override
  String errSendFailed(String error) {
    return 'Sending failed: $error';
  }

  @override
  String get errAuth =>
      'Wrong email or password. Gmail, iCloud and Yahoo require an \"app password\", not your regular password.';

  @override
  String get errUnreachable =>
      'Can\'t reach the server. Check your connection and the server address.';

  @override
  String get errTimeout =>
      'The server isn\'t responding (timeout). Try again shortly.';

  @override
  String get mailboxImportant => 'Important';

  @override
  String get sectionCategories => 'Categories';

  @override
  String get newCategory => 'New category';

  @override
  String get newCategoryEllipsis => 'New category…';

  @override
  String get categoryName => 'Name';

  @override
  String get categoryNameEmpty => 'Enter a name for the category.';

  @override
  String get create => 'Create';

  @override
  String get rename => 'Rename';

  @override
  String get renameCategory => 'Rename category';

  @override
  String get deleteCategoryBody =>
      'The folder and the messages inside it will be deleted from the server. This can\'t be undone.';

  @override
  String get moveTo => 'Move to';

  @override
  String categoryCreated(String name) {
    return 'Category \"$name\" created';
  }

  @override
  String categoryRenamed(String name) {
    return 'Renamed to \"$name\"';
  }

  @override
  String categoryDeleted(String name) {
    return 'Category \"$name\" deleted';
  }

  @override
  String deleteCategoryTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String movedTo(String name) {
    return 'Moved to $name';
  }

  @override
  String get sentCopyFailed =>
      'The message was sent, but the copy in Sent could not be saved.';

  @override
  String get sendingMessage => 'Sending…';

  @override
  String get undo => 'Undo';

  @override
  String get markRead => 'Mark as read';

  @override
  String get markedRead => 'Marked as read';

  @override
  String get open => 'Open';

  @override
  String get collapseSidebar => 'Collapse or expand the sidebar';

  @override
  String get fullScreen => 'Full screen';

  @override
  String get exitFullScreen => 'Back to the list (Esc)';

  @override
  String get dropToDelete => 'Drop here to delete';

  @override
  String get selectionHint =>
      'Right-click the messages or use the toolbar to manage them together.';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String get deleteForeverBody => 'This can\'t be undone.';

  @override
  String get deleteForever => 'Delete forever';

  @override
  String get background => 'Background';

  @override
  String get bgMist => 'Mist';

  @override
  String get windowMinimize => 'Minimize';

  @override
  String get windowMaximize => 'Maximize';

  @override
  String get windowRestore => 'Restore';

  @override
  String get bgPhoto => 'Your photo';

  @override
  String get bgChangePhoto => 'Choose another photo';

  @override
  String get panelTransparency => 'Panel transparency';

  @override
  String get uiScale => 'Interface size';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages selected',
      one: '1 message selected',
    );
    return '$_temp0';
  }

  @override
  String dragCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String deleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count messages forever?',
      one: 'Delete this message forever?',
    );
    return '$_temp0';
  }
}
