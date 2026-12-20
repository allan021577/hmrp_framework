const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-banking';
const $ = (id) => document.getElementById(id);
const fmt = (n) => '$' + Math.floor(Number(n) || 0).toLocaleString('en-US');
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const date = (ts) => new Date(ts * 1000).toLocaleString();
const arr = (v) => (Array.isArray(v) ? v : Object.values(v || {}));

async function post(name, data = {}) {
  try {
    const r = await fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) });
    return await r.json();
  } catch (e) { return null; }
}

/* ======================================================================
   BANK
   ====================================================================== */
const bank = { data: null, selected: null, tab: 'accounts', busy: false };
const TYPE_LABEL = { checking: 'Checking', savings: 'Savings', shared: 'Shared', society: 'Society' };

let toastTimer;
function toast(msg, ok) {
  const t = $('toast');
  t.textContent = msg || (ok ? 'Done' : 'Error');
  t.className = 'show ' + (ok ? 'ok' : 'err');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => (t.className = ''), 3000);
}

function setTab(tab) {
  bank.tab = tab;
  document.querySelectorAll('#tabs button').forEach((b) => b.classList.toggle('active', b.dataset.tab === tab));
  ['accounts', 'invoices', 'card'].forEach((t) => $('tab-' + t).classList.toggle('hidden', t !== tab));
}
document.querySelectorAll('#tabs button').forEach((b) => (b.onclick = () => setTab(b.dataset.tab)));

function account(id) {
  return arr(bank.data.accounts).find((a) => a.id === id);
}

function renderBank() {
  const d = bank.data;
  const remote = d.mode === 'remote';
  d.accounts = arr(d.accounts);
  $('b-title').textContent = remote ? 'Invoices' : 'Fleeca Bank';
  $('b-user').textContent = `${d.name} · ${d.citizenid}`;
  $('b-cash').textContent = fmt(d.cash);
  document.querySelector('[data-tab="accounts"]').classList.toggle('hidden', remote);
  document.querySelector('[data-tab="card"]').classList.toggle('hidden', remote);
  if (remote) setTab('invoices');

  // invoices badge
  const unpaid = arr(d.invoices && d.invoices.received).length;
  $('inv-badge').textContent = unpaid;
  $('inv-badge').classList.toggle('hidden', !unpaid);

  if (!remote) {
    if (!bank.selected || !account(bank.selected)) bank.selected = d.accounts[0] && d.accounts[0].id;
    renderAccountList();
    renderDetail();
    renderCard();
  }
  renderInvoices();
}

function renderAccountList() {
  const list = $('acc-list');
  list.innerHTML = '';
  const own = $('own-accounts');
  own.innerHTML = '';
  for (const a of bank.data.accounts) {
    const el = document.createElement('div');
    el.className = 'acc' + (a.id === bank.selected ? ' active' : '');
    el.innerHTML = `<div class="top"><span>${esc(TYPE_LABEL[a.type] || a.type)}</span><span class="mono">${esc(a.type === 'society' ? '' : a.id)}</span></div>
      <div class="name">${esc(a.label)}</div><div class="bal">${fmt(a.balance)}</div>`;
    el.onclick = () => { bank.selected = a.id; renderAccountList(); renderDetail(); };
    list.appendChild(el);
    if (a.type !== 'society') own.insertAdjacentHTML('beforeend', `<option value="${esc(a.id)}">${esc(a.label)}</option>`);
  }
  const lim = bank.data.limits || {};
  $('oa-info').textContent = `Savings earn ${((lim.interestRate || 0) * 100).toFixed(2)}% every ${lim.interval} min.` +
    (lim.openingFee ? ` Opening fee ${fmt(lim.openingFee)}.` : '');
}

async function loadHistory(id) {
  const ul = $('tx-list');
  ul.innerHTML = '<li class="muted">Loading…</li>';
  const rows = arr(await post('history', { account: id }));
  if (bank.selected !== id) return;
  ul.innerHTML = '';
  for (const t of rows) {
    const sign = t.action === 'add' ? '+' : t.action === 'remove' ? '−' : '=';
    ul.insertAdjacentHTML('beforeend', `<li>
      <div><div>${esc(t.reason || '—')}</div><div class="r">${esc(date(t.ts))}${t.actor ? ' · ' + esc(t.actor) : ''}</div></div>
      <div class="amt ${esc(t.action)}">${sign}${fmt(t.amount)}<small>${fmt(t.balance)}</small></div></li>`);
  }
  if (!rows.length) ul.innerHTML = '<li class="muted">No transactions yet.</li>';
}

function renderDetail() {
  const a = account(bank.selected);
  if (!a) return;
  $('d-type').textContent = TYPE_LABEL[a.type] || a.type;
  $('d-label').textContent = a.label;
  $('d-id').textContent = a.type === 'society' ? '' : (a.type === 'checking' ? 'Citizen ID ' : 'Account ') + a.id;
  $('d-balance').textContent = fmt(a.balance);

  const extra = a.type === 'savings' || a.type === 'shared';
  $('manage').classList.toggle('hidden', !extra);
  $('manage-owner').classList.toggle('hidden', !a.isOwner);
  $('members').classList.toggle('hidden', a.type !== 'shared');
  if (a.type === 'shared') {
    $('m-owner').textContent = `Owner: ${a.ownerName || a.owner}`;
    const ul = $('m-list');
    ul.innerHTML = '';
    for (const m of arr(a.members)) {
      const li = document.createElement('li');
      li.innerHTML = `<span>${esc(m.name || 'Unknown')} <span class="muted mono">${esc(m.citizenid)}</span></span>`;
      if (a.isOwner) {
        const b = document.createElement('button');
        b.className = 'btn danger';
        b.textContent = 'Remove';
        b.onclick = () => act('removeMember', { account: a.id, citizenid: m.citizenid });
        li.appendChild(b);
      }
      ul.appendChild(li);
    }
    if (!ul.children.length) ul.innerHTML = '<li class="muted">No members yet.</li>';
    $('m-add-row').classList.toggle('hidden', !a.isOwner);
    $('m-leave').classList.toggle('hidden', a.isOwner);
  }
  loadHistory(a.id);
}

function renderInvoices() {
  const inv = bank.data.invoices || {};
  const rec = $('inv-received');
  rec.innerHTML = '';
  for (const i of arr(inv.received)) {
    const li = document.createElement('li');
    li.innerHTML = `<div><strong>#${i.id} · ${esc(i.reason)}</strong><div class="muted">${esc(i.societyLabel || i.sender_name)} · ${esc(date(i.ts))}</div></div>
      <div class="amt">${fmt(i.amount)}</div>`;
    const b = document.createElement('button');
    b.className = 'btn primary';
    b.textContent = 'Pay';
    b.onclick = () => act('payInvoice', { id: i.id });
    li.appendChild(b);
    rec.appendChild(li);
  }
  if (!rec.children.length) rec.innerHTML = '<li class="muted">Nothing to pay. 🎉</li>';

  const sent = $('inv-sent');
  sent.innerHTML = '';
  for (const i of arr(inv.sent)) {
    const li = document.createElement('li');
    li.innerHTML = `<div><strong>#${i.id} · ${esc(i.reason)}</strong><div class="muted">To ${esc(i.recipient_name || '?')} · ${esc(date(i.ts))}</div></div>
      <div class="amt">${fmt(i.amount)} <small class="status-${esc(i.status)}">${esc(i.status)}</small></div>`;
    if (i.status === 'unpaid') {
      const b = document.createElement('button');
      b.className = 'btn danger';
      b.textContent = 'Cancel';
      b.onclick = () => act('cancelInvoice', { id: i.id });
      li.appendChild(b);
    }
    sent.appendChild(li);
  }
  if (!sent.children.length) sent.innerHTML = '<li class="muted">No invoices sent.</li>';
}

function renderCard() {
  const c = bank.data.card;
  const v = $('card-visual');
  v.className = 'debit' + (!c ? ' none' : c.locked ? ' locked' : '');
  $('c-number').textContent = c ? c.number : '•••• •••• •••• ••••';
  $('c-holder').textContent = bank.data.name;
  $('c-status').textContent = !c ? 'NO CARD' : c.locked ? 'FROZEN' : 'ACTIVE';
  $('card-none').classList.toggle('hidden', !!c);
  $('card-has').classList.toggle('hidden', !c);
  $('c-lock').textContent = c && c.locked ? 'Unfreeze card' : 'Freeze card';
  const fee = (bank.data.limits && bank.data.limits.cardFee) || 0;
  $('c-fee').textContent = fee ? `A card costs ${fmt(fee)}, paid from checking.` : 'Cards are free.';
  $('c-replace-info').textContent = `Lost or stolen? A replacement cancels the old card${fee ? ' (' + fmt(fee) + ')' : ''}.`;
}

async function act(action, data) {
  if (bank.busy) return;
  bank.busy = true;
  const r = await post('action', { action, data });
  bank.busy = false;
  if (!r) return toast('No response', false);
  toast(r.message, r.ok);
  if (r.data) { bank.data = r.data; renderBank(); }
  return r.ok;
}

const amountOf = (id) => Number($(id).value) || 0;

$('f-deposit').onclick = async () => { if (await act('deposit', { account: bank.selected, amount: amountOf('f-amount') })) $('f-amount').value = ''; };
$('f-withdraw').onclick = async () => { if (await act('withdraw', { account: bank.selected, amount: amountOf('f-amount') })) $('f-amount').value = ''; };
$('t-send').onclick = async () => {
  const ok = await act('transfer', { from: bank.selected, to: $('t-to').value.trim(), amount: amountOf('t-amount'), note: $('t-note').value.trim() });
  if (ok) ['t-to', 't-amount', 't-note'].forEach((id) => ($(id).value = ''));
};

$('open-acc-btn').onclick = () => { $('open-acc').classList.remove('hidden'); $('open-acc-btn').classList.add('hidden'); };
$('oa-cancel').onclick = () => { $('open-acc').classList.add('hidden'); $('open-acc-btn').classList.remove('hidden'); };
$('oa-create').onclick = async () => {
  if (await act('openAccount', { type: $('oa-type').value, label: $('oa-label').value.trim() })) {
    $('oa-label').value = '';
    $('oa-cancel').onclick();
  }
};

$('m-rename').onclick = async () => { if (await act('renameAccount', { account: bank.selected, label: $('m-label').value.trim() })) $('m-label').value = ''; };
$('m-close').onclick = () => {
  const b = $('m-close');
  if (b.dataset.confirm !== '1') { b.dataset.confirm = '1'; b.textContent = 'Click again to confirm'; setTimeout(() => { b.dataset.confirm = ''; b.textContent = 'Close account'; }, 3000); return; }
  b.dataset.confirm = ''; b.textContent = 'Close account';
  act('closeAccount', { account: bank.selected });
};
$('m-add-btn').onclick = async () => { if (await act('addMember', { account: bank.selected, citizenid: $('m-add').value.trim() })) $('m-add').value = ''; };
$('m-leave').onclick = () => act('removeMember', { account: bank.selected, citizenid: bank.data.citizenid });

$('c-order').onclick = async () => { if (await act('orderCard', { pin: $('c-newpin').value })) $('c-newpin').value = ''; };
$('c-changepin').onclick = async () => { if (await act('changePin', { pin: $('c-pin').value })) $('c-pin').value = ''; };
$('c-lock').onclick = () => act('toggleCardLock', {});
$('c-replace').onclick = async () => { if (await act('orderCard', { pin: $('c-reppin').value })) $('c-reppin').value = ''; };

/* ======================================================================
   ATM
   ====================================================================== */
const atm = { cards: [], card: null, pin: '', data: null, busy: false };

function atmStep(step) {
  ['cards', 'pin', 'menu'].forEach((s) => $('atm-' + s).classList.toggle('hidden', s !== step));
}
function atmMsg(msg, ok) {
  const el = $('atm-msg');
  el.textContent = msg || '';
  el.className = 'atm-msg ' + (ok ? 'ok' : 'err');
}

function renderCards() {
  const list = $('atm-card-list');
  list.innerHTML = '';
  for (const c of atm.cards) {
    const el = document.createElement('div');
    el.className = 'atm-card';
    el.innerHTML = `<span class="mono">•••• ${esc(String(c.number).slice(-4))}</span><span>${esc(c.holder)}</span>`;
    el.onclick = () => { atm.card = c; atm.pin = ''; renderPin(); atmMsg(''); atmStep('pin'); };
    list.appendChild(el);
  }
}

function renderPin() {
  document.querySelectorAll('#pin-dots i').forEach((d, i) => d.classList.toggle('on', i < atm.pin.length));
}

(function buildKeypad() {
  const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', 'OK'];
  const pad = $('keypad');
  for (const k of keys) {
    const b = document.createElement('button');
    b.textContent = k;
    if (k === 'C') b.className = 'c';
    if (k === 'OK') b.className = 'ok';
    b.onclick = () => pinKey(k);
    pad.appendChild(b);
  }
})();

async function pinKey(k) {
  if (atm.busy) return;
  if (k === 'C') { atm.pin = ''; renderPin(); return; }
  if (k === 'OK') {
    if (atm.pin.length !== 4) return atmMsg('Enter 4 digits', false);
    atm.busy = true;
    const r = await post('atmLogin', { number: atm.card.number, pin: atm.pin });
    atm.busy = false;
    atm.pin = ''; renderPin();
    if (r && r.ok) { atm.data = r.data; renderAtm(); atmMsg(''); atmStep('menu'); }
    else atmMsg((r && r.message) || 'Error', false);
    return;
  }
  if (atm.pin.length < 4) { atm.pin += k; renderPin(); }
}

function renderAtm() {
  const d = atm.data;
  $('atm-holder').textContent = d.holder || '—';
  $('atm-balance').textContent = fmt(d.balance);
  $('atm-cash').textContent = fmt(d.cash);
  $('atm-limit').textContent = `Daily withdrawal limit: ${fmt(Math.max(0, d.dailyLimit - d.withdrawn))} of ${fmt(d.dailyLimit)} left`;
  const fast = $('atm-fast');
  fast.innerHTML = '';
  for (const amt of arr(d.fastCash)) {
    const b = document.createElement('button');
    b.textContent = fmt(amt);
    b.onclick = () => atmAction('withdraw', amt);
    fast.appendChild(b);
  }
  const ul = $('atm-tx');
  ul.innerHTML = '';
  for (const t of arr(d.history)) {
    ul.insertAdjacentHTML('beforeend', `<li><span>${esc(t.reason)}</span><span class="amt ${esc(t.action)}">${t.action === 'add' ? '+' : '−'}${fmt(t.amount)}</span></li>`);
  }
}

async function atmAction(action, amount) {
  if (atm.busy) return;
  atm.busy = true;
  const r = await post('atmAction', { action, amount });
  atm.busy = false;
  if (!r) return atmMsg('No response', false);
  atmMsg(r.message, r.ok);
  if (r.data) { atm.data = r.data; renderAtm(); }
  if (!r.ok && /expired/i.test(r.message || '')) atmStep('cards');
  if (r.ok) $('atm-amount').value = '';
}
$('atm-withdraw').onclick = () => atmAction('withdraw', Number($('atm-amount').value) || 0);
$('atm-deposit').onclick = () => atmAction('deposit', Number($('atm-amount').value) || 0);

/* ======================================================================
   Shared
   ====================================================================== */
function closeAll(notify = true) {
  $('bank').classList.add('hidden');
  $('atm').classList.add('hidden');
  atm.pin = ''; atm.data = null;
  if (notify) post('close');
}
$('b-close').onclick = () => closeAll();
$('atm-close').onclick = () => closeAll();

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') { closeAll(); return; }
  // physical keyboard on the ATM PIN screen
  if (!$('atm-pin').classList.contains('hidden')) {
    if (/^[0-9]$/.test(e.key)) pinKey(e.key);
    else if (e.key === 'Enter') pinKey('OK');
    else if (e.key === 'Backspace') { atm.pin = atm.pin.slice(0, -1); renderPin(); }
  }
});

window.addEventListener('message', (e) => {
  const m = e.data;
  switch (m.action) {
    case 'openBank':
      bank.data = m.data;
      bank.selected = null;
      setTab('accounts');
      $('atm').classList.add('hidden');
      $('bank').classList.remove('hidden');
      renderBank();
      break;
    case 'openAtm':
      atm.cards = arr(m.cards);
      atm.card = null;
      atmMsg('');
      renderCards();
      atmStep('cards');
      $('bank').classList.add('hidden');
      $('atm').classList.remove('hidden');
      break;
    case 'close':
      closeAll(false);
      break;
  }
});
