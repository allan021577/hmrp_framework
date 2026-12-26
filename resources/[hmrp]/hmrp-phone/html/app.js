'use strict';
// HMRP phone UI. Plain JS, no build step.

const RES = 'hmrp-phone';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
const $ = (s, el = document) => el.querySelector(s);
const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const money = (n) => '$' + Math.round(Number(n) || 0).toLocaleString('en-US');
// Lua sends empty tables as {} and some arrays as objects
const arr = (v) => Array.isArray(v) ? v : (v && typeof v === 'object' ? Object.keys(v).sort((a, b) => a - b).map((k) => v[k]) : []);

function post(name, data) {
  return fetch(`https://${RES}/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data ?? {}),
  }).then((r) => r.json()).catch(() => null);
}

/** Calls a server callback through the client. Returns the callback's return values as an array. */
async function request(name, ...args) {
  const full = name.includes(':') ? name : `hmrp-phone:server:${name}`;
  return arr(await post('request', { name: full, args }));
}

const ICONS = {
  phone: '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.13.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.57 2.81.7A2 2 0 0 1 22 16.92z"/>',
  message: '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
  user: '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  card: '<rect x="1" y="4" width="22" height="16" rx="2"/><path d="M1 10h22"/>',
  siren: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>',
  pulse: '<path d="M22 12h-4l-3 9L9 3l-3 9H2"/>',
  settings: '<path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6"/>',
  pin: '<path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  back: '<path d="M15 18l-6-6 6-6"/>',
  send: '<path d="M22 2L11 13M22 2l-7 20-4-9-9-4 20-7z"/>',
  trash: '<path d="M3 6h18M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6M10 11v6M14 11v6M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2"/>',
  backspace: '<path d="M21 4H8l-7 8 7 8h13a2 2 0 0 0 2-2V6a2 2 0 0 0-2-2zM18 9l-6 6M12 9l6 6"/>',
  edit: '<path d="M12 20h9M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4z"/>',
  share: '<path d="M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8M16 6l-4-4-4 4M12 2v13"/>',
  in: '<path d="M17 7L7 17M16 17H7V8"/>',
  out: '<path d="M7 17L17 7M8 7h9v9"/>',
  shield: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>',
  cross: '<path d="M12 4v16M4 12h16" stroke-width="4"/>',
  wrench: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/>',
  car: '<path d="M3 17V12l2.5-6h13L21 12v5zM3 12h18"/><circle cx="7.5" cy="17" r="2"/><circle cx="16.5" cy="17" r="2"/>',
  scale: '<path d="M12 3v18M7 21h10M4 7h16M6 7l-3 7a3 3 0 0 0 6 0zM18 7l-3 7a3 3 0 0 0 6 0z"/>',
  bell: '<path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9M13.73 21a2 2 0 0 1-3.46 0"/>',
};
const icon = (n) => `<svg viewBox="0 0 24 24">${ICONS[n] || ICONS.bell}</svg>`;
const solid = (n) => `<svg viewBox="0 0 24 24" style="fill:currentColor;stroke:none">${ICONS[n]}</svg>`;

const APPS = {
  phone: { label: 'Phone', icon: 'phone', color: 'linear-gradient(135deg,#34d399,#059669)' },
  messages: { label: 'Messages', icon: 'message', color: 'linear-gradient(135deg,#60a5fa,#2563eb)' },
  contacts: { label: 'Contacts', icon: 'user', color: 'linear-gradient(135deg,#9ca3af,#4b5563)' },
  bank: { label: 'Bank', icon: 'card', color: 'linear-gradient(135deg,#2dd4bf,#0f766e)' },
  garage: { label: 'Garage', icon: 'car', color: 'linear-gradient(135deg,#fb923c,#c2410c)' },
  services: { label: 'Services', icon: 'siren', color: 'linear-gradient(135deg,#f87171,#b91c1c)' },
  feed: { label: 'Pulse', icon: 'pulse', color: 'linear-gradient(135deg,#c084fc,#7c3aed)' },
  settings: { label: 'Settings', icon: 'settings', color: 'linear-gradient(135deg,#6b7280,#1f2937)' },
};

function timeAgo(ts) {
  if (!ts) return '';
  const d = Math.max(0, Date.now() / 1000 - ts);
  if (d < 60) return 'now';
  if (d < 3600) return Math.floor(d / 60) + 'm';
  if (d < 86400) return Math.floor(d / 3600) + 'h';
  if (d < 172800) return 'Yesterday';
  return new Date(ts * 1000).toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
}
const clockOf = (ts) => new Date(ts * 1000).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' });
const isNumber = (n) => /^\d{3,20}$/.test(String(n || ''));
const fmtNumber = (n) => {
  const s = String(n || '');
  if (!isNumber(s)) return s;
  if (s.length === 10) return `(${s.slice(0, 3)}) ${s.slice(3, 6)}-${s.slice(6)}`;
  return s;
};
const initials = (name) => {
  const parts = String(name || '').trim().split(/\s+/).filter(Boolean);
  if (!parts.length) return '#';
  if (!/^[A-Za-z]/.test(parts[0])) return '#';
  return (parts[0][0] + (parts[1] ? parts[1][0] : '')).toUpperCase();
};
const dur = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------
const S = {
  open: false,
  ready: false,
  number: '', name: '',
  settings: { wallpaper: 1, silent: false, volume: 0.5, hideNumber: false },
  wallpapers: [], apps: {}, limits: { message: 500, post: 280 }, feedName: 'Pulse',
  contacts: [],
  unread: 0, missed: 0, feedBadge: 0, alertBadge: 0,
  time: '12:00',
  view: 'home', params: {}, stack: [],
  // per-app data
  conv: null, thread: null, recents: null, feed: null, services: null, alerts: [], bank: null, garage: null,
  phoneTab: 'keypad', dial: '', contactSearch: '',
  call: null, callHidden: false,
};

const nameOf = (number) => {
  const c = S.contacts.find((x) => x.number === number);
  return c ? c.name : fmtNumber(number);
};

// ---------------------------------------------------------------------------
// Sound (generated, no files needed)
// ---------------------------------------------------------------------------
let actx = null;
let toneTimer = null;
function audio() {
  if (!actx) { try { actx = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { actx = null; } }
  return actx;
}
function beep(freq, start, length, vol) {
  const a = audio(); if (!a) return;
  const o = a.createOscillator(); const g = a.createGain();
  o.type = 'sine'; o.frequency.value = freq;
  const t = a.currentTime + start;
  g.gain.setValueAtTime(0, t);
  g.gain.linearRampToValueAtTime(vol, t + 0.02);
  g.gain.linearRampToValueAtTime(0, t + length);
  o.connect(g).connect(a.destination);
  o.start(t); o.stop(t + length + 0.05);
}
const volume = () => Math.max(0, Math.min(1, Number(S.settings.volume) || 0)) * 0.35;
function ding() {
  if (S.settings.silent) return;
  beep(1046, 0, 0.12, volume()); beep(1318, 0.12, 0.2, volume());
}
function startTone(kind) {
  stopTone();
  if (kind === 'ring' && S.settings.silent) return;
  const play = () => {
    if (kind === 'ring') { [0, 0.18, 0.36, 0.54].forEach((t, i) => beep(i % 2 ? 784 : 988, t, 0.16, volume())); }
    else { beep(440, 0, 1.2, volume() * 0.6); beep(480, 0, 1.2, volume() * 0.6); }
  };
  play();
  toneTimer = setInterval(play, kind === 'ring' ? 2200 : 3500);
}
function stopTone() { if (toneTimer) clearInterval(toneTimer); toneTimer = null; }

// ---------------------------------------------------------------------------
// Banners
// ---------------------------------------------------------------------------
let bannerTimer = null;
let peekTimer = null;
function notify(app, title, text, onClick) {
  const a = APPS[app] || { icon: 'bell', color: '#374151' };
  const html = `<div class="bicon" style="background:${a.color}">${icon(a.icon)}</div>
    <div><div class="btitle">${esc(title)}</div><div class="btext">${esc(text)}</div></div>`;
  if (S.open) {
    const b = $('#banner');
    b.innerHTML = html;
    b.classList.remove('hidden');
    b.onclick = () => { b.classList.add('hidden'); if (onClick) onClick(); };
    clearTimeout(bannerTimer);
    bannerTimer = setTimeout(() => b.classList.add('hidden'), 4000);
  } else {
    const p = $('#peek');
    p.innerHTML = html;
    p.classList.remove('hidden');
    clearTimeout(peekTimer);
    peekTimer = setTimeout(() => p.classList.add('hidden'), 5000);
  }
}

function modal(title, text, buttons, bodyHtml = '') {
  const m = $('#modal');
  m.innerHTML = `<div class="box"><h3>${esc(title)}</h3>${text ? `<p>${esc(text)}</p>` : ''}${bodyHtml}<div class="row"></div></div>`;
  const row = $('.row:last-child', m);
  buttons.forEach((b) => {
    const el = document.createElement('button');
    el.className = `btn ${b.cls || ''}`;
    el.textContent = b.label;
    el.onclick = () => { if (b.onClick && b.onClick(m) === false) return; closeModal(); };
    row.appendChild(el);
  });
  m.classList.remove('hidden');
}
const confirmBox = (title, text, yes, onYes) => modal(title, text, [{ label: 'Cancel' }, { label: yes, cls: 'danger', onClick: onYes }]);
function closeModal() { $('#modal').classList.add('hidden'); $('#modal').innerHTML = ''; }

// ---------------------------------------------------------------------------
// Navigation
// ---------------------------------------------------------------------------
function go(view, params = {}) {
  if (S.view !== view || JSON.stringify(S.params) !== JSON.stringify(params)) S.stack.push({ view: S.view, params: S.params });
  S.view = view; S.params = params;
  closeModal();
  render(true);
}
function back() {
  const prev = S.stack.pop();
  if (!prev) return home();
  S.view = prev.view; S.params = prev.params;
  render(true);
}
function home() { S.stack = []; S.view = 'home'; S.params = {}; closeModal(); render(true); }

const appbar = (title, opts = {}) => `<div class="appbar">
  ${opts.back !== false && S.stack.length ? `<button class="iconbtn" data-act="back">${icon('back')}</button>` : ''}
  ${opts.center ? `<h2>${esc(title)}</h2>` : `<h1>${esc(title)}</h1>`}
  ${opts.right || ''}</div>`;

// ---------------------------------------------------------------------------
// Views
// ---------------------------------------------------------------------------
const VIEWS = {};

VIEWS.home = () => {
  const day = new Date().toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' });
  const badges = { messages: S.unread, phone: S.missed, services: S.alertBadge, feed: S.feedBadge };
  const appEl = (id) => {
    const a = APPS[id];
    const label = id === 'feed' ? S.feedName : a.label;
    return `<div class="app" data-app="${id}"><div class="icon" style="background:${a.color}">${icon(a.icon)}</div><label>${esc(label)}</label>
      ${badges[id] ? `<span class="badge">${badges[id] > 99 ? '99+' : badges[id]}</span>` : ''}</div>`;
  };
  const grid = ['bank', 'garage', 'services', 'feed', 'settings'].filter((id) => (id !== 'bank' || S.apps.banking) && (id !== 'feed' || S.apps.feed) && (id !== 'garage' || S.apps.garage));
  return `<div class="view home" style="background:${S.wallpapers[S.settings.wallpaper - 1] || S.wallpapers[0] || '#111'};position:relative">
    <div class="bigclock">${esc(S.time)}</div><div class="date">${esc(day)}</div>
    <div class="apps">${grid.map(appEl).join('')}</div>
    <div class="dock">${['phone', 'messages', 'contacts', 'settings'].filter((id) => id !== 'settings' || !grid.includes('settings')).map(appEl).join('')}</div>
  </div>`;
};

// Phone ----------------------------------------------------------------------
VIEWS.phone = () => {
  const tabs = `<div class="tabs"><button data-tab="keypad" class="${S.phoneTab === 'keypad' ? 'active' : ''}">Keypad</button>
    <button data-tab="recents" class="${S.phoneTab === 'recents' ? 'active' : ''}">Recents</button></div>`;
  if (S.phoneTab === 'recents') {
    if (!S.recents) { loadRecents(); return appbar('Phone') + tabs + '<div class="empty">Loading…</div>'; }
    const list = S.recents.length ? S.recents.map((r) => {
      const missed = !r.outgoing && r.status !== 'answered';
      return `<div class="item ${missed ? 'missed' : ''}" data-call="${esc(r.number)}">
        <div class="avatar">${esc(initials(nameOf(r.number)))}</div>
        <div class="main"><div class="title">${esc(nameOf(r.number))}</div>
        <div class="sub">${r.outgoing ? icon('out').replace('<svg', '<svg style="width:12px;height:12px;vertical-align:-2px"') + ' Outgoing' : icon('in').replace('<svg', '<svg style="width:12px;height:12px;vertical-align:-2px"') + (missed ? ' Missed' : ' Incoming')}${r.status === 'answered' && r.duration ? ' · ' + dur(r.duration) : ''}</div></div>
        <div class="meta">${timeAgo(r.ts)}<button class="iconbtn" data-msg="${esc(r.number)}">${icon('message')}</button></div></div>`;
    }).join('') : '<div class="empty">No recent calls</div>';
    return appbar('Phone') + tabs + `<div class="content"><div class="list">${list}</div></div>`;
  }
  const match = S.contacts.find((c) => c.number === S.dial);
  const keys = [['1', ''], ['2', 'ABC'], ['3', 'DEF'], ['4', 'GHI'], ['5', 'JKL'], ['6', 'MNO'], ['7', 'PQRS'], ['8', 'TUV'], ['9', 'WXYZ'], ['', ''], ['0', '+'], ['', '']];
  return appbar('Phone') + tabs + `<div class="dial">
      <div class="number">${esc(S.dial)}</div><div class="who">${match ? esc(match.name) : ''}</div>
      <div class="keys">${keys.map(([k, l], i) => {
        if (i === 9) return '<span></span>';
        if (i === 11) return S.dial ? `<button class="key ghost" data-act="backspace">${icon('backspace')}</button>` : '<span></span>';
        return `<button class="key" data-key="${k}">${k}<small>${l}</small></button>`;
      }).join('')}
      <span></span><button class="key call" data-act="dialcall">${solid('phone')}</button><span></span></div>
    </div>`;
};

async function loadRecents() {
  const [list] = await request('recents');
  S.recents = arr(list);
  S.missed = 0;
  if (S.view === 'phone') render();
}

// Messages -------------------------------------------------------------------
VIEWS.messages = () => {
  const right = `<button class="iconbtn accent" data-act="newmsg">${icon('edit')}</button>`;
  if (!S.conv) { loadConversations(); return appbar('Messages', { right }) + '<div class="empty">Loading…</div>'; }
  const list = S.conv.length ? S.conv.map((c) => `<div class="item" data-thread="${esc(c.number)}">
      <div class="avatar">${esc(initials(nameOf(c.number)))}</div>
      <div class="main"><div class="title">${esc(nameOf(c.number))}</div><div class="sub">${c.mine ? 'You: ' : ''}${esc(c.last)}</div></div>
      <div class="meta">${timeAgo(c.ts)}${c.unread ? `<span class="dot">${c.unread}</span>` : ''}</div></div>`).join('')
    : '<div class="empty">No messages yet.<br>Tap the pencil to start a conversation.</div>';
  return appbar('Messages', { right }) + `<div class="content"><div class="list">${list}</div></div>`;
};

async function loadConversations() {
  const [list] = await request('conversations');
  S.conv = arr(list);
  S.unread = S.conv.reduce((n, c) => n + (Number(c.unread) || 0), 0);
  if (S.view === 'messages' || S.view === 'home') render();
}

VIEWS.newmsg = () => {
  const contacts = S.contacts.map((c) => `<div class="item" data-thread="${esc(c.number)}"><div class="avatar">${esc(initials(c.name))}</div>
    <div class="main"><div class="title">${esc(c.name)}</div><div class="sub">${esc(fmtNumber(c.number))}</div></div></div>`).join('');
  return appbar('New message', { center: true }) + `<div class="content">
    <div class="row"><input type="text" id="newnum" placeholder="Phone number" maxlength="20"><button class="btn primary" data-act="newmsggo">Go</button></div>
    ${contacts ? `<div class="section-title">Contacts</div><div class="list">${contacts}</div>` : ''}</div>`;
};

VIEWS.thread = () => {
  const number = S.params.number;
  const canReply = isNumber(number);
  const right = canReply ? `<button class="iconbtn" data-call="${esc(number)}">${icon('phone')}</button>` : '';
  const right2 = `<button class="iconbtn danger" data-act="delthread">${icon('trash')}</button>`;
  let body;
  if (!S.thread || S.thread.number !== number) {
    loadThread(number);
    body = '<div class="empty">Loading…</div>';
  } else {
    let lastStamp = 0;
    body = S.thread.messages.map((m) => {
      const out = m.sender === S.number;
      let stamp = '';
      if (m.ts - lastStamp > 1800) { stamp = `<div class="stamp">${timeAgo(m.ts) === 'now' ? 'Now' : esc(timeAgo(m.ts))} · ${clockOf(m.ts)}</div>`; }
      lastStamp = m.ts;
      if (m.kind === 'location') {
        return `${stamp}<div class="bubble loc ${out ? 'out' : 'in'}" data-loc="${esc(m.extra)}">${icon('pin')}<div>Location<span class="t">Tap to set GPS</span></div></div>`;
      }
      return `${stamp}<div class="bubble ${out ? 'out' : 'in'}">${esc(m.message)}</div>`;
    }).join('') || '<div class="empty">No messages yet</div>';
  }
  return appbar(nameOf(number), { center: true, right: right + right2 }) +
    `<div class="thread" id="thread">${body}</div>` +
    (canReply ? `<div class="composer">
      <button class="iconbtn" data-act="sendloc" title="Share location">${icon('pin')}</button>
      <textarea id="msginput" rows="1" maxlength="${S.limits.message}" placeholder="Message"></textarea>
      <button class="iconbtn accent" data-act="sendmsg">${icon('send')}</button></div>` : '');
};

async function loadThread(number) {
  const [list] = await request('messages', number);
  S.thread = { number, messages: arr(list) };
  if (S.conv) {
    const c = S.conv.find((x) => x.number === number);
    if (c) { S.unread = Math.max(0, S.unread - (c.unread || 0)); c.unread = 0; }
  }
  if (S.view === 'thread' && S.params.number === number) render();
}

async function sendMessage(kind) {
  const number = S.params.number;
  const input = $('#msginput');
  const text = kind === 'location' ? '' : (input ? input.value.trim() : '');
  if (kind !== 'location' && !text) return;
  if (input && kind !== 'location') input.value = '';
  const [ok, res] = await request('send', number, text, kind || 'text');
  if (!ok) return notify('messages', 'Not sent', res || 'Message failed');
  if (S.thread && S.thread.number === number) S.thread.messages.push(res);
  S.conv = null;
  if (S.view === 'thread') render();
}

// Contacts ---------------------------------------------------------------------
VIEWS.contacts = () => {
  const q = S.contactSearch.toLowerCase();
  const list = S.contacts.filter((c) => !q || c.name.toLowerCase().includes(q) || c.number.includes(q));
  const right = `<button class="iconbtn" data-act="share" title="Share my number">${icon('share')}</button><button class="iconbtn accent" data-act="addcontact">${icon('plus')}</button>`;
  return appbar('Contacts', { right }) +
    `<input type="text" class="search" id="csearch" placeholder="Search" value="${esc(S.contactSearch)}">
    <div class="content">
      <div class="card" style="display:flex;align-items:center;gap:10px"><div class="avatar">${esc(initials(S.name))}</div>
        <div><div style="font-weight:700">${esc(S.name)}</div><div style="font-size:12px;color:var(--muted)">My number · ${esc(fmtNumber(S.number))}</div></div></div>
      <div class="list">${list.map((c) => `<div class="item" data-contact="${c.id}"><div class="avatar">${esc(initials(c.name))}</div>
      <div class="main"><div class="title">${esc(c.name)}</div><div class="sub">${esc(fmtNumber(c.number))}</div></div></div>`).join('') ||
      `<div class="empty">${S.contacts.length ? 'No matches' : 'No contacts yet'}</div>`}</div></div>`;
};

VIEWS.contact = () => {
  const c = S.contacts.find((x) => x.id === S.params.id);
  if (!c) return appbar('Contact') + '<div class="empty">Contact not found</div>';
  return appbar('', { right: `<button class="iconbtn" data-act="editcontact">${icon('edit')}</button>` }) + `<div class="content" style="text-align:center">
    <div class="avatar" style="width:90px;height:90px;font-size:34px;margin:10px auto 12px">${esc(initials(c.name))}</div>
    <div style="font-size:22px;font-weight:700">${esc(c.name)}</div>
    <div style="color:var(--muted);margin:4px 0 20px">${esc(fmtNumber(c.number))}</div>
    <div class="row" style="justify-content:center;gap:14px;margin-bottom:24px">
      <button class="iconbtn accent" style="width:52px;height:52px" data-call="${esc(c.number)}">${icon('phone')}</button>
      <button class="iconbtn" style="width:52px;height:52px;background:var(--blue)" data-thread="${esc(c.number)}">${icon('message')}</button>
    </div>
    <button class="btn danger block" data-act="delcontact">Delete contact</button></div>`;
};

VIEWS.editcontact = () => {
  const c = S.params.id ? S.contacts.find((x) => x.id === S.params.id) : null;
  const pre = S.params.prefill || {};
  return appbar(c ? 'Edit contact' : 'New contact', { center: true }) + `<div class="content">
    <div class="field"><label>Name</label><input type="text" id="cname" maxlength="40" value="${esc(c ? c.name : pre.name || '')}"></div>
    <div class="field"><label>Number</label><input type="text" id="cnumber" maxlength="20" value="${esc(c ? c.number : pre.number || '')}"></div>
    <button class="btn primary block" data-act="savecontact">Save</button></div>`;
};

async function saveContact() {
  const c = S.params.id ? S.contacts.find((x) => x.id === S.params.id) : null;
  const data = { name: $('#cname').value.trim(), number: $('#cnumber').value.replace(/\D/g, '') };
  if (c) data.id = c.id;
  const [ok, res] = await request(c ? 'updateContact' : 'addContact', data);
  if (!ok) return notify('contacts', 'Not saved', res || 'Could not save contact');
  S.contacts = arr(res);
  back();
}

// Bank -------------------------------------------------------------------------
VIEWS.bank = () => {
  if (!S.bank) { loadBank(); return appbar('Bank') + '<div class="empty">Loading…</div>'; }
  if (S.bank.error) return appbar('Bank') + `<div class="empty">${esc(S.bank.error)}</div>`;
  const b = S.bank;
  const invoices = arr(b.invoices && b.invoices.received);
  const history = arr(b.history);
  return appbar('Bank', { right: `<button class="iconbtn" data-act="bankrefresh">↻</button>` }) + `<div class="content">
    <div class="balance"><div class="lbl">Checking · ${esc(b.citizenid)}</div><div class="amt">${money(b.account && b.account.balance)}</div>
      <div class="small">Cash on hand ${money(b.cash)}</div></div>
    <div class="card">
      <div class="section-title" style="margin-top:0">Send money</div>
      <div class="field"><input type="text" id="tto" placeholder="Citizen ID or account number" maxlength="20"></div>
      <div class="row field"><input type="number" id="tamount" placeholder="Amount" min="1"><input type="text" id="tnote" placeholder="Note" maxlength="80"></div>
      <button class="btn primary block" data-act="transfer">Send</button>
    </div>
    <div class="section-title">Invoices${invoices.length ? ` (${invoices.length})` : ''}</div>
    ${invoices.length ? invoices.map((i) => `<div class="card"><div class="row" style="justify-content:space-between"><b>${money(i.amount)}</b>
      <span style="font-size:11px;color:var(--muted)">${esc(i.societyLabel || i.sender_name || '')}</span></div>
      <div style="font-size:12px;color:var(--muted);margin:4px 0 8px">${esc(i.reason)}</div>
      <button class="btn primary small" data-pay="${i.id}">Pay</button></div>`).join('') : '<div class="empty" style="padding:10px">No unpaid invoices</div>'}
    <div class="section-title">Recent activity</div>
    ${history.map((t) => `<div class="tx"><span class="r">${esc(t.reason || t.action)}</span>
      <span class="${t.action === 'remove' ? 'minus' : 'plus'}">${t.action === 'remove' ? '−' : '+'}${money(t.amount)}</span></div>`).join('') || '<div class="empty" style="padding:10px">No activity</div>'}
  </div>`;
};

async function loadBank() {
  const [data, err] = await request('hmrp-banking:server:mobile');
  S.bank = data || { error: err || 'Bank unavailable' };
  if (S.view === 'bank') render();
}

async function bankAction(action, data) {
  const [ok, msg, fresh] = await request('hmrp-banking:server:mobileAction', action, data);
  notify('bank', ok ? 'Done' : 'Failed', msg || '');
  if (fresh) { S.bank = fresh; if (S.view === 'bank') render(); }
  return ok;
}

// Services ---------------------------------------------------------------------
VIEWS.services = () => {
  if (!S.services) { loadServices(); return appbar('Services') + '<div class="empty">Loading…</div>'; }
  const svc = arr(S.services.services);
  const alerts = S.alerts;
  S.alertBadge = 0;
  return appbar('Services', { right: `<button class="iconbtn" data-act="svcrefresh">↻</button>` }) + `<div class="content">
    <div class="svc-grid">${svc.map((s) => `<div class="svc ${s.available ? '' : 'off'}" data-svc="${esc(s.job)}">
      <div class="sicon" style="background:${esc(s.color)}">${icon(s.icon)}</div>
      <div class="sname">${esc(s.label)}</div><div class="savail">${s.available ? `${s.available} available` : 'Unavailable'}</div></div>`).join('')}</div>
    ${S.services.myJob ? `<div class="section-title">Requests for you</div>${alerts.length ? alerts.map(alertHtml).join('') : '<div class="empty" style="padding:14px">No requests</div>'}` : ''}
  </div>`;
};

const alertHtml = (a) => `<div class="alert ${a.responder ? 'taken' : ''}">
  <div class="ah"><span>#${a.id} · ${esc(a.title || a.name || 'Unknown')}</span><span>${timeAgo(a.ts)}</span></div>
  <div class="am">${esc(a.message)}</div>
  ${a.responder ? `<div style="font-size:11px;color:var(--accent);margin-bottom:8px">Responding: ${esc(a.responder)}</div>` : ''}
  <div class="row">
    ${a.coords ? `<button class="btn small" data-gps="${a.coords.x},${a.coords.y}">GPS</button>` : ''}
    ${a.responder ? '' : `<button class="btn small primary" data-respond="${a.id}">Respond</button>`}
    ${a.number ? `<button class="btn small" data-thread="${esc(a.number)}">Message</button>` : ''}
  </div></div>`;

async function loadServices() {
  const [data] = await request('services');
  S.services = data || { services: [], alerts: [] };
  S.alerts = arr(S.services.alerts);
  if (S.view === 'services') render();
}

VIEWS.svcform = () => {
  const s = arr(S.services && S.services.services).find((x) => x.job === S.params.job) || { label: 'Service' };
  return appbar(s.label, { center: true }) + `<div class="content">
    ${arr(s.reasons).length ? `<div class="row" style="flex-wrap:wrap;gap:6px;margin-bottom:10px">${arr(s.reasons).map((r) => `<button class="btn small" data-reason="${esc(r)}">${esc(r)}</button>`).join('')}</div>` : ''}
    <div class="field"><label>What do you need?</label><textarea id="svcmsg" rows="5" maxlength="300" placeholder="Describe the situation"></textarea></div>
    <div class="toggle" data-act="svcloc"><span>Share my location</span><span class="switch ${S.params.share !== false ? 'on' : ''}" id="svclocsw"></span></div>
    <button class="btn primary block" style="margin-top:14px" data-act="svcsend">Send request</button></div>`;
};

// Feed -------------------------------------------------------------------------
VIEWS.feed = () => {
  S.feedBadge = 0;
  if (!S.feed) { loadFeed(); return appbar(S.feedName) + '<div class="empty">Loading…</div>'; }
  return appbar(S.feedName) + `<div class="content">
    <div class="card"><textarea id="postinput" rows="3" maxlength="${S.limits.post}" placeholder="What's happening?"></textarea>
      <div class="row" style="justify-content:space-between;margin-top:8px"><span class="counter" id="postcount">0 / ${S.limits.post}</span>
      <button class="btn primary small" data-act="post">Post</button></div></div>
    ${S.feed.length ? S.feed.map((p) => `<div class="post"><div class="ph"><div class="avatar">${esc(initials(p.author))}</div>
      <div><div class="pn">${esc(p.author)}</div><div class="pu">${esc(p.handle)}</div></div>
      <div class="pt">${timeAgo(p.ts)}${p.mine ? `<button class="del" data-delpost="${p.id}">${icon('trash')}</button>` : ''}</div></div>
      <div class="pm">${esc(p.message)}</div></div>`).join('') : '<div class="empty">Nothing here yet. Be the first to post!</div>'}
  </div>`;
};

async function loadFeed() {
  const [list] = await request('feed');
  S.feed = arr(list);
  if (S.view === 'feed') render();
}

// Settings ---------------------------------------------------------------------
VIEWS.settings = () => appbar('Settings') + `<div class="content">
  <div class="card"><div style="font-weight:700">${esc(S.name)}</div><div style="font-size:12px;color:var(--muted);margin-top:2px">${esc(fmtNumber(S.number))}</div></div>
  <div class="toggle" data-setting="silent"><span>Silent mode</span><span class="switch ${S.settings.silent ? 'on' : ''}"></span></div>
  <div class="toggle" data-setting="hideNumber"><span>Hide my caller ID</span><span class="switch ${S.settings.hideNumber ? 'on' : ''}"></span></div>
  <div class="section-title">Volume</div><input type="range" id="vol" min="0" max="1" step="0.05" value="${S.settings.volume}">
  <div class="section-title">Wallpaper</div>
  <div class="wallpapers">${S.wallpapers.map((w, i) => `<div class="wp ${S.settings.wallpaper === i + 1 ? 'active' : ''}" data-wp="${i + 1}" style="background:${w}"></div>`).join('')}</div>
</div>`;

async function saveSettings() {
  const [ok, s] = await request('saveSettings', S.settings);
  if (ok && s) S.settings = s;
}

// ---------------------------------------------------------------------------
// Call screen
// ---------------------------------------------------------------------------
let callTimer = null;
function renderCall() {
  const el = $('#call');
  const pill = $('#callpill');
  const c = S.call;
  if (!c) { el.classList.add('hidden'); pill.classList.add('hidden'); el.innerHTML = ''; return; }
  pill.classList.toggle('hidden', !S.callHidden);
  pill.textContent = c.state === 'active' ? `In call · ${dur((Date.now() - c.start) / 1000)}` : 'Tap to return to call';
  if (S.callHidden) { el.classList.add('hidden'); return; }
  const who = c.hidden ? 'Unknown' : nameOf(c.number);
  const state = { outgoing: 'Calling…', incoming: 'Incoming call', active: dur((Date.now() - (c.start || Date.now())) / 1000), ended: c.reason || 'Call ended' }[c.state];
  el.innerHTML = `<div class="avatar">${esc(initials(who))}</div><div class="name">${esc(who)}</div><div class="state">${esc(state)}</div>
    <div class="actions">${c.state === 'incoming'
      ? `<button class="round red" data-act="hangup">${solid('phone')}</button><button class="round green" data-act="answer">${solid('phone')}</button>`
      : c.state === 'ended' ? '' : `<button class="round red" data-act="hangup">${solid('phone')}</button>`}</div>`;
  el.classList.remove('hidden');
}

function setCall(c) {
  S.call = c;
  clearInterval(callTimer); callTimer = null;
  if (c && c.state === 'active') callTimer = setInterval(renderCall, 1000);
  renderCall();
}

async function startCall(number) {
  number = String(number || '').replace(/\D/g, '');
  if (!number) return;
  if (S.call) return notify('phone', 'Phone', 'You are already in a call');
  S.callHidden = false;
  setCall({ number, state: 'outgoing' });
  startTone('ringback');
  const r = await post('startCall', { number });
  if (!S.call) return;
  if (!r || !r.ok) {
    stopTone();
    setCall({ number, state: 'ended', reason: (r && r.msg) || 'Call failed' });
    setTimeout(() => { if (S.call && S.call.state === 'ended') setCall(null); }, 2200);
    return;
  }
  S.call.id = r.call.id;
  if (S.call.cancel) post('hangup');
  S.recents = null;
}

function hangup() {
  if (!S.call) return;
  if (S.call.state === 'outgoing' && S.call.id === undefined) { S.call.cancel = true; }
  else post('hangup');
  stopTone();
}

// ---------------------------------------------------------------------------
// Render & events
// ---------------------------------------------------------------------------
function render(scrollTop) {
  const v = $('#view');
  const fn = VIEWS[S.view] || VIEWS.home;
  // keep what the player is typing across re-renders
  const keep = {};
  v.querySelectorAll('input[id],textarea[id]').forEach((i) => { keep[i.id] = i.value; });
  const focused = document.activeElement && document.activeElement.id;
  const prevScroll = $('.content', v) ? $('.content', v).scrollTop : 0;
  v.innerHTML = fn();
  Object.entries(keep).forEach(([id, val]) => { const i = document.getElementById(id); if (i && id !== 'csearch') i.value = val; });
  if (focused) { const f = document.getElementById(focused); if (f) { f.focus(); if (f.setSelectionRange && f.type === 'text') f.setSelectionRange(f.value.length, f.value.length); } }
  const t = $('#thread');
  if (t) t.scrollTop = t.scrollHeight;
  const content = $('.content', v);
  if (content && !scrollTop) content.scrollTop = prevScroll;
  renderCall();
}

// Garage -----------------------------------------------------------------------
const GSTATE = { garaged: ['Parked', '#34d399'], out: ['Out', '#60a5fa'], impound: ['Impounded', '#f59e0b'], workshop: ['At the mechanic', '#a78bfa'] };

VIEWS.garage = () => {
  const bar = appbar('Garage', { right: `<button class="iconbtn" data-act="garagerefresh">↻</button>` });
  if (!S.garage) { loadGarage(); return bar + '<div class="empty">Loading…</div>'; }
  if (S.garage.error) return bar + `<div class="empty">${esc(S.garage.error)}</div>`;
  const g = S.garage;
  const list = arr(g.vehicles);
  const info = g.valet
    ? `<div class="card" style="font-size:12px;color:var(--muted);line-height:1.5">Valet drops a vehicle off near you in about ${g.delay}s for ${money(g.valetFee)}${g.impoundFee ? ` (plus the ${money(g.impoundFee)} impound fee if it was impounded)` : ''}.</div>`
    : '';
  const cards = list.map((v) => {
    const [st, col] = GSTATE[v.state] || ['Unknown', '#9ca3af'];
    const where = v.state === 'garaged' || v.state === 'workshop' || v.state === 'impound' ? v.location : (v.occupied ? 'In use' : v.noValet ? 'Out' : 'Parked on the street');
    const canDeliver = g.valet && !v.noValet && !v.delivering && !v.occupied && v.state !== 'workshop';
    return `<div class="card">
      <div class="row" style="justify-content:space-between;align-items:flex-start">
        <div><div style="font-weight:700">${esc(v.label)}</div>
          <div style="font-size:11px;color:var(--muted);margin-top:2px;font-family:monospace;letter-spacing:.06em">${esc(v.plate)}</div></div>
        <span style="font-size:11px;font-weight:700;color:${col};background:${col}22;padding:3px 8px;border-radius:999px">${v.delivering ? 'On its way' : st}</span>
      </div>
      <div style="font-size:12px;color:var(--muted);margin:8px 0">${esc(where)} · Fuel ${v.fuel}% · Engine ${v.engine}%</div>
      <div class="row">
        ${g.locate ? `<button class="btn small" data-locate="${esc(v.plate)}">${icon('pin').replace('<svg', '<svg style="width:13px;height:13px;vertical-align:-2px"')} Locate</button>` : ''}
        ${g.valet && !v.noValet ? `<button class="btn primary small" data-deliver="${esc(v.plate)}" ${canDeliver ? '' : 'disabled'}>Deliver · ${money(v.fee)}</button>` : ''}
      </div></div>`;
  }).join('');
  return bar + `<div class="content">${info}${cards || '<div class="empty">You don\'t own any vehicles yet</div>'}</div>`;
};

async function loadGarage() {
  const [data, err] = await request('hmrp-garage:server:phoneList');
  S.garage = data || { error: err || 'Garage unavailable' };
  if (S.view === 'garage') render();
}

async function locateVehicle(plate) {
  const [ok, res] = await request('hmrp-garage:server:phoneLocate', plate);
  if (!ok) return notify('garage', 'Garage', res || 'Could not locate it');
  post('waypoint', { x: res.x, y: res.y });
  notify('garage', plate, `${res.label} · GPS set`);
}

function deliverVehicle(plate) {
  const g = S.garage; if (!g) return;
  const v = arr(g.vehicles).find((x) => x.plate === plate); if (!v) return;
  const pay = async (method) => {
    const [ok, msg] = await request('hmrp-garage:server:phoneDeliver', plate, method);
    notify('garage', ok ? 'Valet' : 'Not sent', msg || '');
    if (ok) { S.garage = null; setTimeout(() => { if (S.view === 'garage') { S.garage = null; render(); } }, 1500); }
  };
  modal('Valet delivery', `Bring your ${v.label} (${v.plate}) to you for ${money(v.fee)}?`, [
    { label: 'Cancel' },
    { label: `Cash (${money(g.cash)})`, cls: 'primary', onClick: () => pay('cash') },
    { label: `Bank (${money(g.bank)})`, cls: 'primary', onClick: () => pay('bank') },
  ]);
}

const actions = {
  back, home,
  backspace: () => { S.dial = S.dial.slice(0, -1); render(); },
  dialcall: () => startCall(S.dial),
  newmsg: () => go('newmsg'),
  newmsggo: () => { const n = $('#newnum').value.replace(/\D/g, ''); if (n) go('thread', { number: n }); },
  sendmsg: () => sendMessage('text'),
  sendloc: () => sendMessage('location'),
  delthread: () => confirmBox('Delete conversation?', 'This removes the messages from your phone.', 'Delete', async () => {
    await request('deleteConversation', S.params.number);
    S.conv = null; S.thread = null; back();
  }),
  addcontact: () => go('editcontact', {}),
  editcontact: () => go('editcontact', { id: S.params.id }),
  savecontact: saveContact,
  delcontact: () => confirmBox('Delete contact?', '', 'Delete', async () => {
    const [ok, list] = await request('deleteContact', S.params.id);
    if (ok) { S.contacts = arr(list); back(); }
  }),
  share: () => { post('shareNumber'); },
  bankrefresh: () => { S.bank = null; render(); },
  garagerefresh: () => { S.garage = null; render(); },
  transfer: () => {
    const to = $('#tto').value.trim(); const amount = Math.floor(Number($('#tamount').value));
    if (!to || !(amount > 0)) return notify('bank', 'Bank', 'Enter a recipient and amount');
    confirmBox('Send money?', `Send ${money(amount)} to ${to}?`, 'Send', async () => {
      if (await bankAction('transfer', { to, amount, note: $('#tnote') ? $('#tnote').value : '' })) { ['tto', 'tamount', 'tnote'].forEach((id) => { const i = $('#' + id); if (i) i.value = ''; }); }
    });
  },
  svcrefresh: () => { S.services = null; render(); },
  svcloc: () => { S.params.share = S.params.share === false; $('#svclocsw').classList.toggle('on', S.params.share !== false); },
  svcsend: async () => {
    const msg = $('#svcmsg').value.trim();
    const [ok, res] = await request('serviceRequest', S.params.job, msg, S.params.share !== false);
    notify('services', ok ? 'Request sent' : 'Not sent', res || '');
    if (ok) { S.services = null; back(); }
  },
  post: async () => {
    const i = $('#postinput'); const text = i.value.trim();
    if (!text) return;
    const [ok, res] = await request('post', text);
    if (!ok) return notify('feed', S.feedName, res || 'Could not post');
    i.value = '';
    S.feed = S.feed || []; S.feed.unshift(res); render();
  },
  answer: () => { if (S.call) { post('answer', { id: S.call.id }); stopTone(); } },
  hangup,
};

document.addEventListener('click', (e) => {
  const t = e.target.closest('[data-act],[data-app],[data-key],[data-tab],[data-call],[data-msg],[data-thread],[data-contact],[data-loc],[data-pay],[data-svc],[data-gps],[data-respond],[data-delpost],[data-setting],[data-wp],[data-locate],[data-deliver],[data-reason]');
  if (!t) return;
  const d = t.dataset;
  if (d.act) { if (actions[d.act]) actions[d.act](); return; }
  if (d.app) { if (d.app === 'services') S.alertBadge = 0; return go(d.app); }
  if (d.key !== undefined) { if (S.dial.length < 20) S.dial += d.key; return render(); }
  if (d.tab) { S.phoneTab = d.tab; if (d.tab === 'recents') S.recents = null; return render(); }
  if (d.msg) { e.stopPropagation(); return go('thread', { number: d.msg }); }
  if (d.call) return startCall(d.call);
  if (d.thread) return go('thread', { number: d.thread });
  if (d.contact) return go('contact', { id: Number(d.contact) });
  if (d.loc) { const [x, y] = d.loc.split(',').map(Number); return post('waypoint', { x, y }); }
  if (d.gps) { const [x, y] = d.gps.split(',').map(Number); return post('waypoint', { x, y }); }
  if (d.reason) { const m = $('#svcmsg'); if (m) { m.value = `${d.reason}: ${m.value.replace(/^[^:]{1,20}: /, '')}`; m.focus(); } return; }
  if (d.locate) return locateVehicle(d.locate);
  if (d.deliver) return deliverVehicle(d.deliver);
  if (d.pay) return confirmBox('Pay invoice?', '', 'Pay', () => { bankAction('payInvoice', { id: Number(d.pay) }); });
  if (d.svc) {
    const s = arr(S.services && S.services.services).find((x) => x.job === d.svc);
    if (s && !s.available) return notify('services', s.label, `No ${s.label} available right now`);
    return go('svcform', { job: d.svc, share: true });
  }
  if (d.respond) {
    return (async () => {
      const [ok, res] = await request('serviceRespond', Number(d.respond));
      if (!ok) return notify('services', 'Services', res || 'Failed');
      updateAlert(res);
      if (res.coords) post('waypoint', { x: res.coords.x, y: res.coords.y });
    })();
  }
  if (d.delpost) return confirmBox('Delete post?', '', 'Delete', async () => { await request('deletePost', Number(d.delpost)); });
  if (d.setting) { S.settings[d.setting] = !S.settings[d.setting]; render(); return saveSettings(); }
  if (d.wp) { S.settings.wallpaper = Number(d.wp); render(); return saveSettings(); }
});

document.addEventListener('input', (e) => {
  if (e.target.id === 'csearch') { S.contactSearch = e.target.value; const pos = e.target.selectionStart; render(); const i = $('#csearch'); i.value = S.contactSearch; i.focus(); i.setSelectionRange(pos, pos); }
  if (e.target.id === 'postinput') { const c = $('#postcount'); if (c) c.textContent = `${e.target.value.length} / ${S.limits.post}`; }
  if (e.target.id === 'msginput') { e.target.style.height = 'auto'; e.target.style.height = Math.min(90, e.target.scrollHeight) + 'px'; }
});
document.addEventListener('change', (e) => {
  if (e.target.id === 'vol') { S.settings.volume = Number(e.target.value); ding(); saveSettings(); }
});

document.addEventListener('keydown', (e) => {
  if (!S.open) return;
  const typing = ['INPUT', 'TEXTAREA'].includes(document.activeElement && document.activeElement.tagName);
  if (e.key === 'Escape') { e.preventDefault(); return post('close'); }
  if (e.key === 'Enter' && !e.shiftKey && document.activeElement && document.activeElement.id === 'msginput') { e.preventDefault(); return sendMessage('text'); }
  if (e.key === 'Enter' && document.activeElement && document.activeElement.id === 'newnum') return actions.newmsggo();
  if (typing) return;
  if (S.view === 'phone' && S.phoneTab === 'keypad') {
    if (/^[0-9]$/.test(e.key) && S.dial.length < 20) { S.dial += e.key; render(); }
    else if (e.key === 'Backspace') { S.dial = S.dial.slice(0, -1); render(); }
    else if (e.key === 'Enter') startCall(S.dial);
    return;
  }
  if (e.key === 'Backspace') back();
});

// tell the game when a text field has focus so typing doesn't move the character
document.addEventListener('focusin', (e) => { if (['INPUT', 'TEXTAREA'].includes(e.target.tagName) && e.target.type !== 'range') post('typing', true); });
document.addEventListener('focusout', (e) => { if (['INPUT', 'TEXTAREA'].includes(e.target.tagName)) post('typing', false); });

$('#homebar').addEventListener('click', () => { if (S.call && !S.callHidden && S.call.state !== 'ended') { S.callHidden = true; renderCall(); } home(); });
$('#callpill').addEventListener('click', () => { S.callHidden = false; renderCall(); });

function updateAlert(alert) {
  const i = S.alerts.findIndex((a) => a.id === alert.id);
  if (i >= 0) S.alerts[i] = alert;
  if (S.view === 'services') render();
}

// ---------------------------------------------------------------------------
// Messages from the game
// ---------------------------------------------------------------------------
const handlers = {
  init(d) {
    S.ready = true;
    S.number = d.number; S.name = d.name;
    S.settings = Object.assign(S.settings, d.settings || {});
    S.contacts = arr(d.contacts);
    S.unread = Number(d.unread) || 0;
    S.wallpapers = arr(d.wallpapers);
    S.apps = d.apps || {};
    S.limits = d.limits || S.limits;
    S.feedName = d.feedName || 'Pulse';
    APPS.feed.label = S.feedName;
    if (S.open) render();
  },
  open(d) {
    S.open = true;
    if (d && d.time) handlers.time(d.time);
    $('#peek').classList.add('hidden');
    $('#phone').classList.remove('hidden');
    if (S.view === 'messages') S.conv = null;
    if (S.view === 'thread') S.thread = null;
    render(true);
    if (S.call) { S.callHidden = false; renderCall(); }
    if (S.pendingContact) { const c = S.pendingContact; S.pendingContact = null; handlers.contactShared(c); }
  },
  close() {
    S.open = false;
    if (document.activeElement) document.activeElement.blur();
    $('#phone').classList.add('hidden');
    $('#banner').classList.add('hidden');
    closeModal();
  },
  reset() {
    handlers.close();
    stopTone();
    setCall(null);
    Object.assign(S, { ready: false, contacts: [], conv: null, thread: null, recents: null, feed: null, services: null, alerts: [], bank: null, garage: null,
      unread: 0, missed: 0, feedBadge: 0, alertBadge: 0, view: 'home', params: {}, stack: [], dial: '' });
  },
  time(t) {
    S.time = t;
    const c = $('#clock'); if (c) c.textContent = t;
    const big = $('.bigclock'); if (big) big.textContent = t;
  },
  message(m) {
    const viewing = S.open && S.view === 'thread' && S.params.number === m.sender;
    if (S.thread && S.thread.number === m.sender) S.thread.messages.push(m);
    if (viewing) {
      request('markRead', m.sender);
      render();
    } else {
      S.unread++;
      ding();
      notify('messages', nameOf(m.sender), m.kind === 'location' ? 'Shared a location' : m.message, () => go('thread', { number: m.sender }));
    }
    S.conv = null;
    if (S.open && (S.view === 'messages' || S.view === 'home')) render();
  },
  newPost(p) {
    if (S.feed) S.feed.unshift(p);
    if (S.open && S.view === 'feed') render(); else { S.feedBadge++; if (S.open && S.view === 'home') render(); }
  },
  postDeleted(id) {
    if (S.feed) S.feed = S.feed.filter((p) => p.id !== id);
    if (S.open && S.view === 'feed') render();
  },
  contactShared(c) {
    const known = S.contacts.find((x) => x.number === c.number);
    notify('contacts', 'Contact shared', `${c.name} · ${fmtNumber(c.number)}`, () => { if (!known) go('editcontact', { prefill: c }); });
    if (known) return;
    if (S.open) {
      modal('Save contact?', `${c.name} shared their number (${fmtNumber(c.number)}).`, [
        { label: 'Ignore' },
        { label: 'Save', cls: 'primary', onClick: () => { setTimeout(() => go('editcontact', { prefill: c }), 0); } },
      ]);
    } else {
      S.pendingContact = c;
    }
  },
  serviceAlert(a) {
    S.alerts.unshift(a);
    if (S.alerts.length > 25) S.alerts.pop();
    if (!(S.open && S.view === 'services')) S.alertBadge++;
    ding();
    notify('services', a.title || `Request #${a.id}`, a.message, () => go('services'));
    if (S.open && (S.view === 'services' || S.view === 'home')) render();
  },
  serviceUpdate: updateAlert,
  notify(n) { ding(); notify(n.icon && APPS[n.icon] ? n.icon : 'bell', n.title, n.text); },

  incomingCall(c) {
    S.callHidden = false;
    setCall({ id: c.id, number: c.number, hidden: c.hidden, state: 'incoming' });
    startTone('ring');
    if (!S.open) notify('phone', 'Incoming call', c.hidden ? 'Unknown' : nameOf(c.number));
  },
  callStarted(d) {
    if (!S.call || (S.call.id !== undefined && S.call.id !== d.id)) return;
    stopTone();
    S.call.id = d.id;
    S.call.state = 'active';
    S.call.start = Date.now();
    setCall(S.call);
  },
  callEnded(d) {
    if (!S.call) return;
    stopTone();
    if (S.call.state === 'incoming') { S.missed++; notify('phone', 'Missed call', S.call.hidden ? 'Unknown' : nameOf(S.call.number)); }
    S.callHidden = false;
    setCall(Object.assign(S.call, { state: 'ended', reason: d.reason }));
    S.recents = null;
    setTimeout(() => { if (S.call && S.call.state === 'ended') setCall(null); if (S.open && S.view === 'home') render(); }, 1800);
  },
};

window.addEventListener('message', (e) => {
  const m = e.data || {};
  const h = handlers[m.action];
  if (h) h(m.data);
});
