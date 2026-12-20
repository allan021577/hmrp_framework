'use strict';
const RES = 'hmrp-radio';
const $ = (s) => document.querySelector(s);
const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const arr = (v) => Array.isArray(v) ? v : (v && typeof v === 'object' ? Object.keys(v).sort((a, b) => a - b).map((k) => v[k]) : []);

let S = { power: false, volume: 50, presets: [], presetCount: 4 };

function post(name, data) {
  return fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data ?? {}) })
    .then((r) => r.json()).catch(() => null);
}

let toastTimer;
function toast(msg) {
  let t = $('.toast');
  if (!t) { t = document.createElement('div'); t.className = 'toast'; $('#radio').appendChild(t); }
  t.textContent = msg;
  t.classList.remove('hidden');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.classList.add('hidden'), 2500);
}

function render() {
  const on = !!S.power;
  $('#lcd').classList.toggle('on', on);
  $('#lcd-status').textContent = on ? (S.channel ? 'TX/RX' : 'SCAN') : 'OFF';
  $('#lcd-ch').textContent = on ? (S.channel || '---.-') : '';
  $('#lcd-sub').textContent = on ? (S.restricted ? `SECURE · ${S.restricted.toUpperCase()}` : (S.channel ? 'OPEN CHANNEL' : 'NO CHANNEL')) : '';
  if (!on || !S.channel) $('#lcd-count').textContent = '';
  $('#lcd-volbar').style.width = `${S.volume}%`;
  $('#power').classList.toggle('on', on);
  $('#clicks').classList.toggle('active', !!S.clicks);
  const presets = arr(S.presets);
  $('#presets').innerHTML = Array.from({ length: S.presetCount || 4 }, (_, i) =>
    `<div class="preset" data-preset="${i + 1}"><b>P${i + 1}</b><span>${esc(presets[i] || '—')}</span></div>`).join('');
  $('#chan').placeholder = `Ch. 1-${S.max || 500}`;
}

function update(state) { if (state && typeof state === 'object') { S = state; render(); } }

async function join(channel) {
  if (!channel) return;
  if (!S.power) return toast('Turn the radio on first');
  const r = await post('join', { channel: Number(channel) });
  if (!r) return;
  if (!r.ok) toast(r.msg || 'Could not join');
  update(r.state);
}

$('#join').onclick = () => { join($('#chan').value.trim()); $('#chan').value = ''; };
$('#chan').addEventListener('keydown', (e) => { if (e.key === 'Enter') $('#join').click(); });
$('#chan').addEventListener('input', (e) => { e.target.value = e.target.value.replace(/[^0-9.]/g, ''); });
$('#leave').onclick = async () => update(await post('leave'));
$('#power').onclick = async () => update(await post('power'));
$('#clicks').onclick = async () => update(await post('clicks'));
$('#close').onclick = () => post('close');

document.addEventListener('click', async (e) => {
  const stepBtn = e.target.closest('[data-step]');
  if (stepBtn) {
    if (!S.power) return toast('Turn the radio on first');
    return update(await post('step', { dir: Number(stepBtn.dataset.step) }));
  }
  const volBtn = e.target.closest('[data-vol]');
  if (volBtn) return update(await post('volume', { value: S.volume + Number(volBtn.dataset.vol) * 10 }));
  const p = e.target.closest('[data-preset]');
  if (p) {
    const ch = arr(S.presets)[Number(p.dataset.preset) - 1];
    if (!ch) return toast('Empty preset. Right-click to save the current channel');
    return join(ch);
  }
});

document.addEventListener('contextmenu', async (e) => {
  const p = e.target.closest('[data-preset]');
  e.preventDefault();
  if (!p) return;
  if (!S.channel) return toast('Join a channel first');
  update(await post('savePreset', { index: Number(p.dataset.preset) }));
});

document.addEventListener('keydown', (e) => { if (e.key === 'Escape') post('close'); });

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'open') { update(m.data); $('#radio').classList.remove('hidden'); }
  else if (m.action === 'close') { $('#radio').classList.add('hidden'); if (document.activeElement) document.activeElement.blur(); }
  else if (m.action === 'state') update(m.data);
  else if (m.action === 'count') { if (S.power && S.channel) $('#lcd-count').textContent = `${m.data} ON CH`; }
});
