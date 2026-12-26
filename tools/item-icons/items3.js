// Ammo and weapons
import { THREE, mat, tex, rr, rbox, box, cyl, sphere, torus, lathe, slathe, extrude, tube, group, at, mesh, circlePath } from './lib.js';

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
}, { ry: -0.75, rx: -0.1 });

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

add('weapon_stungun', () => {
  const yellow = mat.gloss(0xf5c518, 0.3);
  const black = mat.rubber(0x1a1b1f);
  const body = extrude([[-0.55, 0.12], [0.45, 0.12], [0.55, 0.05], [0.55, -0.12], [-0.55, -0.12]], 0.2, yellow, 0.035);
  const grip = at(extrude([[-0.12, -0.1], [-0.22, -0.62], [-0.48, -0.62], [-0.44, -0.1]], 0.19, black, 0.025), 0, 0, 0);
  const cart = at(rbox(0.2, 0.22, 0.2, 0.03, black), 0.5, 0.0, 0);
  const contacts = [-0.05, 0.05].map((y) => at(cyl(0.025, 0.025, 0.04, mat.metal(0xd7dbe0, 0.2), 16), 0.61, y, 0.0, 0, 0, Math.PI / 2));
  const guard = at(extrude([[-0.12, -0.12], [0.08, -0.12], [0.06, -0.3], [-0.05, -0.32], [-0.08, -0.28], [0.02, -0.27], [0.03, -0.16], [-0.12, -0.16]], 0.06, black, 0.01), 0, 0, 0);
  const laser = at(cyl(0.035, 0.035, 0.12, mat.metal(0x2c2f35, 0.3), 24), 0.38, -0.17, 0.0, 0, 0, Math.PI / 2);
  return group(body, grip, cart, ...contacts, guard, laser);
}, { ry: -0.55, rx: -0.12 });

function pistol(slideCol, frameCol, accent) {
  const slide = extrude([[-0.55, 0.12], [0.6, 0.12], [0.62, 0.09], [0.62, -0.04], [-0.58, -0.04], [-0.6, 0.06]], 0.18, mat.metal(slideCol, 0.35), 0.02);
  const serr = [];
  for (let i = 0; i < 7; i++) serr.push(at(box(0.015, 0.12, 0.2, mat.metal(0x111215, 0.5)), -0.5 + i * 0.035, 0.05, 0));
  const frame = extrude([[-0.52, -0.04], [0.58, -0.04], [0.58, -0.12], [0.05, -0.12], [0.0, -0.18], [-0.1, -0.2], [-0.2, -0.72], [-0.5, -0.72], [-0.44, -0.2], [-0.56, -0.12]], 0.17, mat.plastic(frameCol, 0.6), 0.02);
  const guard = extrude([[-0.12, -0.12], [0.12, -0.12], [0.1, -0.3], [-0.05, -0.33], [-0.09, -0.29], [0.06, -0.27], [0.07, -0.16], [-0.12, -0.16]], 0.07, mat.plastic(frameCol, 0.6), 0.01);
  const trigger = at(extrude([[-0.03, -0.14], [0.0, -0.14], [-0.01, -0.26], [-0.04, -0.25]], 0.03, mat.metal(0x2a2c31, 0.3), 0.005), 0, 0, 0);
  const gripT = tex(128, 256, (g, w, h) => { g.fillStyle = '#1b1c20'; g.fillRect(0, 0, w, h); g.fillStyle = '#2a2c31'; for (let y = 0; y < h; y += 10) for (let x = (y / 10) % 2 * 5; x < w; x += 10) g.fillRect(x, y, 5, 5); });
  const gripPanel = at(extrude([[-0.19, -0.24], [-0.24, -0.66], [-0.46, -0.66], [-0.42, -0.24]], 0.19, mat.rubber(0x1a1b1f), 0.01), 0, 0, 0);
  const sightF = at(box(0.04, 0.05, 0.04, mat.metal(0x0f1012, 0.4)), 0.56, 0.16, 0);
  const sightR = at(box(0.06, 0.05, 0.16, mat.metal(0x0f1012, 0.4)), -0.5, 0.16, 0);
  const dot = at(sphere(0.012, mat.emissive(accent, 1.5), 12, 8), 0.56, 0.18, 0.021);
  const muzzle = at(cyl(0.035, 0.035, 0.02, mat.matte(0x050505, 0.9), 24), 0.625, 0.04, 0, 0, 0, Math.PI / 2);
  const rail = [0, 1, 2].map((i) => at(box(0.03, 0.03, 0.17, mat.plastic(frameCol, 0.6)), 0.3 + i * 0.07, -0.135, 0));
  const magBase = at(rbox(0.32, 0.05, 0.2, 0.02, mat.plastic(0x15161a, 0.5)), -0.35, -0.74, 0, 0, 0, -0.12);
  return group(slide, ...serr, frame, guard, trigger, gripPanel, sightF, sightR, dot, muzzle, ...rail, magBase);
}
add('weapon_pistol', () => pistol(0x2b2e33, 0x23252a, 0x22ff88), { ry: -0.6, rx: -0.12 });
add('weapon_combatpistol', () => pistol(0x1a1c20, 0x6b5a43, 0xffaa22), { ry: -0.6, rx: -0.12 });

add('weapon_carbinerifle', () => {
  const black = mat.metal(0x24262b, 0.45);
  const poly = mat.plastic(0x1c1d21, 0.6);
  const upper = extrude([[-0.9, 0.05], [0.4, 0.05], [0.4, -0.1], [-0.9, -0.1]], 0.16, black, 0.02);
  const lower = extrude([[-0.8, -0.1], [0.2, -0.1], [0.15, -0.22], [-0.3, -0.24], [-0.75, -0.22]], 0.15, black, 0.02);
  const hand = extrude([[0.4, 0.06], [1.35, 0.06], [1.35, -0.13], [0.4, -0.13]], 0.2, poly, 0.03);
  const slots = [0, 1, 2, 3, 4].map((i) => at(rbox(0.1, 0.04, 0.22, 0.015, mat.matte(0x0b0b0d, 0.9)), 0.55 + i * 0.17, -0.035, 0));
  const barrel = at(cyl(0.035, 0.035, 0.5, mat.metal(0x2e3137, 0.35), 32), 1.6, -0.02, 0, 0, 0, Math.PI / 2);
  const brake = at(cyl(0.055, 0.055, 0.16, mat.metal(0x1c1e22, 0.4), 32), 1.88, -0.02, 0, 0, 0, Math.PI / 2);
  const rail = at(box(1.9, 0.05, 0.09, mat.metal(0x1d1f23, 0.5)), 0.2, 0.08, 0);
  const teeth = []; for (let i = 0; i < 26; i++) teeth.push(at(box(0.035, 0.03, 0.1, mat.metal(0x1d1f23, 0.5)), -0.72 + i * 0.07, 0.115, 0));
  const scopeBody = at(cyl(0.07, 0.07, 0.5, black, 48), -0.3, 0.27, 0, 0, 0, Math.PI / 2);
  const scopeFront = at(cyl(0.09, 0.07, 0.12, black, 48), -0.02, 0.27, 0, 0, 0, Math.PI / 2);
  const lens = at(cyl(0.085, 0.085, 0.01, mat.glass(0x5577ff, 0.3), 48), 0.04, 0.27, 0, 0, 0, Math.PI / 2);
  const mounts = [-0.45, -0.15].map((x) => at(rbox(0.06, 0.14, 0.1, 0.01, black), x, 0.18, 0));
  const mag = at(extrude([[-0.08, 0], [0.12, 0], [0.24, -0.55], [0.06, -0.58]], 0.13, poly, 0.02), -0.2, -0.2, 0);
  const grip = extrude([[-0.62, -0.2], [-0.48, -0.22], [-0.56, -0.62], [-0.72, -0.6]], 0.15, poly, 0.025);
  const guard = extrude([[-0.45, -0.22], [-0.25, -0.22], [-0.25, -0.3], [-0.45, -0.3], [-0.45, -0.27], [-0.29, -0.27], [-0.29, -0.25], [-0.45, -0.25]], 0.06, black, 0.005);
  const tube_ = at(cyl(0.06, 0.06, 0.4, black, 32), -1.1, -0.04, 0, 0, 0, Math.PI / 2);
  const stock = extrude([[-1.25, 0.02], [-1.75, -0.02], [-1.78, -0.34], [-1.62, -0.36], [-1.3, -0.14], [-1.25, -0.12]], 0.15, poly, 0.03);
  const pad = at(rbox(0.06, 0.38, 0.17, 0.02, mat.rubber(0x0f1012)), -1.79, -0.16, 0);
  const charge = at(rbox(0.12, 0.04, 0.2, 0.015, black), -0.85, 0.06, 0);
  const ejection = at(rbox(0.22, 0.06, 0.01, 0.01, mat.metal(0x3a3d43, 0.4)), -0.15, -0.03, 0.085);
  return group(upper, lower, hand, ...slots, barrel, brake, rail, ...teeth, scopeBody, scopeFront, lens, ...mounts, mag, grip, guard, tube_, stock, pad, charge, ejection);
}, { ry: -0.5, rx: -0.1 });
