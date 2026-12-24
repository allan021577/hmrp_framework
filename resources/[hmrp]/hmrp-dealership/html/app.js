'use strict';
const RES = 'hmrp-dealership';
const $ = (id) => document.getElementById(id);
const money = (n) => '$' + Math.round(Number(n) || 0).toLocaleString('en-US');
const post = (name, data) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data ?? {}) }).then((r) => r.json()).catch(() => null);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const svg = (d) => `<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
const LOGO = {
  car: svg('<path d="M5 17h14M3 13l2-6a2 2 0 0 1 2-1.5h10A2 2 0 0 1 19 7l2 6v4a1 1 0 0 1-1 1h-1a1 1 0 0 1-1-1v-1H6v1a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/><circle cx="7.5" cy="13.5" r="1"/><circle cx="16.5" cy="13.5" r="1"/>'),
  boat: svg('<path d="M2 20c2 1 4 1 6 0s4-1 6 0 4 1 6 0M4 16l-1-4h18l-2 4M6 12V8h8l3 4M10 8V4"/>'),
  air: svg('<path d="M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z"/>'),
};
const WORDS = {
  car: { test: 'Test drive', where: 'It will be waiting outside.', back: 'Get back in the vehicle' },
  boat: { test: 'Test drive', where: 'It will be waiting on the water by the dock.', back: 'Get back in the boat' },
  air: { test: 'Test flight', where: 'It will be waiting on the apron.', back: 'Get back in the aircraft' },
};
let kind = 'car';      // kept after the catalog closes, for the test drive timer
const words = () => WORDS[kind] || WORDS.car;

let S = null;          // data from the server
let cat = 'All';
let sel = null;        // selected vehicle
let color = null;      // selected colour id
let busy = false;
let pending = null;    // payment method waiting for confirmation

function filtered() {
  const q = $('search').value.trim().toLowerCase();
  return S.vehicles.filter((v) => (cat === 'All' || v.category === cat) &&
    (!q || v.label.toLowerCase().includes(q) || v.model.toLowerCase().includes(q)));
}

function renderCats() {
  $('cats').innerHTML = ['All', ...S.categories]
    .filter((c) => c === 'All' || S.vehicles.some((v) => v.category === c))
    .map((c) => `<button data-c="${esc(c)}" class="${c === cat ? 'on' : ''}">${esc(c)}</button>`).join('');
}

function renderList() {
  const list = filtered().sort((a, b) => a.price - b.price);
  $('vehicles').innerHTML = list.length ? list.map((v) => `
    <div class="veh ${sel && sel.model === v.model ? 'on' : ''}" data-m="${esc(v.model)}">
      <div><div class="n">${esc(v.label)}</div><div class="c">${esc(v.category)}</div></div>
      <div class="p">${money(v.price)}</div>
    </div>`).join('') : '<div class="empty">No vehicles match.</div>';
}

function renderColors() {
  $('colors').innerHTML = S.colors.map((c) =>
    `<button data-id="${c.id}" title="${esc(c.name)}" class="${c.id === color ? 'on' : ''}" style="background:${esc(c.hex)}"></button>`).join('');
  const c = S.colors.find((x) => x.id === color);
  $('cname').textContent = c ? c.name : '';
}

function renderWallet() {
  $('cash').textContent = money(S.cash);
  $('bank').textContent = money(S.bank);
  const price = sel ? sel.price : Infinity;
  $('buycash').disabled = busy || !sel || !S.payment.cash || S.cash < price;
  $('buybank').disabled = busy || !sel || !S.payment.bank || S.bank < price;
  $('buycash').classList.toggle('hidden', !S.payment.cash);
  $('buybank').classList.toggle('hidden', !S.payment.bank);
  $('test').classList.toggle('hidden', !S.testDrive);
  $('test').disabled = busy || !sel;
  if (S.testDrive) $('test').textContent = `${words().test} (${S.testDrive}s)`;
}

function setStats(st) {
  const set = (k, v, txt) => { $('s' + k).style.width = `${Math.max(0, Math.min(100, v || 0))}%`; $('v' + k).textContent = txt; };
  st = st || {};
  set('speed', st.speed, `${st.topSpeed || 0} mph`);
  set('accel', st.accel, st.accel ?? 0);
  set('brake', st.brake, st.brake ?? 0);
  set('grip', st.grip, st.grip ?? 0);
  $('seats').textContent = `${st.seats || 0} seats`;
}

async function select(model) {
  const v = S.vehicles.find((x) => x.model === model);
  if (!v) return;
  sel = v;
  $('error').textContent = '';
  $('dcat').textContent = v.category;
  $('dname').textContent = v.label;
  $('dprice').textContent = money(v.price);
  renderList();
  renderWallet();
  const st = await post('select', { model, color });
  if (sel === v) setStats(st);
}

function open(data, selected) {
  S = data;
  cat = 'All';
  busy = false;
  color = S.colors[0] ? S.colors[0].id : null;
  $('title').textContent = S.label;
  kind = S.kind || 'car';
  $('logo').innerHTML = LOGO[kind] || LOGO.car;
  $('tlabel').textContent = words().test;
  $('search').value = '';
  $('confirm').classList.add('hidden');
  renderCats();
  renderColors();
  renderList();
  $('shop').classList.remove('hidden');
  const first = (selected && S.vehicles.find((v) => v.model === selected)) || [...S.vehicles].sort((a, b) => a.price - b.price)[0];
  if (first) {
    if (selected) { cat = first.category; renderCats(); }
    select(first.model);
  }
  setTimeout(() => {
    const el = document.querySelector('.veh.on');
    if (el) el.scrollIntoView({ block: 'center' });
  }, 0);
}

function close() {
  $('shop').classList.add('hidden');
  S = null; sel = null;
}

function askBuy(method) {
  if (!sel || busy) return;
  pending = method;
  const c = S.colors.find((x) => x.id === color);
  $('ctext').innerHTML = `Buy the <b>${esc(sel.label)}</b>${c ? ` in ${esc(c.name)}` : ''} for <b>${money(sel.price)}</b> ${method === 'cash' ? 'in cash' : 'from your bank'}?<br>${words().where}`;
  $('cyes').className = `btn ${method}`;
  $('confirm').classList.remove('hidden');
}

async function buy() {
  $('confirm').classList.add('hidden');
  if (!sel || busy || !pending) return;
  busy = true; renderWallet();
  const res = await post('buy', { model: sel.model, color, method: pending });
  pending = null;
  busy = false;
  if (!S) return;
  if (!res || !res.ok) { $('error').textContent = (res && res.error) || 'Purchase failed'; renderWallet(); }
}

async function testDrive() {
  if (!sel || busy) return;
  busy = true; renderWallet();
  await post('testDrive', { model: sel.model, color });
  busy = false;
}

function timer(d) {
  if (!d) return $('timer').classList.add('hidden');
  $('timer').classList.remove('hidden');
  const m = Math.floor(d.left / 60), s = d.left % 60;
  $('tval').textContent = `${m}:${String(s).padStart(2, '0')}`;
  $('tbar').style.width = `${(d.left / Math.max(1, d.total)) * 100}%`;
  $('timer').classList.toggle('low', d.left <= 10);
  const g = d.grace !== null && d.grace !== undefined;
  $('tgrace').classList.toggle('hidden', !g);
  if (g) $('tgrace').textContent = `${words().back}: ${d.grace}s`;
}

// Events --------------------------------------------------------------------
$('cats').addEventListener('click', (e) => {
  const b = e.target.closest('button'); if (!b) return;
  cat = b.dataset.c; renderCats(); renderList();
});
$('vehicles').addEventListener('click', (e) => {
  const el = e.target.closest('.veh'); if (el) select(el.dataset.m);
});
$('search').addEventListener('input', renderList);
$('colors').addEventListener('click', (e) => {
  const b = e.target.closest('button'); if (!b) return;
  color = Number(b.dataset.id); renderColors(); post('color', { id: color });
});
$('close').addEventListener('click', () => post('close'));
$('buycash').addEventListener('click', () => askBuy('cash'));
$('buybank').addEventListener('click', () => askBuy('bank'));
$('cyes').addEventListener('click', buy);
$('cno').addEventListener('click', () => { pending = null; $('confirm').classList.add('hidden'); });
$('test').addEventListener('click', testDrive);

// Drag the empty area to turn the vehicle
let dragX = null;
$('drag').addEventListener('mousedown', (e) => { dragX = e.clientX; post('rotate', { dx: 0, dragging: true }); });
window.addEventListener('mousemove', (e) => {
  if (dragX === null) return;
  const dx = e.clientX - dragX; dragX = e.clientX;
  if (dx) post('rotate', { dx, dragging: true });
});
window.addEventListener('mouseup', () => { if (dragX !== null) { dragX = null; post('rotate', { dx: 0, dragging: false }); } });

document.addEventListener('keydown', (e) => {
  if (e.key !== 'Escape' || !S) return;
  if (!$('confirm').classList.contains('hidden')) { pending = null; $('confirm').classList.add('hidden'); return; }
  post('close');
});

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'open') open(m.data, m.selected);
  else if (m.action === 'close') close();
  else if (m.action === 'timer') timer(m.data);
});
