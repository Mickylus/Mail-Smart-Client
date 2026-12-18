// Traduzioni: il testo italiano è quello scritto in index.html, qui c'è l'inglese.
const EN = {
  navFeatures: "Features", navPrivacy: "Privacy", navAi: "Local AI", navFaq: "FAQ", navDownload: "Download",
  heroTitle: "Your mail stays between you and your provider",
  heroLead: "Mail Smart is a free, open source email client for Windows. It works with Gmail, iCloud, Yahoo and any IMAP mailbox, including your company's. Your passwords stay on your computer.",
  ctaDownload: "Download for Windows", ctaMore: "See how it works",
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

  s1t: "It finds the appointments in your email",
  s1p: "An AI model running on your PC recognizes visits, meetings and deadlines. Every event shows the sentence it came from, and one click adds it to Google Calendar or another calendar.",
  s2t: "It knows who you're writing to",
  s2p: "Type two letters and the people you actually talk to show up, ranked by how often and how recently. Your contacts stay on your device.",
  s3t: "Drag it, and the email is where it belongs",
  s3p: "Create the categories you need and move one or more emails into them. Made a mistake? Undo it. Drop them on Trash to delete them.",
  s4t: "Read with nothing else around",
  s4p: "Double-click and the email fills the window: list, folders and toolbars disappear. You can also scale the whole interface, from 80% to 150%.",
  s5t: "Choose how much background you see",
  s5p: "Keep the Mist gradient or upload a photo of yours, then set how transparent the panels are. Try it here: the app window changes with it.",
  s5l: "Panel transparency",

  spdTitle: "An email with a 20 MB PDF opens right away",
  spdLead: "Mail Smart downloads the text and images first. Large attachments arrive only when you open or save them.",
  spd1: "Recently opened emails stay in memory, so reopening them is instant.",
  spd2: "New emails arrive in real time, without refreshing.",
  spdAfter: "Mail Smart, text and images", spdBefore: "Whole message",
  spdNote: "Simulation of the download alone, on a 40 Mbit/s line.", spdAgain: "Run again",

  prvTitle: "Every connection it makes, one by one",
  prvLead: "There is no Mail Smart server and no account to create. Passwords are kept in the Windows credential store, never in plain text. No ads, no tracking.",
  cPc: "Your PC", cAlways: "Always", cOff: "You can turn it off", cNever: "Never",
  c1t: "Your email provider", c1p: "The mail you read and send, over a direct connection.",
  c2t: "Sender logos", c2p: "Only the domain, never the address.",
  c3p: "Once a day, to look for new versions.",
  c4t: "Cloud AI", c4p: "The text of your email is never sent to anyone: the model runs on your computer.",

  restTitle: "And the everyday things",
  f1t: "Any mailbox", f1p: "Gmail, iCloud, Yahoo or your company domain. Type your address and it finds the servers for you.",
  f2t: "Multiple accounts", f2p: "Add as many as you like and switch between them from the sidebar.",
  f9t: "Notifications", f9p: "It tells you about new emails and the events it finds, across all accounts. One click opens the message.",
  f10t: "Always ready", f10p: "Close the window and it keeps running next to the clock. It can start with Windows, or quit completely.",
  f4t: "Sender logos", f4p: "Banks, shops and services are easy to spot at a glance.",
  f5t: "Light and dark theme", f5p: "Pick one or follow the system.",
  f6t: "Italian and English", f6p: "It follows the system language, or you choose.",
  f11t: "Updates", f11p: "When a new version is out, it offers it to you. Nothing installs without your consent.",

  aiTitle: "The AI is optional",
  aiLead: "It's off until you turn it on, and the rest of the app works without it. Choose whether to look for events as soon as an email arrives or only when you open it. Events already past are not suggested.",
  aiNext: "Coming next: summaries of long conversations and analysis of attached PDFs.",
  sp1t: "Model", sp1p: "1.2 GB, downloaded once. Remove it whenever you like.",
  sp2t: "Memory", sp2p: "About 2.5 GB free while it works. The app shows how much it uses.",
  sp3t: "Processor", sp3p: "With AVX2, which means most since 2013.",
  sp4t: "Battery", sp4p: "Without the charger, new emails wait, unless you decide otherwise.",

  faqTitle: "Frequently asked questions",
  q1: "Does it work with Gmail?", a1: "Yes. Gmail needs an \"app password\": turn on 2-Step Verification and create one at myaccount.google.com/apppasswords. The same goes for iCloud and Yahoo.",
  q2: "What about Outlook or Hotmail?", a2: "Not yet. Microsoft requires OAuth sign-in, which is coming in a future version.",
  q9: "Why does Windows warn me when I install it?", a9: "Mail Smart doesn't have a digital signature yet, so Windows doesn't recognize its author. You can usually continue with \"More info\", then \"Run anyway\". If Smart App Control is on, Windows blocks it instead: don't turn it off just for Mail Smart. To verify the file, compare it with SHA256SUMS.txt on the release page.",
  q7: "Can the AI get things wrong?", a7: "Yes. That's why every event shows the sentence from the email, and nothing reaches your calendar until you click.",
  q3: "How much does it cost?", a3: "Nothing. Mail Smart is free and its code is public, under the MIT license.",
  q5: "Is there a web version?", a5: "No. IMAP and SMTP need direct connections that browsers don't allow. Mail Smart is an app you install: Windows today, later Mac, Linux and phones.",

  dlTitle: "Download Mail Smart", dlLead: "Free, no sign-up. All you need is your email address.",
  dlWarn: "Windows may warn you: here's why.",
  dlSetup: "Download the installer", dlZip: "Portable version (.zip)", dlNotes: "Release notes and checksums",
  footer: "Made with Flutter.", footerRepo: "Source code on GitHub",
};

// Il testo italiano è quello già scritto nella pagina: lo salviamo per poter tornare indietro.
const IT = {};
document.querySelectorAll("[data-i18n]").forEach(el => IT[el.dataset.i18n] ??= el.textContent);
const TITLES = { it: document.title, en: "Mail Smart — fast, private email client" };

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
