// HMRP postal map: map image + postal labels, zone names, your position and the waypoint
const $ = (id) => document.getElementById(id);
const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : null;
const post = (name, data = {}) => (RES
  ? fetch(`https://${RES}/${name}`, { method: 'POST', body: JSON.stringify(data) }).then((r) => r.json()).catch(() => null)
  : Promise.resolve({ ok: true }));

const canvas = $('map');
const ctx = canvas.getContext('2d');
const img = new Image();
let D = null;                                  // postals.json
let STREETS = [];                              // streets.json: { name, x, y, a (degrees), k: fwy | major | minor }
let byCode = {};
let me = null;                                 // { x, y, heading, postal, dist, zone, waypoint }
let units = 'imperial';
let open = false;
const view = { s: 0.3, x: 0, y: 0 };           // screen px per image px, image px at the canvas's top-left
let hover = null, focus = null, focusUntil = 0;
let labels = [];                               // postal labels drawn this frame (hit testing)

// world <-> image
const ix = (x) => (x - D.bounds[0]) / D.mpp;
const iy = (y) => (D.bounds[3] - y) / D.mpp;
const sx = (x) => (ix(x) - view.x) * view.s;
const sy = (y) => (iy(y) - view.y) * view.s;

function dist(m) {
  if (units === 'metric') return m >= 1000 ? `${(m / 1000).toFixed(1)} km` : `${Math.round(m / 10) * 10} m`;
  const ft = m * 3.28084;
  return ft >= 1000 ? `${(m / 1609.34).toFixed(1)} mi` : `${Math.round(ft / 10) * 10} ft`;
}

const load = Promise.all([
  fetch('postals.json').then((r) => r.json()).then((d) => { D = d; d.postals.forEach((p) => { byCode[p.code] = p; }); }),
  fetch('streets.json').then((r) => r.json()).then((s) => { STREETS = s; }).catch(() => {}),
  new Promise((ok) => { img.onload = ok; img.src = 'map.jpg'; }),
]);

// --------------------------------------------------------------------- view
function resize() {
  const r = canvas.getBoundingClientRect();
  canvas.width = r.width * devicePixelRatio; canvas.height = r.height * devicePixelRatio;
  ctx.setTransform(devicePixelRatio, 0, 0, devicePixelRatio, 0, 0);
}
const W = () => canvas.width / devicePixelRatio;
const H = () => canvas.height / devicePixelRatio;
const minScale = () => Math.min(W() / D.width, H() / D.height) * 0.95;
function clampView() {
  view.s = Math.max(minScale(), Math.min(4, view.s));
  const vw = W() / view.s, vh = H() / view.s;
  view.x = vw >= D.width ? (D.width - vw) / 2 : Math.max(0, Math.min(D.width - vw, view.x));
  view.y = vh >= D.height ? (D.height - vh) / 2 : Math.max(0, Math.min(D.height - vh, view.y));
}
function centerOn(x, y, s) {
  if (s) view.s = s;
  view.x = ix(x) - W() / 2 / view.s; view.y = iy(y) - H() / 2 / view.s;
  clampView();
}
function zoomAt(f, cx = W() / 2, cy = H() / 2) {
  const wx = view.x + cx / view.s, wy = view.y + cy / view.s;
  view.s *= f; clampView();
  view.x = wx - cx / view.s; view.y = wy - cy / view.s; clampView();
}

// --------------------------------------------------------------------- drawing
function pin(x, y, color) {
  ctx.save(); ctx.translate(x, y);
  ctx.fillStyle = color; ctx.strokeStyle = '#0b0e14'; ctx.lineWidth = 2;
  ctx.beginPath(); ctx.moveTo(0, 0); ctx.bezierCurveTo(-11, -14, -11, -28, 0, -28); ctx.bezierCurveTo(11, -28, 11, -14, 0, 0); ctx.fill(); ctx.stroke();
  ctx.fillStyle = '#fff'; ctx.beginPath(); ctx.arc(0, -19, 4, 0, Math.PI * 2); ctx.fill();
  ctx.restore();
}

function roundRect(x, y, w, h, r) {
  ctx.beginPath(); ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r); ctx.closePath();
}

function draw() {
  if (!open || !D) return;
  const w = W(), h = H();
  ctx.clearRect(0, 0, w, h);
  ctx.fillStyle = '#0e141e'; ctx.fillRect(0, 0, w, h);
  ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(img, view.x, view.y, w / view.s, h / view.s, 0, 0, w, h);

  // zone names (zoomed out)
  if (view.s < 1.1) {
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    const alpha = Math.min(1, (1.1 - view.s) / 0.4);
    const taken = [];
    for (const z of D.zones) {
      if (/ocean/i.test(z.name)) continue;
      const px = z.size / D.mpp * view.s;
      if (px < 70) continue;
      const x = sx(z.x), y = sy(z.y);
      if (x < -200 || y < -50 || x > w + 200 || y > h + 50) continue;
      const fs = Math.max(10, Math.min(15, px / 14));
      ctx.font = `700 ${fs}px Inter, Segoe UI, sans-serif`;
      const tw = ctx.measureText(z.name.toUpperCase()).width / 2 + 6;
      if (taken.some((t) => Math.abs(t.x - x) < t.w + tw && Math.abs(t.y - y) < fs + 4)) continue;
      taken.push({ x, y, w: tw });
      ctx.fillStyle = `rgba(225, 230, 240, ${0.42 * alpha})`;
      ctx.fillText(z.name.toUpperCase(), x, y);
    }
  }

  // street names (zoomed in)
  if (view.s >= 0.95) {
    const alpha = Math.min(1, (view.s - 0.95) / 0.35);
    const boxes = [];
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.lineJoin = 'round';
    for (const st of STREETS) {
      const x = sx(st.x), y = sy(st.y);
      if (x < -150 || y < -150 || x > w + 150 || y > h + 150) continue;
      const fs = st.k === 'fwy' ? 12 : 11;
      ctx.font = `600 ${fs}px Inter, Segoe UI, sans-serif`;
      const tw = ctx.measureText(st.name).width;
      const r = st.a * Math.PI / 180, hw = (Math.abs(Math.cos(r)) * tw + Math.abs(Math.sin(r)) * fs) / 2 + 3, hh = (Math.abs(Math.sin(r)) * tw + Math.abs(Math.cos(r)) * fs) / 2 + 3;
      if (boxes.some((b) => Math.abs(b.x - x) < b.hw + hw && Math.abs(b.y - y) < b.hh + hh)) continue;
      boxes.push({ x, y, hw, hh });
      ctx.save(); ctx.translate(x, y); ctx.rotate(r); ctx.globalAlpha = alpha;
      ctx.strokeStyle = 'rgba(15, 21, 32, .95)'; ctx.lineWidth = 3; ctx.strokeText(st.name, 0, 0);
      ctx.fillStyle = st.k === 'fwy' ? '#fae2aa' : '#dee5f0'; ctx.fillText(st.name, 0, 0);
      ctx.restore();
    }
  }

  // waypoint (under the labels, so the postal it points at stays readable)
  if (me && me.waypoint) pin(sx(me.waypoint.x), sy(me.waypoint.y), '#a78bfa');

  // postals
  labels = [];
  const showLabels = view.s >= 0.42;
  const occ = new Set(); const cell = 26;
  ctx.font = '800 11px Inter, Segoe UI, sans-serif'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  const list = D.postals;
  const pri = [];
  if (focus) pri.push(focus);
  if (hover && hover !== focus) pri.push(hover);
  for (const p of pri.concat(list)) {
    const x = sx(p.x), y = sy(p.y);
    if (x < -30 || y < -20 || x > w + 30 || y > h + 20) continue;
    const special = p === focus || p === hover || (me && p.code === me.postal);
    if (!showLabels && !special) {
      ctx.fillStyle = 'rgba(245, 192, 74, .75)'; ctx.beginPath(); ctx.arc(x, y, 1.6, 0, Math.PI * 2); ctx.fill();
      continue;
    }
    const k = `${Math.floor(x / cell)}:${Math.floor(y / (cell * 0.6))}`;
    if (!special && occ.has(k)) continue;
    occ.add(k);
    const tw = ctx.measureText(p.code).width + 10, th = 16;
    let bg = 'rgba(245, 192, 74, .92)', fg = '#14110a';
    if (me && p.code === me.postal) { bg = '#3ddc97'; fg = '#06210f'; }
    if (p === hover) { bg = '#ffffff'; fg = '#111'; }
    if (p === focus) { bg = `rgb(124, 92, 255)`; fg = '#fff'; }
    if (p === focus && performance.now() < focusUntil) {
      const t = (performance.now() % 1000) / 1000;
      ctx.strokeStyle = `rgba(124, 92, 255, ${1 - t})`; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(x, y, 10 + t * 26, 0, Math.PI * 2); ctx.stroke();
    }
    ctx.fillStyle = 'rgba(0,0,0,.45)'; roundRect(x - tw / 2, y - th / 2 + 1.5, tw, th, 5); ctx.fill();
    ctx.fillStyle = bg; roundRect(x - tw / 2, y - th / 2, tw, th, 5); ctx.fill();
    ctx.fillStyle = fg; ctx.fillText(p.code, x, y + 0.5);
    labels.push({ p, x0: x - tw / 2, x1: x + tw / 2, y0: y - th / 2, y1: y + th / 2 });
  }

  // you
  if (me) {
    const x = sx(me.x), y = sy(me.y);
    ctx.save(); ctx.translate(x, y);
    const g = ctx.createRadialGradient(0, 0, 0, 0, 0, 26);
    g.addColorStop(0, 'rgba(61, 220, 151, .35)'); g.addColorStop(1, 'rgba(61, 220, 151, 0)');
    ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, 26, 0, Math.PI * 2); ctx.fill();
    ctx.rotate(-me.heading * Math.PI / 180);
    ctx.fillStyle = '#3ddc97'; ctx.strokeStyle = '#06210f'; ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(0, -12); ctx.lineTo(8, 9); ctx.lineTo(0, 4); ctx.lineTo(-8, 9); ctx.closePath(); ctx.fill(); ctx.stroke();
    ctx.restore();
  }

  // scale bar
  const target = units === 'metric' ? [100, 250, 500, 1000, 2000] : [152.4, 304.8, 804.67, 1609.34, 3218.69];
  const names = units === 'metric' ? ['100 m', '250 m', '500 m', '1 km', '2 km'] : ['500 ft', '1000 ft', '0.5 mi', '1 mi', '2 mi'];
  let i = 0; while (i < target.length - 1 && target[i] / D.mpp * view.s < 70) i++;
  const len = target[i] / D.mpp * view.s;
  ctx.fillStyle = 'rgba(16,18,26,.8)'; roundRect(16, h - 42, len + 24, 26, 8); ctx.fill();
  ctx.strokeStyle = '#eef0f6'; ctx.lineWidth = 2; ctx.beginPath();
  ctx.moveTo(28, h - 26); ctx.lineTo(28, h - 22); ctx.lineTo(28 + len, h - 22); ctx.lineTo(28 + len, h - 26); ctx.stroke();
  ctx.fillStyle = '#eef0f6'; ctx.font = '700 10px Inter, Segoe UI, sans-serif'; ctx.textAlign = 'center';
  ctx.fillText(names[i], 28 + len / 2, h - 32);
}

function loop() { draw(); if (open) requestAnimationFrame(loop); }

// --------------------------------------------------------------------- sidebar
function renderSide() {
  if (!me) return;
  $('here-code').textContent = me.postal || '---';
  $('here-dist').textContent = me.dist ? `${me.dist} away` : '';
  $('here-zone').textContent = me.zone && me.zone !== 'NULL' ? me.zone : '';
  if (me.waypoint) {
    const p = nearest(me.waypoint.x, me.waypoint.y);
    const d = Math.hypot(me.waypoint.x - me.x, me.waypoint.y - me.y);
    $('wp').innerHTML = `Postal ${p ? p.code : '?'}<small>${dist(d)} from you</small>`;
    $('clear').classList.remove('hidden');
  } else {
    $('wp').textContent = 'None set';
    $('clear').classList.add('hidden');
  }
}

function nearest(x, y) {
  let best = null, bd = Infinity;
  for (const p of D.postals) { const d = (p.x - x) ** 2 + (p.y - y) ** 2; if (d < bd) { bd = d; best = p; } }
  return best;
}

function find(code, route) {
  const p = byCode[String(code).trim()];
  const f = $('found');
  if (!p) { f.textContent = code ? `Postal ${code} does not exist` : ''; f.className = 'found err'; return; }
  focus = p; focusUntil = performance.now() + 4000;
  centerOn(p.x, p.y, Math.max(view.s, 1.0));
  const d = me ? ` · ${dist(Math.hypot(p.x - me.x, p.y - me.y))} away` : '';
  f.textContent = `Postal ${p.code}${d}`; f.className = 'found';
  if (route) routeTo(p);
}

async function routeTo(p) {
  const r = await post('route', { code: p.code });
  if (r && r.ok && me) { me.waypoint = { x: p.x, y: p.y }; renderSide(); }
}

// --------------------------------------------------------------------- input
let drag = null;
canvas.addEventListener('mousedown', (e) => { drag = { x: e.clientX, y: e.clientY, vx: view.x, vy: view.y, moved: false }; });
window.addEventListener('mouseup', (e) => {
  if (drag && !drag.moved && hover) { focus = hover; focusUntil = performance.now() + 2000; routeTo(hover); $('search').value = hover.code; find(hover.code, false); }
  drag = null; canvas.classList.remove('drag');
});
window.addEventListener('mousemove', (e) => {
  const r = canvas.getBoundingClientRect();
  const mx = e.clientX - r.left, my = e.clientY - r.top;
  if (drag) {
    if (Math.abs(e.clientX - drag.x) + Math.abs(e.clientY - drag.y) > 4) { drag.moved = true; canvas.classList.add('drag'); }
    view.x = drag.vx - (e.clientX - drag.x) / view.s; view.y = drag.vy - (e.clientY - drag.y) / view.s; clampView();
  }
  const hit = labels.find((l) => mx >= l.x0 && mx <= l.x1 && my >= l.y0 && my <= l.y1);
  hover = hit ? hit.p : null;
  canvas.classList.toggle('hover', !!hover && !drag);
  const tip = $('tip');
  if (hover && !drag) {
    const d = me ? `<small>${dist(Math.hypot(hover.x - me.x, hover.y - me.y))} away · click to set waypoint</small>` : '';
    tip.innerHTML = `<b>${hover.code}</b>Postal${d}`; tip.style.left = `${mx}px`; tip.style.top = `${my}px`; tip.classList.remove('hidden');
  } else tip.classList.add('hidden');
});
canvas.addEventListener('wheel', (e) => {
  e.preventDefault();
  const r = canvas.getBoundingClientRect();
  zoomAt(e.deltaY < 0 ? 1.2 : 1 / 1.2, e.clientX - r.left, e.clientY - r.top);
}, { passive: false });

$('me').onclick = () => me && centerOn(me.x, me.y, Math.max(view.s, 0.9));
$('all').onclick = () => { view.s = minScale(); clampView(); };
$('zin').onclick = () => zoomAt(1.4);
$('zout').onclick = () => zoomAt(1 / 1.4);
$('close').onclick = () => post('close');
$('go').onclick = () => find($('search').value, true);
$('search').addEventListener('keydown', (e) => { if (e.key === 'Enter') find($('search').value, true); e.stopPropagation(); if (e.key === 'Escape') post('close'); });
$('search').addEventListener('input', (e) => { e.target.value = e.target.value.replace(/\D/g, ''); if (e.target.value.length >= 3 && byCode[e.target.value]) find(e.target.value, false); });
$('clear').onclick = async () => { await post('clear'); if (me) { me.waypoint = null; renderSide(); } };
document.addEventListener('keydown', (e) => { if (open && e.key === 'Escape') post('close'); });
window.addEventListener('resize', () => { if (open) { resize(); clampView(); } });

// --------------------------------------------------------------------- messages
async function show(data) {
  await load;
  me = data.me; units = data.units || units;
  $('server').textContent = data.server || 'Hailmary RP';
  $('app').classList.remove('hidden');
  open = true; resize();
  centerOn(me.x, me.y, 0.9);
  renderSide();
  $('found').textContent = ''; $('search').value = '';
  requestAnimationFrame(loop);
}

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'open') show(m.data);
  else if (m.action === 'close') { open = false; hover = null; $('app').classList.add('hidden'); $('tip').classList.add('hidden'); }
  else if (m.action === 'pos' && open) { me = m.data; renderSide(); }
});

// opened in a normal browser: show a demo
if (!RES) show({ me: { x: 425.1, y: -979.3, heading: 90, postal: '240', dist: '490 ft', zone: 'Mission Row', waypoint: null }, server: 'Hailmary RP' });
