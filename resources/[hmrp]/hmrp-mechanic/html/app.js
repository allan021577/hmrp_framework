'use strict';
const RES = 'hmrp-mechanic';
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const money = (n) => '$' + Math.round(Number(n) || 0).toLocaleString('en-US');
const arr = (v) => Array.isArray(v) ? v : (v && typeof v === 'object' ? Object.keys(v).sort((a, b) => a - b).map((k) => v[k]) : []);
const post = (name, data) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data ?? {}) }).then((r) => r.json()).catch(() => null);
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const hexToRgb = (h) => { const n = parseInt(h.slice(1), 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255]; };
const rgbToHex = (c) => '#' + arr(c).slice(0, 3).map((v) => Math.max(0, Math.min(255, Number(v) || 0)).toString(16).padStart(2, '0')).join('');

let view = null;

const VIEW_IDS = ['customs', 'tablet', 'menu', 'laptop', 'bookin'];
function show(v) {
  view = v;
  VIEW_IDS.forEach((id) => $(id).classList.toggle('hidden', id !== v));
}
function hideAll() { view = null; VIEW_IDS.forEach((id) => $(id).classList.add('hidden')); }

// =========================================================== chameleon swatches
const WORD = {
  red: '#c8102e', wine: '#6b1030', purple: '#7a2bd6', blue: '#2563eb', green: '#16a34a', lime: '#84cc16', copper: '#b87333',
  bronze: '#8c6239', champagne: '#e8d3a3', gold: '#d4a72c', brown: '#7a4b22', turquoise: '#14b8a6', teal: '#0f766e', cyan: '#06b6d4',
  pink: '#ec4899', magenta: '#d01ac0', yellow: '#facc15', burgundy: '#6d0f2a', orange: '#f97316', white: '#f5f5f5', black: '#0b0b0f',
  graphite: '#3a3d44', cream: '#f2e6c9', oil: '#2b2f6b',
};
const RAINBOW = '#ff3b3b,#ffb03b,#f7f03b,#3bff6b,#3bc8ff,#7a3bff,#ff3bd2';
const SPECIAL = {
  'Monochrome': '#111,#fff,#111', 'Night & Day': '#0b1340,#7fb3ff,#ffe9a8', 'The Verlierer': '#111,#c8102e,#d4a72c', 'Sprunk Extreme': '#1fa34a,#c8f542,#fff',
  'Vice City': '#ff4fd8,#3be3ff,#ffb03b', 'Synthwave Nights': '#2b0b5a,#ff2fb0,#2fd4ff', 'Four Seasons': '#7bd389,#f7d046,#e2702a,#9ec9ff',
  'Maisonette 9 Throwback': '#e0c39a,#2e5c8a,#d14b4b', 'Bubblegum': '#ff8ad8,#a6e3ff,#ffe9fb', 'Full Rainbow': RAINBOW, 'Sunsets': '#ff6b3b,#ff3b8a,#5a2bd6',
  'The Seven': '#0b0b0f,#7a2bd6,#c8102e', 'Kamen Rider': '#1fa34a,#c8102e,#111', 'Chromatic Aberration': '#ff2f2f,#2fff8a,#2f6bff', "It's Christmas": '#c8102e,#f5f5f5,#16a34a',
  'Temperature': '#2f6bff,#f5f5f5,#ff3b3b',
};
function chamBg(name) {
  if (SPECIAL[name]) return `linear-gradient(135deg,${SPECIAL[name]})`;
  const lower = name.toLowerCase();
  if (lower.includes('rainbow')) return `linear-gradient(135deg,${RAINBOW})`;
  const flip = name.match(/^(\w+)\/(\w+) Flip$/);
  if (flip) return `linear-gradient(135deg,${WORD[flip[1].toLowerCase()] || '#888'},${WORD[flip[2].toLowerCase()] || '#888'})`;
  const word = Object.keys(WORD).find((w) => lower.includes(w)) || 'graphite';
  const base = WORD[word];
  if (lower.includes('holographic')) return `linear-gradient(135deg,${base},#9ff,#f9f,#ff9,${base})`;
  if (lower.includes('prismatic')) return `linear-gradient(135deg,${base},#c7f9ff,#ffd1f7,${base})`;
  if (lower.includes('light') || lower.includes('baby') || lower.includes('cute')) return `linear-gradient(135deg,#fff,${base},#fff)`;
  if (lower.includes('dark')) return `linear-gradient(135deg,#000,${base},#000)`;
  return `linear-gradient(135deg,${base},#fff6,${base})`;
}

// =========================================================== customs
const CS = { data: null, path: [], summary: { lines: [], total: 0, pay: 0 }, paintTab: {}, busy: false };

const catOf = (id) => arr(CS.data.categories).find((c) => c.id === id);
const itemOf = (cat, key) => arr(cat.items).find((i) => i.key === key);

function optLabel(item) {
  const v = item.current;
  if (item.type === 'list') { const o = arr(item.options).find((x) => same(x.value, v)); return o ? o.label : ''; }
  if (item.type === 'paint') {
    if (v && v.kind === 'custom') return 'Custom ' + rgbToHex(v.rgb);
    for (const g of arr(item.groups)) { const c = arr(g.colors).find((x) => v && x.id === v.id); if (c) return c.label; }
    return '';
  }
  if (item.type === 'swatch') { const c = arr(item.colors).find((x) => x.id === v); return c ? c.label : ''; }
  if (item.type === 'rgb') return v ? rgbToHex(v) : '';
  if (item.type === 'neon') { const n = arr(v).filter(Boolean).length; return n ? `${n} side${n > 1 ? 's' : ''}` : 'None'; }
  return '';
}

async function preview(item, value) {
  item.current = value;
  const res = await post('customsPreview', { key: item.key, value, label: item.label });
  if (res && res.summary) CS.summary = res.summary;
  if (res && res.refresh) {
    for (const c of arr(CS.data.categories)) {
      const it = itemOf(c, res.refresh.key);
      if (it) { it.options = res.refresh.options; it.current = res.refresh.current; }
    }
  }
  renderCustoms();
}

function renderCrumbs() {
  const [catId, key] = CS.path;
  let html = '';
  if (catId) {
    html += `<button data-c="back">‹ Back</button>`;
    const cat = catOf(catId);
    html += `<span>${esc(cat.label)}</span>`;
    if (key) html += `<span>›</span><b>${esc(itemOf(cat, key).label)}</b>`;
  } else html = '<span>Choose a category</span>';
  $('crumbs').innerHTML = html;
}

function renderCustoms() {
  const d = CS.data; if (!d) return;
  renderCrumbs();
  const [catId, key] = CS.path;
  let html = '';
  if (!catId) {
    html = arr(d.categories).map((c) => `<div class="row ${c.locked ? 'locked' : ''}" data-cat="${esc(c.id)}">
      <div><div>${esc(c.label)}</div><div class="sub">${c.locked ? 'Needs a higher grade' : `${arr(c.items).length} options`}</div></div><span class="chev">›</span></div>`).join('');
  } else if (!key) {
    const cat = catOf(catId);
    html = arr(cat.items).map((it) => `<div class="row" data-item="${esc(it.key)}">
      <div><div>${esc(it.label)}</div><div class="sub">${esc(optLabel(it))}</div></div>
      <span>${CS.summary.lines.some((l) => l.key === it.key) ? '<span class="owned">CHANGED</span>' : ''} <span class="chev">›</span></span></div>`).join('');
  } else {
    const it = itemOf(catOf(catId), key);
    html = renderItem(it);
  }
  $('cbody').innerHTML = html;
  // cart
  const lines = CS.summary.lines || [];
  $('cart').innerHTML = lines.map((l) => `<div><span>${esc(l.label)}</span><span>${money(l.price)}</span></div>`).join('');
  $('cartcount').textContent = lines.length ? `${lines.length} change${lines.length > 1 ? 's' : ''}${d.mode === 'self' ? ` · self-service x${d.markup}` : ''}` : 'No changes';
  $('carttotal').textContent = money(d.mode === 'self' ? CS.summary.pay : CS.summary.total);
  $('cfinish').disabled = !lines.length || CS.busy;
}

function renderItem(it) {
  if (it.type === 'list') {
    return arr(it.options).map((o, i) => `<div class="row ${same(o.value, it.current) ? 'on' : ''}" data-opt="${i}">
      <span>${esc(o.label)}</span>${o.color ? `<span class="sw" style="width:18px;height:18px;background:${esc(o.color)}"></span>` : ''}
      <span class="price">${same(o.value, it.current) ? 'Installed' : money(o.price)}</span></div>`).join('');
  }
  if (it.type === 'swatch') {
    const c = arr(it.colors).find((x) => x.id === it.current);
    return `<div class="pinfo"><span>${arr(it.colors).length} colours</span><b>${money(it.price)}</b></div>
      <div class="swatches">${arr(it.colors).map((x) => `<div class="sw ${x.id === it.current ? 'on' : ''}" data-sw="${x.id}" title="${esc(x.label)}" style="background:${esc(x.hex)}"></div>`).join('')}</div>
      <div class="selname">${esc(c ? c.label : '')}</div>`;
  }
  if (it.type === 'paint') {
    const groups = arr(it.groups);
    const cur = it.current || {};
    const tab = CS.paintTab[it.key] || (cur.kind && (cur.kind === 'custom' || groups.some((g) => g.id === cur.kind)) ? cur.kind : 'metallic');
    CS.paintTab[it.key] = tab;
    const tabs = `<div class="ptabs">${groups.map((g) => `<button data-ptab="${g.id}" class="${tab === g.id ? 'on' : ''}">${esc(g.label)}</button>`).join('')}
      <button data-ptab="custom" class="${tab === 'custom' ? 'on' : ''}">Custom</button></div>`;
    if (tab === 'custom') {
      const hex = cur.kind === 'custom' ? rgbToHex(cur.rgb) : '#ff7a00';
      return tabs + `<div class="pinfo"><span>Any colour you like</span><b>${money(it.customPrice)}</b></div>
        <div class="rgbbox"><input type="color" id="rgbpick" value="${hex}"><span style="font-size:12px;color:#a1a9b6">Pick a colour, it shows on the car right away</span></div>`;
    }
    const g = groups.find((x) => x.id === tab);
    const sel = arr(g.colors).find((x) => cur.kind === g.id && x.id === cur.id);
    const shifting = tab === 'chameleon' || tab === 'flip';
    const note = tab === 'chameleon' ? ' · shifts colour with the light' : tab === 'flip' ? ' · the pearl coat shows as the light moves (sets the pearlescent too)' : '';
    const bg = (x) => tab === 'chameleon' ? chamBg(x.label) : x.hex2 ? `linear-gradient(135deg,${esc(x.hex)},${esc(x.hex2)},${esc(x.hex)})` : esc(x.hex);
    return tabs + `<div class="pinfo"><span>${arr(g.colors).length} ${esc(g.label.toLowerCase())} paints${note}</span><b>${money(g.price)}</b></div>
      <div class="swatches">${arr(g.colors).map((x) => `<div class="sw ${shifting ? 'cham' : ''} ${cur.kind === g.id && x.id === cur.id ? 'on' : ''}" data-paint="${x.id}" data-kind="${g.id}" title="${esc(x.label)}"
        style="background:${bg(x)}"></div>`).join('')}</div>
      <div class="selname">${esc(sel ? sel.label : '')}</div>`;
  }
  if (it.type === 'rgb') {
    const presets = ['#ffffff', '#ff2a2a', '#ff8a1f', '#ffe82a', '#7dff2a', '#2affc8', '#2f6bff', '#a02aff', '#ff2aa8', '#111111'];
    const hex = it.current ? rgbToHex(it.current) : '#ffffff';
    return `<div class="pinfo"><span>Presets or pick your own</span><b>${money(it.price)}</b></div>
      <div class="swatches">${presets.map((p) => `<div class="sw ${p === hex ? 'on' : ''}" data-rgb="${p}" style="background:${p}"></div>`).join('')}</div>
      <div class="rgbbox"><input type="color" id="rgbpick" value="${hex}"><span style="font-size:12px;color:#a1a9b6">Custom colour</span></div>`;
  }
  if (it.type === 'neon') {
    const v = arr(it.current).length ? arr(it.current) : [false, false, false, false];
    const names = ['Left', 'Right', 'Front', 'Back'];
    return `<div class="pinfo"><span>Pick the sides</span><b>${money(it.price)} per side</b></div>
      <div class="neon">${names.map((n, i) => `<div class="row ${v[i] ? 'on' : ''}" data-neon="${i}"><span>${n}</span><span class="price">${v[i] ? 'On' : 'Off'}</span></div>`).join('')}</div>
      <div class="row" data-neonall="1" style="margin-top:6px"><span>All sides</span><span class="chev">›</span></div>`;
  }
  return '';
}

function openCustoms(d) {
  CS.data = d; CS.path = []; CS.summary = { lines: [], total: 0, pay: 0 }; CS.paintTab = {}; CS.busy = false;
  $('cshop').textContent = d.shop || '';
  $('cveh').textContent = d.vehicle || 'Vehicle';
  $('cplate').textContent = d.plate || '';
  $('checkout').classList.add('hidden');
  show('customs');
  renderCustoms();
}

function checkout() {
  const d = CS.data; const s = CS.summary;
  let body;
  if (d.mode === 'self') {
    body = `<h3>Pay for the work</h3><p>${s.lines.length} change(s), self-service price <b>${money(s.pay)}</b>.</p>
      <div class="grid2"><button class="btn green" data-pay="cash" ${d.cash < s.pay ? 'disabled' : ''}>Cash (${money(d.cash)})</button>
      <button class="btn blue" data-pay="bank" ${d.bank < s.pay ? 'disabled' : ''}>Bank (${money(d.bank)})</button></div>`;
  } else {
    const parts = Math.floor(s.total * (d.partsCost || 0));
    const customers = arr(d.customers);
    body = `<h3>Finish the job</h3><p>Total <b>${money(s.total)}</b>. Parts cost the shop <b>${money(parts)}</b> (account ${money(d.balance)}).</p>
      <div class="opts">${customers.map((c, i) => `<label class="row ${i === 0 ? 'on' : ''}" data-cust="${c.id}"><span>Invoice ${esc(c.name)}</span><span class="price">${money(s.total)}</span></label>`).join('')}
        <label class="row ${customers.length ? '' : 'on'}" data-cust="0"><span>No invoice (shop job)</span><span class="price">$0</span></label></div>
      <button class="btn primary block" data-act="confirm" ${parts > d.balance ? 'disabled' : ''}>Install</button>`;
  }
  $('checkout').innerHTML = `<div class="box">${body}<div class="err" id="cerr"></div>
    <button class="btn block" style="margin-top:8px" data-act="cback">Back</button></div>`;
  $('checkout').classList.remove('hidden');
}

async function finish(payment) {
  if (CS.busy) return;
  CS.busy = true;
  const res = await post('customsFinish', { payment });
  CS.busy = false;
  if (!res || !res.ok) { const e = $('cerr'); if (e) e.textContent = (res && res.error) || 'Failed'; }
}

$('customs').addEventListener('click', (e) => {
  const t = e.target.closest('[data-c],[data-cat],[data-item],[data-opt],[data-sw],[data-paint],[data-ptab],[data-rgb],[data-neon],[data-neonall],[data-pay],[data-cust],[data-act]');
  if (!t || !CS.data) return;
  const d = t.dataset;
  const [catId, key] = CS.path;
  const cat = catId && catOf(catId);
  const it = cat && key && itemOf(cat, key);
  if (d.act === 'ccancel') return post('customsCancel');
  if (d.act === 'cback') return $('checkout').classList.add('hidden');
  if (d.act === 'confirm') {
    const sel = $('checkout').querySelector('[data-cust].on');
    const cust = sel ? Number(sel.dataset.cust) : 0;
    return finish(cust ? { method: 'invoice', customer: cust } : { method: 'shop' });
  }
  if (d.pay) return finish({ method: d.pay });
  if (d.cust !== undefined) { $('checkout').querySelectorAll('[data-cust]').forEach((x) => x.classList.toggle('on', x === t)); return; }
  if (d.c === 'back') {
    CS.path = key ? [catId] : [];
    renderCustoms();
    return;
  }
  if (d.cat) {
    const c = catOf(d.cat);
    if (c.locked) return;
    CS.path = [d.cat];
    post('customsCamera', { preset: c.camera || 'side', lights: d.cat === 'lights' });
    return renderCustoms();
  }
  if (d.item) {
    CS.path = [catId, d.item];
    const i = itemOf(cat, d.item);
    if (i.camera) post('customsCamera', { preset: i.camera });
    return renderCustoms();
  }
  if (!it) return;
  if (d.opt !== undefined) return preview(it, arr(it.options)[Number(d.opt)].value);
  if (d.sw !== undefined) return preview(it, Number(d.sw));
  if (d.ptab) { CS.paintTab[it.key] = d.ptab; return renderCustoms(); }
  if (d.paint !== undefined) return preview(it, { kind: d.kind, id: Number(d.paint) });
  if (d.rgb) return preview(it, hexToRgb(d.rgb));
  if (d.neon !== undefined) { const v = arr(it.current).length ? arr(it.current).slice() : [false, false, false, false]; v[Number(d.neon)] = !v[Number(d.neon)]; return preview(it, v); }
  if (d.neonall) return preview(it, [true, true, true, true]);
});

$('customs').addEventListener('change', (e) => {
  if (e.target.id !== 'rgbpick' || !CS.data) return;
  const [catId, key] = CS.path;
  const it = itemOf(catOf(catId), key);
  const rgb = hexToRgb(e.target.value);
  if (it.type === 'paint') preview(it, { kind: 'custom', rgb });
  else preview(it, rgb);
});

$('cfinish').addEventListener('click', checkout);

let drag = null;
$('drag').addEventListener('mousedown', (e) => { drag = { x: e.clientX, y: e.clientY }; });
window.addEventListener('mouseup', () => { drag = null; });
window.addEventListener('mousemove', (e) => {
  if (!drag || view !== 'customs') return;
  const dx = e.clientX - drag.x, dy = e.clientY - drag.y;
  drag = { x: e.clientX, y: e.clientY };
  if (dx || dy) post('customsCamera', { dx, dy });
});
$('drag').addEventListener('wheel', (e) => { post('customsCamera', { zoom: e.deltaY }); });

// =========================================================== tablet
const TB = { tab: 'diag', diag: null, office: null, order: {} };

const barColor = (v) => v > 60 ? '#34c47c' : v > 30 ? '#f5b041' : '#ef5350';

function tabletTabs() {
  const tabs = [];
  if (TB.diag) { tabs.push(['diag', 'Diagnostics']); tabs.push(['history', 'Service history']); }
  if (TB.office) { tabs.push(['orders', 'Parts orders']); tabs.push(['workorders', 'Work orders']); if (TB.office.isBoss) tabs.push(['business', 'Business']); }
  $('ttabs').innerHTML = tabs.map(([id, l]) => `<button data-tab="${id}" class="${TB.tab === id ? 'on' : ''}">${l}</button>`).join('');
}

function renderTablet() {
  tabletTabs();
  let html = '';
  if (TB.tab === 'diag' && TB.diag) {
    const d = TB.diag;
    const inv = d.inventory || {};
    let missing = 0;
    const parts = arr(d.parts).map((p) => {
      const have = Number(inv[p.item] || 0);
      const enough = have >= p.count;
      const trained = (d.grade || 0) >= p.grade;
      const needs = p.value < 100;
      if (needs) missing += 100 - p.value;
      return `<div class="part"><div class="top"><span>${esc(p.label)}</span><span style="color:${barColor(p.value)}">${p.value}%</span></div>
        <div class="bar"><i style="width:${p.value}%;background:${barColor(p.value)}"></i></div>
        <div class="bottom"><span class="${enough || !needs ? '' : 'miss'}">${p.count}x ${esc((d.items || {})[p.item] || p.item)} (have ${have})</span>
        <button class="btn small ${needs && enough && trained ? 'primary' : ''}" data-repair="${p.key}" ${needs && enough && trained ? '' : 'disabled'}>${!trained ? 'Grade ' + p.grade : 'Repair'}</button></div></div>`;
    }).join('');
    html = `<div class="vhead"><h2>${esc(d.model || 'Vehicle')} <span class="plate">${esc(d.plate || '')}</span></h2>
      <div class="chips">${d.mileage !== undefined && d.mileage !== null ? `<span class="chip">${Math.round(d.mileage).toLocaleString()} km</span>` : ''}
      ${d.fuel !== undefined && d.fuel !== null ? `<span class="chip">Fuel ${d.fuel}%</span>` : ''}<span class="chip">${d.owned ? 'Registered owner' : 'Unregistered'}</span></div></div>
      <div class="parts">${parts}</div>
      <div class="est">${missing > 0 ? `Overall wear: ${Math.round(missing)} points across all parts.` : 'Everything is in good shape.'} Repairs use parts from your pockets: order them on the shop computer.</div>`;
  } else if (TB.tab === 'orders' && TB.office) {
    const o = TB.office;
    const total = arr(o.catalog).reduce((s, c) => s + (TB.order[c.item] || 0) * c.price, 0);
    html = `<div class="balance">${o.business ? esc(o.business) : 'Shop'} account <b>${money(o.balance)}</b></div>
      ${o.canOrder ? '' : '<div class="est" style="margin:0 0 10px">You need a higher grade to order parts.</div>'}
      <table><tr><th>Part</th><th>Price</th><th>Quantity</th><th style="text-align:right">Subtotal</th></tr>
      ${arr(o.catalog).map((c) => `<tr><td>${esc(c.label)}</td><td>${money(c.price)}</td>
        <td><span class="qty"><button data-q="${c.item}" data-d="-1">−</button><span>${TB.order[c.item] || 0}</span><button data-q="${c.item}" data-d="1">+</button></span></td>
        <td style="text-align:right">${money((TB.order[c.item] || 0) * c.price)}</td></tr>`).join('')}</table>
      <div class="sumbar"><span>Paid from the shop account, delivered to your pockets</span><span><b>${money(total)}</b>
      <button class="btn primary" style="margin-left:12px" data-act="order" ${!o.canOrder || total <= 0 || total > o.balance ? 'disabled' : ''}>Order</button></span></div>
      <div class="err" id="oerr"></div>`;
  } else if (TB.tab === 'business' && TB.office) {
    const o = TB.office;
    const grades = arr(o.grades);
    const myGrade = o.grade;
    html = `<div class="balance">${o.business ? esc(o.business) : 'Shop'} account <b>${money(o.balance)}</b> <span style="font-size:12px">· deposits and withdrawals are at the bank</span></div>
      <div class="section">Staff</div>
      <table><tr><th>Name</th><th>Status</th><th>Grade</th><th></th></tr>
      ${arr(o.staff).map((s) => `<tr><td>${esc(s.name)}${s.me ? ' (you)' : ''}</td>
        <td><span class="dot ${s.online ? 'on' : ''}"></span>${s.online ? (s.onDuty ? 'On duty' : 'Off duty') : 'Offline'}</td>
        <td>${s.me || s.grade >= myGrade ? esc((grades.find((g) => g.grade === s.grade) || {}).label || s.grade)
          : `<select data-grade="${esc(s.citizenid)}">${grades.filter((g) => g.grade < myGrade).map((g) => `<option value="${g.grade}" ${g.grade === s.grade ? 'selected' : ''}>${esc(g.label)}</option>`).join('')}</select>`}</td>
        <td style="text-align:right">${s.me || s.grade >= myGrade ? '' : `<button class="btn small red" data-fire="${esc(s.citizenid)}">Fire</button>`}</td></tr>`).join('')}</table>
      <div class="section">Hire someone standing next to you</div>
      ${arr(o.nearby).length ? arr(o.nearby).map((n) => `<div class="row" style="cursor:default"><span>${esc(n.name)}</span><button class="btn small green" data-hire="${n.id}">Hire as ${esc((grades[0] || {}).label || 'staff')}</button></div>`).join('')
        : '<div class="est" style="margin:0">Nobody nearby. Ask them to stand next to you at the computer.</div>'}`;
  }
  if (!html && typeof renderTabExtra === 'function') html = renderTabExtra(TB.tab);
  $('tbody').innerHTML = html;
}

function openTablet(d) {
  TB.diag = d.diag || null; TB.office = d.office || null; TB.order = {};
  TB.tab = d.tab || (TB.diag ? 'diag' : 'orders');
  show('tablet');
  renderTablet();
}

async function bossAction(action, target, grade) {
  const res = await post('boss', { action, target, grade });
  if (res && res.office) TB.office = res.office;
  renderTablet();
}

$('tablet').addEventListener('click', async (e) => {
  const t = e.target.closest('[data-tab],[data-repair],[data-q],[data-act],[data-fire],[data-hire]');
  if (!t) return;
  const d = t.dataset;
  if (d.act === 'close') return post('close');
  if (d.tab) { TB.tab = d.tab; if (typeof loadTabExtra === 'function') loadTabExtra(d.tab); return renderTablet(); }
  if (d.repair) return post('repair', { part: d.repair });
  if (d.q) { TB.order[d.q] = Math.max(0, Math.min(50, (TB.order[d.q] || 0) + Number(d.d))); return renderTablet(); }
  if (d.act === 'order') {
    const res = await post('order', { items: TB.order });
    if (res && res.ok) { TB.order = {}; if (res.balance !== undefined) TB.office.balance = res.balance; renderTablet(); }
    else { const el = $('oerr'); if (el) el.textContent = (res && res.error) || 'Failed'; }
    return;
  }
  if (d.fire) return bossAction('fire', d.fire);
  if (d.hire) return bossAction('hire', Number(d.hire));
});
$('tablet').addEventListener('change', (e) => {
  if (e.target.dataset.grade) bossAction('grade', e.target.dataset.grade, Number(e.target.value));
});

// =========================================================== menu
let menuItems = [];
function openMenu(d) {
  menuItems = arr(d.items);
  $('mtitle').textContent = d.title || '';
  $('msub').textContent = d.subtitle || '';
  $('mitems').innerHTML = menuItems.map((m, i) => `<button class="btn mitem ${m.accent ? 'accent' : ''}" data-m="${i}" ${m.disabled ? 'disabled' : ''}>
    <span>${esc(m.label)}</span>${m.note ? `<small>${esc(m.note)}</small>` : ''}</button>`).join('');
  show('menu');
}
$('menu').addEventListener('click', (e) => {
  const t = e.target.closest('[data-m],[data-act]');
  if (!t) return;
  if (t.dataset.act === 'close') return post('close');
  const m = menuItems[Number(t.dataset.m)];
  if (m && !m.disabled) post('menuSelect', { value: m.value });
});

// =========================================================== progress
function progress(d) {
  const el = $('progress');
  if (!d) { el.classList.add('hidden'); return; }
  $('plabel').textContent = d.label || 'Working';
  const fill = $('pfill');
  fill.style.transition = 'none'; fill.style.width = '0%';
  el.classList.remove('hidden');
  void fill.offsetWidth;
  fill.style.transition = `width ${Math.max(0.1, (d.time || 1000) / 1000)}s linear`;
  fill.style.width = '100%';
}

// =========================================================== messages
window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'open') {
    if (m.view === 'customs') openCustoms(m.data);
    else if (m.view === 'tablet') openTablet(m.data);
    else if (m.view === 'menu') openMenu(m.data);
  } else if (m.action === 'close') hideAll();
  else if (m.action === 'progress') progress(m.data);
});

document.addEventListener('keydown', (e) => {
  if (e.key !== 'Escape' || !view) return;
  if (view === 'customs' && !$('checkout').classList.contains('hidden')) return $('checkout').classList.add('hidden');
  if (view === 'customs' && CS.path.length) { CS.path = CS.path.slice(0, -1); return renderCustoms(); }
  post(view === 'customs' ? 'customsCancel' : 'close');
});
