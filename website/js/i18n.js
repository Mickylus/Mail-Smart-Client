// Traduzioni: il testo italiano è quello scritto in index.html, qui c'è l'inglese.
const EN = {
  navFeatures: "Features", navPrivacy: "Privacy", navAi: "Local AI", navFaq: "FAQ", navDownload: "Download",
  heroTitle: "An email client that finds appointments and deadlines",
  heroLead: "Mail Smart is free and open source. It connects to Gmail, iCloud, Yahoo and any IMAP mailbox, including your company's. If you turn on local AI, it looks for dates and commitments in your emails right on your computer.",
  ctaDownload: "Download", ctaMore: "See the features",
  platforms: "Windows 10 and 11, 64-bit. Coming to macOS, Linux, Android and iOS.",

  // Anteprima: gli stessi testi dell'app in inglese
  mCompose: "Compose", mReply: "Reply", mSearch: "Search this folder…", mInbox: "Inbox", mSent: "Sent",
  mArchived: "Archive", mTrash: "Trash", mCategories: "CATEGORIES", mWork: "Work", mTravel: "Travel",
  mEvents: "Detected events", mOnline: "Connected", mAi: "Local AI on", mNotRead: "unread",
  mAll: "All", mUnread: "Unread", mStarred: "Starred", mWithEvents: "With events",
  m1: "Project meeting", m2: "Weekend photos", m3n: "Design Studio", m3: "Updated quote",
  m4: "Weekly minutes", m5: "Tickets to Lisbon", m6: "Thanks for the meeting", m7: "Draft contract",
  mTo: "To:", mQuote: "I confirm the project meeting", mAdd: "Add to calendar", mAdded: "Added to calendar", mIgnore: "Ignore",
  mb1: "Hi Mario,", mb2: "I confirm the project meeting on", mb3: ", in the room on the second floor. The draft is attached, so you can read it first.", mb4: "See you soon,",
  mFile: "project-draft.pdf", mDrag: "1 email", mNew: "New message", mSubject: "Subject", mSubjectText: "Project draft",
  mText: "Hi Giulia, I read the draft and it works for me.", mSend: "Send",

  s1t: "Finding appointments and deadlines",
  s1p: "The app looks for dates in the text of your emails, in Italian and English. An AI model on your PC then decides whether each one is an appointment or a deadline, and suggests a title. Next to the event you see the sentence it came from. You can open it in Google Calendar or save it as an .ics file for other calendars.",
  s2t: "Recipient suggestions",
  s2p: "As you type a name or an address, the app suggests matching contacts. The list is built from the emails in your Inbox and Sent folders, with no address book to import, and puts first the people you exchange the most messages with and the most recent ones.",
  s3t: "Categories and moving emails",
  s3p: "Categories are folders on the server (labels on Gmail), so you also find them on your phone or on your provider's website. Select one or more emails with Ctrl or Shift and drag them onto the folder in the sidebar. Moves and deletions can be undone, except deletions from Trash.",
  s4t: "Full-screen reading",
  s4p: "Double-click and the email fills the window, with only the commands to reply, forward, archive and delete still visible. Press Esc to go back to the list, right where you left it.",

  spdTitle: "Large attachments download only when you need them",
  spdLead: "When an email is larger than 512 KB, Mail Smart downloads the text and images and leaves the other attachments on the server until you open or save them. You can read a message with a 20 MB PDF without waiting for the PDF.",
  spd1: "The last emails you opened stay in memory and reopen without downloading again, except for the heaviest ones.",
  spd2: "New emails show up as soon as the server announces them (IMAP IDLE). If the server doesn't support it, the app checks at regular intervals.",
  spdAfter: "Mail Smart, text and images", spdBefore: "Whole message",
  spdNote: "Simulation of the download alone, on a 40 Mbit/s line.", spdAgain: "Run again",

  prvTitle: "Which services the app connects to",
  prvLead: "Mail Smart talks directly to your provider, with no server in between and no account to create. Passwords are stored encrypted on your computer. The AI analysis runs locally and the text of your emails is not sent to other services.",
  cPc: "Your PC", cAlways: "Always", cOff: "You can turn it off", cWithAi: "Only with AI",
  c1t: "Your email provider", c1p: "To read, send and organize your mail, over IMAP and SMTP.",
  c2t: "Google, for sender logos", c2p: "It receives only the sender's domain, for example amazon.com, and returns the logo.",
  c3p: "Once a day, to check for a new version.",
  c4t: "Hugging Face", c4p: "Only once, to download the AI model when you turn it on.",
  c5t: "External images in emails", c5p: "When you open an email they are downloaded from the server chosen by the sender, who can tell that you opened it.",

  restTitle: "Other features",
  f1t: "Automatic setup", f1p: "Enter your address and password and the app finds the servers for Gmail, iCloud, Yahoo and many company domains. If it can't, you type them in yourself.",
  f2t: "Multiple accounts", f2p: "You can add several mailboxes and switch between them from the sidebar. New emails are checked in all of them, including the ones you don't have open.",
  f9t: "Notifications", f9p: "Separate alerts for new emails and detected events: you can turn off either one. Clicking opens the message.",
  f10t: "Running in the background", f10p: "When you close the window the app stays in the notification area and keeps checking your mail. In the settings you can have it start with Windows, or quit when you close it.",
  f4t: "Sender logos", f4p: "Emails from companies and services show their logo, taken from the domain's BIMI record or from the website icon.",
  f11t: "Updates", f11p: "When a new version is out, the app offers to download and install it. The portable version opens the download page instead.",

  aiTitle: "How local AI works",
  aiLead: "It is off at first. When you turn it on in the settings, the app downloads the Qwen3.5 2B model and runs it on your processor. You can have it analyze emails as soon as they arrive or only when you open them. Events already past are discarded.",
  aiNext: "Summaries of long conversations and analysis of attached PDFs are also planned.",
  sp1t: "Model", sp1p: "1.2 GB, downloaded once. You can delete it from the settings.",
  sp2t: "Memory", sp2p: "About 2.5 GB free during analysis. After two idle minutes the model is unloaded from RAM.",
  sp3t: "Processor", sp3p: "It must support AVX2 instructions, found in most models since 2013.",
  sp4t: "Battery", sp4p: "On battery power, analysis of new emails is postponed. You can change this in the settings.",

  faqTitle: "Frequently asked questions",
  q1: "Does it work with Gmail?", a1: "Yes. Gmail needs an \"app password\": turn on 2-Step Verification and create one at myaccount.google.com/apppasswords. The same goes for iCloud and Yahoo.",
  q2: "What about Outlook or Hotmail?", a2: "Not yet. Microsoft requires OAuth sign-in, planned for a future version.",
  q9: "Why does Windows warn me when I install it?", a9: "Mail Smart doesn't have a digital signature yet, so Windows doesn't recognize its author. You can usually continue with \"More info\", then \"Run anyway\". If Smart App Control is on, Windows blocks it instead: don't turn it off just for Mail Smart. To verify the file, compare it with SHA256SUMS.txt on the release page.",
  q7: "Can the AI get things wrong?", a7: "Yes, it can misread a date or miss a commitment. Check the sentence shown next to the event before adding it to your calendar: the app never adds it on its own.",
  q5: "Is there a web version?", a5: "No, because browsers don't allow the direct connections that IMAP and SMTP require. For now the app is only available for Windows.",

  dlTitle: "Download Mail Smart", dlLead: "The installer adds a Start menu shortcut and handles updates. To use the portable version, extract the zip: there is nothing to install.",
  dlWarn: "What to do if Windows shows a warning.",
  dlSetup: "Download the installer", dlZip: "Portable version (.zip)", dlNotes: "Release notes and checksums",
  footer: "Made with Flutter.", footerRepo: "Source code on GitHub",
};

// Il testo italiano è quello già scritto nella pagina: lo salviamo per poter tornare indietro.
const IT = {};
document.querySelectorAll("[data-i18n]").forEach(el => IT[el.dataset.i18n] ??= el.textContent);
const TITLES = { it: document.title, en: "Mail Smart, an email client" };

function setLang(lang) {
  const dict = lang === "en" ? EN : IT;
  document.documentElement.lang = lang;
  document.querySelectorAll("[data-i18n]").forEach(el => { const t = dict[el.dataset.i18n]; if (t) el.textContent = t; });
  document.title = TITLES[lang];
  const button = document.getElementById("lang");
  button.textContent = lang === "en" ? "IT" : "EN";
  button.setAttribute("aria-label", lang === "en" ? "Passa all'italiano" : "Switch to English");
  localStorage.setItem("ms-lang", lang);
}
