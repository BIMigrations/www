(function () {
  'use strict';

  var root = document.documentElement;
  var mqMobile = window.matchMedia('(max-width: 760px)');
  var mqReduce = window.matchMedia('(prefers-reduced-motion: reduce)');
  var THEME_COLORS = { light: '#F1EEE6', dark: '#05070A' };

  function onChange(mq, fn) {
    if (mq.addEventListener) mq.addEventListener('change', fn); else if (mq.addListener) mq.addListener(fn);
  }

  /* ---------- Theme ---------- */
  var mqDark = window.matchMedia('(prefers-color-scheme: dark)');
  // Shared preference key with the dashboard app (same origin, /dashboard/):
  // 'light' | 'dark' | 'system'. The site toggle writes an explicit
  // 'light'/'dark' so the dashboard follows the site's choice; 'system' is the
  // dashboard's "follow the OS" choice and counts here as auto (no explicit
  // choice). The old site-only key ('theme') is kept in sync as a fallback
  // for choices made before the shared key existed.
  var THEME_KEY = 'bi-migrations-theme';
  var THEME_LEGACY_KEY = 'theme';
  var THEME_LABELS = { auto: 'auto (follows system)', light: 'light', dark: 'dark' };
  function systemTheme() { return mqDark.matches ? 'dark' : 'light'; }
  function currentTheme() { return root.getAttribute('data-theme') || 'light'; }
  function savedTheme() {
    try {
      var t = localStorage.getItem(THEME_KEY);
      if (t !== 'light' && t !== 'dark') {
        var legacy = localStorage.getItem(THEME_LEGACY_KEY);
        if (legacy === 'light' || legacy === 'dark') t = legacy;
      }
      return t === 'light' || t === 'dark' ? t : null;
    } catch (e) { return null; }
  }
  function syncThemeUI() {
    var t = currentTheme();
    var mode = savedTheme() || 'auto';
    // Expose the mode (auto/light/dark) separately from the resolved theme so
    // CSS can show the auto icon while data-theme holds the resolved value.
    root.setAttribute('data-theme-mode', mode);
    var btn = document.getElementById('theme-btn');
    if (btn) {
      // Full three-state cycle: auto -> light -> dark -> auto -> ...
      var next = mode === 'auto' ? 'light' : mode === 'light' ? 'dark' : 'auto';
      btn.setAttribute('aria-label', 'Theme: ' + THEME_LABELS[mode] + '. Switch to ' + next);
      btn.setAttribute('title', 'Theme: ' + THEME_LABELS[mode] + '. Switch to ' + next);
    }
    document.querySelectorAll('[data-set-theme]').forEach(function (b) {
      b.setAttribute('aria-pressed', String(b.getAttribute('data-set-theme') === mode));
    });
    var meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.setAttribute('content', THEME_COLORS[mode === 'auto' ? systemTheme() : t] || THEME_COLORS.light);
  }
  function applyTheme(t) {
    root.setAttribute('data-theme', t);
    root.setAttribute('data-theme-mode', t);
    syncThemeUI();
  }
  function setTheme(mode) {
    // Any of the three modes can be set; the choice is persisted to the
    // shared key the dashboard reads ('system' = auto there), plus the
    // legacy site key for cached pages.
    if (mode !== 'light' && mode !== 'dark' && mode !== 'auto') return;
    try {
      localStorage.setItem(THEME_KEY, mode === 'auto' ? 'system' : mode);
      localStorage.setItem(THEME_LEGACY_KEY, mode === 'auto' ? 'system' : mode);
    } catch (e) {}
    if (mode === 'auto') {
      // Auto: clear the explicit theme so CSS media queries follow the system.
      root.removeAttribute('data-theme');
      root.setAttribute('data-theme-mode', 'auto');
    } else {
      applyTheme(mode);
    }
    syncThemeUI();
  }
  // Full three-state cycle: auto -> light -> dark -> auto -> ...
  window.BIToggleTheme = function () {
    var mode = savedTheme() || 'auto';
    setTheme(mode === 'auto' ? 'light' : mode === 'light' ? 'dark' : 'auto');
  };

  function wireThemeSwitch() {
    var btn = document.getElementById('theme-btn');
    if (btn) btn.addEventListener('click', function () { window.BIToggleTheme(); });
    document.querySelectorAll('[data-set-theme]').forEach(function (b) {
      b.addEventListener('click', function () { setTheme(b.getAttribute('data-set-theme')); });
    });
    // In auto mode the CSS media query handles the theme; just keep the
    // browser UI color in sync when the system preference changes.
    onChange(mqDark, function () {
      if (savedTheme()) return;
      var meta = document.querySelector('meta[name="theme-color"]');
      if (meta) meta.setAttribute('content', THEME_COLORS[systemTheme()] || THEME_COLORS.light);
    });
  }

  /* ---------- Sign up / sign in split button ---------- */
  function wireAuthMenu() {
    var wrap = document.getElementById('nav-split');
    var toggle = document.getElementById('auth-toggle');
    var menu = document.getElementById('auth-menu');
    if (!wrap || !toggle || !menu) return;
    function set(open, focusFirst) {
      menu.hidden = !open;
      toggle.setAttribute('aria-expanded', String(open));
      if (open && focusFirst) { var first = menu.querySelector('[role="menuitem"]'); if (first) first.focus(); }
    }
    toggle.addEventListener('click', function () { set(menu.hidden); });
    toggle.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowDown') { e.preventDefault(); set(true, true); }
    });
    document.addEventListener('click', function (e) { if (!menu.hidden && !wrap.contains(e.target)) set(false); });
    wrap.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && !menu.hidden) { set(false); toggle.focus(); }
    });
    wrap.addEventListener('focusout', function (e) {
      if (!menu.hidden && e.relatedTarget && !wrap.contains(e.relatedTarget)) set(false);
    });
  }

  /* ---------- Mobile menu ---------- */
  function wireMenu() {
    var btn = document.querySelector('.menu-btn');
    var menu = document.getElementById('menu');
    if (!btn || !menu) return;
    function set(open) {
      root.classList.toggle('menu-open', open);
      btn.setAttribute('aria-expanded', String(open));
      btn.setAttribute('aria-label', open ? 'Close menu' : 'Open menu');
      menu.setAttribute('aria-hidden', String(!open));
      if ('inert' in menu) menu.inert = !open;
      document.dispatchEvent(new CustomEvent('bi:menu', { detail: open }));
    }
    set(false);
    btn.addEventListener('click', function () { set(!root.classList.contains('menu-open')); });
    menu.addEventListener('click', function (e) { if (e.target.closest('a')) set(false); });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape') set(false); });
    onChange(window.matchMedia('(min-width: 1001px)'), function (e) { if (e.matches) set(false); });
  }

  /* ---------- Seeded PRNG (stable decorative grids) ---------- */
  function rnd(seed) { var s = seed * 9301 + 49297; return ((s % 233280) / 233280); }

  function fill(id, styles) {
    var host = document.getElementById(id);
    if (!host) return;
    var frag = document.createDocumentFragment();
    styles.forEach(function (s) {
      var d = document.createElement('div');
      d.setAttribute('style', s);
      frag.appendChild(d);
    });
    host.appendChild(frag);
  }

  function buildGrids() {
    var chaos = [];
    for (var i = 0; i < 48; i++) {
      var a = rnd(i * 3 + 2), b = rnd(i * 5 + 4), c = rnd(i * 11 + 6);
      var span = a > 0.8 ? 2 : 1, rows = b > 0.85 ? 2 : 1;
      var tone = c > 0.55 ? 'var(--amber)' : c > 0.25 ? 'var(--ink2)' : 'var(--muted)';
      chaos.push('grid-column:span ' + span + ';grid-row:span ' + rows +
        ';border:1px solid ' + tone + ';border-radius:' + (a > 0.5 ? 3 : 8) + 'px' +
        ';opacity:' + (0.35 + b * 0.6) +
        ';transform:rotate(' + ((c - 0.5) * 9) + 'deg) translate(' + ((a - 0.5) * 8) + 'px,' + ((b - 0.5) * 8) + 'px)' +
        ';background:' + (c > 0.75 ? 'color-mix(in srgb,var(--amber) 22%,transparent)' : 'transparent'));
    }
    fill('chaos-grid', chaos);

    var order = [];
    for (var j = 0; j < 48; j++) {
      var k = j % 12, filled = (j % 7 === 0) || (j % 11 === 3);
      order.push('border:1px solid var(--teal);border-radius:4px;opacity:' + (0.35 + (k / 12) * 0.6) +
        ';background:' + (filled ? 'var(--teal)' : 'color-mix(in srgb,var(--teal) 10%,transparent)'));
    }
    fill('order-grid', order);

    var artScan = [];
    for (var m = 0; m < 32; m++) {
      var hot = [3, 9, 14, 20, 27].indexOf(m) !== -1, warm = [5, 11, 22].indexOf(m) !== -1;
      var size = hot ? 14 : warm ? 10 : 6;
      artScan.push('width:' + size + 'px;height:' + size + 'px;border-radius:999px;background:' +
        (hot ? 'var(--amber)' : warm ? 'var(--ink)' : 'var(--line2)'));
    }
    fill('art-scan', artScan);

    var artGen = [];
    for (var n = 0; n < 18; n++) {
      var f = [0, 1, 6, 8, 13, 15, 16].indexOf(n) !== -1;
      artGen.push('border-radius:5px;background:' + (f ? 'var(--teal)' : 'transparent') +
        ';border:1.5px solid var(--teal);opacity:' + (f ? 0.95 : 0.55));
    }
    fill('art-gen', artGen);
  }

  /* ---------- Platform marquee ---------- */
  function buildMarquee() {
    var host = document.getElementById('marquee');
    if (!host || host.children.length) return; // already rendered in the page
    var names = ['Domo', 'Qlik Sense', 'Tableau', 'Looker', 'MicroStrategy', 'Cognos', 'QlikView', 'Power BI', 'Sigma', 'Superset'];
    var track = document.createElement('div');
    track.className = 'marquee-track';
    names.concat(names).forEach(function (name, i) {
      var item = document.createElement('span');
      item.className = 'marquee-item';
      if (i >= names.length) item.setAttribute('aria-hidden', 'true');
      item.textContent = name;
      var arrow = document.createElement('span');
      arrow.setAttribute('aria-hidden', 'true');
      arrow.textContent = '→';
      item.appendChild(arrow);
      track.appendChild(item);
    });
    host.appendChild(track);
  }

  /* ---------- Before / after compare ---------- */
  function wireCompare() {
    var box = document.getElementById('compare');
    var range = document.getElementById('split-range');
    var after = document.getElementById('after-clip');
    var divider = document.getElementById('divider');
    if (!box || !range || !after || !divider) return;

    var touched = false, sweepRaf = 0;
    function apply(s) {
      s = Math.max(0, Math.min(100, s));
      after.style.clipPath = 'inset(0 0 0 ' + s + '%)';
      divider.style.left = s + '%';
      range.value = s;
    }
    function fromX(x) { var r = box.getBoundingClientRect(); apply((x - r.left) / r.width * 100); }
    function touch() {
      if (touched) return;
      touched = true;
      box.classList.add('is-touched');
      cancelAnimationFrame(sweepRaf);
    }

    // Mouse drags immediately; touch waits for a clearly horizontal gesture so
    // vertical page scrolling through the box never nudges the divider.
    var drag = null;
    box.addEventListener('pointerdown', function (e) {
      if (e.button > 0) return;
      drag = { id: e.pointerId, x: e.clientX, y: e.clientY, active: e.pointerType === 'mouse' };
      if (drag.active) { touch(); fromX(e.clientX); try { box.setPointerCapture(e.pointerId); } catch (_) {} }
    });
    box.addEventListener('pointermove', function (e) {
      if (!drag || drag.id !== e.pointerId) return;
      if (!drag.active) {
        var dx = Math.abs(e.clientX - drag.x), dy = Math.abs(e.clientY - drag.y);
        if (dx > 6 && dx > dy) { drag.active = true; touch(); try { box.setPointerCapture(e.pointerId); } catch (_) {} }
        else return;
      }
      fromX(e.clientX);
    });
    box.addEventListener('pointerup', function (e) {
      if (drag && !drag.active && e.pointerType !== 'mouse') { touch(); fromX(e.clientX); } // tap to position
      drag = null;
    });
    box.addEventListener('pointercancel', function () { drag = null; });
    range.addEventListener('input', function (e) { touch(); apply(+e.target.value); });
    apply(50);

    // On phones, sweep once when the box scrolls into view to show it's interactive.
    function sweep() {
      var start = performance.now(), dur = 2400, keys = [50, 18, 82, 50];
      function frame(now) {
        if (touched) return;
        var p = Math.min(1, (now - start) / dur), seg = p * 3, i = Math.min(2, Math.floor(seg)), k = seg - i;
        var e = k * k * (3 - 2 * k);
        apply(keys[i] + (keys[i + 1] - keys[i]) * e);
        if (p < 1) sweepRaf = requestAnimationFrame(frame);
      }
      sweepRaf = requestAnimationFrame(frame);
    }
    if ('IntersectionObserver' in window) {
      var io = new IntersectionObserver(function (entries) {
        entries.forEach(function (en) {
          if (en.isIntersecting && !touched && mqMobile.matches && !mqReduce.matches) { io.disconnect(); sweep(); }
        });
      }, { threshold: 0.6 });
      io.observe(box);
    }
  }

  /* ---------- Manifesto swipe cards (mobile) ---------- */
  function wirePillars() {
    var track = document.getElementById('pillars');
    var dots = Array.prototype.slice.call(document.querySelectorAll('.pillar-dots button'));
    if (!track || !dots.length) return;
    var cards = Array.prototype.slice.call(track.querySelectorAll('.pillar'));
    function update() {
      var best = 0;
      if (track.scrollLeft + track.clientWidth >= track.scrollWidth - 4) best = cards.length - 1;
      else {
        var bd = Infinity;
        cards.forEach(function (c, i) { var d = Math.abs(c.offsetLeft - track.scrollLeft - 20); if (d < bd) { bd = d; best = i; } });
      }
      dots.forEach(function (d, i) { d.classList.toggle('is-active', i === best); });
    }
    var ticking = false;
    track.addEventListener('scroll', function () {
      if (ticking) return;
      ticking = true;
      requestAnimationFrame(function () { ticking = false; update(); });
    }, { passive: true });
    dots.forEach(function (d, i) {
      d.addEventListener('click', function () { track.scrollTo({ left: cards[i].offsetLeft - 20, behavior: 'smooth' }); });
    });
    update();
  }

  /* ---------- Floating scan dock (mobile) ---------- */
  function wireDock() {
    var dock = document.getElementById('dock');
    if (!dock || !('IntersectionObserver' in window)) return;
    // Hidden while the hero CTAs, the scan form or the footer are on screen, or the menu is open.
    var state = { ctas: true, scan: false, foot: false, menu: false, uspv: false, uspa: false };
    var targets = [
      [document.querySelector('.hero-ctas'), 'ctas'],
      [document.getElementById('scan'), 'scan'],
      [document.querySelector('.site-footer'), 'foot'],
      [document.querySelector('.usp-frame'), 'uspv'],
      [document.querySelector('.usp-actions'), 'uspa']
    ];
    function render() {
      var show = !state.ctas && !state.scan && !state.foot && !state.menu && !state.uspv && !state.uspa;
      dock.classList.toggle('is-visible', show);
      dock.setAttribute('aria-hidden', String(!show));
      dock.tabIndex = show ? 0 : -1;
    }
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) {
        targets.forEach(function (t) { if (t[0] === en.target) state[t[1]] = en.isIntersecting; });
      });
      render();
    });
    targets.forEach(function (t) { if (t[0]) io.observe(t[0]); });
    document.addEventListener('bi:menu', function (e) { state.menu = e.detail; render(); });
  }

  /* ---------- Hero particle field ----------
     Desktop: particles stream left→right into the target on the right.
     Mobile:  particles rain top→bottom and converge into the teal "Anywhere" dot. */
  function startField() {
    var c = document.getElementById('hero-field');
    if (!c || !c.getContext) return;
    var hero = c.parentElement;
    var ctx = c.getContext('2d');
    var P = [];
    for (var i = 0; i < 320; i++) {
      P.push({
        t: rnd(i * 7 + 1), lane: rnd(i * 13 + 3), speed: 0.0009 + rnd(i * 17 + 5) * 0.0016,
        w: 3 + rnd(i * 19 + 7) * 9, h: 3 + rnd(i * 23 + 9) * 5, wob: rnd(i * 29 + 11) * Math.PI * 2
      });
    }
    var W = 0, H = 0, tx = 0, ty = 0, mobile = mqMobile.matches;

    function measure() {
      var r = c.getBoundingClientRect();
      var dpr = Math.min(2, window.devicePixelRatio || 1);
      W = r.width; H = r.height; c.width = W * dpr; c.height = H * dpr; ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      mobile = mqMobile.matches;
      // The green target: the ringed dot on desktop, the "Anywhere" dot on mobile
      var dot = hero.querySelector(mobile ? '.hero-kicker .dot-teal' : '.hero-target');
      if (dot) {
        // offset* ignores entrance transforms, so the target is stable mid-animation
        var x = dot.offsetWidth / 2, y = dot.offsetHeight / 2, el = dot;
        while (el && el !== hero) { x += el.offsetLeft; y += el.offsetTop; el = el.offsetParent; }
        tx = x; ty = y;
      } else { tx = W * 0.9; ty = H * 0.42; }
      if (mobile) {
        hero.style.setProperty('--tx', tx + 'px');
        hero.style.setProperty('--ty', ty + 'px');
      }
    }

    var SPEED = 0.5;   // relative to the original design's pace
    var FADE = 0.05;   // how long (in t) a card lingers in the target before respawning
    function respawn(p, rate) {
      p.t += p.speed * rate;
      if (p.t > 1 + FADE) { p.t = -0.08; p.lane = Math.random(); }
    }
    function fadeIn(t, pt) {
      var a = 0.25 + 0.65 * (1 - Math.abs(0.5 - t) * 1.2);
      return pt > 1 ? a * Math.max(0, 1 - (pt - 1) / FADE) : a;
    }

    var mouse = { x: -1e4, y: -1e4 };
    hero.addEventListener('pointermove', function (e) {
      var r = c.getBoundingClientRect(); mouse.x = e.clientX - r.left; mouse.y = e.clientY - r.top;
    });
    hero.addEventListener('pointerleave', function () { mouse.x = -1e4; });

    function hex(v) { return getComputedStyle(root).getPropertyValue(v).trim(); }
    function toRGB(h) { var m = h.replace('#', ''); return [0, 2, 4].map(function (k) { return parseInt(m.slice(k, k + 2), 16); }); }
    var amber = toRGB(hex('--amber')), teal = toRGB(hex('--teal')), tick = 0;

    function drawHorizontal(now, advance) {
      var spreadIn = H * 0.36;
      for (var idx = 0; idx < P.length; idx++) {
        var p = P[idx];
        if (advance) respawn(p, SPEED);
        var t = Math.min(1, Math.max(0, p.t));
        var e = t * t * (3 - 2 * t);
        var k = 1 - e; // spread, wobble and pointer push all vanish at the target, so every card lands dead center
        var x = -40 + t * (tx + 40);
        var y = ty + (p.lane - 0.5) * 2 * spreadIn * k;
        y += Math.sin(now * 0.0012 + p.wob + x * 0.01) * 10 * k;
        var dx = x - mouse.x, dy = y - mouse.y, d2 = dx * dx + dy * dy;
        if (d2 < 22000) { y += (dy / Math.sqrt(d2 + 1)) * (1 - d2 / 22000) * 34 * k; }
        paint(x, y, p.w * (1 - e * 0.55), p.h * (1 - e * 0.4), k * (p.lane - 0.5) * 0.9, e, fadeIn(t, p.t));
      }
      // faint lanes converging on the target
      ctx.strokeStyle = 'rgba(' + teal[0] + ',' + teal[1] + ',' + teal[2] + ',0.08)'; ctx.lineWidth = 1;
      for (var li = 0; li < 6; li++) {
        ctx.beginPath(); ctx.moveTo(tx - W * 0.35, ty + (li - 2.5) * H * 0.05); ctx.lineTo(tx, ty); ctx.stroke();
      }
    }

    function drawVertical(now, advance) {
      var spreadIn = W * 0.62;
      for (var idx = 0; idx < 200; idx++) {
        var p = P[idx];
        if (advance) respawn(p, 1.6 * SPEED);
        var t = Math.min(1, Math.max(0, p.t));
        var e = t * t * (3 - 2 * t);
        var k = 1 - e;
        var y = -40 + t * (ty + 40);
        var cx = W * 0.5 + (tx - W * 0.5) * e; // enter centered, sweep diagonally into the target
        var x = cx + (p.lane - 0.5) * 2 * spreadIn * k;
        x += Math.sin(now * 0.0012 + p.wob + y * 0.01) * 8 * k;
        var dx = x - mouse.x, dy = y - mouse.y, d2 = dx * dx + dy * dy;
        if (d2 < 16000) { x += (dx / Math.sqrt(d2 + 1)) * (1 - d2 / 16000) * 30 * k; }
        paint(x, y, p.w * 0.85 * (1 - e * 0.55), p.h * 0.85 * (1 - e * 0.4), Math.PI / 2 + k * (p.lane - 0.5) * 0.9, e, fadeIn(t, p.t));
      }
      // funnel hairlines + halo around the target dot
      ctx.strokeStyle = 'rgba(' + teal[0] + ',' + teal[1] + ',' + teal[2] + ',0.12)'; ctx.lineWidth = 1;
      var hx = W * 0.5 + (tx - W * 0.5) * 0.4;
      for (var li = 0; li < 6; li++) {
        ctx.beginPath(); ctx.moveTo(hx + (li - 2.5) * 26, ty * 0.42); ctx.lineTo(tx, ty); ctx.stroke();
      }
      ctx.fillStyle = 'rgba(' + teal[0] + ',' + teal[1] + ',' + teal[2] + ',0.07)';
      ctx.beginPath(); ctx.arc(tx, ty, 34, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = 'rgba(' + teal[0] + ',' + teal[1] + ',' + teal[2] + ',0.16)';
      ctx.beginPath(); ctx.arc(tx, ty, 19, 0, Math.PI * 2); ctx.fill();
    }

    function paint(x, y, w, h, rot, e, alpha) {
      var r = Math.round(amber[0] + (teal[0] - amber[0]) * e);
      var g = Math.round(amber[1] + (teal[1] - amber[1]) * e);
      var b = Math.round(amber[2] + (teal[2] - amber[2]) * e);
      ctx.fillStyle = 'rgba(' + r + ',' + g + ',' + b + ',' + alpha + ')';
      ctx.save(); ctx.translate(x, y); ctx.rotate(rot); ctx.fillRect(-w / 2, -h / 2, w, h); ctx.restore();
    }

    function render(now, advance) {
      if ((tick++ & 63) === 0) { amber = toRGB(hex('--amber')); teal = toRGB(hex('--teal')); if (mobile) measure(); }
      ctx.clearRect(0, 0, W, H);
      if (mobile) drawVertical(now, advance); else drawHorizontal(now, advance);
    }

    // Only animate while the hero is on screen; draw a single still frame for reduced motion.
    var visible = true, running = false;
    function loop(now) {
      if (!visible || mqReduce.matches) { running = false; return; }
      render(now, true);
      requestAnimationFrame(loop);
    }
    function kick() {
      if (mqReduce.matches) { render(0, false); return; }
      if (visible && !running) { running = true; requestAnimationFrame(loop); }
    }

    measure();
    if (window.ResizeObserver) new ResizeObserver(function () { measure(); if (mqReduce.matches) render(0, false); }).observe(c);
    else window.addEventListener('resize', measure);
    if (document.fonts && document.fonts.ready) document.fonts.ready.then(measure);
    onChange(mqMobile, measure);
    onChange(mqReduce, kick);
    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (entries) { visible = entries[0].isIntersecting; kick(); }).observe(hero);
    }
    kick();
  }

  /* ---------- Sub-page "On this page" list ---------- */
  function buildToc() {
    var toc = document.querySelector('.toc');
    var list = toc && toc.querySelector('.toc-list');
    if (!list) return;
    var heads = Array.prototype.slice.call(document.querySelectorAll('.prose > h2[id]'));
    if (heads.length < 2) return;
    var links = heads.map(function (h) {
      var li = document.createElement('li');
      var a = document.createElement('a');
      a.href = '#' + h.id;
      a.textContent = h.textContent;
      li.appendChild(a);
      list.appendChild(li);
      return a;
    });
    toc.hidden = false;
    if (!('IntersectionObserver' in window)) return;
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) {
        if (!en.isIntersecting) return;
        var i = heads.indexOf(en.target);
        links.forEach(function (l, j) { l.classList.toggle('is-active', j === i); });
      });
    }, { rootMargin: '-15% 0px -70% 0px' });
    heads.forEach(function (h) { io.observe(h); });
  }

  /* ---------- Contact form: preselect topic from ?interest= ---------- */
  function prefillContact() {
    var select = document.getElementById('contact-interest');
    if (!select || !window.URLSearchParams) return;
    var want = new URLSearchParams(window.location.search).get('interest');
    if (!want) return;
    var opt = select.querySelector('option[data-key="' + want.replace(/[^a-z]/gi, '') + '"]');
    if (opt) select.value = opt.value;
  }

  /* ---------- Contact + estate scan forms ----------
     Posts JSON to the contact function, which validates, filters spam and
     emails us. Rejections come back as 422 with messages to show the person.
     Without JavaScript the form posts to the same endpoint natively. */
  function wireForms() {
    document.querySelectorAll('form[data-contact-form]').forEach(function (form) {
      var status = form.querySelector('.form-status');
      var button = form.querySelector('[type="submit"]');
      var stamp = form.querySelector('[data-rendered-at]');
      var sending = false;

      // the function rejects anything submitted within a few seconds of render
      if (stamp) stamp.value = String(Date.now());

      function say(msg, isError) {
        if (!status) return;
        status.textContent = msg;
        status.classList.toggle('is-error', !!isError);
      }

      function succeed() {
        var panel = document.createElement('div');
        panel.className = 'form-success';
        panel.setAttribute('role', 'status');
        panel.innerHTML = '<span class="dot dot-teal"></span><strong>Thanks \u2014 that\'s with us.</strong>' +
          '<span>We\'ve sent you a confirmation, and a real person will reply by email.</span>';
        form.replaceChildren(panel);
      }

      form.addEventListener('submit', function (e) {
        e.preventDefault();
        if (sending) return;

        var payload = {};
        new FormData(form).forEach(function (v, k) { payload[k] = v; });
        try { var bvid = localStorage.getItem('bi_vid'); if (bvid) payload.visitor_id = bvid; } catch (e) {}

        // bots fill the honeypot; let them think it worked
        if (payload.website) { succeed(); return; }

        sending = true;
        if (button) {
          button.disabled = true;
          button.dataset.label = button.textContent;
          button.textContent = 'Sending\u2026';
        }
        say('');

        fetch(form.action, {
          method: 'POST',
          headers: { 'content-type': 'application/json' },
          body: JSON.stringify(payload)
        }).then(function (res) {
          return res.json().catch(function () { return {}; }).then(function (body) {
            return { status: res.status, body: body };
          });
        }).then(function (r) {
          if (r.status === 200 && r.body.ok) { succeed(); return; }
          var messages = (r.body.errors || []).join(' ');
          if (r.status === 429) {
            messages = messages || 'Too many submissions just now. Please try again shortly.';
          }
          say(messages || 'We couldn\'t send that. Please try again, or email us directly.', true);
          reset();
        }).catch(function () {
          say('That didn\'t send \u2014 check your connection and try again.', true);
          reset();
        });

        function reset() {
          sending = false;
          if (button) {
            button.disabled = false;
            button.textContent = button.dataset.label || 'Send';
          }
        }
      });
    });
  }

  /* ---------- Sub-page "On this page" list ---------- */
  function buildToc() {
    var toc = document.querySelector('.toc');
    var list = toc && toc.querySelector('.toc-list');
    if (!list) return;
    var heads = Array.prototype.slice.call(document.querySelectorAll('.prose > h2[id]'));
    if (heads.length < 2) return;
    var links = heads.map(function (h) {
      var li = document.createElement('li');
      var a = document.createElement('a');
      a.href = '#' + h.id;
      a.textContent = h.textContent;
      li.appendChild(a);
      list.appendChild(li);
      return a;
    });
    toc.hidden = false;
    if (!('IntersectionObserver' in window)) return;
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) {
        if (!en.isIntersecting) return;
        var i = heads.indexOf(en.target);
        links.forEach(function (l, j) { l.classList.toggle('is-active', j === i); });
      });
    }, { rootMargin: '-15% 0px -70% 0px' });
    heads.forEach(function (h) { io.observe(h); });
  }

  /* ---------- Contact form: preselect topic from ?interest= ---------- */
  function prefillContact() {
    var select = document.getElementById('contact-interest');
    if (!select || !window.URLSearchParams) return;
    var want = new URLSearchParams(window.location.search).get('interest');
    if (!want) return;
    var opt = select.querySelector('option[data-key="' + want.replace(/[^a-z]/gi, '') + '"]');
    if (opt) select.value = opt.value;
  }

  /* ---------- Google Forms submission ----------
     Posts the form to its Google Form in the background, which is what
     triggers the notification email. The response is opaque (no-cors), so a
     resolved request is treated as delivered; only a network failure errors.
     Without JavaScript the form posts natively to Google instead. */

  /* ---------- CTA tracking (GA4 cta_click) ---------- */
  function wireCtaTracking() {
    document.addEventListener('click', function (e) {
      var el = e.target && e.target.closest ? e.target.closest('[data-cta]') : null;
      if (!el || typeof window.gtag !== 'function') return;
      window.gtag('event', 'cta_click', {
        cta_location: el.getAttribute('data-cta'),
        cta_label: (el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 60),
        link_url: el.href
      });
    });
  }

  /* ---------- Demo video analytics ----------
     GA4 events: video_start, video_progress (10/25/50/75/90 % of the film actually played),
     video_complete, video_summary (sent when the visitor leaves or the film ends).
     Optional first-party log: if the video element carries data-video-endpoint, the same events
     are also posted there (Supabase edge function video-events). Nothing is stored in the browser
     and nothing is sent to that endpoint unless the endpoint is configured. */
  function uuid() {
    if (window.crypto && crypto.randomUUID) return crypto.randomUUID();
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function (c) {
      var r = Math.random() * 16 | 0; return (c === 'x' ? r : (r & 3 | 8)).toString(16);
    });
  }
  function visitorId() {
    try {
      var id = localStorage.getItem('bi_vid');
      if (!id) { id = uuid(); localStorage.setItem('bi_vid', id); }
      return id;
    } catch (e) { return null; }
  }
  function trackVideo(video) {
    var endpoint = video.getAttribute('data-video-endpoint') || '';
    var VIDEO_ID = video.getAttribute('data-video-id') || 'video';
    var VIDEO_TITLE = video.getAttribute('data-video-title') || VIDEO_ID;
    var debug = /[?&]ga_debug=1/.test(location.search);
    var sessionId = uuid();
    var MARKS = [10, 25, 50, 75, 90];
    var fired = {}, watched = 0, lastT = null, maxPos = 0;
    var plays = 0, started = false, completed = false, lastSummary = -1;

    function dur() { return isFinite(video.duration) && video.duration > 0 ? video.duration : 0; }
    // Seconds of the film actually played, counted once however often they were replayed (from the
    // browser's own played ranges, so seeking and fast playback cannot inflate it).
    function playedSeconds() {
      var r = video.played, total = 0;
      for (var i = 0; i < r.length; i++) total += r.end(i) - r.start(i);
      return total;
    }
    function pct() { var d = dur(); return d ? Math.min(100, Math.round(playedSeconds() / d * 100)) : 0; }
    function bucket(p) {
      if (completed) return p >= 75 ? 'complete' : 'skipped_to_end';
      return p >= 75 ? 'most' : p >= 25 ? 'partial' : p > 0 ? 'glance' : 'none';
    }
    function captionsOn() {
      for (var i = 0; i < video.textTracks.length; i++) if (video.textTracks[i].mode === 'showing') return 1;
      return 0;
    }
    function utm() {
      var out = {}, q = new URLSearchParams(location.search);
      ['utm_source', 'utm_medium', 'utm_campaign', 'utm_term', 'utm_content'].forEach(function (k) { if (q.get(k)) out[k] = q.get(k).slice(0, 100); });
      return out;
    }
    function firstParty(name, params) {
      var vid = endpoint ? visitorId() : null; // created on the first event, i.e. only once the film is played
      if (!endpoint || !vid) return;
      var body = JSON.stringify({
        event: name, session_id: sessionId, visitor_id: vid, video_id: VIDEO_ID, params: params,
        page: location.pathname, referrer: (document.referrer || '').slice(0, 300), utm: utm(),
        screen: window.innerWidth + 'x' + window.innerHeight
      });
      var sent = false;
      try { if (navigator.sendBeacon) sent = navigator.sendBeacon(endpoint, new Blob([body], { type: 'text/plain;charset=UTF-8' })); } catch (e) {}
      if (!sent) { try { fetch(endpoint, { method: 'POST', body: body, keepalive: true, headers: { 'content-type': 'text/plain;charset=UTF-8' } }); } catch (e) {} }
    }
    function emit(name, extra, beacon) {
      var params = { video_id: VIDEO_ID, video_title: VIDEO_TITLE, video_duration: Math.round(dur()), video_provider: 'self' };
      for (var k in extra) params[k] = extra[k];
      if (debug) params.debug_mode = true;
      if (typeof window.gtag === 'function') {
        var g = {}; for (var k2 in params) g[k2] = params[k2];
        if (beacon) g.transport_type = 'beacon';
        window.gtag('event', name, g);
      }
      firstParty(name, params);
    }
    function summaryParams() {
      var p = pct();
      return { watched_seconds: Math.round(watched), percent_watched: p, max_position_seconds: Math.round(maxPos),
               play_count: plays, completed: completed ? 1 : 0, engagement: bucket(p), captions_on: captionsOn(), muted: video.muted ? 1 : 0 };
    }
    function summary() {
      if (!started || Math.round(watched) === lastSummary) return;
      lastSummary = Math.round(watched);
      emit('video_summary', summaryParams(), true);
    }

    video.addEventListener('play', function () {
      plays++; lastT = video.currentTime;
      if (!started) { started = true; emit('video_start', {}); }
    });
    video.addEventListener('timeupdate', function () {
      if (video.paused || video.seeking || video.ended) { lastT = null; return; }
      var t = video.currentTime;
      if (lastT !== null) { var d = t - lastT; if (d > 0 && d < 0.5 + 1.2 * video.playbackRate) watched += d; }
      lastT = t;
      if (t > maxPos) maxPos = t;
      var p = pct();
      MARKS.forEach(function (m) {
        if (!fired[m] && p >= m) { fired[m] = 1; emit('video_progress', { video_percent: m, watched_seconds: Math.round(watched), percent_watched: p }); }
      });
    });
    video.addEventListener('seeking', function () { lastT = null; });
    video.addEventListener('pause', function () { lastT = null; });
    video.addEventListener('ended', function () {
      lastT = null;
      if (!completed) { completed = true; emit('video_complete', summaryParams()); }
      summary();
    });
    document.addEventListener('visibilitychange', function () { if (document.visibilityState === 'hidden') summary(); });
    window.addEventListener('pagehide', summary);
  }

  /* ---------- Demo video: play button on the cover ---------- */
  function wireDemoVideo() {
    var frame = document.getElementById('usp-frame');
    var btn = document.getElementById('video-play');
    var video = frame && frame.querySelector('video');
    if (!video || !btn) return;
    trackVideo(video);
    video.controls = false;       // cover shows only the play button until the visitor starts it
    btn.hidden = false;
    function start() {
      var p = video.play();
      if (p && p.catch) p.catch(function () { video.controls = true; btn.hidden = true; });
    }
    btn.addEventListener('click', start);
    video.addEventListener('play', function () { video.controls = true; btn.hidden = true; });
    video.addEventListener('ended', function () { video.controls = false; btn.hidden = false; video.currentTime = 0; });
  }

  /* ---------- Home headline: "From X to Y" ----------
     Two slots cycle through the platform names, one after the other, and are never the same.
     Still text (the server-rendered "From DOMO to POWER BI") when motion is reduced or script is off. */
  function wireSwap() {
    var slots = document.querySelectorAll('[data-swap-slot]');
    if (slots.length !== 2) return;
    if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    var names = ['DOMO', 'POWER BI', 'TABLEAU', 'METABASE', 'QLIK SENSE', 'LOOKER', 'LIGHTDASH', 'SUPERSET'];
    // Hold the first slot at the width of the widest name so "to" and the second slot never move.
    function holdWidth() {
      var probe = document.createElement('span');
      probe.className = 'swap-slot';
      probe.setAttribute('aria-hidden', 'true');
      probe.style.cssText = 'position:absolute;visibility:hidden;white-space:nowrap;left:-9999px;top:0';
      slots[0].parentNode.appendChild(probe);
      var widest = 0;
      names.forEach(function (n) { probe.textContent = n; widest = Math.max(widest, probe.getBoundingClientRect().width); });
      slots[0].parentNode.removeChild(probe);
      slots[0].style.minWidth = Math.ceil(widest) + 'px';
    }
    holdWidth();
    if (document.fonts && document.fonts.ready) document.fonts.ready.then(holdWidth);
    window.addEventListener('resize', holdWidth);
    function pick(i) {
      var other = slots[1 - i].textContent, mine = slots[i].textContent, pool = [];
      names.forEach(function (n) { if (n !== other && n !== mine) pool.push(n); });
      return pool[Math.floor(Math.random() * pool.length)];
    }
    function swap(i) {
      if (document.hidden) return;
      slots[i].classList.add('is-out');
      setTimeout(function () {
        slots[i].textContent = pick(i);
        slots[i].classList.remove('is-out');
      }, 1300);
    }
    setInterval(function () { swap(0); }, 5200);
    setTimeout(function () { setInterval(function () { swap(1); }, 5200); }, 2600);
  }

  /* ---------- Init ---------- */
  function init() {
    buildToc();
    prefillContact();
    wireForms();
    syncThemeUI();
    wireThemeSwitch();
    wireAuthMenu();
    wireMenu();
    buildGrids();
    buildMarquee();
    wireCompare();
    wirePillars();
    wireDock();
    wireDemoVideo();
    wireCtaTracking();
    startField();
    wireSwap();
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
