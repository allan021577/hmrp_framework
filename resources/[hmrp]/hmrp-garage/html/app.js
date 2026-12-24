'use strict';
const RES = 'hmrp-garage';
const $ = (id) => document.getElementById(id);
const money = (n) => '$' + Math.round(Number(n) || 0).toLocaleString('en-US');
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const arr = (v) => Array.isArray(v) ? v : (v && typeof v === 'object' ? Object.values(v) : []);
const post = (name, data) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data ?? {}) }).then((r) => r.json()).catch(() => null);

let S = null;
let busy = false;

const barColor = (v) => v > 60 ? '#34c47c' : v > 30 ? '#f5b041' : '#ef5350';
const bar = (label, v) => `<div><span>${label}<b>${v}%</b></span><div class="bar"><i style="width:${Math.max(0, Math.min(100, v))}%;background:${barColor(v)}"></i></div></div>`;

function card(v) {
  const away = !v.here;
  let buttons = '';
  if (!away) {
    const fee = Number(v.fee) || 0;
    buttons = fee > 0
      ? `<div class="btns"><button class="btn cash" data-p="${esc(v.plate)}" data-m="cash" ${busy || S.cash < fee ? 'disabled' : ''}>Pay ${money(fee)} cash</button>
         <button class="btn" data-p="${esc(v.plate)}" data-m="bank" ${busy || S.bank < fee ? 'disabled' : ''}>Pay ${money(fee)} bank</button></div>`
      : `<div class="btns"><button class="btn" data-p="${esc(v.plate)}" ${busy ? 'disabled' : ''}>Take out</button></div>`;
  }
  const where = v.state === 'out' ? 'Out' : v.location;
  return `<div class="veh ${away ? 'away' : ''}">
    <div class="top"><div><div class="name">${esc(v.label)}</div><div class="plate">${esc(v.plate)}</div></div>
      <div class="where">${esc(where)}</div></div>
    <div class="bars">${bar('Fuel', v.fuel)}${bar('Engine', v.engine)}${bar('Body', v.body)}</div>
    ${buttons}</div>`;
}

function render() {
  const all = arr(S.vehicles);
  const here = all.filter((v) => v.here);
  const away = all.filter((v) => !v.here);
  $('title').textContent = S.label;
  const NOUN = { boat: 'boats', air: 'aircraft', car: 'vehicles' };
  const noun = NOUN[S.kind] || 'vehicles';
  $('sub').textContent = S.impound ? 'Impounded vehicles' : `Parked ${noun}`;
  $('logo').textContent = S.impound ? '!' : 'P';
  $('logo').classList.toggle('imp', !!S.impound);
  const recovering = !S.impound && here.some((v) => v.fee > 0);
  $('fee').classList.toggle('hidden', !S.impound && !recovering);
  if (recovering) $('fee').innerHTML = `Lost ${noun} are recovered here for <b>${money(here.find((v) => v.fee > 0).fee)}</b> each · Cash ${money(S.cash)} · Bank ${money(S.bank)}`;
  if (S.impound) $('fee').innerHTML = `Release fee <b>${money(S.fee)}</b> per vehicle · Cash ${money(S.cash)} · Bank ${money(S.bank)}<br>Vehicles left out at a restart, wrecked or towed end up here.`;
  $('list').innerHTML =
    (here.length ? here.map(card).join('') : `<div class="empty">${S.impound ? 'None of your vehicles are impounded.' : `You have no ${noun} parked here.`}</div>`) +
    (away.length ? `<div class="sect">Elsewhere</div>${away.map(card).join('')}` : '');
}

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'open') { S = m.data; busy = false; $('error').textContent = ''; render(); $('panel').classList.remove('hidden'); }
  else if (m.action === 'close') { $('panel').classList.add('hidden'); S = null; }
});

$('list').addEventListener('click', async (e) => {
  const b = e.target.closest('button[data-p]');
  if (!b || busy || !S) return;
  busy = true; $('error').textContent = ''; render();
  const res = await post('takeOut', { garage: S.id, plate: b.dataset.p, method: b.dataset.m });
  busy = false;
  if (S && (!res || !res.ok)) { $('error').textContent = (res && res.error) || 'Failed'; render(); }
});
$('close').addEventListener('click', () => post('close'));
document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && S) post('close'); });
