// HMRP crafting window
const $ = (id) => document.getElementById(id);
const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-crafting';
const post = (name, data = {}) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data) }).catch(() => {});
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const arr = (v) => (Array.isArray(v) ? v : v && typeof v === 'object' ? Object.values(v) : []);
const icon = (i) => { i = String(i || 'fas fa-box'); return /\bfa-/.test(i) ? (/^fa[srlbd]? |^fa-(solid|regular|brands) /.test(i) ? i : `fas ${i}`) : `fas fa-${i}`; };

let view = null;
const st = { cat: 'all', search: '', onlyCan: false, sel: null, qty: 1, benchId: null };

function img(name, ic, cls = '') {
  const fall = `<i class="${esc(icon(ic))}"></i>`;
  if (!name) return `<div class="img ${cls}">${fall}</div>`;
  return `<div class="img ${cls}"><img src="nui://hmrp-inventory/html/images/${esc(name)}.png" data-fall="${esc(icon(ic))}"></div>`;
}
function fixImages(root) {
  root.querySelectorAll('img[data-fall]').forEach((el) => {
    const swap = () => { const i = document.createElement('i'); i.className = el.dataset.fall; el.replaceWith(i); };
    if (el.complete && el.naturalWidth === 0) swap(); else el.addEventListener('error', swap, { once: true });
  });
}

const fmtTime = (s) => { s = Math.round(s); return s >= 60 ? `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}` : `${s}s`; };
const isLocked = (r) => r.level > view.level || r.jobLocked;
function maxFor(r) {
  if (isLocked(r)) return 0;
  if (r.blueprint && r.blueprint.have < 1) return 0;
  if (arr(r.tools).some((t) => t.have < 1)) return 0;
  let m = view.maxQty || 10;
  arr(r.ingredients).forEach((i) => { m = Math.min(m, Math.floor(i.have / i.count)); });
  return Math.max(0, m);
}
function reason(r) {
  if (r.jobLocked) return 'Your job can\'t make this';
  if (r.level > view.level) return `Needs level ${r.level}`;
  if (r.blueprint && r.blueprint.have < 1) return 'Blueprint needed';
  if (arr(r.tools).some((t) => t.have < 1)) return 'Missing a tool';
  return 'Missing materials';
}
const outCount = (r) => { const o = arr(r.outputs); return o.length === 1 ? o[0].count : 0; };

function visible() {
  const q = st.search.trim().toLowerCase();
  return arr(view.recipes).filter((r) => (st.cat === 'all' || r.category === st.cat)
    && (!q || r.label.toLowerCase().includes(q) || arr(r.ingredients).some((i) => i.label.toLowerCase().includes(q)))
    && (!st.onlyCan || maxFor(r) > 0));
}

function renderHeader() {
  const b = view.bench;
  $('benchIcon').innerHTML = `<i class="${esc(icon(b.icon))}"></i>`;
  $('benchName').textContent = b.label;
  const can = arr(view.recipes).filter((r) => maxFor(r) > 0).length;
  $('benchSub').textContent = `${arr(view.recipes).length} recipes · ${can} you can craft now`;
  $('lvl').textContent = view.level;
  if (view.nextXp) {
    const span = view.nextXp - view.levelXp, got = view.xp - view.levelXp;
    $('xpText').textContent = `${view.xp.toLocaleString()} / ${view.nextXp.toLocaleString()}`;
    $('xpBar').style.width = `${Math.min(100, (got / span) * 100)}%`;
  } else { $('xpText').textContent = `${view.xp.toLocaleString()} · max`; $('xpBar').style.width = '100%'; }
  $('pickup').classList.toggle('hidden', !b.canPickup);
}

function renderCats() {
  const all = arr(view.recipes);
  const cats = [{ id: 'all', label: 'All recipes', icon: 'fas fa-border-all' }].concat(arr(view.categories));
  $('cats').innerHTML = cats.map((c) => {
    const n = c.id === 'all' ? all.length : all.filter((r) => r.category === c.id).length;
    return `<div class="cat ${st.cat === c.id ? 'on' : ''}" data-cat="${esc(c.id)}"><i class="${esc(icon(c.icon))}"></i>${esc(c.label)}<span class="n">${n}</span></div>`;
  }).join('');
}

function renderGrid() {
  const list = visible();
  if (!list.length) { $('grid').innerHTML = `<div class="empty"><i class="fas fa-box-open"></i>Nothing here${st.onlyCan ? ' you can craft yet' : ''}</div>`; return; }
  $('grid').innerHTML = list.map((r) => {
    const locked = isLocked(r), can = maxFor(r) > 0, n = outCount(r);
    const top = locked ? `<span class="lock"><i class="fas fa-lock"></i>${r.jobLocked ? 'Job' : `Lv ${r.level}`}</span>` : '<span class="dot"></span>';
    return `<div class="card ${st.sel === r.id ? 'on' : ''} ${locked ? 'locked' : ''} ${can ? 'can' : ''}" data-id="${esc(r.id)}">${top}
      ${n > 1 ? `<span class="qty">x${n}</span>` : ''}${img(r.image, r.icon)}
      <div class="name">${esc(r.label)}</div><div class="meta"><span><i class="far fa-clock"></i> ${fmtTime(r.time)}</span>${r.xp ? `<span>+${r.xp} XP</span>` : ''}</div></div>`;
  }).join('');
  fixImages($('grid'));
}

function row(e, need, kind) {
  const miss = kind === 'keep' ? e.have < 1 : kind === 'out' ? false : e.have < need;
  const right = kind === 'out' ? `<span class="c keep">x${need}</span>`
    : kind === 'keep' ? `<span class="c ${e.have < 1 ? '' : 'keep'}">${e.have < 1 ? 'Missing' : 'Kept'}</span>`
    : `<span class="c">${e.have} / ${need}</span>`;
  const sub = kind === 'keep' ? 'Not used up' : kind === 'out' ? '' : `${e.count} each`;
  return `<div class="row ${miss ? 'miss' : ''}">${img(e.name, e.icon, 'sm')}<div class="l">${esc(e.label)}${sub ? `<small>${sub}</small>` : ''}</div>${right}</div>`;
}

function renderDetail() {
  const r = arr(view.recipes).find((x) => x.id === st.sel);
  if (!r) { $('detail').innerHTML = '<div class="none"><div><i class="fas fa-hand-pointer" style="font-size:26px;margin-bottom:10px;display:block"></i>Pick a recipe</div></div>'; return; }
  const max = maxFor(r);
  st.qty = Math.max(1, Math.min(st.qty, Math.max(1, max)));
  const q = st.qty, outs = arr(r.outputs), n = outCount(r);
  const chips = [`<span class="chip"><i class="far fa-clock"></i>${fmtTime(r.time)} each</span>`];
  if (r.xp) chips.push(`<span class="chip"><i class="fas fa-star"></i>+${r.xp} XP</span>`);
  if (r.level > 1) chips.push(`<span class="chip ${r.level > view.level ? 'warn' : ''}"><i class="fas fa-${r.level > view.level ? 'lock' : 'signal'}"></i>Level ${r.level}</span>`);
  if (n > 1) chips.push(`<span class="chip"><i class="fas fa-layer-group"></i>Makes ${n}</span>`);
  if (r.jobLocked) chips.push('<span class="chip warn"><i class="fas fa-briefcase"></i>Job only</span>');
  let body = '';
  if (outs.length > 1) body += `<div class="sec">You get</div>${outs.map((o) => row(o, o.count * q, 'out')).join('')}`;
  body += `<div class="sec">Materials${q > 1 ? ` for ${q}` : ''}</div>${arr(r.ingredients).map((i) => row(i, i.count * q)).join('')}`;
  if (arr(r.tools).length) body += `<div class="sec">Tools</div>${arr(r.tools).map((t) => row(t, 1, 'keep')).join('')}`;
  if (r.blueprint) body += `<div class="sec">Blueprint</div>${row(r.blueprint, 1, 'keep')}`;
  const btn = max > 0
    ? `<button class="craft" id="craft"><i class="fas fa-hammer"></i>Craft ${q > 1 ? `${q}x ` : ''}${esc(r.label)} <small>· ${fmtTime(r.time * q)}</small></button>`
    : `<button class="craft" disabled><i class="fas fa-${isLocked(r) ? 'lock' : 'circle-exclamation'}"></i>${esc(reason(r))}</button>`;
  $('detail').innerHTML = `<div class="dhead">${img(r.image, r.icon, 'lg')}<div><h2>${esc(r.label)}</h2><p>${esc(r.description)}</p></div></div>
    <div class="chips">${chips.join('')}</div><div class="dscroll">${body}</div>
    <div class="dfoot"><div class="qrow"><span>Quantity${max > 0 ? ` · you can make ${max}` : ''}</span>
      <div class="step"><button data-q="-1"><i class="fas fa-minus"></i></button><b>${q}</b><button data-q="1"><i class="fas fa-plus"></i></button><button class="max" data-q="max">MAX</button></div></div>${btn}</div>`;
  fixImages($('detail'));
}

function render() { renderHeader(); renderCats(); renderGrid(); renderDetail(); }

function open(data) {
  const same = st.benchId === data.bench.id;
  view = data;
  st.benchId = data.bench.id;
  if (!same) { st.cat = 'all'; st.search = ''; st.sel = null; st.qty = 1; $('search').value = ''; }
  if (!arr(view.recipes).some((r) => r.id === st.sel)) {
    const first = arr(view.recipes).find((r) => maxFor(r) > 0) || arr(view.recipes)[0];
    st.sel = first ? first.id : null;
  }
  if (st.cat !== 'all' && !arr(view.categories).some((c) => c.id === st.cat)) st.cat = 'all';
  render();
  $('app').classList.remove('hidden');
}
function close(notify = true) { $('app').classList.add('hidden'); if (notify) post('close'); }

function craft() {
  const r = view && arr(view.recipes).find((x) => x.id === st.sel);
  if (!r || maxFor(r) < 1) return;
  close(false);
  post('craft', { id: r.id, qty: st.qty, label: r.label, icon: r.icon });
}

document.addEventListener('click', (e) => {
  const cat = e.target.closest('.cat'); if (cat) { st.cat = cat.dataset.cat; renderCats(); renderGrid(); return; }
  const card = e.target.closest('.card'); if (card) { if (st.sel !== card.dataset.id) st.qty = 1; st.sel = card.dataset.id; renderGrid(); renderDetail(); return; }
  const q = e.target.closest('[data-q]');
  if (q) {
    const r = arr(view.recipes).find((x) => x.id === st.sel), max = Math.max(1, maxFor(r));
    st.qty = q.dataset.q === 'max' ? max : Math.max(1, Math.min(max, st.qty + Number(q.dataset.q)));
    renderDetail(); return;
  }
  if (e.target.closest('#craft')) return craft();
  if (e.target.closest('#close')) return close();
  if (e.target.closest('#pickup')) { close(false); post('pickup'); }
});
$('search').addEventListener('input', (e) => { st.search = e.target.value; renderGrid(); });
$('onlyCan').addEventListener('change', (e) => { st.onlyCan = e.target.checked; renderGrid(); });
document.addEventListener('keydown', (e) => {
  if ($('app').classList.contains('hidden')) return;
  if (e.key === 'Escape') close();
  else if (e.key === 'Enter' && document.activeElement !== $('search')) craft();
});

window.addEventListener('message', (e) => {
  const { action, data } = e.data || {};
  if (action === 'open') open(data);
  else if (action === 'close') close(false);
});
