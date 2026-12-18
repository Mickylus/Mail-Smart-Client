import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @compose.
  ///
  /// In en, this message translates to:
  /// **'Compose'**
  String get compose;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @aiComingSoonTooltip.
  ///
  /// In en, this message translates to:
  /// **'AI feature coming soon'**
  String get aiComingSoonTooltip;

  /// No description provided for @unknownSender.
  ///
  /// In en, this message translates to:
  /// **'(unknown)'**
  String get unknownSender;

  /// No description provided for @noSubject.
  ///
  /// In en, this message translates to:
  /// **'(no subject)'**
  String get noSubject;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @passwordMissing.
  ///
  /// In en, this message translates to:
  /// **'Password not found for {email}. Remove the account and add it again.'**
  String passwordMissing(String email);

  /// No description provided for @selectMessage.
  ///
  /// In en, this message translates to:
  /// **'Select a message'**
  String get selectMessage;

  /// No description provided for @setupHintGmail.
  ///
  /// In en, this message translates to:
  /// **'Gmail: turn on 2-Step Verification and create an \"app password\" at myaccount.google.com/apppasswords. Use it below.'**
  String get setupHintGmail;

  /// No description provided for @setupHintICloud.
  ///
  /// In en, this message translates to:
  /// **'iCloud: generate an \"app-specific password\" at account.apple.com.'**
  String get setupHintICloud;

  /// No description provided for @setupHintYahoo.
  ///
  /// In en, this message translates to:
  /// **'Yahoo: generate an \"app password\" in your account security settings.'**
  String get setupHintYahoo;

  /// No description provided for @setupHintOutlook.
  ///
  /// In en, this message translates to:
  /// **'Outlook.com requires Microsoft OAuth sign-in, which isn\'t supported yet: signing in with just a password may be refused.'**
  String get setupHintOutlook;

  /// No description provided for @setupDiscovering.
  ///
  /// In en, this message translates to:
  /// **'Looking for mail servers…'**
  String get setupDiscovering;

  /// No description provided for @setupDiscoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find the servers for this address. Enter them manually (your provider\'s help pages list them).'**
  String get setupDiscoveryFailed;

  /// No description provided for @setupSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in to {host}…'**
  String setupSigningIn(String host);

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your email'**
  String get setupTitle;

  /// No description provided for @setupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Works with any IMAP/SMTP account: Gmail, iCloud, Yahoo, Libero, Aruba, your company domain…'**
  String get setupSubtitle;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @yourNameHint.
  ///
  /// In en, this message translates to:
  /// **'How recipients will see you'**
  String get yourNameHint;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get emailInvalid;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password (or app password)'**
  String get passwordLabel;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordRequired;

  /// No description provided for @manualSetup.
  ///
  /// In en, this message translates to:
  /// **'Manual server settings'**
  String get manualSetup;

  /// No description provided for @pleaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait…'**
  String get pleaseWait;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @passwordStaysLocal.
  ///
  /// In en, this message translates to:
  /// **'Your password stays on this device, in the system keychain.'**
  String get passwordStaysLocal;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @invalidPort.
  ///
  /// In en, this message translates to:
  /// **'Invalid port'**
  String get invalidPort;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @securityNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get securityNone;

  /// No description provided for @usernameIfDifferent.
  ///
  /// In en, this message translates to:
  /// **'Username (if different from the email)'**
  String get usernameIfDifferent;

  /// No description provided for @incomingServer.
  ///
  /// In en, this message translates to:
  /// **'Incoming mail (IMAP)'**
  String get incomingServer;

  /// No description provided for @outgoingServer.
  ///
  /// In en, this message translates to:
  /// **'Outgoing mail (SMTP)'**
  String get outgoingServer;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @sectionSmart.
  ///
  /// In en, this message translates to:
  /// **'Smart'**
  String get sectionSmart;

  /// No description provided for @sectionAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get sectionAccounts;

  /// No description provided for @detectedEvents.
  ///
  /// In en, this message translates to:
  /// **'Detected events'**
  String get detectedEvents;

  /// No description provided for @aiSummaries.
  ///
  /// In en, this message translates to:
  /// **'AI summaries'**
  String get aiSummaries;

  /// No description provided for @statusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get statusConnected;

  /// No description provided for @statusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get statusConnecting;

  /// No description provided for @statusOffline.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get statusOffline;

  /// No description provided for @mailboxInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get mailboxInbox;

  /// No description provided for @mailboxSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get mailboxSent;

  /// No description provided for @mailboxDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get mailboxDrafts;

  /// No description provided for @mailboxTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get mailboxTrash;

  /// No description provided for @mailboxSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get mailboxSpam;

  /// No description provided for @mailboxArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get mailboxArchive;

  /// No description provided for @mailboxStarred.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get mailboxStarred;

  /// No description provided for @mailboxAll.
  ///
  /// In en, this message translates to:
  /// **'All mail'**
  String get mailboxAll;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search this folder…'**
  String get searchHint;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @searchResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get searchResults;

  /// No description provided for @mailFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Mail'**
  String get mailFallbackTitle;

  /// No description provided for @unreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String unreadCount(int count);

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get filterUnread;

  /// No description provided for @filterStarred.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get filterStarred;

  /// No description provided for @filterWithEvents.
  ///
  /// In en, this message translates to:
  /// **'With events'**
  String get filterWithEvents;

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'Connection error.'**
  String get connectionError;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\".'**
  String noResults(String query);

  /// No description provided for @folderEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty.'**
  String get folderEmpty;

  /// No description provided for @noFilterResults.
  ///
  /// In en, this message translates to:
  /// **'No loaded messages\nmatch this filter.'**
  String get noFilterResults;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @replyAll.
  ///
  /// In en, this message translates to:
  /// **'Reply all'**
  String get replyAll;

  /// No description provided for @forward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forward;

  /// No description provided for @markUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get markUnread;

  /// No description provided for @markedUnread.
  ///
  /// In en, this message translates to:
  /// **'Marked as unread'**
  String get markedUnread;

  /// No description provided for @addStar.
  ///
  /// In en, this message translates to:
  /// **'Add to Starred'**
  String get addStar;

  /// No description provided for @removeStar.
  ///
  /// In en, this message translates to:
  /// **'Remove from Starred'**
  String get removeStar;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @messageDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the message.\n{error}'**
  String messageDownloadFailed(String error);

  /// No description provided for @toLine.
  ///
  /// In en, this message translates to:
  /// **'To: {list}'**
  String toLine(String list);

  /// No description provided for @ccLine.
  ///
  /// In en, this message translates to:
  /// **'Cc: {list}'**
  String ccLine(String list);

  /// No description provided for @eventAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get eventAdd;

  /// No description provided for @eventGoogleCalendar.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Calendar'**
  String get eventGoogleCalendar;

  /// No description provided for @eventCalendarFile.
  ///
  /// In en, this message translates to:
  /// **'File for other calendars (.ics)'**
  String get eventCalendarFile;

  /// No description provided for @eventIgnore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get eventIgnore;

  /// No description provided for @eventOpenMail.
  ///
  /// In en, this message translates to:
  /// **'Open email'**
  String get eventOpenMail;

  /// No description provided for @eventMailGone.
  ///
  /// In en, this message translates to:
  /// **'The email has been moved or deleted.'**
  String get eventMailGone;

  /// No description provided for @eventCalendarFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open Google Calendar.'**
  String get eventCalendarFailed;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the file: {error}'**
  String saveFailed(String error);

  /// No description provided for @eventsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No upcoming events.'**
  String get eventsEmpty;

  /// No description provided for @eventsRescan.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get eventsRescan;

  /// No description provided for @eventsRescanHint.
  ///
  /// In en, this message translates to:
  /// **'Looks for events again in the last {count} emails of the Inbox'**
  String eventsRescanHint(int count);

  /// No description provided for @eventsRescanLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 email left} other{{count} emails left}}'**
  String eventsRescanLeft(int count);

  /// No description provided for @eventsAiOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on local AI to find appointments and deadlines in your emails. Calendar invitations are read even without it.'**
  String get eventsAiOff;

  /// No description provided for @eventsOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get eventsOpenSettings;

  /// No description provided for @noBody.
  ///
  /// In en, this message translates to:
  /// **'(this message has no text)'**
  String get noBody;

  /// No description provided for @savedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String savedTo(String path);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @imageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported image format. Save it to open it.'**
  String get imageUnsupported;

  /// No description provided for @saveAttachment.
  ///
  /// In en, this message translates to:
  /// **'Save attachment'**
  String get saveAttachment;

  /// No description provided for @clickToView.
  ///
  /// In en, this message translates to:
  /// **'click to view'**
  String get clickToView;

  /// No description provided for @imageFallbackName.
  ///
  /// In en, this message translates to:
  /// **'image'**
  String get imageFallbackName;

  /// No description provided for @attachmentFallbackName.
  ///
  /// In en, this message translates to:
  /// **'attachment'**
  String get attachmentFallbackName;

  /// No description provided for @messageSent.
  ///
  /// In en, this message translates to:
  /// **'Message sent'**
  String get messageSent;

  /// No description provided for @invalidAddress.
  ///
  /// In en, this message translates to:
  /// **'Invalid address: {address}'**
  String invalidAddress(String address);

  /// No description provided for @needRecipient.
  ///
  /// In en, this message translates to:
  /// **'Add at least one recipient.'**
  String get needRecipient;

  /// No description provided for @sendWithoutSubject.
  ///
  /// In en, this message translates to:
  /// **'Send without a subject?'**
  String get sendWithoutSubject;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this message?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'What you\'ve written will be lost.'**
  String get discardBody;

  /// No description provided for @keepWriting.
  ///
  /// In en, this message translates to:
  /// **'Keep writing'**
  String get keepWriting;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @newMessage.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get newMessage;

  /// No description provided for @recipientHint.
  ///
  /// In en, this message translates to:
  /// **'Name or email address'**
  String get recipientHint;

  /// No description provided for @ccBcc.
  ///
  /// In en, this message translates to:
  /// **'Cc / Bcc'**
  String get ccBcc;

  /// No description provided for @toLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toLabel;

  /// No description provided for @ccLabel.
  ///
  /// In en, this message translates to:
  /// **'Cc'**
  String get ccLabel;

  /// No description provided for @bccLabel.
  ///
  /// In en, this message translates to:
  /// **'Bcc'**
  String get bccLabel;

  /// No description provided for @subjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subjectLabel;

  /// No description provided for @fromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromLabel;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @bodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write your message…'**
  String get bodyHint;

  /// No description provided for @attachFile.
  ///
  /// In en, this message translates to:
  /// **'Attach file'**
  String get attachFile;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @wroteToTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You wrote to them once} other{You wrote to them {count} times}}'**
  String wroteToTimes(int count);

  /// No description provided for @replyHeader.
  ///
  /// In en, this message translates to:
  /// **'On {date} at {time}, {name} wrote:'**
  String replyHeader(String date, String time, String name);

  /// No description provided for @replyHeaderNoDate.
  ///
  /// In en, this message translates to:
  /// **'{name} wrote:'**
  String replyHeaderNoDate(String name);

  /// No description provided for @forwardHeader.
  ///
  /// In en, this message translates to:
  /// **'---------- Forwarded message ----------'**
  String get forwardHeader;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @senderLogos.
  ///
  /// In en, this message translates to:
  /// **'Sender logos'**
  String get senderLogos;

  /// No description provided for @senderLogosBody.
  ///
  /// In en, this message translates to:
  /// **'Like Gmail: official logo (BIMI) or the website icon. The sender\'s domain is sent to Google\'s services.'**
  String get senderLogosBody;

  /// No description provided for @removeAccount.
  ///
  /// In en, this message translates to:
  /// **'Remove account'**
  String get removeAccount;

  /// No description provided for @removeAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {email}?'**
  String removeAccountTitle(String email);

  /// No description provided for @removeAccountBody.
  ///
  /// In en, this message translates to:
  /// **'The account is disconnected from Mail Smart and its password deleted from this device. Your emails stay on the server.'**
  String get removeAccountBody;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @localAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Local artificial intelligence'**
  String get localAiTitle;

  /// No description provided for @localAiBody.
  ///
  /// In en, this message translates to:
  /// **'A model ({model}) running on your device: your emails never leave your computer.'**
  String localAiBody(String model);

  /// No description provided for @aiDetectEvents.
  ///
  /// In en, this message translates to:
  /// **'Detect events and deadlines in emails'**
  String get aiDetectEvents;

  /// No description provided for @aiWhen.
  ///
  /// In en, this message translates to:
  /// **'When to look for events'**
  String get aiWhen;

  /// No description provided for @aiWhenArrives.
  ///
  /// In en, this message translates to:
  /// **'On arrival'**
  String get aiWhenArrives;

  /// No description provided for @aiWhenOpened.
  ///
  /// In en, this message translates to:
  /// **'When I open the email'**
  String get aiWhenOpened;

  /// No description provided for @aiWhenArrivesBody.
  ///
  /// In en, this message translates to:
  /// **'New Inbox messages are analyzed on their own, in every account.'**
  String get aiWhenArrivesBody;

  /// No description provided for @aiOnBattery.
  ///
  /// In en, this message translates to:
  /// **'Analyze on battery too'**
  String get aiOnBattery;

  /// No description provided for @aiOnBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Uses more power. When off, new emails wait for the charger; the one you open is analyzed anyway.'**
  String get aiOnBatteryBody;

  /// No description provided for @aiWhenOpenedBody.
  ///
  /// In en, this message translates to:
  /// **'Only the email you open is analyzed. You won\'t get event notifications.'**
  String get aiWhenOpenedBody;

  /// No description provided for @sectionBackground.
  ///
  /// In en, this message translates to:
  /// **'In the background'**
  String get sectionBackground;

  /// No description provided for @onClose.
  ///
  /// In en, this message translates to:
  /// **'When I close the window'**
  String get onClose;

  /// No description provided for @onCloseHide.
  ///
  /// In en, this message translates to:
  /// **'Keep running'**
  String get onCloseHide;

  /// No description provided for @onCloseQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get onCloseQuit;

  /// No description provided for @autostart.
  ///
  /// In en, this message translates to:
  /// **'Open when Windows starts'**
  String get autostart;

  /// No description provided for @autostartBody.
  ///
  /// In en, this message translates to:
  /// **'Starts hidden, with an icon next to the clock.'**
  String get autostartBody;

  /// No description provided for @sectionNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get sectionNotifications;

  /// No description provided for @notifyMailSetting.
  ///
  /// In en, this message translates to:
  /// **'New emails'**
  String get notifyMailSetting;

  /// No description provided for @notifyMailSettingBody.
  ///
  /// In en, this message translates to:
  /// **'Sender and subject, for every account. Not shown while you\'re using the app.'**
  String get notifyMailSettingBody;

  /// No description provided for @notifyEventSetting.
  ///
  /// In en, this message translates to:
  /// **'Detected events'**
  String get notifyEventSetting;

  /// No description provided for @notifyEventSettingBody.
  ///
  /// In en, this message translates to:
  /// **'When an appointment or a deadline is found in a new email.'**
  String get notifyEventSettingBody;

  /// No description provided for @notifyEventSettingOff.
  ///
  /// In en, this message translates to:
  /// **'Needs event detection on arrival (see Local AI).'**
  String get notifyEventSettingOff;

  /// No description provided for @sectionUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get sectionUpdates;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Mail Smart {version} is available.'**
  String updateAvailable(String version);

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateDownload;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateNews.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateNews;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update… {percent}. The app will restart when it\'s done.'**
  String updateDownloading(String percent);

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update didn\'t work. Check your connection and try again.'**
  String get updateFailed;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for new versions'**
  String get updateCheck;

  /// No description provided for @updateCheckBody.
  ///
  /// In en, this message translates to:
  /// **'Once a day, on GitHub. Nothing is installed without your consent.'**
  String get updateCheckBody;

  /// No description provided for @updateCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheckNow;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check. Verify your connection.'**
  String get updateCheckFailed;

  /// No description provided for @updateCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current version: {version}'**
  String updateCurrent(String version);

  /// No description provided for @updateNone.
  ///
  /// In en, this message translates to:
  /// **'You already have the latest version ({version}).'**
  String updateNone(String version);

  /// No description provided for @notifyUpdate.
  ///
  /// In en, this message translates to:
  /// **'Mail Smart {version} is available'**
  String notifyUpdate(String version);

  /// No description provided for @notifyUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app to update it.'**
  String get notifyUpdateBody;

  /// No description provided for @trayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Mail Smart'**
  String get trayOpen;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// No description provided for @notifyManyMails.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new email} other{{count} new emails}}'**
  String notifyManyMails(int count);

  /// No description provided for @notifyEvent.
  ///
  /// In en, this message translates to:
  /// **'Event: {title}'**
  String notifyEvent(String title);

  /// No description provided for @notifyDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {title}'**
  String notifyDeadline(String title);

  /// No description provided for @notifyMoreEvents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 more} other{and {count} more}}'**
  String notifyMoreEvents(int count);

  /// No description provided for @notifyStillRunning.
  ///
  /// In en, this message translates to:
  /// **'Mail Smart is still running'**
  String get notifyStillRunning;

  /// No description provided for @notifyStillRunningBody.
  ///
  /// In en, this message translates to:
  /// **'It will let you know about new emails. To quit: right-click the icon next to the clock, then Quit.'**
  String get notifyStillRunningBody;

  /// No description provided for @aiDownloadNeeded.
  ///
  /// In en, this message translates to:
  /// **'Turning this on downloads the model from Hugging Face ({size}), once. It needs about 2.5 GB of free memory.'**
  String aiDownloadNeeded(String size);

  /// No description provided for @aiDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {percent} of {size}'**
  String aiDownloading(String percent, String size);

  /// No description provided for @aiVerifying.
  ///
  /// In en, this message translates to:
  /// **'Checking the file…'**
  String get aiVerifying;

  /// No description provided for @aiModelReady.
  ///
  /// In en, this message translates to:
  /// **'Model downloaded ({size}). New emails are analyzed while the computer is plugged in; the open one always is.'**
  String aiModelReady(String size);

  /// No description provided for @aiDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Check your connection and disk space.'**
  String get aiDownloadFailed;

  /// No description provided for @aiNotSupported.
  ///
  /// In en, this message translates to:
  /// **'For now it needs Windows and a processor with AVX2 (most since 2013).'**
  String get aiNotSupported;

  /// No description provided for @aiRemoveModel.
  ///
  /// In en, this message translates to:
  /// **'Remove the model'**
  String get aiRemoveModel;

  /// No description provided for @aiMemory.
  ///
  /// In en, this message translates to:
  /// **'RAM: {size}'**
  String aiMemory(String size);

  /// No description provided for @aiStatusOn.
  ///
  /// In en, this message translates to:
  /// **'Local AI on'**
  String get aiStatusOn;

  /// No description provided for @aiStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Local AI off'**
  String get aiStatusOff;

  /// No description provided for @aiAnalyzePdfs.
  ///
  /// In en, this message translates to:
  /// **'Analyze attached PDFs'**
  String get aiAnalyzePdfs;

  /// No description provided for @aiAnalyzePdfsBody.
  ///
  /// In en, this message translates to:
  /// **'Also looks for events and deadlines in PDFs, up to 10 MB. Scanned documents can\'t be read.'**
  String get aiAnalyzePdfsBody;

  /// No description provided for @errAttachmentDownload.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the attachment: {error}'**
  String errAttachmentDownload(String error);

  /// No description provided for @errAttachmentEmpty.
  ///
  /// In en, this message translates to:
  /// **'The server didn\'t return the attachment\'s content.'**
  String get errAttachmentEmpty;

  /// No description provided for @errNoArchive.
  ///
  /// In en, this message translates to:
  /// **'This account has no Archive folder.'**
  String get errNoArchive;

  /// No description provided for @errNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected to the server.'**
  String get errNotConnected;

  /// No description provided for @errSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Sending failed: {error}'**
  String errSendFailed(String error);

  /// No description provided for @errAuth.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password. Gmail, iCloud and Yahoo require an \"app password\", not your regular password.'**
  String get errAuth;

  /// No description provided for @errUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection and the server address.'**
  String get errUnreachable;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server isn\'t responding (timeout). Try again shortly.'**
  String get errTimeout;

  /// No description provided for @mailboxImportant.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get mailboxImportant;

  /// No description provided for @sectionCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get sectionCategories;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @newCategoryEllipsis.
  ///
  /// In en, this message translates to:
  /// **'New category…'**
  String get newCategoryEllipsis;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoryName;

  /// No description provided for @categoryNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the category.'**
  String get categoryNameEmpty;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameCategory.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get renameCategory;

  /// No description provided for @deleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'The folder and the messages inside it will be deleted from the server. This can\'t be undone.'**
  String get deleteCategoryBody;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get moveTo;

  /// No description provided for @categoryCreated.
  ///
  /// In en, this message translates to:
  /// **'Category \"{name}\" created'**
  String categoryCreated(String name);

  /// No description provided for @categoryRenamed.
  ///
  /// In en, this message translates to:
  /// **'Renamed to \"{name}\"'**
  String categoryRenamed(String name);

  /// No description provided for @categoryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Category \"{name}\" deleted'**
  String categoryDeleted(String name);

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deleteCategoryTitle(String name);

  /// No description provided for @movedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to {name}'**
  String movedTo(String name);

  /// No description provided for @sentCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'The message was sent, but the copy in Sent could not be saved.'**
  String get sentCopyFailed;

  /// No description provided for @sendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sendingMessage;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @markRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markRead;

  /// No description provided for @markedRead.
  ///
  /// In en, this message translates to:
  /// **'Marked as read'**
  String get markedRead;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @collapseSidebar.
  ///
  /// In en, this message translates to:
  /// **'Collapse or expand the sidebar'**
  String get collapseSidebar;

  /// No description provided for @fullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get fullScreen;

  /// No description provided for @exitFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Back to the list (Esc)'**
  String get exitFullScreen;

  /// No description provided for @dropToDelete.
  ///
  /// In en, this message translates to:
  /// **'Drop here to delete'**
  String get dropToDelete;

  /// No description provided for @selectionHint.
  ///
  /// In en, this message translates to:
  /// **'Right-click the messages or use the toolbar to manage them together.'**
  String get selectionHint;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// No description provided for @deleteForeverBody.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone.'**
  String get deleteForeverBody;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteForever;

  /// No description provided for @background.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get background;

  /// No description provided for @bgMist.
  ///
  /// In en, this message translates to:
  /// **'Mist'**
  String get bgMist;

  /// No description provided for @windowMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get windowMinimize;

  /// No description provided for @windowMaximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get windowMaximize;

  /// No description provided for @windowRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get windowRestore;

  /// No description provided for @bgPhoto.
  ///
  /// In en, this message translates to:
  /// **'Your photo'**
  String get bgPhoto;

  /// No description provided for @bgChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose another photo'**
  String get bgChangePhoto;

  /// No description provided for @panelTransparency.
  ///
  /// In en, this message translates to:
  /// **'Panel transparency'**
  String get panelTransparency;

  /// No description provided for @uiScale.
  ///
  /// In en, this message translates to:
  /// **'Interface size'**
  String get uiScale;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message selected} other{{count} messages selected}}'**
  String selectedCount(int count);

  /// No description provided for @dragCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String dragCount(int count);

  /// No description provided for @deleteForeverTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete this message forever?} other{Delete {count} messages forever?}}'**
  String deleteForeverTitle(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
