// Tema chiaro/scuro del sito e colori dell'anteprima dell'app (stile Primer).
const APP = {
  light: { side:"#1F2328", sideCard:"#2D3239", sideText:"#F6F8FA", sideMuted:"#B7BDC5", bg:"#F6F8FA", surface:"#FFFFFF", text:"#1F2328", muted:"#59636E", divider:"#E1E6EB", accent:"#0969DA", onAccent:"#FFFFFF", action:"#1F883D", onAction:"#FFFFFF" },
  dark:  { side:"#010409", sideCard:"#151B23", sideText:"#F0F6FC", sideMuted:"#9198A1", bg:"#0D1117", surface:"#151B23", text:"#F0F6FC", muted:"#9198A1", divider:"#262C34", accent:"#4493F8", onAccent:"#0D1117", action:"#238636", onAction:"#FFFFFF" },
};

function paintApp() {
  const c = APP[document.documentElement.dataset.theme], el = document.getElementById("app");
  const map = { side:"--a-side", sideCard:"--a-side-card", sideText:"--a-side-text", sideMuted:"--a-side-muted", bg:"--a-bg", surface:"--a-surface", text:"--a-text", muted:"--a-muted", divider:"--a-divider", accent:"--a-accent", onAccent:"--a-on-accent", action:"--a-action", onAction:"--a-on-action" };
  for (const k in map) el.style.setProperty(map[k], c[k]);
}

function setTheme(theme) {
  document.documentElement.dataset.theme = theme;
  localStorage.setItem("ms-theme", theme);
  paintApp();
}
