const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-chat';
const post = (name, data = {}) => fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) }).catch(() => {});

const $ = (id) => document.getElementById(id);
const chat = $('chat'), messages = $('messages'), input = $('input'), inputWrap = $('inputWrap'), sugBox = $('suggestions'), count = $('count');

let cfg = { mode: 'auto', fadeAfter: 10000, maxLength: 256, serverName: 'Hailmary RP' };
let isOpen = false, fadeTimer = null;
let suggestions = [], shown = [], active = 0;
let history = [], histIdx = -1, draft = '';
const templates = { default: '<b>{0}</b>: {1}', defaultAlt: '{0}', print: '<pre>{0}</pre>' };
const MAX_MESSAGES = 120;

// ---------------------------------------------------------------------------
// Text helpers
// ---------------------------------------------------------------------------
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const CODE_COLORS = ['#ffffff', '#f87171', '#4ade80', '#facc15', '#60a5fa', '#38bdf8', '#c084fc', '#ffffff', '#fb923c', '#9ca3af'];
// ^1..^9 colour codes (as in the default chat), applied to already-escaped text
function colorize(s) {
  let open = 0;
  const out = s.replace(/\^([0-9*_~r])/g, (_, c) => {
    if (/[0-9]/.test(c)) { const r = '</span>'.repeat(open) + `<span style="color:${CODE_COLORS[+c]}">`; open = 1; return r; }
    if (c === 'r') { const r = '</span>'.repeat(open); open = 0; return r; }
    return '';
  });
  return out + '</span>'.repeat(open);
}
const txt = (s) => colorize(esc(s));
const plain = (s) => esc(String(s ?? '').replace(/\^[0-9*_~r]/g, ''));

// ---------------------------------------------------------------------------
// Messages
// ---------------------------------------------------------------------------
const TAGS = { me: 'ME', do: 'DO', try: 'TRY', roll: 'ROLL', whisper: 'WHISPER', shout: 'SHOUT', looc: 'LOOC', ooc: 'OOC', pm: 'PM',
  ad: 'AD', report: 'REPORT', staff: 'STAFF', announce: 'ANNOUNCEMENT', system: 'SYSTEM', success: 'SYSTEM', error: 'SYSTEM' };

function renderHmrp(m) {
  const name = `<span class="name">${plain(m.name)}</span>`, t = plain(m.text);
  switch (m.kind) {
    case 'me': return `${name} ${t}`;
    case 'do': return `${t} <span class="muted">(( ${plain(m.name)} ))</span>`;
    case 'try': return `${name} tries to ${t} and ${m.success ? '<span class="ok">succeeds</span>' : '<span class="bad">fails</span>'}`;
    case 'roll': return `${name} rolled ${t}: <span class="result">${plain(m.result)}</span>`;
    case 'whisper': return `${name} whispers: ${t}`;
    case 'shout': return `${name} shouts: ${t}!`;
    case 'pm': return `<span class="muted">${m.incoming ? 'From' : 'To'}</span> ${name}: ${t}`;
    case 'ad': return `${t} <span class="muted">&mdash; ${plain(m.name)}</span>`;
    case 'announce': return t;
    case 'looc': case 'ooc': case 'report': case 'staff': return `${name}: ${t}`;
    default: return t;
  }
}

function renderLegacy(m) {
  const args = Array.isArray(m.args) ? m.args : (m.args != null ? [m.args] : []);
  let tpl = m.template || (m.templateId && templates[m.templateId]);
  if (!tpl) tpl = args.length > 1 ? templates.default : templates.defaultAlt;
  let html = tpl.replace(/\{(\d+)\}/g, (_, i) => txt(args[+i] ?? ''));
  if (m.multiline === false) html = html.replace(/\n/g, ' ');
  else html = html.replace(/\n/g, '<br>');
  return html;
}

function addMessage(m) {
  const el = document.createElement('div');
  if (m.hmrp) {
    el.className = `msg k-${m.kind || 'system'}`;
    const tag = m.kind === 'announce' ? esc(cfg.serverName).toUpperCase() : TAGS[m.kind] || 'SYSTEM';
    el.innerHTML = `<span class="tag">${tag}</span><span class="body">${renderHmrp(m)}</span>`;
  } else {
    el.className = 'msg k-legacy';
    if (Array.isArray(m.color) && m.color.length >= 3) el.style.setProperty('--c', m.color.slice(0, 3).map((n) => Math.max(0, Math.min(255, n | 0))).join(', '));
    el.innerHTML = `<span class="body">${renderLegacy(m)}</span>`;
  }
  const atBottom = messages.scrollHeight - messages.scrollTop - messages.clientHeight < 40;
  messages.appendChild(el);
  while (messages.children.length > MAX_MESSAGES) messages.removeChild(messages.firstChild);
  if (atBottom || !isOpen) messages.scrollTop = messages.scrollHeight;
  wake();
}

// ---------------------------------------------------------------------------
// Visibility
// ---------------------------------------------------------------------------
function applyMode() {
  chat.classList.toggle('off', cfg.mode === 'off');
  if (cfg.mode === 'always') { clearTimeout(fadeTimer); chat.classList.remove('faded'); }
}
function wake() {
  if (cfg.mode !== 'auto') return;
  chat.classList.remove('faded');
  clearTimeout(fadeTimer);
  if (!isOpen) fadeTimer = setTimeout(() => chat.classList.add('faded'), cfg.fadeAfter);
}

function openChat() {
  isOpen = true;
  chat.classList.add('open');
  inputWrap.classList.remove('hidden');
  input.value = ''; histIdx = -1; updateInput();
  setTimeout(() => input.focus(), 0);
  messages.scrollTop = messages.scrollHeight;
  wake();
}
function closeChat() {
  isOpen = false;
  chat.classList.remove('open');
  inputWrap.classList.add('hidden');
  sugBox.classList.add('hidden');
  input.blur();
  messages.scrollTop = messages.scrollHeight;
  wake();
}

// ---------------------------------------------------------------------------
// Suggestions
// ---------------------------------------------------------------------------
function updateInput() {
  const v = input.value;
  const left = cfg.maxLength - v.length;
  count.textContent = left < 60 ? left : '';
  count.classList.toggle('warn', left < 20);
  renderSuggestions();
}

function renderSuggestions() {
  const v = input.value;
  if (!v.startsWith('/')) { shown = []; sugBox.classList.add('hidden'); return; }
  const parts = v.split(' ');
  const cmd = parts[0].toLowerCase();
  let paramIdx = -1;
  if (parts.length === 1) {
    shown = suggestions.filter((s) => s.name.toLowerCase().startsWith(cmd))
      .sort((a, b) => (a.help ? 0 : 1) - (b.help ? 0 : 1) || a.name.localeCompare(b.name)).slice(0, 8);
  } else {
    shown = suggestions.filter((s) => s.name.toLowerCase() === cmd);
    paramIdx = parts.length - 2;
  }
  if (!shown.length) { sugBox.classList.add('hidden'); return; }
  if (active >= shown.length) active = 0;
  sugBox.innerHTML = shown.map((s, i) => {
    const params = (s.params || []).map((p, j) => {
      const last = j === s.params.length - 1;
      const cur = paramIdx === j || (last && paramIdx > j && /message|action|description|text/i.test(p.name || ''));
      return `<span class="param${cur ? ' cur' : ''}">[${esc(p.name)}]</span>`;
    }).join('');
    const p = paramIdx >= 0 && s.params && (s.params[paramIdx] || null);
    const phelp = p && p.help ? `<div class="phelp">${esc(p.help)}</div>` : '';
    return `<div class="sug${i === active && paramIdx < 0 ? ' active' : ''}" data-i="${i}"><span class="cmd">${esc(s.name)}</span>${params}` +
      (s.help ? `<div class="help">${esc(s.help)}</div>` : '') + phelp + '</div>';
  }).join('');
  sugBox.classList.remove('hidden');
}

sugBox.addEventListener('mousedown', (e) => {
  const el = e.target.closest('.sug'); if (!el) return;
  e.preventDefault();
  const s = shown[+el.dataset.i]; if (!s) return;
  input.value = s.name + ' '; input.focus(); updateInput();
});

// ---------------------------------------------------------------------------
// Input
// ---------------------------------------------------------------------------
input.addEventListener('input', () => {
  if (input.value.length > cfg.maxLength) input.value = input.value.slice(0, cfg.maxLength);
  active = 0; updateInput();
});

input.addEventListener('keydown', (e) => {
  const listing = shown.length > 1 && !input.value.includes(' ');
  if (e.key === 'Enter') {
    e.preventDefault();
    const text = input.value.trim();
    if (text) { history.unshift(text); history = history.slice(0, 30); }
    closeChat();
    post('send', { text });
  } else if (e.key === 'Escape') {
    e.preventDefault(); closeChat(); post('close');
  } else if (e.key === 'Tab') {
    e.preventDefault();
    if (shown.length && !input.value.includes(' ')) { input.value = shown[active].name + ' '; updateInput(); }
  } else if (e.key === 'ArrowUp' || e.key === 'ArrowDown') {
    e.preventDefault();
    const dir = e.key === 'ArrowUp' ? -1 : 1;
    if (listing) { active = (active + dir + shown.length) % shown.length; renderSuggestions(); return; }
    if (!history.length) return;
    if (histIdx === -1) draft = input.value;
    histIdx = Math.max(-1, Math.min(history.length - 1, histIdx - dir));
    input.value = histIdx === -1 ? draft : history[histIdx];
    updateInput();
    setTimeout(() => input.setSelectionRange(input.value.length, input.value.length), 0);
  } else if (e.key === 'PageUp' || e.key === 'PageDown') {
    e.preventDefault();
    messages.scrollTop += (e.key === 'PageUp' ? -1 : 1) * messages.clientHeight * 0.8;
  }
});

// ---------------------------------------------------------------------------
// Lua -> NUI
// ---------------------------------------------------------------------------
window.addEventListener('message', ({ data }) => {
  switch (data.action) {
    case 'config': Object.assign(cfg, data); applyMode(); break;
    case 'mode': cfg.mode = data.mode; applyMode(); wake(); break;
    case 'message': addMessage(data.message || {}); break;
    case 'template': if (data.id) templates[data.id] = String(data.html || ''); break;
    case 'clear': messages.innerHTML = ''; break;
    case 'suggestions': suggestions = data.list || []; if (isOpen) renderSuggestions(); break;
    case 'open': openChat(); break;
    case 'close': if (isOpen) closeChat(); break;
    case 'hidden': chat.classList.toggle('paused', !!data.state); break;
  }
});

chat.classList.add('faded');
post('ready');
