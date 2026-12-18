// Traduzioni: il testo italiano è quello scritto in index.html, qui c'è l'inglese.
const EN = {
  navFeatures: "Features", navPrivacy: "Privacy", navAi: "Local AI", navFaq: "FAQ", navDownload: "Download",
  pillNew: "New", pillText: "see the latest commit",
  heroTitle: "Smarter email, <em>zero cloud</em>.",
  heroLead: "A fast, private email client. It works with Gmail, iCloud, Yahoo and any IMAP mailbox, including your company's. Your passwords stay on your computer.",
  ctaDownload: "Download for free", ctaMore: "See the features",
  platformsNow: "Available for Windows", platformsSoon: "coming soon to macOS, Linux, Android and iOS",
  mCompose: "Compose", mInbox: "Inbox", mStarred: "Starred", mSent: "Sent", mDrafts: "Drafts",
  mCategories: "Categories", mWork: "Work", mTravel: "Travel", mEvents: "Detected events",
  mSearch: "Search mail…", mAll: "All", mUnread: "Unread", mWithEvents: "With events",
  m1: "Project draft and next steps", m2: "Weekend photos attached", m3n: "Design Studio", m3: "Updated quote (PDF)",
  m4: "Meeting moved to Thursday", m5: "Re: tickets to Lisbon", mYesterday: "Yesterday", mMon: "Mon", mSun: "Sun",
  mReply: "Reply", mForward: "Forward", mArchive: "Archive", mDelete: "Delete", mTo: "To:",
  featKicker: "Features", featTitle: "Everything you need. Nothing more.",
  featLead: "Mail Smart does the everyday things well: reading, replying, finding and tidying up.",
  f1t: "Any mailbox", f1p: "Gmail, iCloud, Yahoo or your company domain. Type your address and it finds the servers for you.",
  f2t: "Suggested recipients", f2p: "Start typing and the people you actually talk to show up, ranked by how often and how recently.",
  f3t: "Categories", f3p: "Create, rename and delete your own folders. \"Move to\" sends an email where it belongs, even into a brand-new category.",
  f4t: "Sender logos", f4p: "See who's writing at a glance: banks, shops and services show their logo. You can turn it off.",
  f5t: "Light and dark theme", f5p: "A clean, crisp look with a light and a dark theme. Pick one or follow your system.",
  f6t: "English and Italian", f6p: "The interface follows your system language, or you can pick one in Settings.",
  f7t: "Your background", f7p: "The soft colors of Mist or a photo of yours. A slider sets how transparent the panels are.",
  f8t: "Drag and undo", f8p: "Drag one or more emails onto a folder to move them, or onto Trash to delete them. If you slip, you can undo it.",
  f9t: "Notifications", f9p: "It lets you know about new emails and detected events, in every account. One click opens the message.",
  f10t: "Always ready", f10p: "Close the window and it keeps running next to the clock. It can start with Windows, or quit completely: your choice.",
  f11t: "Easy updates", f11p: "When a new version is out, it offers to update. Nothing is installed without your consent.",
  f12t: "Distraction-free reading", f12p: "Double-click an email and it fills the window, with no list or bars. You can also make the whole interface bigger or smaller.",
  spdKicker: "Speed", spdTitle: "Open an email with a 20 MB PDF. Instantly.",
  spdLead: "Mail Smart downloads the text and images first. Large attachments arrive only when you open or save them.",
  spd1: "Recently opened emails stay in memory, so reopening them is instant.",
  spd2: "New mail arrives in real time, no refresh needed.",
  spd3: "Image thumbnails are lightweight and don't slow the list down.",
  spd4: "Columns resize smoothly, even with a long email open.",
  spdBefore: "Downloading the whole message", spdAfter: "Mail Smart: text and inline images", spdNote: "Example: an email with a 20 MB PDF attachment.",
  prvKicker: "Privacy", prvTitle: "Your mail only talks to your provider.",
  prvLead: "No middleman server, no Mail Smart account. The app connects straight to your mailbox.",
  prv1: "Passwords live in the system keychain, never in plain text.",
  prv2: "Contacts and settings stay on your device.",
  prv3: "Logos only send the sender's domain, never the address. And you can switch them off.",
  prv4: "No ads, no tracking.",
  prv5: "AI runs on your computer: the text of your emails isn't sent to anyone.",
  prv6: "To look for new versions, the app contacts GitHub once a day. You can turn this off.",
  aiKicker: "New", aiTitle: "Artificial intelligence, on your computer",
  aiLead: "Mail Smart finds appointments and deadlines in your emails with a model that runs on your PC. You turn it on in Settings: the model downloads once (1.2 GB) and you can remove it whenever you like.",
  ai1t: "Detected events", ai1p: "Check-ups, meetings, bills: every event shows the sentence it came from. Add it to Google Calendar or another calendar in one click. You choose whether to look for them as soon as an email arrives or only when you open it. Events that are already over aren't suggested.",
  ai2t: "PDF analysis", ai2p: "The gist of attached quotes, invoices and contracts.",
  ai3t: "Summaries", ai3p: "Long conversations in a few lines.",
  faqKicker: "Questions", faqTitle: "Frequently asked questions",
  q1: "Does it work with Gmail?", a1: "Yes. Gmail needs an \"app password\": turn on 2-Step Verification and create one at myaccount.google.com/apppasswords. The same goes for iCloud and Yahoo.",
  q2: "What about Outlook or Hotmail?", a2: "Not yet. Microsoft requires OAuth sign-in, which is coming in a future version.",
  q6: "What do I need to use the AI?", a6: "Windows, a processor with AVX2 (most since 2013), 1.2 GB of disk space and about 2.5 GB of free memory. It's off until you turn it on, and the rest of the app works without it. The bottom of the sidebar shows how much RAM it's using.",
  q7: "Can the AI get things wrong?", a7: "Yes. That's why every event shows the sentence from the email, and nothing reaches your calendar until you click.",
  q8: "Does the AI drain the battery?", a8: "Usually not: on battery, new emails wait for the charger. If you want them analyzed anyway, turn it on in Settings.",
  q3: "How much does it cost?", a3: "Mail Smart is free.",
  q4: "Can I use more than one account?", a4: "Yes. Add as many accounts as you like and switch between them from the sidebar.",
  q5: "Is there a web version?", a5: "No. IMAP and SMTP need direct connections that browsers don't allow. Mail Smart is an app you install: Windows today, Mac, Linux and phones soon.",
  dlTitle: "Try Mail Smart", dlLead: "Free, no sign-up. All you need is your email address.",
  dlWindows: "Download for Windows", dlSoon: "Coming soon:",
  footer: "Made with Flutter. Your email stays yours.",
  footerRepo: "Source code on GitHub",
};

// Il testo italiano è quello già scritto nella pagina: lo salviamo per poter tornare indietro.
const IT = {};
document.querySelectorAll("[data-i18n]").forEach(el => IT[el.dataset.i18n] ??= el.textContent);
document.querySelectorAll("[data-i18n-html]").forEach(el => IT[el.dataset.i18nHtml] ??= el.innerHTML);
const TITLES = { it: document.title, en: "Mail Smart — fast, private email client" };

function setLang(lang) {
  const dict = lang === "en" ? EN : IT;
  document.documentElement.lang = lang;
  document.querySelectorAll("[data-i18n]").forEach(el => { const t = dict[el.dataset.i18n]; if (t) el.textContent = t; });
  document.querySelectorAll("[data-i18n-html]").forEach(el => { const t = dict[el.dataset.i18nHtml]; if (t) el.innerHTML = t; });
  document.title = TITLES[lang];
  document.getElementById("lang").textContent = lang === "en" ? "IT" : "EN";
  localStorage.setItem("ms-lang", lang);
}
