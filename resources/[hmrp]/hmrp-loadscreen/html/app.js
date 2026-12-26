(() => {
  const C = window.LS_CONFIG || {};
  const $ = (id) => document.getElementById(id);
  const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

  const ICONS = {
    shield: '<path d="M12 2 20 6v6c0 5-3.5 8.5-8 10-4.5-1.5-8-5-8-10V6z"/>',
    keyboard: '<rect x="2" y="6" width="20" height="12" rx="2"/><path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10"/>',
    bulb: '<path d="M9 18h6M10 22h4M12 2a7 7 0 0 0-4 12.7V17h8v-2.3A7 7 0 0 0 12 2z"/>',
    pause: '<path d="M8 5v14M16 5v14"/>',
    play: '<path d="M7 4v16l13-8z"/>',
    next: '<path d="M5 4v16l11-8zM19 5v14"/>',
    globe: '<circle cx="12" cy="12" r="10"/><path d="M2 12h20M12 2a15 15 0 0 1 0 20M12 2a15 15 0 0 0 0 20"/>',
    discord: '<path d="M8 12h.01M16 12h.01M7.5 7.5c3-1.3 6-1.3 9 0M7 16.5c3 1.4 7 1.4 10 0M15.5 17l1 2c2.5-.7 4.5-2 5.5-3-.3-4-1.4-7.5-3.5-10.5C17 4.5 15.5 4 14 4l-.5 1.5M8.5 17l-1 2c-2.5-.7-4.5-2-5.5-3 .3-4 1.4-7.5 3.5-10.5C7 4.5 8.5 4 10 4l.5 1.5"/>',
    users: '<circle cx="9" cy="8" r="4"/><path d="M2 21c0-4 3-6 7-6s7 2 7 6M16 4a4 4 0 0 1 0 8M22 21c0-3-1.5-5-4-5.7"/>',
  };
  const icon = (name) => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ICONS[name] || ''}</svg>`;
  const paintIcons = (root = document) => root.querySelectorAll('.ic[data-ic]').forEach((el) => { el.innerHTML = icon(el.dataset.ic); });

  // Branding
  if (C.accent && /^#[0-9a-f]{6}$/i.test(C.accent)) {
    const n = parseInt(C.accent.slice(1), 16);
    document.documentElement.style.setProperty('--accent', C.accent);
    document.documentElement.style.setProperty('--accent-rgb', `${n >> 16}, ${(n >> 8) & 255}, ${n & 255}`);
  }
  const logo = $('logo');
  const title = `${C.serverName || 'Hailmary'} ${C.serverTag || 'RP'}`;
  logo.alt = title;
  if (C.logo) logo.src = C.logo;
  logo.addEventListener('error', () => { logo.outerHTML = `<h1 class="logo-text">${esc(title)}</h1>`; });
  $('tagline').textContent = C.tagline || '';
  $('rules').innerHTML = (C.rules || []).map((r) => `<li>${esc(r)}</li>`).join('');
  $('keys').innerHTML = (C.keybinds || []).map(([k, l]) => `<div><kbd>${esc(k)}</kbd>${esc(l)}</div>`).join('');
  $('links').innerHTML = (C.links || []).map((l) => `<span><i class="ic" data-ic="${esc(l.icon)}"></i>${esc(l.label)}</span>`).join('');

  // Staff team
  const hexRgb = (hex) => { const n = parseInt(String(hex || '').replace('#', ''), 16); return isNaN(n) ? '255, 255, 255' : `${n >> 16}, ${(n >> 8) & 255}, ${n & 255}`; };
  const initials = (n) => String(n || '?').trim().split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase();
  const staff = C.staff || [];
  if (!staff.length) $('staffCard').remove();
  else {
    const row = (m) => `<div class="member">
        <div class="avatar">${m.avatar ? `<img src="${esc(m.avatar)}" alt="" data-i="${esc(initials(m.name))}">` : `<span>${esc(initials(m.name))}</span>`}</div>
        <div class="who"><b>${esc(m.name)}</b>
          <div class="line">${m.role ? `<span class="role" style="--rc:${hexRgb((C.roleColors || {})[m.role] || C.accent)}">${esc(m.role)}</span>` : ''}${m.position ? `<small>${esc(m.position)}</small>` : ''}</div>
        </div>
      </div>`;
    const box = $('staff');
    box.innerHTML = staff.map(row).join('');
    if (staff.length > 4) {               // loop: second copy, scroll half the height
      box.innerHTML += staff.map(row).join('');
      box.style.setProperty('--dur', `${staff.length * 3.5}s`);
      box.classList.add('scroll');
    }
    box.querySelectorAll('.avatar img').forEach((img) => img.addEventListener('error', () => { img.outerHTML = `<span>${img.dataset.i}</span>`; }));
  }

  // Who's connecting (from server.lua's deferrals.handover)
  const h = window.nuiHandoverData || {};
  if (h.name) {
    $('welcome').innerHTML = `Welcome to the city<b>${esc(h.name)}</b>` +
      (h.players !== undefined ? `<span class="pill"><i></i>${esc(h.players)} / ${esc(h.maxPlayers)} in the city</span>` : '');
  }
  paintIcons();

  // Tips
  const tips = (C.tips || []).slice();
  for (let i = tips.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [tips[i], tips[j]] = [tips[j], tips[i]]; }
  let tipIdx = 0;
  const showTip = () => {
    if (!tips.length) return;
    const el = $('tip');
    el.classList.add('out');
    setTimeout(() => { el.textContent = tips[tipIdx++ % tips.length]; el.classList.remove('out'); }, 500);
  };
  showTip();
  setInterval(showTip, (C.tipSeconds || 7) * 1000);

  // Background: video, or slides
  if (C.video) {
    const v = $('video');
    v.src = C.video; v.style.display = 'block'; v.play().catch(() => {});
  } else if ((C.backgrounds || []).length) {
    const box = $('slides');
    const els = C.backgrounds.map((src) => { const d = document.createElement('div'); d.style.backgroundImage = `url("${src}")`; box.appendChild(d); return d; });
    let s = 0;
    els[0].classList.add('on');
    if (els.length > 1) setInterval(() => { els[s].classList.remove('on'); s = (s + 1) % els.length; els[s].classList.add('on'); }, (C.slideSeconds || 9) * 1000);
  }

  // Particles
  const cv = $('particles'), ctx = cv.getContext('2d');
  let W, H, dots = [];
  const resize = () => {
    W = cv.width = innerWidth; H = cv.height = innerHeight;
    dots = Array.from({ length: Math.round(W * H / 22000) }, () => ({
      x: Math.random() * W, y: Math.random() * H, r: Math.random() * 1.6 + .4,
      vx: (Math.random() - .5) * .15, vy: -Math.random() * .35 - .05, a: Math.random() * .6 + .2, c: Math.random() < .5,
    }));
  };
  resize(); addEventListener('resize', resize);
  (function frame() {
    ctx.clearRect(0, 0, W, H);
    for (const d of dots) {
      d.x += d.vx; d.y += d.vy;
      if (d.y < -5) { d.y = H + 5; d.x = Math.random() * W; }
      ctx.beginPath(); ctx.arc(d.x, d.y, d.r, 0, Math.PI * 2);
      ctx.fillStyle = d.c ? `rgba(255, 120, 230, ${d.a})` : `rgba(140, 240, 255, ${d.a})`; ctx.fill();
    }
    requestAnimationFrame(frame);
  })();

  // Loading progress from the game
  const STAGES = {
    INIT_CORE: 'Starting the game',
    INIT_BEFORE_MAP_LOADED: 'Preparing the world',
    MAP: 'Loading San Andreas',
    INIT_AFTER_MAP_LOADED: 'Loading the city',
    INIT_SESSION: 'Joining the session',
  };
  let shown = 0, target = 0, stage = 'Connecting';
  const setTarget = (f, label) => {
    if (typeof f === 'number' && isFinite(f)) target = Math.max(target, Math.min(1, f));
    if (label) stage = label;
  };
  let initCount = 0, initDone = 0, initType = '';
  window.addEventListener('message', (e) => {
    const d = e.data || {};
    const handler = {
      loadProgress: () => setTarget(d.loadFraction),
      startInitFunctionOrder: () => { initType = d.type; initCount = d.count || 0; initDone = 0; setTarget(null, STAGES[d.type]); },
      initFunctionInvoking: () => { initDone = (d.idx || 0) + 1; },
      startDataFileEntries: () => setTarget(null, 'Loading game files'),
      performMapLoadFunction: () => setTarget(null, STAGES.MAP),
      onLogLine: () => { if (d.message) setTarget(null, String(d.message).replace(/\.+$/, '')); },
    }[d.eventName];
    if (handler) handler();
    // Late init stages don't move loadFraction much: nudge by their own progress
    if (initType === 'INIT_SESSION' && initCount) setTarget(.9 + .1 * (initDone / initCount));
  });
  // Creep forward slowly so the bar never looks stuck
  setInterval(() => { if (target < .97) target = Math.min(.97, target + .0015); }, 400);
  (function tick() {
    shown += (target - shown) * .06;
    const pct = Math.floor(shown * 100);
    $('fill').style.width = `${(shown * 100).toFixed(2)}%`;
    $('pct').textContent = `${pct}%`;
    $('stage').textContent = stage;
    requestAnimationFrame(tick);
  })();

  // Music
  const list = (C.music || []).slice();
  if (list.length) {
    if (C.shuffle) for (let i = list.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [list[i], list[j]] = [list[j], list[i]]; }
    const audio = $('audio'), vol = $('vol'), btn = $('playBtn');
    let idx = 0;
    audio.volume = Math.max(0, Math.min(1, C.volume ?? .25));
    vol.value = Math.round(audio.volume * 100);
    $('music').classList.add('on');
    const nameOf = (src) => decodeURIComponent(src.split('/').pop().replace(/\.[^.]+$/, '').replace(/[_-]+/g, ' '));
    const setBtn = () => { btn.innerHTML = icon(audio.paused ? 'play' : 'pause'); };
    const play = (i) => { idx = (i + list.length) % list.length; audio.src = list[idx]; $('track').textContent = nameOf(list[idx]); audio.play().catch(() => {}).finally(setBtn); };
    const toggle = () => { if (audio.paused) audio.play().catch(() => {}); else audio.pause(); };
    audio.addEventListener('ended', () => play(idx + 1));
    audio.addEventListener('play', setBtn); audio.addEventListener('pause', setBtn);
    btn.addEventListener('click', toggle);
    $('nextBtn').addEventListener('click', () => play(idx + 1));
    vol.addEventListener('input', () => { audio.volume = vol.value / 100; });
    addEventListener('keydown', (e) => {
      if (e.code === 'Space') { e.preventDefault(); toggle(); }
      if (e.code === 'ArrowUp' || e.code === 'ArrowRight') { audio.volume = Math.min(1, audio.volume + .05); vol.value = Math.round(audio.volume * 100); }
      if (e.code === 'ArrowDown' || e.code === 'ArrowLeft') { audio.volume = Math.max(0, audio.volume - .05); vol.value = Math.round(audio.volume * 100); }
    });
    play(0);
  }
})();
