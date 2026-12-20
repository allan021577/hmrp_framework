'use strict';
// Part 2 UI: tuning laptop, book in, tablet tabs (work orders, service history).
// Uses $, esc, money, arr, post, show, TB, renderTablet from app.js.

const when = (t) => t ? new Date(t * 1000).toLocaleString('en-GB', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' }) : '';

// =========================================================== tablet tabs
const WO = { data: null, error: null, history: null, plate: null };

function loadTabExtra(tab) {
  if (tab === 'workorders') {
    WO.data = null; WO.error = null;
    post('workOrders').then((res) => { if (res && res.error) WO.error = res.error; else WO.data = res; renderTablet(); });
  } else if (tab === 'history' && TB.diag) {
    WO.history = null;
    post('history', { plate: TB.diag.plate }).then((res) => { WO.history = arr(res && res.list); renderTablet(); });
  }
}

function historyHtml(list) {
  if (!list) return '<div class="est">Loading…</div>';
  if (!list.length) return '<div class="est">No work recorded for this vehicle yet.</div>';
  return list.map((h) => `<div class="hist"><div class="kind">${esc(h.kind)}</div>
    <div><div>${esc(h.detail)}</div><div class="meta">${esc(when(h.at))}${h.mechanic ? ' · ' + esc(h.mechanic) : ''}${h.shop ? ' · ' + esc(h.shop) : ''}</div></div>
    ${h.amount ? `<div class="amt">${money(h.amount)}</div>` : ''}</div>`).join('');
}

const STATUS = { open: 'Waiting', working: 'Being worked on', ready: 'Ready to collect' };

function renderTabExtra(tab) {
  if (tab === 'history') return `<div class="vhead"><h2>Service history <span class="plate">${esc(TB.diag && TB.diag.plate)}</span></h2></div>${historyHtml(WO.history)}`;
  if (tab !== 'workorders') return '';
  if (WO.error) return `<div class="est">${esc(WO.error)}</div>`;
  if (!WO.data) return '<div class="est">Loading…</div>';
  const list = arr(WO.data.orders);
  const manage = WO.data.canManage;
  return `<div class="balance">${esc(WO.data.shop)} · ${list.length} open work order${list.length === 1 ? '' : 's'}</div>
    <div class="note">Book a vehicle in by targeting it in a bay. It is stored here until the owner collects it at the front desk. Mark it ready with a price to send the owner an invoice.</div>
    ${list.length ? `<table><tr><th>#</th><th>Vehicle</th><th>Owner</th><th>Work</th><th>Status</th><th></th></tr>
    ${list.map((o) => `<tr><td>${o.id}</td><td>${esc(o.vehicle || '')}<br><span class="plate">${esc(o.plate)}</span></td><td>${esc(o.owner || '')}</td>
      <td style="max-width:200px;font-size:12px;color:#b7bfcc">${esc(o.notes || '—')}<div style="font-size:11px;color:#7d8695;margin-top:3px">${esc(o.by || '')} · ${esc(when(o.at))}</div></td>
      <td><span class="status st-${esc(o.status)}">${o.out ? 'Outside' : esc(STATUS[o.status] || o.status)}</span></td>
      <td>${manage ? `<div class="wo-actions">
        ${o.out ? `<button class="btn small" data-wo="park" data-id="${o.id}" data-plate="${esc(o.plate)}">Park</button>`
          : `<button class="btn small" data-wo="bringout" data-id="${o.id}">Bring out</button>
             <input type="number" min="0" placeholder="Price" id="woprice${o.id}" value="${o.price || ''}"><button class="btn small green" data-wo="ready" data-id="${o.id}">Ready</button>`}
      </div>` : ''}</td></tr>`).join('')}</table>` : '<div class="est">No vehicles are booked in.</div>'}
    <div class="err" id="woerr"></div>`;
}

$('tablet').addEventListener('click', async (e) => {
  const t = e.target.closest('[data-wo]');
  if (!t) return;
  const d = t.dataset;
  const body = { id: Number(d.id), action: d.wo, plate: d.plate };
  if (d.wo === 'ready') { const el = $('woprice' + d.id); body.price = Number(el && el.value) || 0; }
  t.disabled = true;
  const res = await post('orderAction', body);
  if (res && res.data) WO.data = res.data;
  renderTablet();
  if (res && !res.ok) { const el = $('woerr'); if (el) el.textContent = res.error || 'Failed'; }
});

// =========================================================== book in
function openBookIn(d) {
  $('bveh').textContent = d.vehicle || 'Vehicle';
  $('bplate').textContent = d.plate || '';
  $('bnotes').value = '';
  $('berr').textContent = '';
  show('bookin');
  setTimeout(() => $('bnotes').focus(), 50);
}
$('bookin').addEventListener('click', async (e) => {
  const t = e.target.closest('[data-act]');
  if (!t) return;
  if (t.dataset.act === 'close') return post('close');
  if (t.dataset.act === 'bookin') {
    t.disabled = true;
    const res = await post('bookIn', { notes: $('bnotes').value });
    t.disabled = false;
    if (!res || !res.ok) $('berr').textContent = (res && res.error) || 'Failed';
  }
});

// =========================================================== tuning laptop
const LP = { d: null, t: null, saved: null, tab: null, runs: [], drawing: null, busy: false, customer: 0, timer: null, live: null };

const TUNE = [
  ['ecu', 'ECU map', 'More power, faster drivetrain wear', 0, 10],
  ['gearing', 'Gearing', 'Short (acceleration) ↔ long (top speed)', -10, 10],
  ['brakeBias', 'Brake bias', 'Rear ↔ front', -10, 10],
  ['gripBias', 'Grip balance', 'Rear ↔ front', -10, 10],
  ['suspension', 'Suspension', 'Soft ↔ stiff', -10, 10],
  ['antiRoll', 'Anti-roll bars', 'Less ↔ more body roll control', -10, 10],
];
const STANCE = [
  ['camberF', 'Front camber', 'Wheel tilt', -10, 10],
  ['camberR', 'Rear camber', 'Wheel tilt', -10, 10],
  ['trackF', 'Front track width', 'Narrow ↔ wide', -10, 10],
  ['trackR', 'Rear track width', 'Narrow ↔ wide', -10, 10],
  ['height', 'Ride height', 'High ↔ low', -10, 10],
];

const clone = (o) => JSON.parse(JSON.stringify(o || {}));
const norm = (o) => JSON.stringify(Object.keys(o || {}).sort().reduce((a, k) => { if (o[k]) a[k] = o[k]; return a; }, {}));
const swapOf = (id) => arr(LP.d.swaps).find((s) => s.id === id);

function lapChanges() {
  const s = LP.saved, t = LP.t;
  const swap = (s.swap || null) !== (t.swap || null);
  const tune = norm(s.tune) !== norm(t.tune) || norm(s.stance) !== norm(t.stance);
  const swapPrice = swap && t.swap ? (swapOf(t.swap) || {}).price || 0 : 0;
  return { swap, tune, swapPrice, total: swapPrice + (tune ? LP.d.labour : 0), parts: Math.floor(swapPrice * (LP.d.partsCost || 0)) };
}

function openLaptop(d) {
  LP.d = d;
  LP.saved = clone(d.tuning);
  LP.t = clone(d.tuning);
  LP.runs = [];
  LP.live = d.dyno;
  LP.customer = arr(d.customers).length ? d.customers[0].id : 0;
  const p = d.perms || {};
  LP.tab = p.tune ? 'tune' : p.swapGrade ? 'engine' : 'nitrous';
  $('lveh').textContent = d.vehicle || 'Vehicle';
  $('lplate').textContent = d.plate || '';
  show('laptop');
  renderLaptop();
}

function lapTabs() {
  const p = LP.d.perms || {};
  const tabs = [];
  if (p.swapGrade) tabs.push(['engine', 'Engine']);
  if (p.tune) tabs.push(['tune', 'Tune'], ['stance', 'Stance']);
  if (p.nitrousGrade) tabs.push(['nitrous', 'Nitrous']);
  if (p.tune) tabs.push(['dyno', 'Dyno']);
  tabs.push(['history', 'History']);
  $('ltabs').innerHTML = tabs.map(([id, l]) => `<button data-ltab="${id}" class="${LP.tab === id ? 'on' : ''}">${l}</button>`).join('');
}

function sliderRows(defs, obj, group) {
  return defs.map(([k, label, sub, min, max]) => {
    const v = Number((obj || {})[k] || 0);
    return `<div class="slider"><div>${label}<small>${sub}</small></div>
      <input type="range" min="${min}" max="${max}" step="1" value="${v}" data-sl="${group}:${k}">
      <div class="val" id="v-${group}-${k}">${v > 0 ? '+' : ''}${v}</div></div>`;
  }).join('');
}

function chart(runs, live) {
  const W = 700, H = 300, P = 36;
  const all = [...runs, live].filter(Boolean);
  if (!all.length) return '';
  const maxR = Math.max(...all.map((r) => r.redline));
  const maxV = Math.max(...all.map((r) => Math.max(...arr(r.points).map((q) => Math.max(q.hp, q.tq))))) * 1.15 || 1;
  const x = (rpm) => P + (rpm / maxR) * (W - P * 1.5);
  const y = (v) => H - P + 10 - (v / maxV) * (H - P * 1.4);
  const line = (r, key, upto) => arr(r.points).filter((p) => p.rpm <= upto).map((p, i) => `${i ? 'L' : 'M'}${x(p.rpm).toFixed(1)},${y(p[key]).toFixed(1)}`).join(' ');
  let grid = '';
  for (let r = 1000; r <= maxR; r += 1000) grid += `<line x1="${x(r)}" y1="${y(0)}" x2="${x(r)}" y2="${y(maxV)}" stroke="rgba(255,255,255,.05)"/><text x="${x(r)}" y="${H - 8}" fill="#6b7380" font-size="10" text-anchor="middle">${r / 1000}k</text>`;
  const paths = runs.map((r, i) => {
    const last = i === runs.length - 1;
    const upto = last && LP.drawing !== null ? LP.drawing : 99999;
    const op = last ? 1 : 0.35;
    return `<path d="${line(r, 'hp', upto)}" fill="none" stroke="${last ? '#f08a24' : '#9aa3b1'}" stroke-width="2.5" opacity="${op}"/>
      <path d="${line(r, 'tq', upto)}" fill="none" stroke="${last ? '#38bdf8' : '#9aa3b1'}" stroke-width="2" stroke-dasharray="5 4" opacity="${op}"/>`;
  }).join('');
  return `<svg viewBox="0 0 ${W} ${H}" preserveAspectRatio="none">${grid}
    <line x1="${P}" y1="${y(0)}" x2="${W - P / 2}" y2="${y(0)}" stroke="rgba(255,255,255,.15)"/>${paths}</svg>`;
}

function renderLaptop() {
  if (!LP.d) return;
  lapTabs();
  const p = LP.d.perms || {};
  let html = '';
  if (LP.tab === 'engine') {
    const cur = LP.t.swap || null;
    html = `${p.swap ? '' : '<div class="note">Engine swaps need the vehicle in a shop bay.</div>'}
      <div class="row ${!cur ? 'on' : ''}" data-swap=""><div><div>Stock engine</div><div class="sub">The engine the vehicle came with</div></div><span class="price">$0</span></div>
      ${arr(LP.d.swaps).map((s) => `<div class="row ${cur === s.id ? 'on' : ''} ${p.swap ? '' : 'locked'}" data-swap="${esc(s.id)}">
        <div><div>${esc(s.label)}</div><div class="sub">+${Math.round((s.power - 1) * 100)}% power · new engine sound</div></div>
        <span class="price">${LP.saved.swap === s.id ? 'Fitted' : money(s.price)}</span></div>`).join('')}
      <div class="note">The shop pays ${Math.round((LP.d.partsCost || 0) * 100)}% of the price for the engine. The swap is heard by everyone nearby.</div>`;
  } else if (LP.tab === 'tune') {
    html = `${sliderRows(TUNE, LP.t.tune, 'tune')}
      <div class="toggle"><div>Launch control<div class="sub" style="font-size:11px;color:#7d8695">Hold throttle and brake while stopped, then let go of the brake</div></div>
      <button class="btn small ${LP.t.tune && LP.t.tune.launch ? 'primary' : ''}" data-act="launch">${LP.t.tune && LP.t.tune.launch ? 'On' : 'Off'}</button></div>
      <div class="note">Changes apply to the vehicle as you move the sliders. Estimated peak: <b id="livehp">${LP.live ? LP.live.hp : '?'} hp</b>.</div>`;
  } else if (LP.tab === 'stance') {
    html = sliderRows(STANCE, LP.t.stance, 'stance') + '<div class="note">Stance is visible to everyone nearby once saved.</div>';
  } else if (LP.tab === 'nitrous') {
    const fitted = LP.saved.nitrous;
    const lvl = Math.round(LP.d.nitro || 0);
    html = `<div class="kpis"><div class="kpi"><span>Status</span><b>${fitted ? 'Fitted' : 'Not fitted'}</b></div>
      <div class="kpi"><span>Bottle</span><b>${fitted ? lvl + '%' : '—'}</b></div><div class="kpi"><span>Kits in your pockets</span><b>${LP.d.kits || 0}</b></div></div>
      ${p.nitrous ? '' : '<div class="note">Nitrous is fitted with the vehicle in a shop bay.</div>'}
      ${fitted ? `<button class="btn red" data-act="nremove" ${p.nitrous ? '' : 'disabled'}>Remove nitrous kit</button>`
        : `<button class="btn primary" data-act="ninstall" ${p.nitrous && LP.d.kits > 0 ? '' : 'disabled'}>Fit nitrous kit</button>`}
      <div class="note" style="margin-top:14px">Drivers hold the nitrous key (Left Shift by default) for a power boost. Anyone can refill it with a nitrous bottle. Heavy use wears the engine.</div>`;
  } else if (LP.tab === 'dyno') {
    const last = LP.runs[LP.runs.length - 1];
    const prev = LP.runs[LP.runs.length - 2];
    const diff = (k) => last && prev ? ` <small>${last[k] - prev[k] >= 0 ? '+' : ''}${last[k] - prev[k]}</small>` : '';
    html = `<div class="dyno">
      <div class="kpis"><div class="kpi"><span>Peak power</span><b>${last && LP.drawing === null ? last.hp + ' hp' : '—'}</b>${LP.drawing === null ? diff('hp') : ''}${last ? `<small>@ ${last.hpRpm} rpm</small>` : ''}</div>
        <div class="kpi"><span>Peak torque</span><b>${last && LP.drawing === null ? last.tq + ' lb-ft' : '—'}</b>${LP.drawing === null ? diff('tq') : ''}${last ? `<small>@ ${last.tqRpm} rpm</small>` : ''}</div>
        <div class="kpi"><span>Runs</span><b>${LP.runs.length}</b></div></div>
      ${LP.runs.length ? chart(LP.runs) : '<div class="est" style="margin:40px 0;text-align:center">Put the vehicle on the dyno and start a run. Tune it and run again to compare.</div>'}
      ${LP.runs.length ? '<div class="legend"><span><i style="background:#f08a24"></i>Power (hp)</span><span><i style="background:#38bdf8"></i>Torque (lb-ft)</span><span><i style="background:#9aa3b1"></i>Earlier runs</span></div>' : ''}
      <div style="display:flex;gap:10px;align-items:center;margin-top:12px"><button class="btn primary" data-act="dyno" ${LP.drawing !== null ? 'disabled' : ''}>Start run</button>
      <span class="err" id="dynoerr" style="margin:0"></span></div>
      <div class="note">Figures are estimated from the vehicle's handling, upgrades, engine condition and tune.</div></div>`;
  } else if (LP.tab === 'history') {
    html = historyHtml(arr(LP.d.history));
  }
  $('lbody').innerHTML = html;
  renderLapFoot();
}

function renderLapFoot() {
  const c = lapChanges();
  const any = c.swap || c.tune;
  const customers = arr(LP.d.customers);
  $('lfoot').innerHTML = `<div class="grow">${any ? `${c.swap ? 'Engine swap' : ''}${c.swap && c.tune ? ' + ' : ''}${c.tune ? 'tune / stance' : ''}: <b>${money(c.total)}</b>${c.parts ? ` · shop pays ${money(c.parts)}` : ''}` : 'No unsaved changes'}</div>
    ${any && c.total > 0 ? `<select id="lcust"><option value="0">No invoice</option>${customers.map((u) => `<option value="${u.id}" ${LP.customer === u.id ? 'selected' : ''}>Invoice ${esc(u.name)}</option>`).join('')}</select>` : ''}
    <button class="btn" data-act="lreset" ${any ? '' : 'disabled'}>Reset</button>
    <button class="btn primary" data-act="lsave" ${any && !LP.busy && c.parts <= LP.d.balance ? '' : 'disabled'}>Save</button>
    <span class="err" id="lerr" style="margin:0"></span>`;
}

function lapPreview() {
  clearTimeout(LP.timer);
  LP.timer = setTimeout(async () => {
    const res = await post('laptopPreview', { tuning: LP.t });
    if (res && res.dyno) { LP.live = res.dyno; const el = $('livehp'); if (el) el.textContent = `${res.dyno.hp} hp`; }
  }, 120);
}

function runDyno(sheet) {
  LP.runs = [...LP.runs.slice(-3), sheet];
  LP.drawing = 0;
  const start = performance.now();
  const step = (now) => {
    const f = Math.min(1, (now - start) / 4500);
    LP.drawing = Math.round(sheet.redline * f);
    if (f >= 1) LP.drawing = null;
    if (LP.tab === 'dyno' && view === 'laptop') renderLaptop();
    if (f < 1 && view === 'laptop') requestAnimationFrame(step); else LP.drawing = null;
  };
  requestAnimationFrame(step);
}

$('laptop').addEventListener('click', async (e) => {
  const t = e.target.closest('[data-ltab],[data-swap],[data-act]');
  if (!t || !LP.d) return;
  const d = t.dataset;
  if (d.act === 'close') return post('close');
  if (d.ltab) { LP.tab = d.ltab; return renderLaptop(); }
  if (d.swap !== undefined) {
    if (t.classList.contains('locked')) return;
    LP.t.swap = d.swap || null; lapPreview(); return renderLaptop();
  }
  if (d.act === 'launch') { LP.t.tune = LP.t.tune || {}; LP.t.tune.launch = !LP.t.tune.launch; lapPreview(); return renderLaptop(); }
  if (d.act === 'lreset') { LP.t = clone(LP.saved); lapPreview(); return renderLaptop(); }
  if (d.act === 'ninstall' || d.act === 'nremove') return post('laptopNitrous', { action: d.act === 'ninstall' ? 'install' : 'remove' });
  if (d.act === 'dyno') {
    const res = await post('laptopDyno');
    if (!res || res.error) { const el = $('dynoerr'); if (el) el.textContent = (res && res.error) || 'Failed'; return; }
    return runDyno(res.dyno);
  }
  if (d.act === 'lsave') {
    LP.busy = true; renderLapFoot();
    const res = await post('laptopSave', { tuning: LP.t, customer: LP.customer || null });
    LP.busy = false;
    if (res && res.ok) { LP.saved = clone(res.saved || LP.t); LP.t = clone(LP.saved); renderLaptop(); }
    else { renderLapFoot(); const el = $('lerr'); if (el) el.textContent = (res && res.error) || 'Failed'; }
  }
});

$('laptop').addEventListener('input', (e) => {
  const sl = e.target.dataset.sl;
  if (!sl) return;
  const [group, key] = sl.split(':');
  const v = Number(e.target.value);
  LP.t[group] = LP.t[group] || {};
  if (v) LP.t[group][key] = v; else delete LP.t[group][key];
  const el = $(`v-${group}-${key}`); if (el) el.textContent = `${v > 0 ? '+' : ''}${v}`;
  lapPreview();
  renderLapFoot();
});

$('laptop').addEventListener('change', (e) => {
  if (e.target.id === 'lcust') LP.customer = Number(e.target.value) || 0;
});

// =========================================================== messages
window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action !== 'open') return;
  if (m.view === 'laptop') openLaptop(m.data || {});
  else if (m.view === 'bookin') openBookIn(m.data || {});
  else if (m.view === 'tablet') { WO.data = null; WO.history = null; }
});
