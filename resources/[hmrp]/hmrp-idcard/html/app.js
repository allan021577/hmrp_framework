'use strict';
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const svg = (body, vb = '0 0 24 24') => `<svg viewBox="${vb}" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${body}</svg>`;
const ICONS = {
  id: svg('<rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="11" r="2.2"/><path d="M5.8 16c.6-1.6 1.8-2.4 3.2-2.4s2.6.8 3.2 2.4M14.5 10h4M14.5 13h3"/>'),
  car: svg('<path d="M5 16h14M3.5 12.5 5.5 7a2 2 0 0 1 1.9-1.4h9.2A2 2 0 0 1 18.5 7l2 5.5V17a1 1 0 0 1-1 1h-1.5a1 1 0 0 1-1-1v-1H7v1a1 1 0 0 1-1 1H4.5a1 1 0 0 1-1-1z"/><circle cx="7.5" cy="12.8" r="1"/><circle cx="16.5" cy="12.8" r="1"/>'),
  gun: svg('<path d="M3 8h15l2-2h1v4h-3l-1 2h-4l-1 2h-2l-1 5H5l1-6H3z"/><path d="M12 12v2"/>'),
  medical: svg('<path d="M12 3v18M9 6.5c0-1.4 1.3-2.5 3-2.5s3 1.1 3 2.5S13.7 9 12 9s-3 1.1-3 2.5S10.3 14 12 14s3 1.1 3 2.5-1.3 2.5-3 2.5"/>'),
  shield: svg('<path d="M12 3 4.5 6v5.5c0 4.6 3.2 8.2 7.5 9.5 4.3-1.3 7.5-4.9 7.5-9.5V6z"/><path d="m12 8 1.2 2.5 2.8.4-2 1.9.5 2.7L12 14.2l-2.5 1.3.5-2.7-2-1.9 2.8-.4z"/>'),
  plane: svg('<path d="M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z"/>'),
  boat: svg('<path d="M2 20c2 1 4 1 6 0s4-1 6 0 4 1 6 0M4 16l-1-4h18l-2 4M6 12V8h8l3 4M10 8V4"/>'),
  deer: svg('<path d="M12 21v-5M8 9c-1.5 0-3-1-3.5-3M5 4.5 6.5 7M16 9c1.5 0 3-1 3.5-3M19 4.5 17.5 7M8 9h8l-1 4-3 3-3-3z"/><circle cx="10.5" cy="11" r=".6" fill="currentColor"/><circle cx="13.5" cy="11" r=".6" fill="currentColor"/>'),
  fish: svg('<path d="M3 12c3-4 7-5 10-5 3.5 0 6 2.5 7 5-1 2.5-3.5 5-7 5-3 0-7-1-10-5z"/><path d="M3 12 1 9M3 12l-2 3"/><circle cx="16" cy="11" r=".8" fill="currentColor"/>'),
};
const SILHOUETTE = '<svg viewBox="0 0 100 120" fill="currentColor"><circle cx="50" cy="42" r="22"/><path d="M8 120c0-26 19-42 42-42s42 16 42 42z"/></svg>';
const STAMP = { expired: 'EXPIRED', revoked: 'REVOKED', invalid: 'INVALID' };
const SEX = { M: 'Male', F: 'Female' };

/** MM/DD/YYYY from YYYY-MM-DD (anything else is shown as given) */
function date(v) {
  const m = /^(\d{4})-(\d{2})-(\d{2})/.exec(String(v || ''));
  return m ? `${m[2]}/${m[3]}/${m[1]}` : (v || '—');
}

function barcode(seed) {
  let h = 0;
  for (const ch of String(seed || 'HMRP')) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
  let out = '';
  for (let i = 0; i < 46; i++) {
    h = (h * 1103515245 + 12345) >>> 0;
    const w = 1 + (h >>> 29) % 3;
    out += `<i style="width:${w}px;margin-right:${1 + ((h >>> 26) % 2)}px"></i>`;
  }
  return out;
}

function field(label, value, cls = '') {
  return `<div class="${cls}"><span>${esc(label)}</span><b>${esc(value || '—')}</b></div>`;
}

let hideTimer = null;

function show(c) {
  clearTimeout(hideTimer);
  const card = $('card');
  card.classList.remove('out', 'hidden');
  card.style.animation = 'none'; void card.offsetWidth; card.style.animation = '';
  const t = c.theme || {};
  card.style.setProperty('--header', t.header || '#1f3a68');
  card.style.setProperty('--accent', t.accent || '#5b8def');
  $('title').textContent = c.title || `${c.server} ${c.label}`;
  $('badge').textContent = c.short || '';
  $('emblem').innerHTML = ICONS[c.icon] || ICONS.id;
  $('watermark').innerHTML = ICONS[c.icon] || ICONS.id;
  $('name').textContent = c.name || 'Unknown';
  $('sig').textContent = c.name || '';
  $('photo').removeAttribute('src');
  $('photo').parentElement.classList.remove('has');
  $('nophoto').innerHTML = SILHOUETTE;

  let rows = field('Date of birth', date(c.dob)) + field('Sex', SEX[c.gender] || c.gender);
  if (c.department) rows += field('Department', c.department, 'wide') + field('Rank', c.rank);
  else if (c.class) rows += field('Class', c.class);
  rows += field('License no.', c.number, c.department || c.class ? 'mono' : 'mono');
  rows += field('Issued', date(c.issued)) + field('Expires', c.expires ? date(c.expires) : 'Never');
  if (!c.department && !c.class) rows += field('Citizen ID', c.citizenid, 'mono');
  $('grid').innerHTML = rows;
  $('barcode').innerHTML = barcode(c.number);

  const stamp = STAMP[c.status];
  $('stamp').classList.toggle('hidden', !stamp);
  if (stamp) $('stamp').textContent = stamp;
}

function photo(url) {
  const img = $('photo');
  img.onload = () => img.parentElement.classList.add('has');
  img.src = url;
}

function hide() {
  const card = $('card');
  if (card.classList.contains('hidden')) return;
  card.classList.add('out');
  hideTimer = setTimeout(() => card.classList.add('hidden'), 250);
}

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'show') show(m.card || {});
  else if (m.action === 'photo') photo(m.url);
  else if (m.action === 'hide') hide();
});
