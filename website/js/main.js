// Comportamento della pagina: scene della finestra, trasparenza, gara di download,
// tema, lingua e versione pubblicata. I testi sono in index.html e i18n.js.

// ---------- Impostazioni ----------
const REPO = "https://api.github.com/repos/Mickylus/Mail-Smart-Client/releases/latest";
const ARRIVAL = 900;                       // quando arriva l'email, all'apertura (ms)
const BEATS = {                            // quando scattano b1, b2, b3 in ogni scena (ms)
  arrive: [700],
  event: [500, 1300, 2900],
  compose: [700, 1000, 2500],
  sort: [900, 1200, 2300],
  full: [],
  glass: [],
};
const SPEED = 5;                           // 40 Mbit/s = 5 MB al secondo
const LANES = [0.5, 20];                   // MB scaricati: Mail Smart, messaggio intero

// ---------- Elementi ----------
const root = document.documentElement;
const app = document.getElementById("app");
const glass = document.getElementById("glass");
const still = matchMedia("(prefers-reduced-motion: reduce)");
const small = matchMedia("(max-width: 900px)");
const byId = id => document.getElementById(id);

// ---------- Tema e lingua ----------
byId("theme").addEventListener("click", () => {
  root.dataset.theme = root.dataset.theme === "dark" ? "light" : "dark";
  localStorage.setItem("ms-theme", root.dataset.theme);
});
byId("lang").addEventListener("click", () => showLang(root.lang === "en" ? "it" : "en"));
showLang(localStorage.getItem("ms-lang") || (navigator.language.toLowerCase().startsWith("it") ? "it" : "en"));
byId("year").textContent = new Date().getFullYear();

// ---------- Finestra dell'app ----------
new ResizeObserver(([e]) => app.style.setProperty("--zoom", e.contentRect.width / app.offsetWidth)).observe(app.parentElement);

let timers = [];
play("arrive");
setTimeout(() => { app.classList.add("arrived"); countUnread(); }, still.matches ? 0 : ARRIVAL);

// La scena è quella del testo che attraversa il centro (in basso, sugli schermi piccoli).
let watcher;
function watchSteps() {
  watcher?.disconnect();
  watcher = new IntersectionObserver(entries => {
    const step = entries.find(e => e.isIntersecting)?.target;
    if (step && step.dataset.scene !== app.dataset.scene) play(step.dataset.scene);
  }, { rootMargin: small.matches ? "-78% 0px -21% 0px" : "-50% 0px -49% 0px" });
  document.querySelectorAll(".step").forEach(s => watcher.observe(s));
}
small.addEventListener("change", watchSteps);
watchSteps();

glass.addEventListener("input", () => { glass.dataset.touched = "1"; showGlass(glass.value); });

// Il link "ecco perché" porta a una domanda chiusa: la si apre.
document.querySelector('a[href="#unsigned"]').addEventListener("click", () => byId("unsigned").open = true);

// ---------- Gara di download ----------
const race = byId("race");
let frame;
byId("again").addEventListener("click", runRace);
new IntersectionObserver(([e], o) => { if (e.isIntersecting) { o.disconnect(); runRace(); } }, { threshold: 0.6 }).observe(race);

// ---------- Versione pubblicata (se GitHub non risponde, la riga resta senza) ----------
fetch(REPO).then(r => r.ok ? r.json() : Promise.reject()).then(r => {
  const setup = r.assets.find(a => a.name.endsWith(".exe"));
  const size = setup ? `, ${Math.round(setup.size / 1e6)} MB` : "";
  byId("version").textContent = `${r.name || r.tag_name}${size}. `;
}).catch(() => {});

// ---------- Funzioni ----------
function showLang(lang) {
  setLang(lang);
  showDates(lang);
  countUnread();
  showAmounts(LANES);
}

/** Avvia una scena: la imposta, poi fa scattare i suoi tempi. */
function play(scene) {
  timers.forEach(clearTimeout);
  app.classList.remove("b1", "b2", "b3");
  app.dataset.scene = document.body.dataset.mood = scene;
  countUnread();
  timers = BEATS[scene].map((ms, i) => setTimeout(() => {
    if (scene === "sort" && i === 0) aimDrag();
    app.classList.add(`b${i + 1}`);
    countUnread();
  }, still.matches ? 0 : ms));
  if (scene === "glass" && !glass.dataset.touched) slideGlass(34, 62);
  else if (scene !== "glass") app.style.removeProperty("--alpha");
  else showGlass(glass.value);
}

/** Non lette: cambiano quando l'email arriva, viene aperta o spostata. */
function countUnread() {
  const scene = app.dataset.scene;
  const opened = scene !== "arrive" || app.classList.contains("b1");
  document.querySelector(".new").classList.toggle("unread", !opened);
  const moved = scene === "sort" && app.classList.contains("b3");
  const n = 3 + (app.classList.contains("arrived") && !opened ? 1 : 0) - (moved ? 1 : 0);
  document.querySelectorAll("[data-unread]").forEach(el => el.textContent = n);
}

/** Partenza e arrivo dell'email trascinata, misurati sulla finestra. */
function aimDrag() {
  const zoom = app.getBoundingClientRect().width / app.offsetWidth;
  const home = app.getBoundingClientRect();
  const at = (id, dx) => {
    const r = byId(id).getBoundingClientRect();
    return [(r.left - home.left) / zoom + dx, (r.top + r.height / 2 - home.top) / zoom - 14];
  };
  const [x0, y0] = at("drag", 60), [x1, y1] = at("drop", 70);
  for (const [k, v] of Object.entries({ x0, y0, x1, y1 })) app.style.setProperty(`--${k}`, `${v}px`);
}

function showGlass(value) {
  app.style.setProperty("--alpha", 1 - value / 100);
  byId("glass-out").textContent = `${Math.round(value)}%`;
}

/** Muove da solo lo slider la prima volta, per far vedere cosa fa. */
function slideGlass(from, to) {
  const start = performance.now(), length = still.matches ? 1 : 1400;
  requestAnimationFrame(function step(now) {
    if (glass.dataset.touched || app.dataset.scene !== "glass") return;
    const t = Math.min(1, Math.max(0, (now - start) / length));
    glass.value = from + (to - from) * (1 - (1 - t) ** 3);
    showGlass(glass.value);
    if (t < 1) requestAnimationFrame(step);
  });
}

/** I due download in tempo reale, alla stessa velocità. */
function runRace() {
  cancelAnimationFrame(frame);
  if (still.matches) return showAmounts(LANES);
  const start = performance.now();
  frame = requestAnimationFrame(function step(now) {
    const mb = Math.max(0, now - start) / 1000 * SPEED;
    showAmounts(LANES.map(total => Math.min(total, mb)));
    if (mb < Math.max(...LANES)) frame = requestAnimationFrame(step);
  });
}

function showAmounts(amounts) {
  byId("race").querySelectorAll(".lane").forEach((lane, i) => {
    lane.querySelector("b").textContent = `${amounts[i].toLocaleString(root.lang, { minimumFractionDigits: 1, maximumFractionDigits: 1 })} MB`;
    lane.querySelector(".track i").style.setProperty("--p", amounts[i] / LANES[i]);
  });
}

/** Date dell'anteprima: sempre vicine a oggi, così l'evento non è mai passato. */
function showDates(lang) {
  const day = n => { const d = new Date(); d.setDate(d.getDate() + n); return d; };
  const show = (d, options) => d.toLocaleDateString(lang, options);
  document.querySelectorAll("[data-ago]").forEach(el =>
    el.textContent = show(day(-el.dataset.ago), { day: "numeric", month: "short" }));
  const toThursday = (4 - new Date().getDay() + 7) % 7;
  const event = day(toThursday < 2 ? toThursday + 7 : toThursday);
  document.querySelector('[data-date="short"]').textContent =
    `${show(event, { weekday: "short", day: "numeric", month: "short" })}, 15:30`;
  document.querySelector('[data-date="long"]').textContent =
    `${show(event, { weekday: "long", day: "numeric", month: "long" })} ${lang === "en" ? "at" : "alle"} 15:30`;
}
