// Pre-paint theme bootstrap. Runs synchronously from <head> before the app
// bundle, so the first painted frame already has the right palette (no flash
// of light on a dark load, and vice versa).
//
// It must stay in lockstep with src/lib/theme.ts: same storage keys, same
// rule — an explicit "light"/"dark" wins, an explicit "system" follows the
// OS (authoritative — the fallback keys must not override it), and only when
// this key holds nothing does the next fallback apply.
//
// The keys, in order:
//   1. "bi-migrations-theme" — the shared preference key. This app's
//      ThemeMenu writes 'light' | 'dark' | 'system'; the marketing site's
//      toggle (bimigrations.com, same origin) now writes 'light'/'dark' to
//      the same key, so a choice made on either surface applies everywhere.
//   2. "bimdash-theme" — the pre-rebrand key, read as a fallback so a choice
//      made under the old name still applies after the rename.
//   3. "theme" — the key the marketing site used before the shared key;
//      kept for choices made before that migration.
// The CSP (style-src/script-src 'self') forbids inline scripts, which is why
// this is an external file.
(function () {
  try {
    var stored = localStorage.getItem("bi-migrations-theme");
    if (stored === "light" || stored === "dark") {
      // explicit choice — use it directly
    } else if (stored === "system") {
      stored = null; // explicit System: follow the OS below, skip the fallbacks
    } else {
      stored = localStorage.getItem("bimdash-theme");
      if (stored !== "light" && stored !== "dark") {
        stored = localStorage.getItem("theme");
      }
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
