// Avvio della pagina: pulsanti, preferenze salvate, ultimo commit.
document.getElementById("theme").addEventListener("click", () =>
  setTheme(document.documentElement.dataset.theme === "dark" ? "light" : "dark"));
document.getElementById("lang").addEventListener("click", () =>
  setLang(document.documentElement.lang === "en" ? "it" : "en"));

// Avvio: preferenze salvate, altrimenti quelle del sistema.
setTheme(localStorage.getItem("ms-theme") || (matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light"));
setLang(localStorage.getItem("ms-lang") || (navigator.language.toLowerCase().startsWith("it") ? "it" : "en"));
document.getElementById("year").textContent = new Date().getFullYear();

// Il badge "Nuovo" punta all'ultimo commit su main. Se l'API di GitHub non risponde
// (offline, limite di richieste), resta il link alla lista dei commit.
fetch("https://api.github.com/repos/Mickylus/Mail-Smart-Client/commits/main")
  .then(r => r.ok ? r.json() : Promise.reject())
  .then(c => {
    const pill = document.getElementById("latest-commit");
    pill.href = c.html_url;
    pill.title = c.commit.message.split("\n")[0];
  })
  .catch(() => {});
