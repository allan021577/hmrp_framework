'use strict';
const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-ui';
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const arr = (v) => Array.isArray(v) ? v : (v && typeof v === 'object' ? Object.keys(v).sort((a, b) => a - b).map((k) => v[k]) : []);
const post = (name, data) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data ?? {}) })
  .then((r) => r.json()).catch(() => null);

const TYPES = {
  success: { icon: 'fa-solid fa-circle-check', rgb: '52, 211, 153', title: 'Success' },
  error: { icon: 'fa-solid fa-circle-xmark', rgb: '248, 113, 113', title: 'Error' },
  warning: { icon: 'fa-solid fa-triangle-exclamation', rgb: '251, 191, 36', title: 'Warning' },
  info: { icon: 'fa-solid fa-circle-info', rgb: '96, 165, 250', title: 'Info' },
};
const CFG = { notify: { position: 'top-right', max: 6 }, progress: { position: 'bottom' }, textui: { position: 'left-center' } };

function hexToRgb(hex) {
  if (!hex) return null;
  const m = String(hex).trim().match(/^#?([0-9a-f]{3}|[0-9a-f]{6})$/i);
  if (!m) return null;
  let h = m[1];
  if (h.length === 3) h = h.split('').map((c) => c + c).join('');
  const n = parseInt(h, 16);
  return `${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255}`;
}
const iconClass = (i) => !i ? '' : (/\bfa-/.test(i) ? (/\bfa(s|r|b|l|-solid|-regular|-brands)\b/.test(i) ? i : `fa-solid ${i}`) : `fa-solid fa-${i}`);

function applyTheme(t) {
  if (!t) return;
  const root = document.documentElement.style;
  if (t.accent) { root.setProperty('--accent', t.accent); const rgb = hexToRgb(t.accent); if (rgb) root.setProperty('--accent-rgb', rgb); }
  if (t.radius !== undefined) root.setProperty('--radius', `${t.radius}px`);
  if (t.font) root.setProperty('--font', t.font);
}
function init(d) {
  if (!d) return;
  applyTheme(d.theme);
  Object.assign(CFG.notify, d.notify || {}); Object.assign(CFG.progress, d.progress || {}); Object.assign(CFG.textui, d.textui || {});
  $('notify').className = CFG.notify.position;
}

// =============================================================== notifications
const toasts = new Map();     // id -> { el, timer }
let toastSeq = 0;

function notify(d) {
  const type = TYPES[d.type] ? d.type : 'info';
  const t = TYPES[type];
  const rgb = hexToRgb(d.iconColor) || t.rgb;
  const pos = d.position || CFG.notify.position;
  const box = $('notify');
  if (box.className !== pos) box.className = pos;
  const id = d.id !== undefined && d.id !== null ? String(d.id) : `t${++toastSeq}`;
  const dur = Math.max(1000, Number(d.duration) || 5000);
  const old = toasts.get(id);
  if (old) { clearTimeout(old.timer); old.el.remove(); }
  const el = document.createElement('div');
  el.className = `toast glass${pos.includes('left') ? ' fromleft' : ''}`;
  el.style.setProperty('--c', rgb);
  const title = d.title !== undefined && d.title !== null && d.title !== '' ? d.title : null;
  el.innerHTML = `<div class="ico" style="--c:${rgb}"><i class="${esc(iconClass(d.icon) || t.icon)}"></i></div>
    <div class="txt">${title ? `<div class="t">${esc(title)}</div>` : ''}${d.description ? `<div class="d">${esc(d.description)}</div>` : ''}</div>
    <div class="life"></div>`;
  box.appendChild(el);
  el.querySelector('.life').animate([{ transform: 'scaleX(1)' }, { transform: 'scaleX(0)' }], { duration: dur, easing: 'linear', fill: 'forwards' });
  const timer = setTimeout(() => { el.classList.add('out'); setTimeout(() => el.remove(), 300); toasts.delete(id); }, dur);
  toasts.set(id, { el, timer });
  const live = [...box.children].filter((c) => !c.classList.contains('out'));
  while (live.length > (CFG.notify.max || 6)) { const first = live.shift(); first.classList.add('out'); setTimeout(() => first.remove(), 300); }
}

// =============================================================== text ui
function textui(d) {
  const el = $('textui');
  el.className = `glass ${d.position || CFG.textui.position}`;
  const rgb = hexToRgb(d.iconColor);
  el.innerHTML = `${d.key ? `<span class="kbd">${esc(d.key)}</span>` : ''}${d.icon ? `<i class="fi ${esc(iconClass(d.icon))}" ${rgb ? `style="color:rgb(${rgb})"` : ''}></i>` : ''}<span>${esc(d.text)}</span>`;
  if (!d.key) el.style.paddingLeft = '16px'; else el.style.paddingLeft = '';
}

// =============================================================== progress
let prog = null;
const CIRC = 2 * Math.PI * 44;

function progress(d) {
  const el = $('progress');
  if (prog) cancelAnimationFrame(prog.raf);
  el.className = d.position === 'middle' ? 'middle' : 'bottom';
  const cancel = d.canCancel ? `<div class="cancel"><span class="kbd">X</span> Cancel</div>` : '';
  if (d.type === 'circle') {
    el.innerHTML = `<div class="pcircle"><div class="ring glass"><svg viewBox="0 0 104 104"><circle cx="52" cy="52" r="44" fill="none" stroke="rgba(255,255,255,.08)" stroke-width="7"/>
      <circle class="v" cx="52" cy="52" r="44" fill="none" stroke="var(--accent)" stroke-width="7" stroke-linecap="round" stroke-dasharray="${CIRC}" stroke-dashoffset="${CIRC}" style="filter:drop-shadow(0 0 6px rgba(var(--accent-rgb),.7))"/></svg>
      <div class="num">0%</div></div>${d.label ? `<div class="lbl glass">${esc(d.label)}</div>` : ''}${cancel}</div>`;
  } else {
    el.innerHTML = `<div class="pbar glass"><div class="row"><span>${d.icon ? `<i class="${esc(iconClass(d.icon))}"></i>` : ''}${esc(d.label)}</span><span class="pct">0%</span></div>
      <div class="track"><div class="fill"></div></div>${cancel}</div>`;
  }
  const start = performance.now();
  const dur = Math.max(100, d.duration || 1000);
  prog = { raf: 0 };
  const tick = (now) => {
    const f = Math.min(1, (now - start) / dur);
    const pct = Math.floor(f * 100);
    if (d.type === 'circle') {
      el.querySelector('circle.v').setAttribute('stroke-dashoffset', CIRC * (1 - f));
      el.querySelector('.num').textContent = `${pct}%`;
    } else {
      el.querySelector('.fill').style.width = `${f * 100}%`;
      el.querySelector('.pct').textContent = `${pct}%`;
    }
    if (f < 1) prog.raf = requestAnimationFrame(tick);
  };
  prog.raf = requestAnimationFrame(tick);
}

function progressEnd(d) {
  const el = $('progress');
  if (prog) cancelAnimationFrame(prog.raf);
  prog = null;
  if (d && d.cancelled) {
    el.classList.add('cancelled');
    const pct = el.querySelector('.pct, .num'); if (pct) pct.textContent = 'Cancelled';
  }
  el.classList.add('done');
  setTimeout(() => { if (!prog) { el.className = 'hidden'; el.innerHTML = ''; } }, d && d.cancelled ? 700 : 350);
}

// =============================================================== skill check
let skill = null;
const SR = 60, SC = 2 * Math.PI * SR;

function skillStart(d) {
  if (skill) cancelAnimationFrame(skill.raf);
  const el = $('skill');
  const size = Math.max(5, Math.min(180, Number(d.areaSize) || 50));
  const zoneStart = 110 + Math.random() * (330 - 110 - size);
  const lap = 2200 / Math.max(0.2, Number(d.speed) || 1);
  el.className = '';
  el.innerHTML = `<div class="ring glass"><svg viewBox="0 0 150 150">
      <circle cx="75" cy="75" r="${SR}" fill="none" stroke="rgba(255,255,255,.08)" stroke-width="9"/>
      <circle class="zone" cx="75" cy="75" r="${SR}" fill="none" stroke="var(--accent)" stroke-width="9" stroke-dasharray="${SC * size / 360} ${SC}"
        transform="rotate(${zoneStart - 90} 75 75)" style="filter:drop-shadow(0 0 6px rgba(var(--accent-rgb),.8))"/>
      <line class="needle" x1="75" y1="${75 - SR + 14}" x2="75" y2="${75 - SR - 8}" stroke="#fff" stroke-width="3" stroke-linecap="round"/>
    </svg><span class="kbd" style="height:36px;min-width:36px;font-size:16px">${esc(d.key)}</span></div>
    <div class="rounds">${Array.from({ length: d.total || 1 }, (_, i) => `<i class="${i < d.round - 1 ? 'ok' : i === d.round - 1 ? 'cur' : ''}"></i>`).join('')}</div>`;
  skill = { key: d.key, zoneStart, size, lap, start: performance.now(), angle: 0, done: false, raf: 0 };
  const needle = el.querySelector('.needle');
  const tick = (now) => {
    if (!skill || skill.done) return;
    skill.angle = ((now - skill.start) / skill.lap) * 360;
    needle.setAttribute('transform', `rotate(${skill.angle} 75 75)`);
    if (skill.angle >= 360) return skillFinish(false);
    skill.raf = requestAnimationFrame(tick);
  };
  skill.raf = requestAnimationFrame(tick);
}
function skillPress(d) {
  if (!skill || skill.done) return;
  const inZone = skill.angle >= skill.zoneStart && skill.angle <= skill.zoneStart + skill.size;
  skillFinish(inZone && d.key === skill.key);
}
function skillFinish(ok) {
  skill.done = true;
  cancelAnimationFrame(skill.raf);
  $('skill').classList.add(ok ? 'hit' : 'fail');
  post('skillResult', { success: ok });
}
function skillEnd() { setTimeout(() => { if (!skill || skill.done) { $('skill').className = 'hidden'; skill = null; } }, 250); }

// =============================================================== radial
let radial = null;
function radialOpen(d) {
  const items = arr(d.items);
  const n = items.length;
  const R = 168, C = 230;
  radial = { items, hover: -1, hold: d.hold };
  const html = items.map((it, i) => {
    const a = (-90 + (i * 360) / n) * Math.PI / 180;
    const rgb = hexToRgb(it.iconColor);
    return `<div class="ritem glass" data-r="${i}" style="left:${C + R * Math.cos(a)}px;top:${C + R * Math.sin(a)}px;${rgb ? `--c:rgb(${rgb})` : ''}">
      ${it.sub ? '<i class="sub fa-solid fa-chevron-right"></i>' : ''}<i class="${esc(iconClass(it.icon))}"></i><span>${esc(it.label)}</span></div>`;
  }).join('');
  $('radial').innerHTML = `<div class="rwrap"><div class="disc"></div>${html}
    <div class="rcenter glass" data-rc="1"><i class="fa-solid ${d.back ? 'fa-arrow-left' : 'fa-xmark'}"></i><b id="rlabel">${esc(d.title || 'Menu')}</b><small>${d.back ? 'Back' : 'Close'}</small></div></div>`;
  $('radial').classList.remove('hidden');
}
function radialClose() { radial = null; $('radial').classList.add('hidden'); $('radial').innerHTML = ''; }
$('radial').addEventListener('click', (e) => {
  const it = e.target.closest('[data-r]');
  if (it) return post('radialSelect', { index: Number(it.dataset.r) + 1 });
  if (e.target.closest('[data-rc]')) return post('radialBack');
  if (e.target.id === 'radial') post('radialClose');
});
$('radial').addEventListener('mouseover', (e) => {
  const it = e.target.closest('[data-r]');
  if (!radial) return;
  radial.hover = it ? Number(it.dataset.r) : -1;
  const lbl = $('rlabel');
  if (lbl && it) lbl.textContent = radial.items[radial.hover].label;
});
$('radial').addEventListener('contextmenu', (e) => { e.preventDefault(); post('radialBack'); });

// =============================================================== context menu
let ctx = null;
function contextOpen(d) {
  ctx = d;
  const opts = arr(d.options);
  const el = $('context');
  el.className = 'glass';
  el.innerHTML = `<header><button class="hbtn ${d.back ? '' : 'ghost'}" data-cx="back"><i class="fa-solid fa-chevron-left"></i></button>
      <h1>${esc(d.title)}</h1><button class="hbtn ${d.canClose ? '' : 'ghost'}" data-cx="close"><i class="fa-solid fa-xmark"></i></button></header>
    <div class="copts">${opts.map((o, i) => {
      const rgb = hexToRgb(o.iconColor);
      const pc = o.colorScheme ? hexToRgb(o.colorScheme) : null;
      return `<div class="copt ${o.readOnly ? 'ro' : ''} ${o.disabled ? 'dis' : ''}" data-co="${i}">
        ${o.icon ? `<div class="ico" ${rgb ? `style="--c:${rgb}"` : ''}><i class="${esc(iconClass(o.icon))}"></i></div>` : ''}
        <div class="body"><div class="t">${esc(o.title)}</div>${o.description ? `<div class="d">${esc(o.description)}</div>` : ''}
          ${o.progress !== undefined && o.progress !== null ? `<div class="track"><div class="fill" style="width:${Math.max(0, Math.min(100, o.progress))}%;${pc ? `background:rgb(${pc});box-shadow:none` : ''}"></div></div>` : ''}
          ${o.image ? `<img src="${esc(o.image)}">` : ''}</div>
        ${o.arrow ? '<i class="arrow fa-solid fa-chevron-right"></i>' : ''}</div>`;
    }).join('')}</div>`;
}
function contextClose() { ctx = null; $('context').className = 'hidden'; hideMeta(); }
function hideMeta() { const m = document.querySelector('.meta'); if (m) m.remove(); }
$('context').addEventListener('click', (e) => {
  const b = e.target.closest('[data-cx]');
  if (b) return post(b.dataset.cx === 'back' ? 'contextBack' : 'contextClose');
  const o = e.target.closest('[data-co]');
  if (o && !o.classList.contains('dis') && !o.classList.contains('ro')) post('contextSelect', { index: Number(o.dataset.co) + 1 });
});
$('context').addEventListener('mouseover', (e) => {
  const o = e.target.closest('[data-co]');
  hideMeta();
  if (!o || !ctx) return;
  const meta = arr(ctx.options)[Number(o.dataset.co)].metadata;
  if (!meta || !arr(meta).length) return;
  const r = o.getBoundingClientRect();
  const m = document.createElement('div');
  m.className = 'meta glass';
  m.innerHTML = arr(meta).map((x) => `<div><span>${esc(x.label)}</span>${x.value !== undefined && x.value !== null ? `<b>${esc(x.value)}</b>` : ''}</div>`).join('');
  m.style.top = `${r.top}px`;
  m.style.left = `${r.left - 242}px`;
  document.body.appendChild(m);
});
$('context').addEventListener('mouseleave', hideMeta);

// =============================================================== dialogs
let dlg = null;
function md(s) {
  const lines = esc(s).split('\n');
  let out = '', list = false;
  for (const raw of lines) {
    const l = raw.replace(/\*\*(.+?)\*\*/g, '<b>$1</b>').replace(/`(.+?)`/g, '<code>$1</code>').replace(/\*(.+?)\*/g, '<i>$1</i>');
    if (/^\s*[-*] /.test(raw)) { if (!list) { out += '<ul>'; list = true; } out += `<li>${l.replace(/^\s*[-*] /, '')}</li>`; continue; }
    if (list) { out += '</ul>'; list = false; }
    out += l === '' ? '<br>' : `${l}<br>`;
  }
  if (list) out += '</ul>';
  return out.replace(/(<br>)+$/, '');
}

function alertOpen(d) {
  dlg = { kind: 'alert' };
  const labels = d.labels || {};
  const t = TYPES[d.type];
  $('dialog').innerHTML = `<div class="dbox glass ${d.size || ''} ${d.centered ? 'centered' : ''}">
    <header>${d.icon || t ? `<div class="ico" ${t ? `style="--c:${t.rgb}"` : ''}><i class="${esc(iconClass(d.icon) || t.icon)}"></i></div>` : ''}<h1>${esc(d.header)}</h1></header>
    <div class="content">${md(d.content)}</div>
    <footer>${d.cancel ? `<button class="btn" data-dl="cancel">${esc(labels.cancel || 'Cancel')}</button>` : ''}
      <button class="btn primary" data-dl="confirm">${esc(labels.confirm || 'Confirm')}</button></footer></div>`;
  $('dialog').classList.remove('hidden');
}

function fieldHtml(r, i) {
  const id = `f${i}`;
  const req = r.required ? '<span class="req">*</span>' : '';
  const icon = r.icon ? `<i class="fi ${esc(iconClass(r.icon))}"></i>` : '';
  const dis = r.disabled ? 'disabled' : '';
  const label = r.label ? `<label class="l" for="${id}">${esc(r.label)}${req}</label>` : '';
  const desc = r.description ? `<div class="desc">${esc(r.description)}</div>` : '';
  const def = r.default ?? '';
  let body = '';
  switch (r.type) {
    case 'number':
      body = `<div class="inp">${icon}<input type="number" id="${id}" value="${esc(def)}" ${r.min !== undefined ? `min="${r.min}"` : ''} ${r.max !== undefined ? `max="${r.max}"` : ''} ${r.step ? `step="${r.step}"` : ''} placeholder="${esc(r.placeholder || '')}" ${dis}></div>`; break;
    case 'textarea':
      body = `<textarea id="${id}" placeholder="${esc(r.placeholder || '')}" ${r.max ? `maxlength="${r.max}"` : ''} ${dis}>${esc(def)}</textarea>`; break;
    case 'select':
      body = `<div class="inp">${icon}<select id="${id}" ${dis}>${r.placeholder || !r.required ? `<option value="">${esc(r.placeholder || 'Choose…')}</option>` : ''}
        ${arr(r.options).map((o, j) => `<option value="${j}" ${String(o.value) === String(def) ? 'selected' : ''}>${esc(o.label)}</option>`).join('')}</select></div>`; break;
    case 'multi-select': {
      const sel = new Set(arr(r.default).map(String));
      body = `<div class="chips" id="${id}">${arr(r.options).map((o, j) => `<span class="chip ${sel.has(String(o.value)) ? 'on' : ''}" data-j="${j}">${esc(o.label)}</span>`).join('')}</div>`; break;
    }
    case 'checkbox':
      return `<div class="field" data-i="${i}"><div class="switch ${r.checked || r.default ? 'on' : ''}" id="${id}"><span class="sw"></span><span>${esc(r.label || '')}${req}</span></div>${desc}</div>`;
    case 'slider': {
      const min = r.min ?? 0, max = r.max ?? 100, v = r.default ?? min;
      body = `<div class="range"><input type="range" id="${id}" min="${min}" max="${max}" step="${r.step || 1}" value="${v}" ${dis}><b id="${id}v">${v}</b></div>`; break;
    }
    case 'color':
      body = `<div class="colorrow"><input type="color" id="${id}" value="${esc(def || '#7c5cff')}" ${dis}><span id="${id}v">${esc(def || '#7c5cff')}</span></div>`; break;
    case 'date': case 'time':
      body = `<input type="${r.type}" id="${id}" value="${esc(def)}" ${dis}>`; break;
    default:
      body = `<div class="inp">${icon}<input type="${r.password ? 'password' : 'text'}" id="${id}" value="${esc(def)}" placeholder="${esc(r.placeholder || '')}"
        ${r.min ? `minlength="${r.min}"` : ''} ${r.max ? `maxlength="${r.max}"` : ''} ${dis}></div>`;
  }
  return `<div class="field" data-i="${i}">${label}${desc}${body}</div>`;
}

function inputOpen(d) {
  const rows = arr(d.rows);
  dlg = { kind: 'input', rows };
  const o = d.options || {};
  $('dialog').innerHTML = `<div class="dbox glass ${o.size || ''}"><header><h1>${esc(d.heading)}</h1></header>
    <div class="fields">${rows.map(fieldHtml).join('')}</div><div class="err" id="derr"></div>
    <footer>${o.allowCancel === false ? '' : '<button class="btn" data-dl="cancel">Cancel</button>'}<button class="btn primary" data-dl="submit">${esc(o.submit || 'Confirm')}</button></footer></div>`;
  $('dialog').classList.remove('hidden');
  const first = $('dialog').querySelector('input:not([type=range]):not([type=color]), textarea, select');
  if (first) setTimeout(() => first.focus(), 60);
}

function readInput() {
  const out = {};
  let bad = false;
  dlg.rows.forEach((r, i) => {
    const el = $(`f${i}`);
    const field = el.closest('.field');
    field.classList.remove('bad');
    let v = null;
    switch (r.type) {
      case 'number': v = el.value === '' ? null : Number(el.value);
        if (v !== null && ((r.min !== undefined && v < r.min) || (r.max !== undefined && v > r.max))) { field.classList.add('bad'); bad = true; } break;
      case 'select': v = el.value === '' ? null : arr(r.options)[Number(el.value)].value; break;
      case 'multi-select': v = [...el.querySelectorAll('.chip.on')].map((c) => arr(r.options)[Number(c.dataset.j)].value); if (!v.length) v = null; break;
      case 'checkbox': v = el.classList.contains('on'); break;
      case 'slider': v = Number(el.value); break;
      default: v = el.value === '' ? null : el.value;
    }
    if (r.required && (v === null || v === false)) { field.classList.add('bad'); bad = true; }
    if (v !== null) out[String(i + 1)] = v;
  });
  return bad ? null : out;
}

function dialogClose() { dlg = null; $('dialog').classList.add('hidden'); $('dialog').innerHTML = ''; }

$('dialog').addEventListener('click', (e) => {
  const b = e.target.closest('[data-dl]');
  const sw = e.target.closest('.switch');
  const chip = e.target.closest('.chip');
  if (sw) return sw.classList.toggle('on');
  if (chip) return chip.classList.toggle('on');
  if (!b || !dlg) return;
  const a = b.dataset.dl;
  if (dlg.kind === 'alert') return post('dialogResult', { value: a });
  if (a === 'cancel') return post('dialogResult', { value: null });
  const v = readInput();
  if (!v) { $('derr').textContent = 'Fill in the highlighted fields'; return; }
  post('dialogResult', { value: v });
});
$('dialog').addEventListener('input', (e) => {
  const out = $(`${e.target.id}v`);
  if (out) out.textContent = e.target.value;
});
$('dialog').addEventListener('keydown', (e) => {
  if (e.key === 'Enter' && e.target.tagName !== 'TEXTAREA' && dlg) {
    e.preventDefault();
    $('dialog').querySelector(dlg.kind === 'alert' ? '[data-dl=confirm]' : '[data-dl=submit]').click();
  }
});

// =============================================================== keys and messages
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') {
    if (dlg) return post('dialogResult', { value: dlg.kind === 'alert' ? 'cancel' : null });
    if (ctx) return post('contextClose');
    if (radial) return post('radialClose');
  }
  if (e.key === 'Backspace' && radial) return post('radialBack');
  if (e.key === 'Backspace' && ctx && ctx.back && !dlg) return post('contextBack');
});

const HANDLERS = {
  init, notify, textui, progress, progressEnd,
  textuiHide: () => $('textui').classList.add('hidden'),
  skill: (d) => { $('skill').classList.remove('hidden'); skillStart(d); }, skillPress, skillEnd,
  radial: radialOpen, radialClose,
  radialRelease: () => { if (!radial) return; if (radial.hover >= 0) post('radialSelect', { index: radial.hover + 1 }); else post('radialClose'); },
  context: (d) => { contextOpen(d); }, contextClose,
  alert: alertOpen, input: inputOpen, dialogClose,
};
window.addEventListener('message', (e) => {
  const m = e.data || {};
  const fn = HANDLERS[m.action];
  if (!fn) return;
  if (m.action === 'textui') $('textui').classList.remove('hidden');
  fn(m.data || {});
});

post('ready').then(init);
