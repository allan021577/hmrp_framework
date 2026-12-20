const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-core';
const $ = (id) => document.getElementById(id);
const fmt = (n) => '$' + Math.floor(Number(n) || 0).toLocaleString('en-US');
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

async function post(name, data = {}) {
  try {
    const r = await fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) });
    return await r.json();
  } catch (e) { return null; }
}

/* ---------------- Notifications ---------------- */
function notify(text, type = 'info', duration = 5000) {
  const el = document.createElement('div');
  el.className = `toast ${type}`;
  el.textContent = text;
  $('notify').appendChild(el);
  setTimeout(() => { el.classList.add('out'); setTimeout(() => el.remove(), 300); }, duration);
}

/* ---------------- HUD ---------------- */
function setHud(show, d) {
  $('hud').classList.toggle('hidden', !show);
  if (!d) return;
  $('hud-cash').textContent = fmt(d.cash);
  $('hud-bank').textContent = fmt(d.bank);
  $('hud-job').textContent = d.job;
  $('hud-duty').textContent = d.onDuty ? '● on duty' : '○ off duty';
  $('hud-duty').className = d.onDuty ? 'on' : 'off';
  $('hud-id').textContent = d.id;
  $('st-health').style.width = Math.min(100, d.health) + '%';
  $('st-armor').style.width = Math.min(100, d.armor) + '%';
  $('st-hunger').style.width = Math.min(100, d.hunger) + '%';
  $('st-thirst').style.width = Math.min(100, d.thirst) + '%';
}

let moneyTimer;
function moneyChange(account, amount, add) {
  const el = $('money-change');
  el.innerHTML = `<span class="${add ? 'add' : 'remove'}">${add ? '+' : '-'}${fmt(amount)} <small>${esc(account)}</small></span>`;
  clearTimeout(moneyTimer);
  moneyTimer = setTimeout(() => (el.innerHTML = ''), 3500);
}

/* ---------------- Death ---------------- */
let deathTimer;
function setDeath(show, time, fee) {
  $('death').classList.toggle('hidden', !show);
  clearInterval(deathTimer);
  if (!show) return;
  let left = time;
  const tick = () => {
    $('death-text').textContent = left > 0
      ? `Respawn available in ${left}s — wait for EMS`
      : `Press [E] to respawn at the hospital (${fmt(fee)} fee)`;
    left--;
    if (left < -1) clearInterval(deathTimer);
  };
  tick();
  deathTimer = setInterval(tick, 1000);
}

/* ---------------- Character select ---------------- */
let charState = { characters: [], max: 3 };

function renderChars() {
  const list = $('cs-list');
  list.innerHTML = '';
  if (!charState.characters.length) list.innerHTML = '<p class="muted">No characters yet.</p>';
  for (const c of charState.characters) {
    const el = document.createElement('div');
    el.className = 'char' + (c.citizenid === charState.selected ? ' selected' : '');
    el.onclick = (e) => { if (!e.target.closest('button')) selectChar(c); };
    el.innerHTML = `
      <h3>${esc(c.firstname)} ${esc(c.lastname)}</h3>
      <div class="meta">${esc(c.job)}${c.grade ? ' - ' + esc(c.grade) : ''}<br>
        Cash ${fmt(c.cash)} · Bank ${fmt(c.bank)}<br>DOB ${esc(c.dob)} · ${esc(c.citizenid)}</div>
      <div class="row">
        <button class="btn primary" data-play>Play</button>
        <button class="btn danger" data-del>Delete</button>
      </div>`;
    el.querySelector('[data-play]').onclick = () => {
      $('charselect').classList.add('hidden');
      charState.selected = null;
      post('selectCharacter', { citizenid: c.citizenid });
    };
    const del = el.querySelector('[data-del]');
    del.onclick = async () => {
      if (del.dataset.confirm !== '1') { del.dataset.confirm = '1'; del.textContent = 'Confirm?'; return; }
      const r = await post('deleteCharacter', { citizenid: c.citizenid });
      if (r && r.ok) { charState = { characters: r.characters || [], max: r.max }; renderChars(); autoPreview(); }
    };
    list.appendChild(el);
  }
  $('cs-new').classList.toggle('hidden', charState.characters.length >= charState.max);
}

function selectChar(c) {
  charState.selected = c ? c.citizenid : null;
  renderChars();
  post('previewCharacter', c ? { citizenid: c.citizenid, gender: c.gender } : {});
}

function autoPreview() {
  const first = charState.characters[0];
  if (!charState.characters.find((c) => c.citizenid === charState.selected)) selectChar(first || null);
}

$('cs-new').onclick = () => { $('cs-form').classList.remove('hidden'); $('f-error').textContent = ''; };
$('f-cancel').onclick = () => $('cs-form').classList.add('hidden');
$('f-create').onclick = async () => {
  const data = {
    firstname: $('f-first').value.trim(),
    lastname: $('f-last').value.trim(),
    dob: $('f-dob').value,
    nationality: $('f-nat').value.trim(),
    gender: Number($('f-gender').value),
  };
  if (!data.firstname || !data.lastname || !data.dob) { $('f-error').textContent = 'Please fill in every field.'; return; }
  $('f-create').disabled = true;
  const r = await post('createCharacter', data);
  $('f-create').disabled = false;
  if (r && r.ok) {
    $('cs-form').classList.add('hidden');
    ['f-first', 'f-last', 'f-dob'].forEach((id) => ($(id).value = ''));
    // jump straight into the game with the new character
    $('charselect').classList.add('hidden');
    charState.selected = null;
    post('selectCharacter', { citizenid: r.citizenid });
  } else {
    $('f-error').textContent = (r && r.error) || 'Could not create character.';
  }
};

/* ---------------- Message router ---------------- */
window.addEventListener('message', (e) => {
  const m = e.data;
  switch (m.action) {
    case 'notify': notify(m.text, m.type, m.duration); break;
    case 'hud': setHud(m.show, m.data); break;
    case 'moneyChange': moneyChange(m.account, m.amount, m.add); break;
    case 'death': setDeath(m.show, m.time, m.fee); break;
    case 'openCharSelect':
      charState = { characters: m.characters || [], max: m.max };
      $('charselect').classList.remove('hidden');
      $('cs-form').classList.add('hidden');
      renderChars();
      autoPreview();
      break;
    case 'closeCharSelect': $('charselect').classList.add('hidden'); break;
    case 'copy': {
      const t = $('clipboard');
      t.value = m.text; t.select(); document.execCommand('copy');
      break;
    }
  }
});
