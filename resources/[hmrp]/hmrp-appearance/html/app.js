const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-appearance';
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const arr = (v) => (Array.isArray(v) ? v : Object.values(v || {}));

async function post(name, data = {}) {
  try {
    const r = await fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) });
    return await r.json();
  } catch (e) { return null; }
}

const TITLES = {
  creation: ['Create your character', 'Design how you look. You can change clothes and hair later in stores.'],
  admin: ['Character editor', 'Full edit (admin).'],
  clothing: ['Clothing store', 'Try anything on. You only pay when you save.'],
  barber: ['Barber shop', 'Hair, facial hair and makeup.'],
  wardrobe: ['Wardrobe', 'Switch between your saved outfits.'],
};

const ui = { mode: null, tabs: [], tab: null, price: 0, canCancel: true, dragging: null };

function msg(text, ok) {
  $('msg').textContent = text || '';
  $('msg').className = ok ? 'ok' : 'err';
}

/* ---------------- Rendering ---------------- */
function fmtVal(c) {
  if (c.type === 'slider') return Number(c.value).toFixed(2);
  if (c.value < 0) return `none / ${c.max + 1}`;
  return `${c.value + 1} / ${c.max + 1}`;
}

function renderTabs() {
  const nav = $('tabs');
  nav.innerHTML = '';
  for (const t of ui.tabs) {
    const b = document.createElement('button');
    b.textContent = t.label;
    b.className = t.id === ui.tab ? 'active' : '';
    b.onclick = () => selectTab(t.id);
    nav.appendChild(b);
  }
  nav.classList.toggle('hidden', ui.tabs.length < 2);
}

function selectTab(id) {
  ui.tab = id;
  renderTabs();
  renderContent();
  const t = ui.tabs.find((x) => x.id === id);
  if (t && t.camera) post('camera', { focus: t.camera });
}

function control(c) {
  const row = document.createElement('div');
  row.className = 'ctrl';
  row.innerHTML = `<label>${esc(c.label)}</label>
    <div class="stepper">
      <button data-step="-1">‹</button>
      <input type="range" min="${c.min}" max="${c.max}" step="${c.type === 'slider' ? c.step : 1}" value="${c.value}">
      <button data-step="1">›</button>
      <span class="val">${esc(fmtVal(c))}</span>
    </div>`;
  const range = row.querySelector('input');
  range.dataset.key = c.key;
  range.addEventListener('input', () => change(c.key, Number(range.value)));
  range.addEventListener('pointerdown', () => (ui.dragging = c.key));
  range.addEventListener('pointerup', () => (ui.dragging = null));
  row.querySelectorAll('[data-step]').forEach((b) => {
    b.onclick = () => {
      const step = c.type === 'slider' ? c.step : 1;
      const min = Number(range.min), max = Number(range.max);
      let v = Number(range.value) + Number(b.dataset.step) * step;
      if (c.type !== 'slider') { if (v > max) v = min; if (v < min) v = max; } // wrap indexes
      v = Math.min(max, Math.max(min, v));
      range.value = v;
      change(c.key, v);
    };
  });
  return row;
}

function renderContent() {
  const box = $('content');
  const scroll = box.scrollTop;
  box.innerHTML = '';
  if (ui.tab === 'outfits') return renderOutfits();
  const tab = ui.tabs.find((t) => t.id === ui.tab);
  if (!tab) return;
  for (const s of arr(tab.sections)) {
    const sec = document.createElement('div');
    sec.className = 'section';
    sec.innerHTML = `<h3>${esc(s.label)}</h3>`;
    for (const c of arr(s.controls)) sec.appendChild(control(c));
    box.appendChild(sec);
  }
  box.scrollTop = scroll;
}

/* Update values/maxima in place (keeps the slider you are dragging smooth) */
function refresh(tabs) {
  ui.tabs = arr(tabs);
  const controls = {};
  for (const t of ui.tabs) for (const s of arr(t.sections)) for (const c of arr(s.controls)) controls[c.key] = c;
  document.querySelectorAll('#content input[type=range]').forEach((range) => {
    const c = controls[range.dataset.key];
    if (!c) return;
    range.min = c.min;
    range.max = c.max;
    if (ui.dragging !== c.key) range.value = c.value;
    range.parentElement.querySelector('.val').textContent = fmtVal(c);
  });
}

let pending = null, inflight = false;
async function change(key, value) {
  pending = { key, value };
  if (inflight) return;
  while (pending) {
    const p = pending; pending = null; inflight = true;
    const r = await post('change', p);
    inflight = false;
    if (r && r.tabs) refresh(r.tabs);
  }
}

/* ---------------- Outfits ---------------- */
async function renderOutfits(list) {
  const box = $('content');
  box.innerHTML = `<div class="section">
      <h3>Save current look</h3>
      <p class="muted" style="margin-bottom:8px">Stores the clothes you are wearing now (save any store changes first).</p>
      <div class="row"><input type="text" id="o-name" maxlength="40" placeholder="Outfit name"><button class="btn primary small" id="o-save">Save</button></div>
    </div>
    <div class="section"><h3>Saved outfits</h3><ul class="outfits" id="o-list"><li class="muted">Loading…</li></ul></div>`;
  $('o-save').onclick = async () => {
    const r = await post('saveOutfit', { name: $('o-name').value.trim() });
    if (!r) return;
    msg(r.message, r.ok);
    if (r.ok) renderOutfitList(r.outfits);
  };
  renderOutfitList(list || (await post('outfits')));
}

function renderOutfitList(list) {
  const ul = $('o-list');
  if (!ul) return;
  ul.innerHTML = '';
  for (const o of arr(list)) {
    const li = document.createElement('li');
    li.innerHTML = `<span>${esc(o.name)}</span>`;
    const wear = document.createElement('button');
    wear.className = 'btn primary small';
    wear.textContent = 'Wear';
    wear.onclick = async () => {
      const r = await post('wearOutfit', { id: o.id });
      if (!r) return;
      msg(r.message, r.ok);
      if (r.tabs) ui.tabs = arr(r.tabs);
    };
    const del = document.createElement('button');
    del.className = 'btn danger small';
    del.textContent = 'Delete';
    del.onclick = async () => {
      if (del.dataset.confirm !== '1') { del.dataset.confirm = '1'; del.textContent = 'Sure?'; return; }
      const r = await post('deleteOutfit', { id: o.id });
      if (r) renderOutfitList(r.outfits);
    };
    li.append(wear, del);
    ul.appendChild(li);
  }
  if (!ul.children.length) ul.innerHTML = '<li class="muted">No outfits saved yet.</li>';
}

/* ---------------- Footer ---------------- */
document.querySelectorAll('[data-cam]').forEach((b) => (b.onclick = () => post('camera', { focus: b.dataset.cam })));
document.querySelectorAll('[data-rot]').forEach((b) => (b.onclick = () => post('rotate', { amount: Number(b.dataset.rot) })));

$('save').onclick = async () => {
  $('save').disabled = true;
  const r = await post('save');
  $('save').disabled = false;
  if (r && !r.ok) msg(r.message || 'Could not save', false);
};
$('cancel').onclick = () => { if (ui.canCancel) post('cancel'); };

document.addEventListener('keydown', (e) => {
  if ($('editor').classList.contains('hidden')) return;
  if (e.target.tagName === 'INPUT' && e.target.type === 'text') return;
  if (e.key === 'a' || e.key === 'A') post('rotate', { amount: -15 });
  if (e.key === 'd' || e.key === 'D') post('rotate', { amount: 15 });
  if (e.key === 'Escape' && ui.canCancel) post('cancel');
});

/* ---------------- Messages ---------------- */
window.addEventListener('message', (e) => {
  const m = e.data;
  if (m.action === 'open') {
    ui.mode = m.mode;
    ui.tabs = arr(m.tabs);
    ui.price = m.price || 0;
    ui.canCancel = !!m.canCancel;
    const [title, sub] = TITLES[m.mode] || TITLES.admin;
    $('title').textContent = title;
    $('subtitle').textContent = sub;
    $('cancel').classList.toggle('hidden', !ui.canCancel);
    $('save').classList.toggle('hidden', m.mode === 'wardrobe');
    $('cancel').textContent = m.mode === 'wardrobe' ? 'Close' : 'Cancel';
    $('save').textContent = ui.price > 0 ? `Pay $${ui.price} & save` : m.mode === 'creation' ? 'Finish' : 'Save';
    msg('');
    $('editor').classList.remove('hidden');
    ui.tab = ui.tabs[0] && ui.tabs[0].id;
    renderTabs();
    renderContent();
  } else if (m.action === 'close') {
    $('editor').classList.add('hidden');
  }
});
