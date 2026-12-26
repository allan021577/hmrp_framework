// Vehicle items, tools, mechanic parts, crafting materials
import { THREE, mat, tex, rr, rbox, box, cyl, sphere, torus, lathe, slathe, extrude, tube, group, at, mesh, circlePath } from './lib.js';

const F = 'Arial, Helvetica, sans-serif';
export const items = {};
const add = (name, build, view) => { items[name] = { build, view }; };

// ---------------------------------------------------------------- vehicle
add('vehiclekey', () => {
  const fob = rbox(0.5, 0.9, 0.16, 0.12, mat.gloss(0x17181c, 0.25));
  const btnM = mat.rubber(0x2a2c32);
  const btns = [0.18, -0.06, -0.3].map((y) => at(rbox(0.26, 0.17, 0.05, 0.06, btnM), 0, y, 0.075));
  const iconT = (draw) => tex(128, 128, (g, w, h) => { g.clearRect(0, 0, w, h); g.strokeStyle = '#d7dbe3'; g.fillStyle = '#d7dbe3'; g.lineWidth = 9; g.lineCap = 'round'; draw(g, w, h); });
  const lock = iconT((g) => { rr(g, 36, 60, 56, 44, 8); g.fill(); g.beginPath(); g.arc(64, 60, 18, Math.PI, 0); g.stroke(); });
  const unlock = iconT((g) => { rr(g, 36, 60, 56, 44, 8); g.fill(); g.beginPath(); g.arc(64, 60, 18, Math.PI, -0.5); g.stroke(); });
  const trunk = iconT((g) => { g.beginPath(); g.moveTo(30, 80); g.lineTo(46, 46); g.lineTo(82, 46); g.lineTo(98, 80); g.closePath(); g.stroke(); });
  const icons = [lock, unlock, trunk].map((t, i) => at(new THREE.Mesh(new THREE.PlaneGeometry(0.15, 0.15), new THREE.MeshBasicMaterial({ map: t, transparent: true })), 0, [0.18, -0.06, -0.3][i], 0.102));
  const ring = at(torus(0.17, 0.025, mat.metal(0xc0c4cc, 0.2)), 0, 0.62, 0, 0, 0.4);
  const blade = at(extrude([[-0.07, 0], [0.07, 0], [0.07, 0.62], [0.02, 0.7], [-0.07, 0.62]], 0.03, mat.metal(0xd5d8de, 0.22), 0.01), 0, -1.12, 0);
  const notch = at(box(0.05, 0.05, 0.04, mat.metal(0x9aa0a8, 0.3)), 0.05, -0.8, 0);
  const g = group(fob, ...btns, ...icons, ring, blade, notch);
  return g;
}, { ry: -0.4, rx: -0.25, rz: -0.5 });

add('lockpick', () => {
  const steel = mat.metal(0xcfd3da, 0.22);
  const handle = mat.rubber(0x2c2f36);
  const pick = (tip) => group(
    at(extrude(tip, 0.025, steel, 0.006), 0, 0, 0),
    at(rbox(0.12, 0.5, 0.06, 0.025, handle), 0, -0.25, 0),
  );
  const hook = [[-0.012, 0], [0.012, 0], [0.012, 0.9], [0.06, 0.96], [0.05, 1.0], [-0.012, 0.93]];
  const rake = [[-0.012, 0], [0.012, 0], [0.012, 0.78], [0.04, 0.82], [0.012, 0.86], [0.045, 0.9], [0.012, 0.94], [0.04, 0.98], [-0.012, 1.0]];
  const p1 = at(pick(hook), -0.1, 0, 0, 0, 0, 0.25);
  const p2 = at(pick(rake), 0.1, 0, 0.05, 0, 0, -0.18);
  const wrench = at(extrude([[-0.02, 0], [0.02, 0], [0.02, 0.6], [0.18, 0.6], [0.18, 0.64], [-0.02, 0.64]], 0.02, steel, 0.005), 0.05, -0.35, -0.06, 0, 0, -0.6);
  return group(p1, p2, wrench);
}, { ry: -0.3, rx: -0.9 });

add('jerrycan', () => {
  const red = mat.paint(0xc8191e);
  const body = rbox(0.75, 1.0, 0.34, 0.07, red);
  const emboss = [-0.18, 0.18].map((x) => at(rbox(0.22, 0.62, 0.04, 0.04, red), x, -0.08, 0.16, 0, 0, x > 0 ? 0.6 : -0.6));
  const handle = [-0.2, 0, 0.2].map((x) => at(rbox(0.06, 0.22, 0.08, 0.025, red), x, 0.58, -0.04));
  const bar = at(rbox(0.56, 0.07, 0.1, 0.03, red), 0, 0.7, -0.04);
  const spout = at(cyl(0.08, 0.09, 0.16, mat.metal(0x9ba1aa, 0.35)), 0.24, 0.57, 0.04, 0, 0, -0.5);
  const cap = at(cyl(0.1, 0.1, 0.06, mat.metal(0x7d838c, 0.4)), 0.29, 0.66, 0.04, 0, 0, -0.5);
  return group(body, ...emboss, ...handle, bar, spout, cap);
}, { ry: -0.55 });

function caseBox(color, w = 1.1, h = 0.7, d = 0.38, label) {
  const shell = mat.plastic(color, 0.45);
  const g = group(
    rbox(w, h, d, 0.08, shell),
    at(rbox(w + 0.02, 0.05, d + 0.02, 0.02, mat.rubber(0x1d1f24)), 0, h * 0.08),
    at(rbox(0.5, 0.07, 0.1, 0.035, mat.rubber(0x1d1f24)), 0, h / 2 + 0.11, 0),
    at(rbox(0.06, 0.16, 0.1, 0.02, mat.rubber(0x1d1f24)), -0.22, h / 2 + 0.05, 0),
    at(rbox(0.06, 0.16, 0.1, 0.02, mat.rubber(0x1d1f24)), 0.22, h / 2 + 0.05, 0),
    at(rbox(0.12, 0.1, 0.04, 0.02, mat.metal(0xb8bcc4, 0.3)), -0.33, h * 0.08, d / 2 + 0.01),
    at(rbox(0.12, 0.1, 0.04, 0.02, mat.metal(0xb8bcc4, 0.3)), 0.33, h * 0.08, d / 2 + 0.01),
  );
  if (label) g.add(at(new THREE.Mesh(new THREE.PlaneGeometry(0.46, 0.2), new THREE.MeshStandardMaterial({ map: label, transparent: true, roughness: 0.5 })), 0, -h * 0.18, d / 2 + 0.003));
  return g;
}
const wrenchLabel = (bg, fg, text) => tex(460, 200, (g, w, h) => {
  g.fillStyle = bg; rr(g, 0, 0, w, h, 26); g.fill();
  g.fillStyle = fg; g.font = `900 92px ${F}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, w / 2, h / 2 + 4);
});
add('repairkit', () => caseBox(0xf97316, 1.1, 0.7, 0.38, wrenchLabel('#111', '#f97316', 'REPAIR')), { ry: -0.5 });
add('advancedrepairkit', () => {
  const stripes = tex(460, 200, (g, w, h) => {
    g.fillStyle = '#facc15'; rr(g, 0, 0, w, h, 26); g.fill();
    g.save(); rr(g, 0, 0, w, h, 26); g.clip(); g.fillStyle = '#111'; for (let x = -h; x < w; x += 60) { g.beginPath(); g.moveTo(x, h); g.lineTo(x + 30, h); g.lineTo(x + 30 + h, 0); g.lineTo(x + h, 0); g.fill(); } g.restore();
    g.fillStyle = '#111'; rr(g, 120, 50, 220, 100, 16); g.fill(); g.fillStyle = '#facc15'; g.font = `900 80px ${F}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('PRO', w / 2, h / 2 + 4);
  });
  return caseBox(0x2b2f36, 1.25, 0.78, 0.42, stripes);
}, { ry: -0.5 });

add('cleaningkit', () => {
  const bottle = slathe([[0, 0], [0.22, 0], [0.25, 0.05], [0.25, 0.7], [0.2, 0.82], [0.1, 0.9], [0.1, 0.95]], mat.gloss(0x22c3ee, 0.25));
  const liquidLabel = tex(512, 160, (g, w, h) => { g.fillStyle = '#fff'; g.fillRect(0, 0, w, h); g.fillStyle = '#0ea5e9'; g.font = `900 70px ${F}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('SHINE', w / 4, h / 2); g.fillText('SHINE', (w * 3) / 4, h / 2); });
  const label = at(cyl(0.255, 0.255, 0.3, mat.map(liquidLabel, 0.4), 96, true), 0, 0.38);
  const head = at(rbox(0.16, 0.2, 0.38, 0.05, mat.plastic(0xf1f5f9, 0.4)), 0, 1.02, 0.08);
  const nozzle = at(cyl(0.035, 0.035, 0.12, mat.plastic(0xe11d48, 0.4)), 0, 1.06, 0.3, Math.PI / 2);
  const trigger = at(rbox(0.07, 0.24, 0.06, 0.03, mat.plastic(0xe11d48, 0.4)), 0, 0.86, 0.2, 0.3);
  const sponge = at(rbox(0.5, 0.2, 0.32, 0.06, mat.matte(0xfde047, 0.95)), 0.55, -0.0 + 0.1, 0.15, 0, 0.4);
  const scrub = at(rbox(0.5, 0.06, 0.32, 0.03, mat.matte(0x16a34a, 0.95)), 0.55, 0.23, 0.15, 0, 0.4);
  return group(bottle, label, head, nozzle, trigger, sponge, scrub);
}, { ry: -0.4 });

// ---------------------------------------------------------------- mechanic parts
add('engine_parts', () => {
  const m = mat.metal(0xc4c8cf, 0.3);
  const piston = slathe([[0, 0.0], [0.34, 0.0], [0.35, 0.02], [0.35, 0.6], [0.33, 0.62], [0, 0.63]], m);
  const rings = [0.5, 0.44, 0.38].map((y) => at(torus(0.352, 0.012, mat.metal(0x6b7078, 0.4)), 0, y, 0, Math.PI / 2));
  const pin = at(cyl(0.08, 0.08, 0.74, mat.metal(0xe3e6ea, 0.15)), 0, 0.15, 0, 0, 0, Math.PI / 2);
  const rod = at(extrude([[-0.08, 0], [0.08, 0], [0.12, -0.75], [-0.12, -0.75]], 0.1, mat.metal(0x8c929b, 0.35), 0.02), 0, 0.15, 0);
  const bigEnd = at(torus(0.18, 0.06, mat.metal(0x8c929b, 0.35)), 0, -0.68, 0);
  return group(piston, ...rings, pin, rod, bigEnd);
}, { ry: -0.6, rx: -0.15 });

add('body_panel', () => {
  const door = [[0, 0], [1.3, 0], [1.38, 0.1], [1.4, 0.62], [1.32, 0.68], [0.95, 0.68], [0.7, 1.12], [0.1, 1.12], [0.02, 1.0], [0, 0.6]];
  const panel = extrude(door, 0.06, mat.paint(0xd11f2a), 0.025);
  const win = at(extrude([[0.14, 0.72], [0.88, 0.72], [0.66, 1.05], [0.16, 1.05]], 0.02, mat.glass(0x9ab0c8, 0.3), 0.01), 0, 0, 0.03);
  const handle = at(rbox(0.22, 0.05, 0.04, 0.02, mat.metal(0xd8dce2, 0.2)), 1.05, 0.52, 0.05);
  const p = group(panel, win, handle);
  p.position.set(-0.7, -0.56, 0);
  return group(p);
}, { ry: -0.5, rx: -0.1 });

add('radiator', () => {
  const finT = tex(512, 512, (g, w, h) => { g.fillStyle = '#5b6068'; g.fillRect(0, 0, w, h); for (let x = 0; x < w; x += 8) { g.fillStyle = x % 16 ? '#2f3237' : '#8a9099'; g.fillRect(x, 0, 4, h); } for (let y = 0; y < h; y += 48) { g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(0, y, w, 6); } });
  finT.wrapS = finT.wrapT = THREE.RepeatWrapping;
  const core = rbox(1.3, 0.8, 0.12, 0.02, mat.map(finT, 0.5, { metalness: 0.6 }));
  const tankM = mat.plastic(0x1f2126, 0.5);
  const tankL = at(rbox(0.14, 0.96, 0.2, 0.05, tankM), -0.72, 0, 0);
  const tankR = at(rbox(0.14, 0.96, 0.2, 0.05, tankM), 0.72, 0, 0);
  const in1 = at(cyl(0.06, 0.06, 0.22, mat.metal(0xb7bcc4, 0.3)), -0.83, 0.3, 0, 0, 0, Math.PI / 2);
  const in2 = at(cyl(0.06, 0.06, 0.22, mat.metal(0xb7bcc4, 0.3)), 0.83, -0.3, 0, 0, 0, Math.PI / 2);
  const cap = at(cyl(0.07, 0.07, 0.06, mat.metal(0xd4d8de, 0.25)), -0.72, 0.5, 0);
  return group(core, tankL, tankR, in1, in2, cap);
}, { ry: -0.55, rx: -0.1 });

function gearShape(teeth, rOut, rIn, toothH) {
  const s = new THREE.Shape();
  const n = teeth * 4;
  for (let i = 0; i <= n; i++) {
    const a = (i / n) * Math.PI * 2;
    const r = (i % 4 === 1 || i % 4 === 2) ? rOut : rOut - toothH;
    const x = Math.cos(a) * r, y = Math.sin(a) * r;
    if (i === 0) s.moveTo(x, y); else s.lineTo(x, y);
  }
  s.holes.push(circlePath(0, 0, rIn));
  return s;
}
add('transmission_parts', () => {
  const big = extrude(gearShape(22, 0.62, 0.14, 0.09), 0.16, mat.metal(0xb9bec6, 0.28), 0.02, [], 4);
  const small = at(extrude(gearShape(12, 0.36, 0.08, 0.08), 0.2, mat.metal(0xd2a54a, 0.3), 0.02, [], 4), 0.78, 0.35, 0.05, 0, 0, 0.15);
  const shaft = at(cyl(0.12, 0.12, 0.5, mat.metal(0x7c828b, 0.3)), 0, 0, 0, Math.PI / 2);
  return group(big, small, shaft);
}, { ry: -0.5, rx: -0.25 });

add('brake_pads', () => {
  const plateShape = [[-0.6, -0.1], [-0.45, -0.22], [0.45, -0.22], [0.6, -0.1], [0.62, 0.12], [0.5, 0.2], [-0.5, 0.2], [-0.62, 0.12]];
  const padShape = [[-0.5, -0.16], [0.5, -0.16], [0.54, 0.06], [0.44, 0.14], [-0.44, 0.14], [-0.54, 0.06]];
  const pad = (z) => group(
    extrude(plateShape, 0.05, mat.metal(0x9aa1aa, 0.35), 0.01),
    at(extrude(padShape, 0.12, mat.matte(0x3a3430, 0.95), 0.015), 0, 0, 0.09),
    at(extrude([[-0.1, 0.2], [0.1, 0.2], [0.06, 0.32], [-0.06, 0.32]], 0.05, mat.metal(0x9aa1aa, 0.35), 0.01), 0, 0, 0),
  );
  return group(at(pad(), 0, 0.2, 0, 0, 0, 0), at(pad(), 0, -0.25, 0.1, 0, 0, Math.PI));
}, { ry: -0.6, rx: -0.4 });

add('clutch_kit', () => {
  const disc = lathe([[0.18, -0.03], [0.62, -0.03], [0.62, 0.03], [0.18, 0.03], [0.18, -0.03]], mat.matte(0x4b423b, 0.9));
  const plate = lathe([[0.16, -0.02], [0.42, -0.02], [0.42, 0.04], [0.16, 0.04]], mat.metal(0xb6bbc3, 0.3));
  const hub = cyl(0.17, 0.17, 0.2, mat.metal(0x8b9199, 0.3), 32);
  const hole = cyl(0.07, 0.07, 0.22, mat.matte(0x15161a, 0.6), 16);
  const g = group(disc, at(plate, 0, 0.03), hub, hole);
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2;
    g.add(at(cyl(0.05, 0.05, 0.16, mat.metal(0xd8a23c, 0.35), 16), Math.cos(a) * 0.3, 0.09, Math.sin(a) * 0.3, 0, -a, Math.PI / 2));
  }
  for (let i = 0; i < 12; i++) { const a = (i / 12) * Math.PI * 2 + 0.26; g.add(at(cyl(0.022, 0.022, 0.08, mat.metal(0xe2e5e9, 0.2), 12), Math.cos(a) * 0.52, 0.01, Math.sin(a) * 0.52)); }
  return g;
}, { ry: -0.4, rx: 0.55 });

add('axle_parts', () => {
  const shaft = at(cyl(0.05, 0.05, 1.6, mat.metal(0xa6acb5, 0.25)), 0, 0, 0, 0, 0, Math.PI / 2);
  const bootPts = []; for (let i = 0; i <= 10; i++) bootPts.push([0.1 + (i % 2) * 0.05 + (1 - i / 10) * 0.08, i * 0.04]);
  const boot = (x, flip) => at(slathe(bootPts, mat.rubber(0x1c1d21), 60), x, 0, 0, 0, 0, flip ? Math.PI / 2 : -Math.PI / 2);
  const cupL = at(cyl(0.22, 0.2, 0.22, mat.metal(0x8d939c, 0.3)), -0.95, 0, 0, 0, 0, Math.PI / 2);
  const cupR = at(cyl(0.2, 0.22, 0.22, mat.metal(0x8d939c, 0.3)), 0.95, 0, 0, 0, 0, Math.PI / 2);
  const stub = at(cyl(0.08, 0.08, 0.2, mat.metal(0xc5c9cf, 0.2), 24), 1.15, 0, 0, 0, 0, Math.PI / 2);
  return group(shaft, boot(-0.8, false), boot(0.8, true), cupL, cupR, stub);
}, { ry: -0.35, rx: -0.2 });

add('fuel_tank', () => {
  const tank = rbox(1.2, 0.45, 0.75, 0.16, mat.metal(0xb3b9c1, 0.35));
  const seam = at(rbox(1.24, 0.03, 0.79, 0.015, mat.metal(0x868c95, 0.4)), 0, 0, 0);
  const neck = at(cyl(0.08, 0.08, 0.35, mat.metal(0x9ea4ad, 0.3)), 0.4, 0.3, -0.15, 0, 0, -0.6);
  const cap = at(cyl(0.11, 0.11, 0.07, mat.plastic(0x16171b, 0.5)), 0.52, 0.45, -0.15, 0, 0, -0.6);
  const pump = at(cyl(0.16, 0.16, 0.06, mat.plastic(0x2b2d33, 0.5)), -0.25, 0.25, 0.05);
  const straps = [-0.3, 0.3].map((x) => at(rbox(0.07, 0.5, 0.8, 0.02, mat.matte(0x23252b, 0.6)), x, -0.01, 0));
  return group(tank, seam, neck, cap, pump, ...straps);
}, { ry: -0.5, rx: -0.1 });

add('tire', () => {
  const treadPts = [];
  for (let i = 0; i <= 40; i++) {
    const t = i / 40, y = -0.32 + t * 0.64;
    const edge = Math.min(1, (0.5 - Math.abs(t - 0.5)) * 7);
    treadPts.push([0.62 + 0.18 * edge + (i % 4 < 2 ? 0.015 : 0) * edge, y]);
  }
  const tyre = lathe([[0.62, -0.3], ...treadPts, [0.62, 0.3]], mat.rubber(0x1d1e22), 120);
  const rim = lathe([[0.0, -0.05], [0.6, -0.22], [0.63, -0.26], [0.63, 0.26], [0.6, 0.22], [0.15, 0.14], [0.0, 0.13]], mat.metal(0xc9cdd3, 0.2), 96);
  const g = group(tyre, rim);
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * Math.PI * 2;
    g.add(at(rbox(0.14, 0.08, 0.5, 0.03, mat.metal(0xdde0e5, 0.18)), Math.cos(a) * 0.33, 0.17, Math.sin(a) * 0.33, 0, -a + Math.PI / 2, 0));
  }
  g.add(at(cyl(0.12, 0.12, 0.08, mat.metal(0x6f757d, 0.3), 32), 0, 0.22, 0));
  return at(group(g), 0, 0, 0, Math.PI / 2, 0, 0);
}, { ry: -0.6, rx: -0.15 });

function nitrousBottle(scale = 1) {
  const blue = mat.paint(0x1e4fd8);
  const label = tex(512, 256, (g, w, h) => {
    g.fillStyle = '#1e4fd8'; g.fillRect(0, 0, w, h);
    g.fillStyle = '#fff'; g.fillRect(0, h * 0.28, w, h * 0.44);
    g.fillStyle = '#e11d48'; g.font = `900 92px ${F}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('N₂O', w / 4, h / 2 + 4); g.fillText('N₂O', (w * 3) / 4, h / 2 + 4);
  });
  const body = slathe([[0, 0], [0.2, 0], [0.24, 0.04], [0.24, 1.2], [0.2, 1.36], [0.1, 1.44], [0, 1.45]], blue);
  const band = at(cyl(0.258, 0.258, 0.5, mat.map(label, 0.25, { metalness: 0.3, clearcoat: 1 }), 96, true), 0, 0.62, 0, 0, -Math.PI / 2);
  const valve = at(cyl(0.07, 0.08, 0.16, mat.metal(0xc9cdd3, 0.2)), 0, 1.52);
  const knob = at(cyl(0.11, 0.11, 0.05, mat.plastic(0x111214)), 0, 1.62);
  const out = at(cyl(0.035, 0.035, 0.16, mat.metal(0xd6a542, 0.25)), 0.1, 1.5, 0, 0, 0, Math.PI / 2);
  return at(group(body, band, valve, knob, out), 0, 0, 0, 0, 0, 0, scale);
}
add('nitrous_bottle', () => nitrousBottle(), { ry: -0.3 });
add('nitrous_kit', () => {
  const b = at(nitrousBottle(0.8), -0.35, 0, 0);
  const hose = tube([[-0.25, 1.2, 0], [0.1, 1.3, 0.1], [0.45, 0.9, 0.2], [0.55, 0.3, 0.25], [0.7, 0.1, 0.1]], 0.03, mat.metal(0x8e959e, 0.45));
  const gauge = at(cyl(0.14, 0.14, 0.06, mat.metal(0xd5d9df, 0.25)), 0.45, 0.55, 0.32, Math.PI / 2);
  const faceT = tex(128, 128, (g, w, h) => { g.fillStyle = '#fff'; g.beginPath(); g.arc(64, 64, 62, 0, 7); g.fill(); g.strokeStyle = '#111'; g.lineWidth = 4; for (let i = 0; i < 9; i++) { const a = Math.PI * 0.75 + i * (Math.PI * 1.5 / 8); g.beginPath(); g.moveTo(64 + Math.cos(a) * 46, 64 + Math.sin(a) * 46); g.lineTo(64 + Math.cos(a) * 56, 64 + Math.sin(a) * 56); g.stroke(); } g.strokeStyle = '#e11d48'; g.lineWidth = 5; g.beginPath(); g.moveTo(64, 64); g.lineTo(100, 40); g.stroke(); });
  const face = at(new THREE.Mesh(new THREE.CircleGeometry(0.12, 48), new THREE.MeshStandardMaterial({ map: faceT, roughness: 0.3 })), 0.45, 0.55, 0.352);
  const solenoid = at(rbox(0.22, 0.3, 0.2, 0.04, mat.gloss(0x111317)), 0.72, 0.15, 0.1);
  const button = at(cyl(0.07, 0.07, 0.05, mat.gloss(0xe11d48, 0.25)), 0.72, 0.32, 0.1);
  return group(b, hose, gauge, face, solenoid, button);
}, { ry: -0.35 });

add('tuning_laptop', () => {
  const screenT = tex(1024, 640, (g, w, h) => {
    g.fillStyle = '#0b1020'; g.fillRect(0, 0, w, h);
    g.strokeStyle = 'rgba(255,255,255,.08)'; g.lineWidth = 2; for (let x = 60; x < w; x += 80) { g.beginPath(); g.moveTo(x, 80); g.lineTo(x, h - 40); g.stroke(); } for (let y = 80; y < h; y += 70) { g.beginPath(); g.moveTo(40, y); g.lineTo(w - 40, y); g.stroke(); }
    const curve = (color, f) => { g.strokeStyle = color; g.lineWidth = 7; g.beginPath(); for (let x = 60; x < w - 40; x += 8) { const t = (x - 60) / (w - 100); const y = h - 60 - f(t) * (h - 180); x === 60 ? g.moveTo(x, y) : g.lineTo(x, y); } g.stroke(); };
    curve('#22d3ee', (t) => Math.sin(t * Math.PI * 0.9) * 0.85);
    curve('#f97316', (t) => 0.2 + t * 0.7 - Math.pow(t, 3) * 0.3);
    g.fillStyle = '#e5e7eb'; g.font = `bold 40px ${F}`; g.fillText('DYNO  412 HP  •  398 LB-FT', 50, 52);
  });
  const base = rbox(1.5, 0.06, 1.0, 0.04, mat.metal(0x3b3f47, 0.35));
  const kbT = tex(512, 256, (g, w, h) => { g.fillStyle = '#26292f'; g.fillRect(0, 0, w, h); g.fillStyle = '#121418'; for (let r = 0; r < 5; r++) for (let c = 0; c < 14; c++) { rr(g, 14 + c * 35, 14 + r * 36, 30, 30, 5); g.fill(); } rr(g, 170, 200, 170, 40, 8); g.fill(); });
  const kb = at(new THREE.Mesh(new THREE.PlaneGeometry(1.3, 0.55), new THREE.MeshStandardMaterial({ map: kbT, roughness: 0.6 })), 0, 0.031, -0.12, -Math.PI / 2);
  const pad = at(rbox(0.4, 0.005, 0.24, 0.02, mat.metal(0x50555e, 0.3)), 0, 0.032, 0.3);
  const lid = group(
    rbox(1.5, 0.95, 0.04, 0.04, mat.metal(0x3b3f47, 0.35)),
    at(new THREE.Mesh(new THREE.PlaneGeometry(1.38, 0.82), new THREE.MeshStandardMaterial({ map: screenT, emissive: 0xffffff, emissiveMap: screenT, emissiveIntensity: 0.65, roughness: 0.15 })), 0, 0.01, 0.021),
  );
  lid.position.set(0, 0.47, -0.52); lid.rotation.x = -0.28;
  return group(base, kb, pad, lid);
}, { ry: -0.45, rx: -0.1 });

// ---------------------------------------------------------------- materials
add('scrap_metal', () => {
  const g = group();
  const cols = [0x8a5a3c, 0x9aa1aa, 0x6f4a32, 0xb0b6be, 0x7a7f86, 0x94603a];
  for (let i = 0; i < 9; i++) {
    const m = i % 2 ? mat.metal(cols[i % cols.length], 0.55) : mat.matte(cols[i % cols.length], 0.75);
    const p = rbox(0.3 + (i % 3) * 0.18, 0.04, 0.24 + (i % 2) * 0.16, 0.015, m);
    at(p, Math.cos(i * 2.1) * 0.3, 0.05 + i * 0.04, Math.sin(i * 2.1) * 0.25, (i % 3 - 1) * 0.4, i * 0.7, (i % 2 - 0.5) * 0.5);
    g.add(p);
  }
  g.add(at(cyl(0.05, 0.05, 0.8, mat.metal(0x9aa1aa, 0.5)), 0.05, 0.25, 0.1, 0.3, 0.4, 1.2));
  g.add(at(torus(0.14, 0.03, mat.metal(0x6b7078, 0.5)), -0.25, 0.3, -0.1, 1.2, 0, 0.4));
  return g;
}, { ry: -0.3, rx: 0.1 });

function ingot(m, w = 1.0, h = 0.22, d = 0.32) {
  const prof = [[-w / 2, 0], [w / 2, 0], [w / 2 - 0.08, h], [-w / 2 + 0.08, h]];
  return extrude(prof, d, m, 0.025);
}
add('steel', () => group(
  at(ingot(mat.metal(0xaeb4bc, 0.3)), 0, 0, -0.2), at(ingot(mat.metal(0xaeb4bc, 0.3)), 0, 0, 0.2), at(ingot(mat.metal(0xa3a9b1, 0.32)), 0, 0.27, 0, 0, Math.PI / 2 * 0.0),
), { ry: -0.5, rx: -0.05 });
add('aluminium', () => {
  const g = group();
  for (let i = 0; i < 4; i++) g.add(at(rbox(1.1, 0.04, 0.7, 0.01, mat.metal(0xe4e8ee, 0.18 + i * 0.04)), (i % 2) * 0.05, i * 0.05, -(i % 2) * 0.04, 0, i * 0.06));
  g.add(at(rbox(0.12, 0.14, 0.9, 0.01, mat.metal(0xd7dce2, 0.2)), 0.25, 0.27, 0, 0, 0.3));
  g.add(at(rbox(0.12, 0.14, 0.9, 0.01, mat.metal(0xd7dce2, 0.2)), -0.15, 0.27, 0, 0, 0.3));
  return g;
}, { ry: -0.5, rx: -0.05 });

add('copper_wire', () => {
  const spool = lathe([[0.15, -0.42], [0.55, -0.42], [0.55, -0.36], [0.2, -0.36], [0.2, 0.36], [0.55, 0.36], [0.55, 0.42], [0.15, 0.42]], mat.plastic(0x1f2937, 0.5));
  const coilT = tex(64, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, w, 0); gr.addColorStop(0, '#7a3a16'); gr.addColorStop(0.5, '#f3a35b'); gr.addColorStop(1, '#7a3a16'); for (let y = 0; y < h; y += 8) { g.fillStyle = gr; g.fillRect(0, y, w, 6); g.fillStyle = '#5a2a10'; g.fillRect(0, y + 6, w, 2); } });
  coilT.wrapS = coilT.wrapT = THREE.RepeatWrapping; coilT.repeat.set(40, 1);
  const coil = cyl(0.46, 0.46, 0.72, new THREE.MeshStandardMaterial({ map: coilT, metalness: 0.9, roughness: 0.3, color: 0xffffff }), 96, true);
  const end = tube([[0.46, 0.2, 0], [0.7, 0.3, 0.2], [0.8, 0.1, 0.5], [0.6, -0.2, 0.7]], 0.018, mat.metal(0xd97a3a, 0.3));
  return at(group(spool, coil, end), 0, 0, 0, 0, 0, 0);
}, { ry: -0.5, rx: 0.1 });

add('plastic', () => {
  const g = group();
  const cols = [0x38bdf8, 0xf472b6, 0xfacc15, 0x4ade80];
  for (let i = 0; i < 4; i++) {
    const m = new THREE.MeshPhysicalMaterial({ color: cols[i], roughness: 0.15, transmission: 0.55, thickness: 0.2, clearcoat: 1, transparent: true });
    g.add(at(rbox(1.0, 0.06, 0.7, 0.03, m), i * 0.04 - 0.06, i * 0.08, i * 0.03, 0, i * 0.18 - 0.2));
  }
  for (let i = 0; i < 18; i++) g.add(at(sphere(0.05, mat.gloss(cols[i % 4], 0.2), 16, 12), Math.cos(i * 1.7) * 0.6, 0.4 + (i % 3) * 0.04, Math.sin(i * 1.7) * 0.4 + 0.1, 0, 0, 0, [1, 0.7, 1]));
  return g;
}, { ry: -0.4, rx: 0.05 });

add('rubber', () => {
  const g = group();
  const roll = lathe([[0.1, -0.5], [0.4, -0.5], [0.4, 0.5], [0.1, 0.5]], mat.rubber(0x1b1c20));
  const spiral = torus(0.4, 0.015, mat.rubber(0x2a2c31), 12, 96);
  const tail = at(rbox(0.9, 0.035, 1.0, 0.012, mat.rubber(0x1b1c20)), 0.45, -0.385, 0, 0, Math.PI / 2, 0);
  g.add(at(group(roll, at(spiral, 0, 0.0, 0, Math.PI / 2)), 0, 0, 0, 0, 0, Math.PI / 2));
  g.add(at(tail, 0.55, -0.365, 0, 0, 0, 0));
  return g;
}, { ry: -0.6, rx: 0.05 });

add('glass', () => {
  const pane = rbox(1.1, 0.8, 0.04, 0.012, mat.glass(0xd6f0ff, 0.95));
  const edge = rbox(1.11, 0.81, 0.03, 0.012, new THREE.MeshPhysicalMaterial({ color: 0x9fe0c8, transmission: 0.6, roughness: 0.05, thickness: 1, transparent: true }));
  const pane2 = at(rbox(0.9, 0.7, 0.04, 0.012, mat.glass(0xd6f0ff, 0.95)), 0.12, -0.04, -0.15, 0, 0.05);
  const g = group(at(group(edge, pane), 0, 0, 0, -0.15), pane2);
  return g;
}, { ry: -0.6, rx: -0.05 });

add('electronics', () => {
  const pcbT = tex(512, 384, (g, w, h) => {
    g.fillStyle = '#0f6b3a'; g.fillRect(0, 0, w, h);
    g.strokeStyle = '#d6b45c'; g.lineWidth = 4;
    for (let i = 0; i < 26; i++) { g.beginPath(); const y = 20 + (i * 37) % h; g.moveTo(10, y); g.lineTo(140 + (i * 53) % 200, y); g.lineTo(160 + (i * 53) % 200, y + 20); g.lineTo(w - 10, y + 20); g.stroke(); }
    g.fillStyle = '#d6b45c'; for (let i = 0; i < 40; i++) { g.beginPath(); g.arc((i * 97) % w, (i * 61) % h, 6, 0, 7); g.fill(); }
  });
  const board = rbox(1.2, 0.05, 0.85, 0.02, mat.map(pcbT, 0.45));
  const g = group(board);
  const chip = (x, z, w, d) => g.add(at(rbox(w, 0.06, d, 0.01, mat.gloss(0x15161a, 0.35)), x, 0.055, z));
  chip(-0.15, -0.05, 0.34, 0.34); chip(0.3, 0.22, 0.22, 0.14); chip(0.32, -0.2, 0.18, 0.18);
  g.add(at(rbox(0.14, 0.01, 0.14, 0.01, mat.metal(0xc9cdd3, 0.25)), -0.15, 0.09, -0.05));
  for (let i = 0; i < 4; i++) g.add(at(cyl(0.06, 0.06, 0.18, mat.gloss(i % 2 ? 0x1d4ed8 : 0x111111, 0.3), 32), -0.45 + i * 0.12, 0.12, 0.28));
  for (let i = 0; i < 10; i++) g.add(at(rbox(0.04, 0.03, 0.08, 0.005, mat.matte(0xb98a3c, 0.5)), 0.05 + i * 0.05, 0.04, -0.36));
  g.add(at(rbox(0.3, 0.14, 0.12, 0.01, mat.metal(0xc0c4cb, 0.3)), -0.42, 0.1, -0.28));
  return g;
}, { ry: -0.5, rx: 0.15 });

add('cloth', () => {
  const g = group();
  const cols = [0x4f46e5, 0xe11d48, 0xf59e0b];
  const weave = tex(128, 128, (gg, w, h) => { gg.fillStyle = '#fff'; gg.fillRect(0, 0, w, h); gg.fillStyle = 'rgba(0,0,0,.12)'; for (let i = 0; i < w; i += 4) { gg.fillRect(i, 0, 2, h); gg.fillRect(0, i, w, 1); } });
  weave.wrapS = weave.wrapT = THREE.RepeatWrapping; weave.repeat.set(6, 6);
  cols.forEach((c, i) => g.add(at(rbox(1.0, 0.16, 0.7, 0.07, new THREE.MeshStandardMaterial({ color: c, map: weave, roughness: 0.95 })), i * 0.03, i * 0.165, -i * 0.02, 0, i * 0.08)));
  return g;
}, { ry: -0.5, rx: 0.05 });

add('wood', () => {
  const woodT = tex(1024, 256, (g, w, h) => {
    g.fillStyle = '#c58c52'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 70; i++) { g.strokeStyle = `rgba(${90 + (i % 3) * 20},${50 + (i % 4) * 8},20,${0.12 + (i % 5) * 0.05})`; g.lineWidth = 1 + (i % 3); g.beginPath(); const y = (i * 37) % h; g.moveTo(0, y); for (let x = 0; x <= w; x += 64) g.lineTo(x, y + Math.sin(x * 0.01 + i) * 8); g.stroke(); }
    g.fillStyle = 'rgba(90,50,20,.55)'; g.beginPath(); g.ellipse(w * 0.62, h * 0.45, 26, 12, 0, 0, 7); g.fill();
  });
  const plank = rbox(1.6, 0.12, 0.42, 0.015, new THREE.MeshStandardMaterial({ map: woodT, roughness: 0.75 }));
  const plank2 = at(rbox(1.6, 0.12, 0.42, 0.015, new THREE.MeshStandardMaterial({ map: woodT, roughness: 0.75, color: 0xe9d2b4 })), 0.05, 0.125, 0.1, 0, 0.12);
  return group(plank, plank2);
}, { ry: -0.45, rx: 0.05 });

add('toolbox', () => {
  const red = mat.paint(0xc81e1e);
  const g = group(
    rbox(1.2, 0.55, 0.5, 0.04, red),
    at(rbox(1.22, 0.04, 0.52, 0.015, mat.metal(0x8f959e, 0.3)), 0, 0.12),
    at(extrude([[-0.62, 0], [0.62, 0], [0.5, 0.22], [-0.5, 0.22]], 0.5, red, 0.03), 0, 0.27, 0),
    at(cyl(0.035, 0.035, 0.62, mat.metal(0xd1d5db, 0.25)), 0, 0.7, 0, 0, 0, Math.PI / 2),
    at(rbox(0.06, 0.22, 0.06, 0.02, mat.metal(0x9ca3af, 0.3)), -0.3, 0.6, 0),
    at(rbox(0.06, 0.22, 0.06, 0.02, mat.metal(0x9ca3af, 0.3)), 0.3, 0.6, 0),
    at(rbox(0.12, 0.1, 0.03, 0.01, mat.metal(0xd1d5db, 0.25)), -0.4, 0.2, 0.26),
    at(rbox(0.12, 0.1, 0.03, 0.01, mat.metal(0xd1d5db, 0.25)), 0.4, 0.2, 0.26),
  );
  return g;
}, { ry: -0.5 });

add('workbench', () => {
  const woodT = tex(512, 256, (g, w, h) => { g.fillStyle = '#b98149'; g.fillRect(0, 0, w, h); for (let i = 0; i < 40; i++) { g.strokeStyle = `rgba(90,50,20,${0.1 + (i % 4) * 0.05})`; g.lineWidth = 2; g.beginPath(); const y = (i * 29) % h; g.moveTo(0, y); g.bezierCurveTo(w / 3, y + 6, (w * 2) / 3, y - 6, w, y); g.stroke(); } });
  const legM = mat.paint(0x374151);
  const g = group(
    at(rbox(1.5, 0.1, 0.7, 0.02, new THREE.MeshStandardMaterial({ map: woodT, roughness: 0.7 })), 0, 0.75),
    ...[[-0.65, -0.27], [0.65, -0.27], [-0.65, 0.27], [0.65, 0.27]].map(([x, z]) => at(rbox(0.07, 0.72, 0.07, 0.015, legM), x, 0.36, z)),
    at(rbox(1.36, 0.05, 0.6, 0.015, legM), 0, 0.22),
    at(rbox(0.26, 0.14, 0.22, 0.02, mat.paint(0x1d4ed8)), -0.5, 0.87, 0),
    at(rbox(0.06, 0.14, 0.22, 0.01, mat.metal(0x9ca3af, 0.3)), -0.36, 0.87, 0),
    at(cyl(0.02, 0.02, 0.32, mat.metal(0xd1d5db, 0.2)), -0.5, 0.87, 0.2, Math.PI / 2),
    at(rbox(0.3, 0.12, 0.18, 0.03, mat.paint(0xc81e1e)), 0.45, 0.86, -0.1, 0, 0.3),
  );
  return g;
}, { ry: -0.5, rx: -0.05 });

add('blueprint_nitrous', () => {
  const sheetT = tex(1024, 768, (g, w, h) => {
    g.fillStyle = '#1e4fae'; g.fillRect(0, 0, w, h);
    g.strokeStyle = 'rgba(255,255,255,.12)'; g.lineWidth = 2; for (let x = 0; x < w; x += 32) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, h); g.stroke(); } for (let y = 0; y < h; y += 32) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y); g.stroke(); }
    g.strokeStyle = '#e8f0ff'; g.lineWidth = 6;
    rr(g, 380, 160, 190, 470, 60); g.stroke(); g.strokeRect(440, 90, 70, 70); g.beginPath(); g.moveTo(510, 120); g.lineTo(620, 120); g.stroke();
    g.setLineDash([14, 10]); g.beginPath(); g.moveTo(330, 160); g.lineTo(330, 630); g.stroke(); g.beginPath(); g.moveTo(380, 680); g.lineTo(570, 680); g.stroke(); g.setLineDash([]);
    g.fillStyle = '#e8f0ff'; g.font = `bold 44px ${F}`; g.fillText('N₂O BOTTLE', 640, 330); g.font = `30px ${F}`; g.fillText('10 LB  •  REV B', 640, 380);
    g.strokeRect(20, 20, w - 40, h - 40);
  });
  const sheet = new THREE.Mesh(new THREE.PlaneGeometry(1.4, 1.05), new THREE.MeshStandardMaterial({ map: sheetT, roughness: 0.85, side: THREE.DoubleSide }));
  sheet.rotation.x = -Math.PI / 2; sheet.position.y = 0.002; sheet.receiveShadow = true;
  const roll = at(cyl(0.11, 0.11, 1.05, new THREE.MeshStandardMaterial({ color: 0x2457c5, roughness: 0.8 }), 64), 0.76, 0.11, 0, Math.PI / 2);
  const rollEnd = at(torus(0.07, 0.012, mat.matte(0xdbe6ff, 0.7)), 0.76, 0.11, 0.53);
  return group(sheet, roll, rollEnd);
}, { ry: -0.35, rx: 0.15, camY: 0.75 });
