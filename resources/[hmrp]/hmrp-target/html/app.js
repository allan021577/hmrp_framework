const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hmrp-target';
const root = document.getElementById('target');
const eye = document.getElementById('eye');
const list = document.getElementById('options');
let focused = false;

const post = (name, data = {}) =>
  fetch(`https://${RES}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) }).catch(() => {});

function setOptions(options) {
  list.innerHTML = '';
  eye.classList.toggle('has', options.length > 0);
  for (const o of options) {
    const li = document.createElement('li');
    const i = document.createElement('i');
    i.className = o.icon || 'fas fa-circle';
    const span = document.createElement('span');
    span.textContent = o.label;
    li.append(i, span);
    li.addEventListener('click', () => { if (focused) post('select', { id: o.id }); });
    list.appendChild(li);
  }
}

function hide() {
  focused = false;
  root.classList.add('hidden');
  root.classList.remove('focused');
  setOptions([]);
}

window.addEventListener('message', (e) => {
  const m = e.data;
  if (m.action === 'show') { root.classList.remove('hidden'); }
  else if (m.action === 'hide') hide();
  else if (m.action === 'options') setOptions(m.options || []);
  else if (m.action === 'focus') { focused = true; root.classList.add('focused'); }
});

const cancel = () => { if (focused) { hide(); post('close'); } };
window.addEventListener('contextmenu', (e) => { e.preventDefault(); cancel(); });
window.addEventListener('keyup', (e) => { if (e.key === 'Alt') cancel(); });
window.addEventListener('keydown', (e) => { if (e.key === 'Escape') cancel(); });
window.addEventListener('mousedown', (e) => {
  if (focused && e.button === 0 && !e.target.closest('li')) cancel();
});
