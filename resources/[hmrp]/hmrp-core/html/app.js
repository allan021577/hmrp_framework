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
    el.className = 'char';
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
      post('selectCharacter', { citizenid: c.citizenid });
    };
    const del = el.querySelector('[data-del]');
    del.onclick = async () => {
      if (del.dataset.confirm !== '1') { del.dataset.confirm = '1'; del.textContent = 'Confirm?'; return; }
      const r = await post('deleteCharacter', { citizenid: c.citizenid });
      if (r && r.ok) { charState = { characters: r.characters || [], max: r.max }; renderChars(); }
    };
    list.appendChild(el);
  }
  $('cs-new').classList.toggle('hidden', charState.characters.length >= charState.max);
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
    charState = { characters: r.characters || [], max: r.max };
    $('cs-form').classList.add('hidden');
    ['f-first', 'f-last', 'f-dob'].forEach((id) => ($(id).value = ''));
    renderChars();
  } else {
    $('f-error').textContent = (r && r.error) || 'Could not create character.';
  }
};

/* ---------------- Bank ---------------- */
function renderBank(d, atm) {
  if (atm !== undefined) $('bank-title').textContent = atm ? 'ATM' : 'Fleeca Bank';
  $('bank-owner').textContent = `${d.name} · ${d.citizenid}`;
  $('bank-bank').textContent = fmt(d.bank);
  $('bank-cash').textContent = fmt(d.cash);
  const soc = d.society;
  $('bank-society-box').classList.toggle('hidden', !soc);
  $('bank-society-actions').classList.toggle('hidden', !soc);
  if (soc) { $('bank-society-label').textContent = soc.label; $('bank-society').textContent = fmt(soc.balance); }
  const ul = $('bank-tx');
  ul.innerHTML = '';
  for (const t of d.transactions || []) {
    const li = document.createElement('li');
    const date = new Date(t.ts * 1000).toLocaleString();
    const sign = t.action === 'add' ? '+' : t.action === 'remove' ? '-' : '=';
    li.innerHTML = `<div>${esc(t.reason || t.account)}<div class="r">${esc(t.account)} · ${esc(date)}</div></div>
      <div class="${esc(t.action)}">${sign}${fmt(t.amount)}</div>`;
    ul.appendChild(li);
  }
  if (!ul.children.length) ul.innerHTML = '<li class="muted">No transactions yet.</li>';
}

document.querySelectorAll('#bank [data-action]').forEach((btn) => {
  btn.onclick = async () => {
    const amount = Number($('bank-amount').value);
    const r = await post('bankAction', { action: btn.dataset.action, amount, target: $('bank-target').value.trim() });
    const msg = $('bank-msg');
    msg.textContent = (r && r.message) || 'Error';
    msg.className = r && r.ok ? 'ok' : 'err';
    if (r && r.data) renderBank(r.data);
  };
});

function closeBank() {
  $('bank').classList.add('hidden');
  $('bank-msg').textContent = '';
  post('closeBank');
}
$('bank-close').onclick = closeBank;

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && !$('bank').classList.contains('hidden')) closeBank();
});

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
      break;
    case 'closeCharSelect': $('charselect').classList.add('hidden'); break;
    case 'openBank':
      $('bank').classList.remove('hidden');
      renderBank(m.data, m.atm);
      break;
    case 'copy': {
      const t = $('clipboard');
      t.value = m.text; t.select(); document.execCommand('copy');
      break;
    }
  }
});
