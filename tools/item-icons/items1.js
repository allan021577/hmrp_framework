// Food, medical, electronics, cards and licenses
import { THREE, mat, tex, rr, rbox, box, cyl, sphere, torus, lathe, slathe, extrude, tube, group, at, mesh, circlePath } from './lib.js';

const F = 'Arial, Helvetica, sans-serif';

export const items = {};
const add = (name, build, view) => { items[name] = { build, view }; };

// ---------------------------------------------------------------- food & drink
add('water', () => {
  const body = slathe([[0, 0], [0.34, 0.0], [0.4, 0.06], [0.4, 0.5], [0.37, 0.62], [0.4, 0.74], [0.4, 0.98], [0.3, 1.16], [0.15, 1.28], [0.15, 1.34]],
    mat.glass(0xcfe8ff, 0.95));
  const water = slathe([[0, 0.02], [0.33, 0.02], [0.37, 0.07], [0.37, 0.5], [0.34, 0.62], [0.37, 0.74], [0.37, 0.95], [0.3, 1.02], [0, 1.02]],
    new THREE.MeshPhysicalMaterial({ color: 0x7cc4ff, transmission: 0.8, roughness: 0.05, thickness: 0.6, ior: 1.33, transparent: true }));
  const label = tex(512, 128, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#1d74d8'); gr.addColorStop(1, '#0b4ba3');
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.fillStyle = '#fff'; g.font = `bold 64px ${F}`; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.fillText('AQUA', w / 4, h / 2); g.fillText('AQUA', (w * 3) / 4, h / 2);
    g.strokeStyle = 'rgba(255,255,255,.5)'; g.lineWidth = 4; g.beginPath(); g.moveTo(0, h - 18); g.bezierCurveTo(w / 3, h - 40, w / 2, h, w, h - 22); g.stroke();
  });
  const lab = cyl(0.405, 0.405, 0.3, mat.map(label, 0.3), 96, true);
  const cap = cyl(0.17, 0.17, 0.13, mat.plastic(0x1e88e5, 0.3));
  return group(body, water, at(lab, 0, 0.82), at(cap, 0, 1.39));
}, { ry: -0.3, rx: -0.05 });

add('cola', () => {
  const label = tex(1024, 256, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#e8202c'); gr.addColorStop(1, '#a3101a');
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.fillStyle = '#fff'; g.font = `italic bold 110px Georgia, serif`; g.textBaseline = 'middle'; g.textAlign = 'center';
    g.fillText('eCola', w * 0.27, h / 2); g.fillText('eCola', w * 0.77, h / 2);
    g.strokeStyle = '#fff'; g.lineWidth = 7; g.beginPath(); g.moveTo(0, h * 0.82); g.bezierCurveTo(w * 0.3, h * 0.7, w * 0.6, h * 0.95, w, h * 0.8); g.stroke();
  });
  const body = slathe([[0, 0], [0.26, 0], [0.32, 0.05], [0.33, 0.12], [0.33, 0.95], [0.29, 1.05], [0.25, 1.1], [0, 1.1]],
    mat.map(label, 0.22, { metalness: 0.55, clearcoat: 1, clearcoatRoughness: 0.05 }));
  // label mapped with lathe UVs; top/bottom in metal
  const top = cyl(0.25, 0.25, 0.02, mat.metal(0xd7dbe0, 0.2));
  const rim = torus(0.25, 0.018, mat.metal(0xd7dbe0, 0.2));
  const tab = rbox(0.12, 0.012, 0.07, 0.006, mat.metal(0xb9bec6, 0.25));
  return group(body, at(top, 0, 1.1), at(rim, 0, 1.11, 0, Math.PI / 2), at(tab, 0, 1.125, 0.04));
}, { ry: -0.2, rx: -0.12 });

add('coffee', () => {
  const cup = slathe([[0, 0], [0.24, 0], [0.26, 0.02], [0.34, 0.9], [0.35, 0.92]], mat.matte(0xf4efe6, 0.6));
  const sleeveT = tex(512, 128, (g, w, h) => {
    g.fillStyle = '#9a6a3f'; g.fillRect(0, 0, w, h);
    g.fillStyle = 'rgba(0,0,0,.12)'; for (let x = 0; x < w; x += 10) g.fillRect(x, 0, 4, h);
    g.fillStyle = '#fff'; g.font = `bold 46px ${F}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('BEAN', w / 4, h / 2); g.fillText('BEAN', (w * 3) / 4, h / 2);
  });
  const sleeve = slathe([[0.285, 0.3], [0.315, 0.62]], mat.map(sleeveT, 0.8));
  const lid = slathe([[0, 1.02], [0.2, 1.02], [0.3, 1.0], [0.37, 0.95], [0.37, 0.9], [0.33, 0.9]], mat.plastic(0xfafafa, 0.35));
  const lidTop = cyl(0.29, 0.31, 0.06, mat.plastic(0xffffff, 0.35));
  const sip = rbox(0.1, 0.03, 0.05, 0.015, mat.plastic(0xe8e8e8));
  return group(cup, sleeve, lid, at(lidTop, 0, 0.99), at(sip, 0, 1.03, 0.2));
}, { ry: -0.3 });

function sandwichLayer(y, m, scale = 1, thick = 0.06, bevel = 0.04) {
  const s = scale;
  const tri = [[-0.6 * s, -0.42 * s], [0.6 * s, -0.42 * s], [0, 0.5 * s]];
  return at(extrude(tri, thick, m, bevel), 0, y, 0, -Math.PI / 2);
}
add('sandwich', () => {
  const bread = mat.matte(0xe7c58a, 0.85);
  const crust = mat.matte(0xa96b2c, 0.8);
  const g = group(
    sandwichLayer(0.0, crust, 1.0, 0.1, 0.05), sandwichLayer(0.012, bread, 0.94, 0.1, 0.05),
    sandwichLayer(0.13, mat.matte(0x5fb336, 0.6), 1.07, 0.02, 0.02),
    sandwichLayer(0.17, mat.matte(0xe58aa0, 0.5), 1.02, 0.04, 0.02),
    sandwichLayer(0.22, mat.matte(0xf6c431, 0.45), 1.04, 0.02, 0.01),
    sandwichLayer(0.27, crust, 1.0, 0.1, 0.05), sandwichLayer(0.282, bread, 0.94, 0.1, 0.05),
  );
  return g;
}, { ry: -0.35, rx: 0.05 });

add('burger', () => {
  const bun = mat.gloss(0xc9782f, 0.45);
  const bottom = slathe([[0, 0], [0.5, 0], [0.56, 0.06], [0.56, 0.14], [0, 0.15]], bun);
  const patty = slathe([[0, 0.15], [0.56, 0.15], [0.6, 0.2], [0.58, 0.28], [0, 0.29]], mat.matte(0x4a2614, 0.9));
  const cheese = at(box(1.1, 0.025, 1.1, mat.gloss(0xffc21a, 0.35)), 0, 0.3, 0, 0, Math.PI / 4);
  const lettuceGeo = new THREE.CylinderGeometry(0.62, 0.62, 0.04, 96, 1);
  const pos = lettuceGeo.attributes.position;
  for (let i = 0; i < pos.count; i++) { const x = pos.getX(i), z = pos.getZ(i); const a = Math.atan2(z, x); pos.setY(i, pos.getY(i) + Math.sin(a * 14) * 0.025); }
  lettuceGeo.computeVertexNormals();
  const lettuce = at(mesh(lettuceGeo, mat.plastic(0x5ebf2a, 0.5)), 0, 0.34);
  const tomato = at(cyl(0.5, 0.5, 0.06, mat.gloss(0xd8312a, 0.3)), 0, 0.39);
  const top = slathe([[0, 0.42], [0.56, 0.42], [0.6, 0.5], [0.55, 0.68], [0.4, 0.8], [0.2, 0.86], [0, 0.875]], bun);
  const g = group(bottom, patty, cheese, lettuce, tomato, top);
  const seed = mat.matte(0xfff2d6, 0.6);
  for (let i = 0; i < 22; i++) {
    const a = i * 2.4, r = 0.12 + (i % 5) * 0.08;
    const s = sphere(0.025, seed, 12, 8);
    const y = 0.875 - (r * r) * 0.85;
    at(s, Math.cos(a) * r, y, Math.sin(a) * r, 0, a, 0.5, [1.6, 0.6, 0.9]);
    g.add(s);
  }
  return g;
}, { ry: -0.3, rx: 0.02 });

// ---------------------------------------------------------------- medical
add('bandage', () => {
  const roll = slathe([[0.12, -0.3], [0.33, -0.3], [0.35, -0.28], [0.35, 0.28], [0.33, 0.3], [0.12, 0.3]], mat.matte(0xf7f3ec, 0.85));
  const core = cyl(0.13, 0.13, 0.6, mat.matte(0xd9cbb0, 0.8), 48, true);
  const tail = at(rbox(0.6, 0.58, 0.012, 0.005, mat.matte(0xf4efe6, 0.85)), 0.25, 0, 0.35, 0, 0.15);
  const cross = at(extrude([[-0.05, -0.15], [0.05, -0.15], [0.05, -0.05], [0.15, -0.05], [0.15, 0.05], [0.05, 0.05], [0.05, 0.15], [-0.05, 0.15], [-0.05, 0.05], [-0.15, 0.05], [-0.15, -0.05], [-0.05, -0.05]],
    0.004, mat.matte(0xe53935, 0.6), 0), 0.3, 0, 0.36, 0, 0.15);
  const r = at(group(roll, core), 0, 0.35, 0, 0, 0, Math.PI / 2);
  const flat = at(rbox(0.56, 0.012, 0.7, 0.004, mat.matte(0xf4efe6, 0.85)), 0, 0.006, 0.6);
  const cr = at(extrude([[-0.05, -0.15], [0.05, -0.15], [0.05, -0.05], [0.15, -0.05], [0.15, 0.05], [0.05, 0.05], [0.05, 0.15], [-0.05, 0.15], [-0.05, 0.05], [-0.15, 0.05], [-0.15, -0.05], [-0.05, -0.05]],
    0.004, mat.matte(0xe53935, 0.6), 0), 0, 0.014, 0.62, -Math.PI / 2);
  return group(r, flat, cr);
}, { ry: -0.5, rx: -0.05, camY: 0.55 });

// ---------------------------------------------------------------- electronics
add('phone', () => {
  const screen = tex(512, 1024, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, w, h); gr.addColorStop(0, '#6d28d9'); gr.addColorStop(0.5, '#db2777'); gr.addColorStop(1, '#f59e0b');
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.fillStyle = 'rgba(255,255,255,.95)'; g.font = `200 170px ${F}`; g.textAlign = 'center'; g.fillText('12:30', w / 2, 330);
    g.font = `40px ${F}`; g.fillText('Saturday', w / 2, 400);
    for (let i = 0; i < 4; i++) { g.fillStyle = 'rgba(255,255,255,.28)'; rr(g, 46 + i * 112, h - 170, 86, 86, 22); g.fill(); }
    g.fillStyle = '#000'; rr(g, w / 2 - 70, 26, 140, 36, 18); g.fill();
  });
  const body = rbox(0.62, 1.26, 0.07, 0.1, mat.metal(0x2a2d34, 0.25));
  const glass = at(rbox(0.58, 1.22, 0.012, 0.09, new THREE.MeshPhysicalMaterial({ map: screen, roughness: 0.1, clearcoat: 1, emissive: 0xffffff, emissiveMap: screen, emissiveIntensity: 0.35 })), 0, 0, 0.032);
  const cam = at(rbox(0.24, 0.24, 0.03, 0.06, mat.gloss(0x1a1b1f)), -0.14, 0.43, -0.045);
  const lens1 = at(cyl(0.045, 0.045, 0.02, mat.glass(0x223344, 0.2)), -0.19, 0.48, -0.065, Math.PI / 2);
  const lens2 = at(cyl(0.045, 0.045, 0.02, mat.glass(0x223344, 0.2)), -0.09, 0.38, -0.065, Math.PI / 2);
  return group(body, glass, cam, lens1, lens2);
}, { ry: -0.45, rx: -0.12 });

add('radio', () => {
  const body = rbox(0.5, 0.95, 0.24, 0.06, mat.plastic(0x23252b, 0.55));
  const grilleT = tex(256, 256, (g, w, h) => {
    g.fillStyle = '#2b2e35'; g.fillRect(0, 0, w, h);
    g.fillStyle = '#0d0e11'; for (let y = 12; y < h; y += 22) for (let x = 12; x < w; x += 22) { g.beginPath(); g.arc(x, y, 7, 0, 7); g.fill(); }
  });
  const grille = at(rbox(0.4, 0.42, 0.02, 0.03, mat.map(grilleT, 0.7)), 0, -0.18, 0.12);
  const lcdT = tex(256, 96, (g, w, h) => {
    g.fillStyle = '#9be27a'; g.fillRect(0, 0, w, h); g.fillStyle = '#1b3b12'; g.font = `bold 54px monospace`; g.textBaseline = 'middle'; g.fillText('CH 01', 22, h / 2);
  });
  const lcd = at(rbox(0.34, 0.14, 0.02, 0.015, new THREE.MeshStandardMaterial({ map: lcdT, emissive: 0x9be27a, emissiveMap: lcdT, emissiveIntensity: 0.5, roughness: 0.3 })), 0, 0.22, 0.12);
  const ant = at(cyl(0.035, 0.045, 0.55, mat.rubber(0x15161a)), 0.14, 0.74, 0);
  const antTip = at(sphere(0.045, mat.rubber(0x15161a)), 0.14, 1.02, 0);
  const knob = at(cyl(0.06, 0.06, 0.1, mat.metal(0x8a8f98, 0.4)), -0.12, 0.52, 0);
  const ptt = at(rbox(0.04, 0.22, 0.1, 0.02, mat.rubber(0x111214)), -0.27, 0.1, 0);
  const led = at(sphere(0.02, mat.emissive(0xff3b30, 2)), 0.0, 0.52, 0.0);
  return group(body, grille, lcd, ant, antTip, knob, ptt, led);
}, { ry: -0.5 });

// ---------------------------------------------------------------- cards
function card(faceTex, edge = 0xffffff) {
  const c = rbox(0.856, 0.54, 0.02, 0.035, mat.plastic(edge, 0.3));
  const face = at(new THREE.Mesh(new THREE.PlaneGeometry(0.83, 0.515), new THREE.MeshPhysicalMaterial({ map: faceTex, roughness: 0.25, clearcoat: 1, clearcoatRoughness: 0.1 })), 0, 0, 0.0105);
  face.receiveShadow = true;
  // round the face corners with an alpha mask
  face.material.alphaMap = cornerMask; face.material.transparent = true;
  return group(c, face);
}
const cornerMask = tex(512, 320, (g, w, h) => { g.fillStyle = '#000'; g.fillRect(0, 0, w, h); g.fillStyle = '#fff'; rr(g, 0, 0, w, h, 26); g.fill(); });
cornerMask.colorSpace = THREE.NoColorSpace;

function person(g, x, y, w, h, bg) {
  g.fillStyle = bg; rr(g, x, y, w, h, 10); g.fill();
  g.fillStyle = 'rgba(255,255,255,.85)';
  g.beginPath(); g.arc(x + w / 2, y + h * 0.4, w * 0.2, 0, 7); g.fill();
  g.beginPath(); g.ellipse(x + w / 2, y + h * 0.95, w * 0.36, h * 0.3, 0, Math.PI, 0); g.fill();
}
function licenseTex(title, c1, c2, icon) {
  return tex(1024, 640, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, w, h); gr.addColorStop(0, c1); gr.addColorStop(1, c2);
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.fillStyle = 'rgba(255,255,255,.08)'; for (let i = -h; i < w; i += 46) { g.beginPath(); g.moveTo(i, h); g.lineTo(i + h, 0); g.lineTo(i + h + 18, 0); g.lineTo(i + 18, h); g.fill(); }
    g.fillStyle = 'rgba(0,0,0,.28)'; g.fillRect(0, 0, w, 130);
    g.fillStyle = '#fff'; g.font = `900 58px ${F}`; g.textBaseline = 'middle'; g.fillText('HAILMARY RP', 48, 66);
    g.font = `bold 34px ${F}`; g.textAlign = 'right'; g.fillText(icon || '', w - 48, 66); g.textAlign = 'left';
    g.font = `800 50px ${F}`; g.fillText(title.toUpperCase(), 330, 200);
    person(g, 48, 170, 240, 300, 'rgba(0,0,0,.25)');
    g.fillStyle = 'rgba(255,255,255,.75)'; for (let i = 0; i < 4; i++) { rr(g, 330, 270 + i * 58, i % 2 ? 420 : 560, 22, 11); g.fill(); }
    g.fillStyle = 'rgba(0,0,0,.25)'; g.fillRect(0, h - 80, w, 80);
    g.fillStyle = '#fff'; g.font = `bold 30px monospace`; g.fillText('SA-' + (title.length * 7919 % 90000 + 10000) + '-HM', 48, h - 40);
  });
}
const licenses = {
  id_card: ['Identification', '#1e3a8a', '#3b82f6', 'STATE ID'],
  driver_license: ["Driver's License", '#065f46', '#10b981', 'CLASS C'],
  weapon_license: ['Weapon License', '#7f1d1d', '#ef4444', 'CCW'],
  sams_license: ['SAMS License', '#9f1239', '#f43f5e', 'MEDICAL'],
  sasp_license: ['SASP License', '#0f172a', '#1d4ed8', 'LAW'],
  pilot_license: ['Pilot License', '#0c4a6e', '#38bdf8', 'AIR'],
  boat_license: ['Boat License', '#134e4a', '#14b8a6', 'MARINE'],
  hunting_license: ['Hunting License', '#3f2a14', '#a16207', 'GAME'],
  fishing_license: ['Fishing License', '#1e3a5f', '#0ea5e9', 'FISH'],
};
for (const [name, [title, c1, c2, icon]] of Object.entries(licenses)) {
  add(name, () => card(licenseTex(title, c1, c2, icon)), { ry: -0.35, rx: -0.35, rz: 0.08 });
}

add('bank_card', () => card(tex(1024, 640, (g, w, h) => {
  const gr = g.createLinearGradient(0, 0, w, h); gr.addColorStop(0, '#111827'); gr.addColorStop(0.55, '#312e81'); gr.addColorStop(1, '#7c3aed');
  g.fillStyle = gr; g.fillRect(0, 0, w, h);
  g.strokeStyle = 'rgba(255,255,255,.08)'; g.lineWidth = 3; for (let r = 120; r < 900; r += 60) { g.beginPath(); g.arc(w + 60, h + 120, r, 0, 7); g.stroke(); }
  g.fillStyle = '#fff'; g.font = `900 50px ${F}`; g.fillText('HMRP BANK', 60, 100);
  const cg = g.createLinearGradient(80, 220, 220, 330); cg.addColorStop(0, '#f8e08e'); cg.addColorStop(1, '#b8892d');
  g.fillStyle = cg; rr(g, 70, 200, 150, 115, 18); g.fill();
  g.strokeStyle = 'rgba(80,50,0,.45)'; g.lineWidth = 3; g.strokeRect(110, 215, 70, 85); g.beginPath(); g.moveTo(70, 257); g.lineTo(220, 257); g.stroke();
  g.fillStyle = 'rgba(255,255,255,.92)'; g.font = `500 62px monospace`; g.fillText('4716  ••••  ••••  2031', 60, 440);
  g.font = `bold 30px ${F}`; g.fillText('VALID THRU 12/29', 60, 520);
  g.strokeStyle = 'rgba(255,255,255,.85)'; g.lineWidth = 9; g.lineCap = 'round'; for (let i = 0; i < 4; i++) { g.beginPath(); g.arc(w - 190, h - 110, 22 + i * 22, -0.75, 0.75); g.stroke(); }
}), 0x1f1b3a), { ry: -0.35, rx: -0.35, rz: 0.08 });

add('police_keycard', () => {
  const c = card(tex(1024, 640, (g, w, h) => {
    g.fillStyle = '#e8edf5'; g.fillRect(0, 0, w, h);
    g.fillStyle = '#1d4ed8'; g.fillRect(0, 0, w, 150);
    g.fillStyle = '#fff'; g.font = `900 64px ${F}`; g.textBaseline = 'middle'; g.fillText('SASP', 60, 78);
    g.font = `bold 34px ${F}`; g.textAlign = 'right'; g.fillText('ACCESS', w - 60, 78); g.textAlign = 'left';
    g.fillStyle = '#0f172a'; g.font = `800 52px ${F}`; g.fillText('RESTRICTED AREA', 60, 260);
    g.fillStyle = '#475569'; g.font = `32px ${F}`; g.fillText('Authorised personnel only', 60, 320);
    g.fillStyle = '#111'; g.fillRect(0, h - 170, w, 90);
    // shield
    g.fillStyle = '#1d4ed8'; g.beginPath(); g.moveTo(w - 200, 200); g.lineTo(w - 90, 230); g.lineTo(w - 95, 330); g.quadraticCurveTo(w - 145, 400, w - 200, 420);
    g.quadraticCurveTo(w - 255, 400, w - 305, 330); g.lineTo(w - 310, 230); g.closePath(); g.fill();
    g.fillStyle = '#fbbf24'; g.font = `bold 80px ${F}`; g.textAlign = 'center'; g.fillText('★', w - 200, 315);
  }), 0xf1f5f9);
  const clip = at(rbox(0.16, 0.05, 0.03, 0.012, mat.plastic(0x1d4ed8)), 0, 0.29, 0);
  return group(c, clip);
}, { ry: -0.35, rx: -0.35, rz: 0.08 });
