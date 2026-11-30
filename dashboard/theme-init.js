// Pre-paint theme bootstrap. Runs synchronously from <head> before the app
// bundle, so the first painted frame already has the right palette (no flash
// of light on a dark load, and vice versa).
//
// It must stay in lockstep with src/lib/theme.ts: same storage key
// ("bimdash-theme"), same rule — an explicit "light"/"dark" wins, anything
// else (including no stored value) follows the OS prefers-color-scheme.
// The CSP (style-src/script-src 'self') forbids inline scripts, which is why
// this is an external file.
(function () {
  try {
    var stored = localStorage.getItem("bimdash-theme");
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
