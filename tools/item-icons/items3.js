// Ammo and weapons
import { THREE, mat, tex, rr, rbox, box, cyl, sphere, torus, lathe, slathe, extrude, tube, group, at, mesh, circlePath, fillet, named } from './lib.js';

export const items = {};
const add = (name, build, view) => { items[name] = { build, view }; };

const brass = () => mat.metal(0xd9a743, 0.22);
const copper = () => mat.metal(0xc96f3b, 0.25);
function round(len = 0.3, r = 0.05) {
  const caseM = slathe([[0, 0], [r * 0.95, 0], [r, 0.02], [r, len * 0.62], [r * 0.98, len * 0.64]], brass(), 30, 32);
  const tip = slathe([[r * 0.95, len * 0.62], [r * 0.95, len * 0.75], [r * 0.6, len * 0.92], [0.0, len]], copper(), 30, 32);
  return group(caseM, tip);
}

add('ammo_pistol', () => {
  const black = mat.plastic(0x1c1e22, 0.45);
  const mag = extrude([[-0.15, 0], [0.15, 0], [0.22, 1.0], [-0.08, 1.0]], 0.2, black, 0.025);
  const base = at(rbox(0.42, 0.09, 0.26, 0.035, mat.plastic(0x2c2f35, 0.4)), 0.0, -0.03, 0);
  const holes = [0.3, 0.45, 0.6, 0.75].map((y) => at(cyl(0.022, 0.022, 0.01, mat.matte(0x050505, 0.9), 16), 0.03 + y * 0.07, y, 0.125, Math.PI / 2));
  // rounds in the lips, pointing forward
  const top = at(round(0.34, 0.055), -0.08, 1.07, 0, 0, 0, -Math.PI / 2);
  const loose = [0, 1, 2].map((i) => at(round(0.34, 0.055), 0.32 + i * 0.12, 0.055, 0.32 - i * 0.16, Math.PI / 2, 0, 0.5 - i * 0.35));
  return group(mag, base, ...holes, top, ...loose);
}, { ry: -0.8, rx: -0.12 });

add('ammo_rifle', () => {
  const black = mat.plastic(0x23252a, 0.55);
  const N = 24, H = 1.3;
  const front = [], back = [];
  for (let i = 0; i <= N; i++) {
    const t = i / N, y = -t * H, bend = t * t * 0.42;
    front.push([0.2 + bend, y]); back.push([-0.12 + bend, y]);
  }
  const outline = [...back, ...front.reverse()];
  const mag = extrude(outline, 0.24, black, 0.025);
  const ribs = [0.35, 0.65, 0.95].map((d) => { const t = d / H; const b = t * t * 0.42; return at(rbox(0.36, 0.035, 0.27, 0.012, mat.plastic(0x30333a, 0.5)), 0.04 + b, -d, 0, 0, 0, -0.65 * t); });
  const base = at(rbox(0.42, 0.08, 0.3, 0.03, mat.plastic(0x30333a, 0.5)), 0.46, -H - 0.01, 0, 0, 0, -0.5);
  const top = at(round(0.42, 0.045), -0.1, 0.06, 0, 0, 0, -Math.PI / 2);
  const loose = [0, 1].map((i) => at(round(0.42, 0.045), -0.35 - i * 0.12, -H + 0.08, 0.25 - i * 0.12, Math.PI / 2, 0, 0.3 + i * 0.5));
  return group(mag, ...ribs, base, top, ...loose);
}, { ry: -0.35, rx: -0.1 });

add('weapon_knife', () => {
  const blade = extrude([[0, -0.07], [1.0, -0.07], [1.25, 0.06], [1.15, 0.1], [0, 0.1]], 0.025, mat.metal(0xdfe3e8, 0.12), 0.012);
  const edge = at(extrude([[0.02, -0.07], [1.0, -0.07], [1.22, 0.04], [1.0, -0.04], [0.02, -0.04]], 0.03, mat.metal(0xf4f6f8, 0.05), 0.004), 0, 0, 0);
  const guard = at(rbox(0.06, 0.32, 0.1, 0.02, mat.metal(0x5c636c, 0.3)), -0.02, 0.015, 0);
  const handle = at(rbox(0.6, 0.16, 0.1, 0.06, mat.rubber(0x1d1f23)), -0.35, 0.015, 0);
  const grips = [0, 1, 2, 3].map((i) => at(torus(0.075, 0.012, mat.rubber(0x2d3036), 12, 32), -0.18 - i * 0.12, 0.015, 0, 0, Math.PI / 2, 0, [1, 1.15, 0.8]));
  const pommel = at(rbox(0.08, 0.18, 0.11, 0.03, mat.metal(0x5c636c, 0.3)), -0.68, 0.015, 0);
  return group(blade, edge, guard, handle, ...grips, pommel);
}, { ry: -0.25, rx: -0.6, rz: 0.35 });

add('weapon_bat', () => {
  const woodT = tex(1024, 128, (g, w, h) => { g.fillStyle = '#d9a86a'; g.fillRect(0, 0, w, h); for (let i = 0; i < 30; i++) { g.strokeStyle = `rgba(120,70,30,${0.08 + (i % 4) * 0.04})`; g.lineWidth = 2; g.beginPath(); const y = (i * 17) % h; g.moveTo(0, y); g.lineTo(w, y + Math.sin(i) * 5); g.stroke(); } });
  const bat = slathe([[0, 0], [0.07, 0], [0.085, 0.03], [0.06, 0.06], [0.05, 0.4], [0.055, 0.8], [0.1, 1.25], [0.13, 1.6], [0.13, 1.85], [0.1, 1.9], [0, 1.91]], new THREE.MeshStandardMaterial({ map: woodT, roughness: 0.45 }));
  const tape = at(cyl(0.056, 0.056, 0.35, mat.rubber(0x15161a), 32), 0, 0.25);
  return at(group(bat, tape), 0, 0, 0, 0, 0, -Math.PI / 2);
}, { ry: -0.35, rx: -0.5, rz: 0.25 });

add('weapon_flashlight', () => {
  const body = slathe([[0, 0], [0.09, 0], [0.1, 0.02], [0.1, 0.7], [0.11, 0.75], [0.16, 0.95], [0.16, 1.12], [0.15, 1.14]], mat.metal(0x24272c, 0.4));
  const knurl = tex(256, 256, (g, w, h) => { g.fillStyle = '#2c3036'; g.fillRect(0, 0, w, h); g.strokeStyle = '#111316'; g.lineWidth = 3; for (let i = -h; i < w; i += 12) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i + h, h); g.stroke(); g.beginPath(); g.moveTo(i + h, 0); g.lineTo(i, h); g.stroke(); } });
  knurl.wrapS = knurl.wrapT = THREE.RepeatWrapping; knurl.repeat.set(4, 2);
  const grip = at(cyl(0.104, 0.104, 0.45, new THREE.MeshStandardMaterial({ map: knurl, metalness: 0.8, roughness: 0.5, color: 0xffffff }), 64, true), 0, 0.35);
  const lens = at(cyl(0.14, 0.14, 0.01, mat.emissive(0xfff4cf, 3)), 0, 1.13);
  const bezel = at(torus(0.15, 0.015, mat.metal(0x9aa0a8, 0.25)), 0, 1.14, 0, Math.PI / 2);
  const btn = at(rbox(0.06, 0.1, 0.04, 0.02, mat.rubber(0x0f1012)), 0, 0.62, 0.1);
  return at(group(body, grip, lens, bezel, btn), 0, 0, 0, 0, 0, -Math.PI / 2);
}, { ry: -0.5, rx: -0.3 });

function pistol(o = {}) {
  const slideM = named(mat.metal(o.slide ?? 0x2a2c30, 0.42), 'cast');
  const frameM = named(mat.plastic(o.frame ?? 0x1f2024, 0.62), 'polymer');
  const gripM = named(mat.plastic(o.frame ?? 0x1f2024, 0.8), 'stipple');
  const steel = named(mat.metal(0x6c7178, 0.35), 'brushed');
  const dark = mat.matte(0x060607, 0.9);
  const W = 0.19, FW = 0.17;
  const g = group();
  // slide: low profile, rounded top, angled front
  const front = o.roundNose ? 0.05 : 0.025;
  g.add(extrude(fillet([[-0.6, -0.02], [0.62, -0.02], [0.63, 0.09], [0.6, 0.135], [-0.57, 0.135], [-0.61, 0.1]], [0.01, 0.01, front, front, 0.02, 0.015]), W - 0.04, slideM, 0.022));
  // serrations (rear and front)
  for (let i = 0; i < 9; i++) for (const s of [-1, 1]) {
    g.add(at(box(0.011, 0.1, 0.006, dark), -0.53 + i * 0.024, 0.055, s * (W / 2 + 0.002), 0, 0, 0.12));
    if (i < 5) g.add(at(box(0.011, 0.08, 0.006, dark), 0.38 + i * 0.024, 0.06, s * (W / 2 + 0.002), 0, 0, 0.12));
  }
  // ejection port and barrel hood
  g.add(at(rbox(0.25, 0.02, 0.1, 0.006, dark), 0.06, 0.135, 0.015));
  g.add(at(rbox(0.22, 0.03, 0.085, 0.01, steel), 0.07, 0.13, 0.015));
  // muzzle: barrel crown and bore
  g.add(at(cyl(0.045, 0.045, 0.02, steel, 32), 0.635, 0.06, 0, 0, 0, Math.PI / 2));
  g.add(at(cyl(0.028, 0.028, 0.025, dark, 24), 0.64, 0.06, 0, 0, 0, Math.PI / 2));
  // sights with tritium dots
  g.add(at(rbox(0.035, 0.05, 0.035, 0.008, steel), 0.56, 0.16, 0));
  g.add(at(sphere(0.011, mat.emissive(o.dot ?? 0x3bff8a, 2), 12, 8), 0.56, 0.17, 0.019));
  for (const s of [-1, 1]) {
    g.add(at(rbox(0.06, 0.055, 0.05, 0.008, steel), -0.52, 0.16, s * 0.04));
    g.add(at(sphere(0.009, mat.emissive(o.dot ?? 0x3bff8a, 2), 12, 8), -0.49, 0.17, s * 0.04));
  }
  // frame with trigger guard opening
  const frame = fillet([[0.6, -0.02], [0.6, -0.105], [0.26, -0.115], [0.2, -0.14], [0.18, -0.25], [0.12, -0.36], [-0.12, -0.37], [-0.16, -0.31],
    [-0.3, -0.76], [-0.54, -0.77], [-0.45, -0.2], [-0.58, -0.1], [-0.61, -0.05], [-0.6, -0.02]],
    [0, 0.015, 0.03, 0.03, 0.06, 0.07, 0.05, 0.05, 0.03, 0.04, 0.06, 0.05, 0.02, 0]);
  const hole = fillet([[0.14, -0.15], [0.125, -0.26], [0.08, -0.32], [-0.1, -0.325], [-0.13, -0.2], [-0.08, -0.15]], 0.035).reverse();
  g.add(extrude(frame, FW - 0.03, frameM, 0.016, [hole]));
  // stippled grip panels, finger rest and the magazine base
  g.add(extrude(fillet([[-0.18, -0.38], [-0.29, -0.7], [-0.51, -0.7], [-0.44, -0.27], [-0.3, -0.24]], 0.04), FW + 0.012, gripM, 0.012));
  g.add(at(rbox(0.28, 0.05, FW + 0.02, 0.02, frameM), -0.42, -0.78, 0, 0, 0, -0.06));
  // trigger (curved blade)
  g.add(extrude(fillet([[0.0, -0.145], [0.035, -0.15], [0.045, -0.22], [0.02, -0.29], [-0.01, -0.285], [0.01, -0.22], [-0.01, -0.15]], 0.012), 0.035, frameM, 0.006));
  // accessory rail slots, slide stop, takedown
  for (let i = 0; i < 3; i++) g.add(at(box(0.025, 0.012, FW + 0.01, dark), 0.32 + i * 0.07, -0.11, 0));
  for (const s of [-1, 1]) {
    g.add(at(rbox(0.16, 0.03, 0.012, 0.008, steel), -0.04, -0.04, s * (FW / 2 + 0.008)));
    g.add(at(rbox(0.04, 0.025, 0.012, 0.006, steel), 0.18, -0.06, s * (FW / 2 + 0.006)));
  }
  if (o.hammer) g.add(at(extrude(fillet([[0, 0], [0.04, 0], [0.02, 0.12], [-0.06, 0.15], [-0.07, 0.1]], 0.015), 0.07, steel, 0.008), -0.6, 0.02, 0));
  return g;
}
add('weapon_pistol', () => pistol(), { ry: -0.6, rx: -0.12 });
add('weapon_combatpistol', () => pistol({ frame: 0x6f5b40, slide: 0x1b1c1f, hammer: true, roundNose: true, dot: 0xffb02e }), { ry: -0.6, rx: -0.12 });

add('weapon_carbinerifle', () => {
  // (diagonal view so the long rifle fills the icon)
  const recv = named(mat.metal(0x26282c, 0.55), 'cast');
  const poly = named(mat.plastic(0x1d1e22, 0.7), 'polymer');
  const grip = named(mat.plastic(0x1d1e22, 0.85), 'stipple');
  const steel = named(mat.metal(0x34373c, 0.4), 'brushed');
  const dark = mat.matte(0x050506, 0.9);
  const g = group();
  // upper receiver
  g.add(extrude(fillet([[-0.62, -0.06], [0.22, -0.06], [0.22, 0.1], [-0.62, 0.1]], [0.02, 0.01, 0.01, 0.02]), 0.13, recv, 0.018));
  g.add(at(cyl(0.035, 0.035, 0.08, recv, 24), -0.08, 0.02, 0.085, Math.PI / 2));                   // forward assist housing
  g.add(at(rbox(0.22, 0.07, 0.01, 0.01, dark), 0.0, 0.0, 0.08));                                    // ejection port
  g.add(at(rbox(0.24, 0.08, 0.008, 0.008, named(mat.metal(0x2c2e33, 0.5), 'brushed')), 0.0, 0.0, 0.085, 0, 0, 0)); // dust cover
  g.add(at(rbox(0.12, 0.035, 0.18, 0.012, recv), -0.62, 0.115, 0));                                 // charging handle
  // lower receiver with magwell and trigger guard
  const lower = fillet([[-0.6, -0.06], [0.2, -0.06], [0.2, -0.13], [0.12, -0.2], [0.07, -0.3], [-0.1, -0.3], [-0.12, -0.2], [-0.34, -0.2], [-0.4, -0.3], [-0.56, -0.3], [-0.6, -0.18]],
    [0.01, 0.01, 0.02, 0.03, 0.02, 0.02, 0.02, 0.02, 0.03, 0.03, 0.02]);
  g.add(extrude(lower, 0.12, recv, 0.015));
  const tg = fillet([[-0.12, -0.21], [-0.35, -0.21], [-0.4, -0.32], [-0.12, -0.32]], 0.03);
  g.add(extrude(tg, 0.05, recv, 0.006, [fillet([[-0.15, -0.23], [-0.15, -0.3], [-0.37, -0.3], [-0.34, -0.23]], 0.02)]));
  g.add(extrude(fillet([[-0.22, -0.21], [-0.2, -0.21], [-0.21, -0.28], [-0.24, -0.27]], 0.01), 0.025, steel, 0.004));       // trigger
  // pistol grip with finger groove
  g.add(extrude(fillet([[-0.38, -0.2], [-0.5, -0.2], [-0.64, -0.62], [-0.55, -0.66], [-0.5, -0.6], [-0.47, -0.45], [-0.42, -0.36]], [0.02, 0.03, 0.05, 0.04, 0.05, 0.08, 0.04]), 0.11, grip, 0.02));
  // curved magazine
  const N = 14, H = 0.62, mf = [], mb = [];
  for (let i = 0; i <= N; i++) { const t = i / N, y = -0.2 - t * H, b = t * t * 0.2; mf.push([0.14 + b, y]); mb.push([-0.06 + b, y]); }
  g.add(extrude([...mb, ...mf.reverse()], 0.1, poly, 0.015));
  g.add(at(rbox(0.26, 0.05, 0.13, 0.02, poly), 0.14, -0.84, 0, 0, 0, -0.4));
  // free-float handguard (octagonal) with slots
  const hg = at(cyl(0.085, 0.085, 0.95, poly, 8), 0.7, 0.03, 0, Math.PI / 8, 0, Math.PI / 2);
  g.add(hg);
  for (let i = 0; i < 6; i++) for (const s of [-1, 1]) g.add(at(rbox(0.09, 0.03, 0.01, 0.012, dark), 0.4 + i * 0.13, -0.01, s * 0.08));
  // barrel, gas block, flash hider with slots
  g.add(at(cyl(0.028, 0.028, 0.35, steel, 24), 1.33, 0.03, 0, 0, 0, Math.PI / 2));
  g.add(at(slathe([[0, 0], [0.045, 0], [0.045, 0.16], [0.035, 0.18], [0, 0.18]], steel, 30, 32), 1.48, 0.03, 0, 0, 0, -Math.PI / 2));
  for (let i = 0; i < 4; i++) { const a = (i / 4) * Math.PI * 2; g.add(at(box(0.09, 0.012, 0.012, dark), 1.6, 0.03 + Math.cos(a) * 0.046, Math.sin(a) * 0.046)); }
  // top rail
  g.add(at(box(1.55, 0.03, 0.085, recv), 0.33, 0.13, 0));
  for (let i = 0; i < 30; i++) g.add(at(box(0.026, 0.026, 0.09, recv), -0.58 + i * 0.053, 0.155, 0));
  // red dot sight
  const rd = group(
    extrude(fillet([[-0.14, 0], [0.14, 0], [0.12, 0.17], [-0.12, 0.17]], [0.01, 0.01, 0.04, 0.04]), 0.14, recv, 0.012, [fillet([[-0.1, 0.05], [0.1, 0.05], [0.09, 0.14], [-0.09, 0.14]], 0.03)]),
    at(box(0.006, 0.09, 0.12, mat.glass(0x9fd6ff, 0.6)), 0.0, 0.095, 0),
    at(sphere(0.008, mat.emissive(0xff2020, 4), 10, 8), 0.0, 0.1, 0),
    at(rbox(0.06, 0.05, 0.03, 0.01, recv), -0.02, 0.07, 0.085),
  );
  g.add(at(rd, -0.15, 0.17, 0));
  // buffer tube and adjustable stock
  g.add(at(cyl(0.05, 0.05, 0.45, recv, 32), -0.85, 0.04, 0, 0, 0, Math.PI / 2));
  g.add(extrude(fillet([[-0.9, 0.12], [-1.32, 0.1], [-1.36, -0.32], [-1.24, -0.32], [-1.12, -0.04], [-0.9, -0.02]], [0.03, 0.03, 0.03, 0.04, 0.08, 0.03]), 0.12, poly, 0.025));
  g.add(at(rbox(0.05, 0.46, 0.15, 0.02, named(mat.rubber(0x111214), 'stipple')), -1.36, -0.11, 0));
  return g;
}, { ry: -0.45, rx: -0.15, rz: 0.32, zoom: 0.8 });

add('weapon_stungun', () => {
  const yellow = named(mat.plastic(0xffc21a, 0.4), 'polymer');
  const black = named(mat.plastic(0x18191c, 0.7), 'polymer');
  const grip = named(mat.plastic(0x18191c, 0.85), 'stipple');
  const metal = named(mat.metal(0xd0d4da, 0.25), 'brushed');
  const g = group();
  // yellow housing: sloped top, rounded nose
  g.add(extrude(fillet([[-0.5, -0.06], [0.3, -0.06], [0.34, 0.08], [0.18, 0.16], [-0.3, 0.17], [-0.52, 0.08]], [0.03, 0.03, 0.06, 0.12, 0.08, 0.07]), 0.13, yellow, 0.045));
  // black lower body and rear cap
  g.add(extrude(fillet([[-0.48, -0.15], [0.34, -0.15], [0.34, -0.05], [-0.5, -0.05]], 0.03), 0.15, black, 0.035));
  g.add(at(rbox(0.06, 0.24, 0.2, 0.03, black), -0.53, 0.01, 0));
  // cartridge bay
  g.add(extrude(fillet([[0.3, -0.16], [0.58, -0.15], [0.6, 0.12], [0.33, 0.13]], [0.02, 0.04, 0.04, 0.02]), 0.2, black, 0.025));
  for (const y of [-0.06, 0.05]) {
    g.add(at(cyl(0.04, 0.04, 0.02, metal, 32), 0.62, y, 0.04, 0, 0, Math.PI / 2));
    g.add(at(cyl(0.04, 0.04, 0.02, metal, 32), 0.62, y, -0.04, 0, 0, Math.PI / 2));
  }
  g.add(at(rbox(0.14, 0.04, 0.012, 0.01, mat.matte(0xf5f5f5, 0.5)), 0.46, 0.06, 0.108));
  // laser / light window
  g.add(at(rbox(0.03, 0.05, 0.09, 0.012, mat.glass(0xff2a40, 0.4)), 0.34, -0.1, 0));
  // grip, trigger guard, trigger
  g.add(extrude(fillet([[-0.12, -0.12], [-0.25, -0.66], [-0.49, -0.66], [-0.44, -0.12]], [0.02, 0.05, 0.06, 0.02]), 0.17, grip, 0.03));
  g.add(at(rbox(0.26, 0.04, 0.2, 0.02, black), -0.37, -0.67, 0, 0, 0, -0.1));
  const tg = fillet([[0.2, -0.12], [0.17, -0.33], [-0.14, -0.35], [-0.12, -0.14]], 0.06);
  g.add(extrude(tg, 0.07, black, 0.01, [fillet([[0.15, -0.15], [0.12, -0.29], [-0.1, -0.3], [-0.1, -0.15]], 0.045)]));
  g.add(extrude(fillet([[0.02, -0.14], [0.06, -0.14], [0.06, -0.23], [0.03, -0.27]], 0.012), 0.03, black, 0.005));
  // safety switch and arc button
  g.add(at(rbox(0.1, 0.03, 0.02, 0.01, black), -0.22, 0.04, 0.115));
  g.add(at(cyl(0.025, 0.025, 0.02, mat.plastic(0x2a2c30, 0.5), 24), -0.36, 0.08, 0.11, Math.PI / 2));
  return g;
}, { ry: -0.55, rx: -0.12 });
