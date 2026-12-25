'use strict';
const RES = 'hmrp-hud';
const $ = (s) => document.getElementById(s);
const money = (n) => Math.round(Number(n) || 0).toLocaleString('en-US');
const post = (name, data) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data ?? {}) }).then((r) => r.json()).catch(() => null);

const ICON = {
  health: '<path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z"/>',
  armor: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>',
  hunger: '<path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2M7 2v20M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3zm0 0v7"/>',
  thirst: '<path d="M12 2.69l5.66 5.66a8 8 0 1 1-11.31 0z"/>',
  stress: '<path d="M13 2L3 14h9l-1 8 10-12h-9l1-8z"/>',
  oxygen: '<circle cx="8" cy="15" r="4"/><circle cx="16" cy="8" r="3"/><circle cx="17" cy="17" r="2"/>',
  voice: '<path d="M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3zM19 10v2a7 7 0 0 1-14 0v-2M12 19v4M8 23h8"/>',
  radio: '<rect x="4" y="9" width="16" height="13" rx="2"/><path d="M8 9l8-6M8 14h8M8 18h3"/>',
};
const COLORS = { health: '#ef4444', armor: '#3b82f6', hunger: '#f59e0b', thirst: '#38bdf8', stress: '#a855f7', oxygen: '#22d3ee', voice: '#e5e7eb' };
const R = 17, CIRC = 2 * Math.PI * R;

// --- status rings -----------------------------------------------------------
const rings = {};
function ring(id) {
  if (rings[id]) return rings[id];
  const el = document.createElement('div');
  el.className = `ring ${id}`;
  el.innerHTML = `<svg class="r" viewBox="0 0 40 40"><circle class="bg" cx="20" cy="20" r="${R}"/><circle class="fg" cx="20" cy="20" r="${R}" stroke="${COLORS[id]}" stroke-dasharray="${CIRC}" stroke-dashoffset="0"/></svg><span class="ic"><svg viewBox="0 0 24 24">${ICON[id]}</svg></span>`;
  $('status').appendChild(el);
  rings[id] = el;
  return el;
}
const ORDER = ['voice', 'health', 'armor', 'hunger', 'thirst', 'stress', 'oxygen'];
function setRing(id, pct, show, low) {
  const el = ring(id);
  el.classList.toggle('hidden', !show);
  if (!show) return;
  const v = Math.max(0, Math.min(100, pct));
  el.querySelector('.fg').style.strokeDashoffset = CIRC * (1 - v / 100);
  el.classList.toggle('low', !!low);
}
ORDER.forEach(ring);

let chip = null;
function setRadio(v) {
  if (!chip) { chip = document.createElement('div'); chip.className = 'chip'; $('status').appendChild(chip); }
  chip.classList.toggle('hidden', !v.radio);
  if (!v.radio) return;
  chip.classList.toggle('tx', !!v.radioTalking);
  chip.innerHTML = `<svg viewBox="0 0 24 24">${ICON.radio}</svg>${v.radio}`;
}

// --- compass tape -----------------------------------------------------------
const PX = 3; // pixels per degree
(function buildTape() {
  const names = { 0: 'N', 45: 'NE', 90: 'E', 135: 'SE', 180: 'S', 225: 'SW', 270: 'W', 315: 'NW' };
  let html = '';
  for (let d = 0; d <= 1080; d += 5) {
    const deg = d % 360;
    const x = d * PX;
    html += `<i class="tick ${deg % 15 === 0 ? 'major' : ''}" style="left:${x}px"></i>`;
    if (names[deg] !== undefined) html += `<span class="tlabel ${deg % 90 === 0 ? 'card' : ''}" style="left:${x}px">${names[deg]}</span>`;
    else if (deg % 15 === 0) html += `<span class="tlabel" style="left:${x}px;font-size:9px;opacity:.6;font-weight:600">${deg}</span>`;
  }
  $('tape').innerHTML = html;
})();

// --- rpm bar ----------------------------------------------------------------
$('rpm').innerHTML = Array.from({ length: 20 }, () => '<i></i>').join('');
const rpmCells = Array.from($('rpm').children);

// --- updates ----------------------------------------------------------------
let lastCash = null, lastBank = null;
function tick(d) {
  $('hud').classList.remove('hidden');
  const p = d.player;
  if (p) {
    if (p.cash !== lastCash) { $('cash').textContent = money(p.cash); lastCash = p.cash; }
    if (p.bank !== lastBank) { $('bank').textContent = money(p.bank); lastBank = p.bank; }
    $('job').textContent = p.job;
    $('duty').className = 'duty' + (p.onDuty ? ' on' : '');
    $('pid').textContent = p.id;
    setRing('health', p.health, true, p.health <= 25);
    setRing('armor', p.armor, p.armor > 0);
    setRing('hunger', p.hunger, true, p.hunger <= 20);
    setRing('thirst', p.thirst, true, p.thirst <= 20);
    setRing('stress', p.stress, p.stress > 0, p.stress >= 80);
    setRing('oxygen', p.oxygen ?? 0, p.oxygen != null, (p.oxygen ?? 100) <= 25);
  }
  const v = d.voice;
  if (v) {
    setRing('voice', (v.mode / 3) * 100, true);
    const el = ring('voice');
    el.classList.toggle('talking', !!v.talking && !v.radioTalking);
    el.classList.toggle('radio', !!v.radioTalking);
    el.title = v.modeName;
    setRadio(v);
  }

  // position the status beside the minimap
  const st = $('status');
  if (d.radar && d.map) { st.style.left = `calc(${d.map.right}vw + 10px)`; st.style.bottom = `${d.map.bottom}vh`; }
  else { st.style.left = '1.2vw'; st.style.bottom = '2.4vh'; }

  const loc = d.location;
  $('compass').classList.toggle('hidden', !loc);
  if (loc) {
    $('tape').style.transform = `translateX(${120 - (loc.heading + 360) * PX}px)`;
    $('dir').textContent = loc.dir;
    $('street').textContent = loc.street;
    $('cross').textContent = loc.cross || '';
    $('zone').textContent = loc.zone || '';
    $('postal').textContent = loc.postal || '';
    $('postal').classList.toggle('hidden', !loc.postal);
  }

  const veh = d.vehicle;
  $('vehicle').classList.toggle('hidden', !veh);
  if (veh) vehicle(veh);
}

function gaugeClass(pct, warnAt) { return pct <= warnAt / 2 ? 'low' : pct <= warnAt ? 'mid' : ''; }

function vehicle(v) {
  $('speed').textContent = v.speed;
  $('sunit').textContent = v.units === 'kmh' ? 'KM/H' : 'MPH';
  $('gear').textContent = v.gear;
  const lit = Math.round(Math.max(0, Math.min(1, (v.rpm - 0.2) / 0.8)) * 20);
  rpmCells.forEach((c, i) => { c.className = i < lit ? `on${i >= 17 ? ' red' : i >= 13 ? ' hi' : ''}` : ''; });

  const fuel = Math.round(v.fuel);
  const fc = gaugeClass(fuel, 25);
  $('fuel').style.width = `${fuel}%`; $('fuel').className = fc;
  $('fuelv').textContent = `${fuel}%`; $('fuelv').className = 'gv' + (fc === 'low' ? ' low' : '');

  $('nitrog').classList.toggle('hidden', v.nitro == null);
  if (v.nitro != null) { const n = Math.round(v.nitro); $('nitro').style.width = `${n}%`; $('nitrov').textContent = `${n}%`; }

  const eng = Math.round(v.engine);
  const ec = v.engineWarn ? (eng <= 15 ? 'low' : 'mid') : '';
  $('engine').style.width = `${eng}%`; $('engine').className = ec;
  $('enginev').textContent = `${eng}%`; $('enginev').className = 'gv' + (ec === 'low' ? ' low' : '');

  $('odo').textContent = v.mileage != null
    ? `${Number(v.mileage).toLocaleString('en-US', { minimumFractionDigits: 1, maximumFractionDigits: 1 })} ${v.distUnit}` : `------ ${v.distUnit}`;
  $('alt').textContent = v.altitude != null ? `ALT ${v.altitude.toLocaleString('en-US')} ${v.altUnit}` : '';

  const belt = $('ic-belt');
  belt.classList.toggle('hidden', !v.hasBelt);
  belt.className = 'vicon' + (!v.hasBelt ? ' hidden' : v.belt ? ' ok' : (v.speed > 5 ? ' warn' : ''));
  $('ic-lights').className = 'vicon' + (v.lights ? ' lit' : '');
  $('ic-engine').className = 'vicon' + (v.engineWarn ? ' warn' : v.engineOn ? ' ok' : '');
}

function moneyChange(m) {
  const el = document.createElement('div');
  el.className = `change ${m.add ? 'add' : 'remove'}`;
  el.textContent = `${m.add ? '+' : '−'}$${money(m.amount)}${m.account === 'bank' ? ' bank' : ''}`;
  $('changes').appendChild(el);
  setTimeout(() => el.remove(), 2700);
}

// --- settings ---------------------------------------------------------------
function applySettings(s) {
  document.documentElement.style.setProperty('--scale', (Number(s.scale) || 100) / 100);
}
function openSettings(s) {
  $('s-units').value = s.units;
  $('s-compass').checked = !!s.compass;
  $('s-minimap').checked = !!s.minimapOnFoot;
  $('s-scale').value = s.scale;
  $('s-scalev').textContent = `${s.scale}%`;
  $('settings').classList.remove('hidden');
}
function readSettings() {
  return { units: $('s-units').value, compass: $('s-compass').checked, minimapOnFoot: $('s-minimap').checked, scale: Number($('s-scale').value) };
}
['s-units', 's-compass', 's-minimap', 's-scale'].forEach((id) => $(id).addEventListener('change', () => post('saveSettings', readSettings())));
$('s-scale').addEventListener('input', (e) => { $('s-scalev').textContent = `${e.target.value}%`; applySettings({ scale: e.target.value }); });
const closeSettings = () => { $('settings').classList.add('hidden'); post('closeSettings'); };
$('s-close').onclick = closeSettings;
document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && !$('settings').classList.contains('hidden')) closeSettings(); });

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'tick') tick(m.data);
  else if (m.action === 'hide') $('hud').classList.add('hidden');
  else if (m.action === 'money') moneyChange(m.data);
  else if (m.action === 'settings') applySettings(m.data);
  else if (m.action === 'openSettings') openSettings(m.data);
});
