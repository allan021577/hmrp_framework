'use strict';
const RES = 'hmrp-fuel';
const $ = (id) => document.getElementById(id);
const money = (n) => '$' + Math.round(Number(n) || 0).toLocaleString('en-US');
const post = (name, data) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data ?? {}) }).then((r) => r.json()).catch(() => null);

let S = null;
let units = 0;

const room = () => Math.max(0, Math.floor(100 - S.fuel));
const cost = (u) => Math.ceil(u * S.price);

function render() {
  const max = room();
  units = Math.max(0, Math.min(units, max));
  $('slider').max = Math.max(1, max);
  $('slider').value = units;
  $('slider').disabled = max === 0;
  $('units').textContent = units;
  $('cur').style.width = `${S.fuel}%`;
  $('add').style.width = `${units}%`;
  $('pct').textContent = `${Math.floor(S.fuel)}% → ${Math.floor(S.fuel + units)}%`;
  const total = cost(units);
  $('total').textContent = money(total);
  $('per').textContent = `${money(S.price)} / %`;
  $('cashv').textContent = money(S.cash);
  $('bankv').textContent = money(S.bank);
  document.querySelector('.btn.cash').disabled = units < 1 || S.cash < total;
  document.querySelector('.btn.bank').disabled = units < 1 || S.bank < total;
  const warn = max === 0 ? 'The tank is already full.' : S.engineOn ? 'Turn the engine off before refuelling.' : '';
  $('warn').textContent = warn;
  $('warn').classList.toggle('hidden', !warn);
}

function open(d) {
  S = d;
  units = room();
  $('vname').textContent = d.name && d.name !== 'NULL' ? d.name : 'Vehicle';
  $('canprice').textContent = money(d.canPrice);
  $('choose').classList.remove('hidden');
  $('filling').classList.add('hidden');
  $('pump').classList.remove('hidden');
  render();
}

$('slider').addEventListener('input', (e) => { units = Number(e.target.value); render(); });
document.querySelectorAll('[data-q]').forEach((b) => b.addEventListener('click', () => {
  units = b.dataset.q === 'full' ? room() : Math.min(room(), Number(b.dataset.q));
  render();
}));
document.querySelectorAll('[data-method]').forEach((b) => b.addEventListener('click', () => {
  if (!S || units < 1) return;
  S.method = b.dataset.method;
  $('choose').classList.add('hidden');
  $('filling').classList.remove('hidden');
  $('fillunits').textContent = '0'; $('fillcost').textContent = money(0);
  post('start', { units, method: S.method });
}));
$('stop').onclick = () => post('stop');
$('close').onclick = () => post('close');
$('buycan').onclick = async () => {
  const r = await post('buyCan', { method: 'cash' });
  if (r && r.ok) { S.cash -= S.canPrice; render(); }
};
document.addEventListener('keydown', (e) => { if (e.key === 'Escape') post('close'); });

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'open') open(m.data);
  else if (m.action === 'close') $('pump').classList.add('hidden');
  else if (m.action === 'progress') {
    $('fillunits').textContent = m.data.units;
    $('fillcost').textContent = money(cost(m.data.units));
    $('cur').style.width = `${Math.min(100, m.data.fuel)}%`;
    $('add').style.width = `${Math.max(0, units - m.data.units)}%`;
    $('pct').textContent = `${Math.floor(Math.min(100, m.data.fuel))}%`;
  } else if (m.action === 'error') {
    $('choose').classList.remove('hidden');
    $('filling').classList.add('hidden');
    S.engineOn = true; render();
  }
});
