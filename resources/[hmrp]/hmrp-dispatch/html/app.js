const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const post = (name, data = {}) => fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', body: JSON.stringify(data) }).then((r) => r.json()).catch(() => null);

let respondKey = 'G';
const cards = new Map();           // id -> element
let listAlerts = [], selected = null;

const ago = (t) => {
  const s = Math.max(0, Math.floor(Date.now() / 1000 - t));
  if (s < 60) return 'just now';
  if (s < 3600) return `${Math.floor(s / 60)} min ago`;
  return `${Math.floor(s / 3600)} h ago`;
};
const dist = (m) => (m >= 1000 ? `${(m / 1000).toFixed(1)} km` : `${m} m`);

function rows(a) {
  const r = [];
  const s = a.suspect;
  if (s) {
    if (s.gender) r.push([a.subject || 'Suspect', s.gender]);
    if (s.description && s.description.length) r.push(['Looks', s.description.join(', ')]);
    if (s.weapon) r.push(['Armed', `Possibly armed with ${s.weapon}`]);
    if (s.vehicle) {
      const v = s.vehicle;
      const what = [v.color, v.model].filter(Boolean).join(' ') + (v.class ? ` (${v.class})` : '');
      r.push(['Vehicle', esc(what) + (v.plate ? ` <span class="plate">${esc(v.plate)}</span>` : ' <i style="color:var(--dim)">no plate seen</i>'), true]);
    }
    if (s.direction) r.push(['Heading', s.direction]);
  }
  for (const f of a.fields || []) r.push([f.label, f.value]);
  return r.map(([k, v, raw]) => `<div class="row"><b>${esc(k)}</b><span>${raw ? v : esc(v)}</span></div>`).join('');
}

function units(a) {
  const n = (a.responders || []).length;
  return n ? `<span class="units">${n} responding: ${esc(a.responders.join(', '))}</span>` : '<span>No units responding</span>';
}

function cardHtml(a, withKey) {
  return `
    <div class="top"><span class="code">${esc(a.code)}</span><span class="title">${esc(a.title)}</span><span class="ago" data-t="${a.time}">${ago(a.time)}</span></div>
    <div class="loc">${a.postal ? `<span class="postal">Postal ${esc(a.postal)}</span>` : ''}<span class="st">${esc(a.street || '')}</span><span class="dist">${dist(a.distance)}</span></div>
    ${a.message ? `<div class="msg">${esc(a.message)}</div>` : ''}
    <div class="rows">${rows(a)}</div>
    <div class="foot"><span class="u">${units(a)}</span>${withKey ? `<span><kbd>${esc(respondKey)}</kbd> respond</span>` : ''}</div>`;
}

function showAlert(a, seconds, max) {
  const el = document.createElement('div');
  el.className = `card p${a.priority}`;
  el.innerHTML = cardHtml(a, true) + `<div class="timer" style="animation-duration:${seconds}s"></div>`;
  $('stack').prepend(el);
  cards.set(a.id, el);
  while ($('stack').children.length > max) $('stack').lastElementChild.remove();
  setTimeout(() => { el.classList.add('out'); setTimeout(() => { el.remove(); cards.delete(a.id); }, 350); }, seconds * 1000);
}

function renderList() {
  $('calls').innerHTML = listAlerts.map((a) => `
    <div class="item p${a.priority} ${a.id === selected ? 'sel' : ''}" data-id="${a.id}">
      <div class="l1"><span class="code" style="--c:var(--p${a.priority})">${esc(a.code)}</span><b style="font-size:14px">${esc(a.title)}</b></div>
      <div class="l2">${a.postal ? `<span>Postal ${esc(a.postal)}</span>` : ''}<span>${dist(a.distance)}</span><span>${ago(a.time)}</span>${(a.responders || []).length ? `<span class="units">${a.responders.length} unit${a.responders.length === 1 ? '' : 's'}</span>` : ''}</div>
    </div>`).join('');
  const a = listAlerts.find((x) => x.id === selected);
  $('detail').innerHTML = a ? `<div class="card p${a.priority}">${cardHtml(a, false)}</div>
    <div class="btns"><button class="btn primary" data-act="respond">Respond</button><button class="btn" data-act="waypoint">Set waypoint</button></div>` : '';
}

$('calls').addEventListener('click', (e) => {
  const it = e.target.closest('.item');
  if (it) { selected = Number(it.dataset.id); renderList(); }
});
$('detail').addEventListener('click', (e) => {
  const b = e.target.closest('[data-act]');
  if (b && selected !== null) post(b.dataset.act, { id: selected });
});
const close = () => { $('list').classList.add('hidden'); document.body.classList.remove('listing'); post('close'); };
$('closeBtn').addEventListener('click', close);
$('muteBtn').addEventListener('click', async () => {
  const r = await post('mute');
  if (r) $('muteBtn').textContent = r.muted ? 'Unmute alerts' : 'Mute alerts';
});
addEventListener('keyup', (e) => { if (e.key === 'Escape' && !$('list').classList.contains('hidden')) close(); });

setInterval(() => document.querySelectorAll('.ago[data-t]').forEach((el) => { el.textContent = ago(Number(el.dataset.t)); }), 15000);

addEventListener('message', (e) => {
  const d = e.data || {};
  if (d.action === 'alert') { respondKey = d.key || respondKey; showAlert(d.alert, d.time || 9, d.max || 4); }
  else if (d.action === 'update') {
    const el = cards.get(d.id);
    if (el) { const a = { responders: d.responders }; el.querySelector('.u').innerHTML = units(a); }
    const la = listAlerts.find((x) => x.id === d.id);
    if (la) { la.responders = d.responders; renderList(); }
  } else if (d.action === 'list') {
    listAlerts = d.alerts || [];
    selected = listAlerts.length ? listAlerts[0].id : null;
    $('muteBtn').textContent = d.muted ? 'Unmute alerts' : 'Mute alerts';
    renderList();
    $('list').classList.remove('hidden');
    document.body.classList.add('listing');
  } else if (d.action === 'clear') { $('stack').innerHTML = ''; cards.clear(); $('list').classList.add('hidden'); document.body.classList.remove('listing'); }
});
