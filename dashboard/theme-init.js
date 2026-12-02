// Pre-paint theme bootstrap. Runs synchronously from <head> before the app
// bundle, so the first painted frame already has the right palette (no flash
// of light on a dark load, and vice versa).
//
// It must stay in lockstep with src/lib/theme.ts: same storage keys, same
// rule — an explicit "light"/"dark" wins, anything else (including no stored
// value) follows the OS prefers-color-scheme.
//
// Two keys are honoured, in order:
//   1. "bi-migrations-theme" — this app's own switcher (ThemeMenu); the
//      pre-rebrand key "bimdash-theme" is read as a fallback so a choice
//      made under the old name still applies after the rename.
//   2. "theme" — the key the marketing site (bimigrations.com, same origin)
//      persists its switcher choice under. Reading it keeps the theme
//      continuous when a visitor goes site → dashboard: a dark choice on the
//      marketing site carries into the dashboard instead of resetting to the
//      OS default. The dashboard's own key always wins once the user picks
//      something in the app.
// The CSP (style-src/script-src 'self') forbids inline scripts, which is why
// this is an external file.
(function () {
  try {
    var stored = localStorage.getItem("bi-migrations-theme");
    if (stored !== "light" && stored !== "dark") {
      stored = localStorage.getItem("bimdash-theme");
    }
    if (stored !== "light" && stored !== "dark") {
      stored = localStorage.getItem("theme");
    }
    var dark =
      stored === "dark" ||
      (stored !== "light" &&
        window.matchMedia &&
        window.matchMedia("(prefers-color-scheme: dark)").matches);
    if (dark) document.documentElement.setAttribute("data-theme", "dark");
    // Keep the browser chrome (mobile address bar) on the app's resolved
    // theme — it may differ from the OS when the user picked manually.
    var meta = document.querySelector('meta[name="theme-color"]:not([media])');
    if (meta) meta.setAttribute("content", dark ? "#05070A" : "#F4F2EC");
  } catch (e) {
    /* storage unavailable — the CSS default (light) applies */
  }
})();
