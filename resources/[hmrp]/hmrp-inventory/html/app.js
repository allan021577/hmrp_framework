const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-inventory';
const $ = (s, el = document) => el.querySelector(s);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const state = {
  defs: {},
  hotbar: 5,
  player: null,
  secondary: null,
  open: false,
  drag: null,
};

function post(name, data = {}) {
  return fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) })
    .then((r) => r.json()).catch(() => null);
}

function norm(inv) {
  if (!inv) return null;
  inv.items = Array.isArray(inv.items) ? inv.items : Object.values(inv.items || {});
  return inv;
}

const amount = () => Math.max(0, Math.floor(Number($('#amount').value) || 0));
const kg = (g) => (g / 1000).toFixed(1) + 'kg';

function itemsBySlot(inv) {
  const map = {};
  if (inv) for (const it of inv.items || []) map[it.slot] = it;
  return map;
}

function slotContent(it) {
  const def = state.defs[it.name] || { label: it.name };
  const img = `<img src="images/${esc(it.name)}.png" data-ph="${esc((def.label || '?').slice(0, 2).toUpperCase())}">`;
  let extra = '';
  if (it.price !== undefined && it.price !== null) extra += `<span class="price">${it.price > 0 ? '$' + it.price : 'FREE'}</span>`;
  else if (it.count > 1 || def.stack) extra += `<span class="count">${it.count}x</span>`;
  if (def.type === 'weapon' && it.metadata && it.metadata.ammo !== undefined) extra += `<span class="ammo">${it.metadata.ammo}</span>`;
  return `${img}${extra}<span class="label">${esc(def.label)}</span>`;
}

function renderInventory(section, inv, isPlayer) {
  const el = $(section);
  if (!inv) { el.classList.add('hidden'); return; }
  el.classList.remove('hidden');
  $('.title', el).textContent = inv.label || (isPlayer ? 'Pockets' : 'Ground');
  const bar = $('.weightbar', el);
  if (inv.type === 'shop' || !inv.maxWeight) {
    $('.weight', el).textContent = '';
    bar.classList.add('hidden');
  } else {
    bar.classList.remove('hidden');
    $('.weight', el).textContent = `${kg(inv.weight)} / ${kg(inv.maxWeight)}`;
    const pct = Math.min(100, (inv.weight / inv.maxWeight) * 100);
    $('div', bar).style.width = pct + '%';
    bar.classList.toggle('heavy', pct > 90);
  }

  const grid = $('.grid', el);
  grid.innerHTML = '';
  const items = itemsBySlot(inv);
  for (let s = 1; s <= inv.slots; s++) {
    const slot = document.createElement('div');
    slot.className = 'slot';
    slot.dataset.inv = inv.id;
    slot.dataset.slot = s;
    if (isPlayer && s <= state.hotbar) { slot.classList.add('hot'); slot.innerHTML = `<span class="num">${s}</span>`; }
    const it = items[s];
    if (it) {
      slot.insertAdjacentHTML('beforeend', slotContent(it));
      slot.addEventListener('mousedown', (e) => startDrag(e, inv, it, slot));
      slot.addEventListener('mouseenter', (e) => showTooltip(e, it));
      slot.addEventListener('mousemove', moveTooltip);
      slot.addEventListener('mouseleave', hideTooltip);
      slot.addEventListener('contextmenu', (e) => { e.preventDefault(); quickMove(inv, it); });
      slot.addEventListener('dblclick', () => { if (isPlayer) post('use', { slot: it.slot }); });
    }
    grid.appendChild(slot);
  }
}

function render() {
  renderInventory('#inv-player', state.player, true);
  renderInventory('#inv-secondary', state.secondary, false);
}

// Missing item image -> show a two-letter placeholder
document.addEventListener('error', (e) => {
  const img = e.target;
  if (img.tagName !== 'IMG' || !img.dataset.ph) return;
  const span = document.createElement('span');
  span.className = 'ph';
  span.textContent = img.dataset.ph;
  img.replaceWith(span);
}, true);

/* ---------------- Tooltip ---------------- */
function showTooltip(e, it) {
  if (state.drag) return;
  const def = state.defs[it.name] || {};
  const tt = $('#tooltip');
  let md = '';
  const m = it.metadata || {};
  const labels = { serial: 'Serial', ammo: 'Ammo', name: 'Name', citizenid: 'Citizen ID', dob: 'DOB', gender: 'Sex', number: 'Number', holder: 'Holder', plate: 'Plate', vehicle: 'Vehicle', issued: 'Issued', expires: 'Expires', class: 'Class', rank: 'Rank', department: 'Department' };
  for (const k of Object.keys(m)) md += `<div><span>${esc(labels[k] || k)}:</span> ${esc(m[k])}</div>`;
  tt.innerHTML = `<h4>${esc(def.label || it.name)}</h4>
    ${def.description ? `<p>${esc(def.description)}</p>` : ''}
    <div class="md"><div><span>Weight:</span> ${kg((def.weight || 0) * it.count)}</div>${md}</div>`;
  tt.classList.remove('hidden');
  moveTooltip(e);
}
function moveTooltip(e) {
  const tt = $('#tooltip');
  tt.style.left = Math.min(window.innerWidth - tt.offsetWidth - 10, e.clientX + 16) + 'px';
  tt.style.top = Math.min(window.innerHeight - tt.offsetHeight - 10, e.clientY + 16) + 'px';
}
function hideTooltip() { $('#tooltip').classList.add('hidden'); }

/* ---------------- Drag & drop ---------------- */
function startDrag(e, inv, it, slotEl) {
  if (e.button !== 0) return;
  hideTooltip();
  state.drag = { inv, it, startX: e.clientX, startY: e.clientY, active: false, slotEl };
  e.preventDefault();
}

document.addEventListener('mousemove', (e) => {
  const d = state.drag;
  if (!d) return;
  if (!d.active && Math.hypot(e.clientX - d.startX, e.clientY - d.startY) > 5) {
    d.active = true;
    const g = $('#ghost');
    g.innerHTML = `<div class="slot">${slotContent(d.it)}</div>`;
    g.classList.remove('hidden');
  }
  if (d.active) {
    const g = $('#ghost');
    g.style.left = e.clientX + 'px';
    g.style.top = e.clientY + 'px';
    document.querySelectorAll('.drag-over').forEach((x) => x.classList.remove('drag-over'));
    const over = document.elementFromPoint(e.clientX, e.clientY);
    const target = over && over.closest('.slot[data-inv], .drop-btn');
    if (target) target.classList.add('drag-over');
  }
});

document.addEventListener('mouseup', (e) => {
  const d = state.drag;
  state.drag = null;
  $('#ghost').classList.add('hidden');
  document.querySelectorAll('.drag-over').forEach((x) => x.classList.remove('drag-over'));
  if (!d || !d.active) return;

  const over = document.elementFromPoint(e.clientX, e.clientY);
  if (!over) return;
  const playerInv = state.player;

  if (over.closest('#btn-use')) {
    if (d.inv.id === playerInv.id) post('use', { slot: d.it.slot });
    return;
  }
  if (over.closest('#btn-give')) {
    if (d.inv.id === playerInv.id) post('give', { slot: d.it.slot, count: amount() });
    return;
  }
  const slotEl = over.closest('.slot[data-inv]');
  if (!slotEl) return;
  const toInv = slotEl.dataset.inv;
  const toSlot = Number(slotEl.dataset.slot);
  if (toInv === d.inv.id && toSlot === d.it.slot) return;
  move(d.inv, d.it, toInv, toSlot, amount());
});

function move(fromInv, it, toInvId, toSlot, count) {
  // read the source slot before the optimistic update changes it.slot
  const payload = { from: fromInv.id, fromSlot: it.slot, to: toInvId, toSlot, count };
  // optimistic update for snappier feel (server will resync)
  if (fromInv.type !== 'shop') optimisticMove(fromInv, it, toInvId, toSlot, count);
  post('move', payload);
}

function optimisticMove(fromInv, it, toInvId, toSlot, count) {
  const toInv = toInvId === state.player.id ? state.player : state.secondary;
  if (!toInv || toInv.type === 'shop') return;
  const def = state.defs[it.name] || {};
  const n = count > 0 && count < it.count ? count : it.count;
  const target = (toInv.items || []).find((x) => x.slot === toSlot);
  if (target) {
    if (target.name === it.name && def.stack && JSON.stringify(target.metadata || {}) === JSON.stringify(it.metadata || {})) {
      target.count += n; it.count -= n;
    } else if (n === it.count) {
      target.slot = it.slot; fromInv.items = fromInv.items.filter((x) => x !== it);
      if (fromInv !== toInv) { toInv.items = toInv.items.filter((x) => x !== target); fromInv.items.push(target); }
      it.slot = toSlot; toInv.items.push(it);
    } else return;
  } else if (n === it.count) {
    fromInv.items = fromInv.items.filter((x) => x !== it);
    it.slot = toSlot; toInv.items.push(it);
  } else {
    it.count -= n;
    toInv.items.push({ ...it, count: n, slot: toSlot });
  }
  fromInv.items = fromInv.items.filter((x) => x.count > 0);
  render();
}

function quickMove(inv, it) {
  const other = inv.id === state.player.id ? state.secondary : state.player;
  if (!other || other.type === 'shop') return;
  post('move', { from: inv.id, fromSlot: it.slot, to: other.id, toSlot: null, count: amount() });
}

/* ---------------- Hotbar ---------------- */
let hotbarTimer;
function showHotbar(active) {
  if (state.open || !state.player) return;
  const hb = $('#hotbar');
  const items = itemsBySlot(state.player);
  hb.innerHTML = '';
  for (let s = 1; s <= state.hotbar; s++) {
    const it = items[s];
    hb.insertAdjacentHTML('beforeend', `<div class="slot hot ${active === s ? 'active' : ''}"><span class="num">${s}</span>${it ? slotContent(it) : ''}</div>`);
  }
  hb.classList.remove('hidden');
  clearTimeout(hotbarTimer);
  hotbarTimer = setTimeout(() => hb.classList.add('hidden'), 2000);
}

/* ---------------- Open / close ---------------- */
function close() {
  if (!state.open) return;
  state.open = false;
  state.drag = null;
  $('#inventory').classList.add('hidden');
  hideTooltip();
  post('close');
}

document.addEventListener('keydown', (e) => {
  if (!state.open) return;
  if (e.key === 'Escape' || e.key === 'Tab') { e.preventDefault(); close(); }
});

window.addEventListener('message', (e) => {
  const m = e.data;
  switch (m.action) {
    case 'init':
      state.defs = m.items || {};
      state.hotbar = m.hotbar || 5;
      break;
    case 'open':
      state.player = norm(m.player);
      state.secondary = norm(m.secondary);
      state.open = true;
      $('#hotbar').classList.add('hidden');
      $('#inventory').classList.remove('hidden');
      render();
      break;
    case 'close':
      state.open = false;
      $('#inventory').classList.add('hidden');
      hideTooltip();
      break;
    case 'player':
      state.player = norm(m.player);
      if (state.open) render();
      break;
    case 'setSecondary':
      state.secondary = norm(m.secondary);
      if (state.open) render();
      break;
    case 'hotbar':
      showHotbar(m.slot);
      break;
    case 'reset':
      state.player = null; state.secondary = null;
      break;
  }
});

post('ready');
