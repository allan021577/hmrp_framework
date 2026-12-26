// Detailed models: jerrycan, car door, brake pads, tyre, plastic, glass, sandwich
import { THREE, mat, tex, rbox, box, cyl, sphere, torus, lathe, slathe, extrude, tube, group, at, mesh, fillet, named } from './lib.js';
import { TessellateModifier } from 'three/addons/modifiers/TessellateModifier.js';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';

export const items = {};
const add = (name, build, view) => { items[name] = { build, view }; };

// smooth-bend a flat extruded part (z offset from f(x, y)), keeping a smooth surface
function bent(outline, depth, m, bevel, holes, f) {
  const shape = new THREE.Shape(outline.map(([x, y]) => new THREE.Vector2(x, y)));
  for (const h of holes) shape.holes.push(new THREE.Path(h.map(([x, y]) => new THREE.Vector2(x, y))));
  let g = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: true, bevelThickness: bevel, bevelSize: bevel * 0.9, bevelSegments: 3, curveSegments: 8 });
  g.translate(0, 0, -depth / 2);
  g.deleteAttribute('uv'); g.deleteAttribute('normal');
  g = new TessellateModifier(0.04, 8).modify(g);
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) p.setZ(i, p.getZ(i) + f(p.getX(i), p.getY(i)));
  g = mergeVertices(g, 1e-4);
  g.computeVertexNormals();
  return mesh(g, m);
}

// ---------------------------------------------------------------- jerrycan
add('jerrycan', () => {
  const paint = named(mat.paint(0xb3141b), 'worn');
  paint.metalness = 0.2; paint.roughness = 0.38; paint.clearcoat = 0.4;
  const W = 0.7, H = 0.92, D = 0.34;
  const g = group(rbox(W, H, D, 0.045, paint));
  // weld seam around the middle
  g.add(rbox(W + 0.025, H + 0.025, 0.022, 0.012, paint));
  // embossed X with border, both sides
  for (const s of [-1, 1]) {
    const z = s * (D / 2 + 0.004);
    const frameOut = fillet([[-0.3, -0.38], [0.3, -0.38], [0.3, 0.3], [-0.3, 0.3]], 0.06);
    const frameIn = fillet([[-0.26, -0.34], [0.26, -0.34], [0.26, 0.26], [-0.26, 0.26]], 0.04);
    g.add(at(extrude(frameOut, 0.012, paint, 0.008, [frameIn]), 0, -0.02, z));
    const len = Math.hypot(0.52, 0.6);
    for (const a of [1, -1]) g.add(at(rbox(len, 0.07, 0.02, 0.01, paint), 0, -0.04, z, 0, 0, a * Math.atan2(0.6, 0.52)));
  }
  // three carry handles along the top
  for (const x of [-0.22, 0, 0.22]) {
    const hm = paint;
    g.add(at(rbox(0.05, 0.05, D * 0.82, 0.02, hm), x, H / 2 + 0.16, 0));
    g.add(at(rbox(0.05, 0.15, 0.05, 0.02, hm), x, H / 2 + 0.07, D * 0.38));
    g.add(at(rbox(0.05, 0.15, 0.05, 0.02, hm), x, H / 2 + 0.07, -D * 0.38));
  }
  // spout with cam-lever cap on the front corner
  const steel = named(mat.metal(0x8f959c, 0.35), 'brushed');
  const neck = at(group(
    cyl(0.085, 0.095, 0.08, paint, 32),
    at(cyl(0.1, 0.1, 0.07, steel, 32), 0, 0.07, 0),
    at(rbox(0.05, 0.03, 0.24, 0.012, steel), 0.0, 0.12, -0.08, 0.3),
    at(cyl(0.02, 0.02, 0.22, steel, 16), 0.0, 0.05, 0.1, Math.PI / 2),
  ), W / 2 - 0.12, H / 2 + 0.03, 0, 0, 0, -0.55);
  g.add(neck);
  return g;
}, { ry: -0.55, rx: -0.12 });

// ---------------------------------------------------------------- car door
add('body_panel', () => {
  const paint = mat.paint(0xb5121b);
  paint.roughness = 0.2; paint.metalness = 0.55; paint.clearcoat = 1; paint.clearcoatRoughness = 0.03;
  const outline = fillet([[0, 0], [1.3, 0], [1.38, 0.12], [1.4, 0.62], [1.3, 0.7], [0.98, 0.72], [0.72, 1.14], [0.12, 1.15], [0.03, 1.0], [0, 0.62]],
    [0.06, 0.08, 0.04, 0.05, 0.03, 0.04, 0.08, 0.06, 0.05, 0.04]);
  const win = fillet([[0.12, 0.76], [0.92, 0.76], [0.69, 1.08], [0.15, 1.09]], [0.03, 0.03, 0.06, 0.05]);
  // the window frame (upper part) is thinner: build door and glass, then curve them like a car side
  const curve = (x, y) => -0.18 * Math.pow((x - 0.7) / 0.7, 2) - 0.22 * Math.max(0, y - 0.7) * (y - 0.7) * 1.6 + 0.06 * Math.sin((y / 1.15) * Math.PI);
  const door = bent(outline, 0.05, paint, 0.02, [win], curve);
  const glass = bent(win.map(([x, y]) => [x, y]), 0.012, mat.glass(0x9bb3c6, 0.85), 0.004, [], (x, y) => curve(x, y) - 0.02);
  // body line crease, handle, mirror, seal
  const handle = at(group(
    rbox(0.24, 0.06, 0.04, 0.025, named(mat.metal(0xd8dce2, 0.15), 'brushed')),
    at(rbox(0.28, 0.09, 0.01, 0.03, mat.matte(0x0c0c0d, 0.8)), 0, 0, -0.015),
  ), 1.08, 0.56, 0.06 + curve(1.08, 0.56));
  const mirror = at(group(
    rbox(0.26, 0.15, 0.12, 0.06, paint),
    at(rbox(0.08, 0.08, 0.08, 0.02, mat.plastic(0x111214, 0.6)), -0.12, -0.04, -0.02),
  ), 0.94, 0.8, 0.1 + curve(0.94, 0.8), 0, -0.2, 0);
  const d = group(door, glass, handle, mirror);
  d.position.set(-0.7, -0.57, 0);
  return group(d);
}, { ry: -0.75, rx: -0.12 });

// ---------------------------------------------------------------- brake pads
function sector(r0, r1, a0, a1, n = 24) {
  const pts = [];
  for (let i = 0; i <= n; i++) { const a = a0 + ((a1 - a0) * i) / n; pts.push([Math.sin(a) * r1, Math.cos(a) * r1]); }
  for (let i = n; i >= 0; i--) { const a = a0 + ((a1 - a0) * i) / n; pts.push([Math.sin(a) * r0, Math.cos(a) * r0]); }
  return pts;
}
add('brake_pads', () => {
  const plateM = named(mat.metal(0x2a2c30, 0.55), 'cast');
  const padM = named(mat.matte(0x3c3733, 0.95), 'cast');
  const clip = named(mat.metal(0xb8bdc4, 0.3), 'brushed');
  const pad = () => {
    const g = group();
    g.add(at(extrude(fillet(sector(0.4, 0.8, -0.68, 0.68, 20), 0.05), 0.05, plateM, 0.012), 0, -0.6, 0));
    for (const [a0, a1] of [[-0.58, -0.03], [0.03, 0.58]]) g.add(at(extrude(fillet(sector(0.45, 0.76, a0, a1, 12), 0.04), 0.11, padM, 0.02), 0, -0.6, 0.08));
    g.add(at(rbox(0.05, 0.12, 0.1, 0.012, clip), 0.6, 0.02, 0.03, 0, 0, -0.9));
    return g;
  };
  return group(at(pad(), 0, 0.05, -0.15, -0.25, 0, 0), at(pad(), 0.1, -0.33, 0.45, -Math.PI / 2, 0, Math.PI + 0.2));
}, { ry: -0.55, rx: -0.1, camY: 0.45 });

// ---------------------------------------------------------------- tyre and alloy
add('tire', () => {
  const rubber = named(mat.rubber(0x1a1b1e), 'polymer');
  rubber.roughness = 0.85;
  const R = 0.82, Rr = 0.56, Wd = 0.5;
  // sidewall + base tread
  const prof = [];
  for (let i = 0; i <= 24; i++) {
    const t = i / 24, y = -Wd / 2 + t * Wd;
    const bulge = Math.sin(t * Math.PI);
    const r = t < 0.12 || t > 0.88 ? Rr + (R - 0.04 - Rr) * Math.sin(Math.min(t, 1 - t) / 0.12 * Math.PI / 2) : R - 0.04;
    prof.push([r + bulge * 0.015, y]);
  }
  const g = group(lathe([[Rr, -Wd / 2 + 0.02], ...prof, [Rr, Wd / 2 - 0.02]], rubber, 160));
  // tread blocks: 3 rows, staggered, with a centre groove
  const N = 56;
  for (let i = 0; i < N; i++) {
    for (const [row, w, off] of [[-0.15, 0.14, 0], [0, 0.1, 0.5], [0.15, 0.14, 0]]) {
      const a = ((i + off) / N) * Math.PI * 2;
      g.add(at(rbox(0.06, w, 0.075, 0.012, rubber), Math.cos(a) * (R - 0.02), row, Math.sin(a) * (R - 0.02), 0, -a, 0));
    }
  }
  // alloy: barrel, lip, ten split spokes, centre cap, lug nuts
  const alloy = named(mat.metal(0xb9bec6, 0.22), 'brushed');
  const darkAlloy = mat.metal(0x3d4046, 0.4);
  g.add(lathe([[0.15, 0.06], [Rr - 0.02, -0.06], [Rr, -0.16], [Rr + 0.02, -0.2], [Rr + 0.02, 0.2], [Rr, 0.18], [Rr - 0.04, 0.17], [Rr - 0.06, 0.05], [0.15, 0.08]], darkAlloy, 120));
  g.add(at(torus(Rr + 0.005, 0.025, alloy, 16, 120), 0, 0.19, 0, Math.PI / 2));
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * Math.PI * 2;
    for (const s of [-1, 1]) {
      const spoke = at(extrude(fillet([[0.1, -0.035], [Rr - 0.04, -0.06], [Rr - 0.04, 0.0], [0.1, 0.02]], 0.015), 0.05, alloy, 0.018), 0, 0, 0, Math.PI / 2, 0, 0);
      g.add(at(group(spoke), 0, 0.17, 0, 0, a + s * 0.17, 0));
    }
  }
  g.add(at(cyl(0.16, 0.18, 0.06, alloy, 48), 0, 0.17, 0));
  g.add(at(cyl(0.07, 0.07, 0.02, mat.plastic(0x15161a, 0.3), 32), 0, 0.205, 0));
  for (let i = 0; i < 5; i++) { const a = (i / 5) * Math.PI * 2 + Math.PI / 5; g.add(at(cyl(0.025, 0.025, 0.04, named(mat.metal(0xd8dce2, 0.2), 'brushed'), 6), Math.cos(a) * 0.12, 0.21, Math.sin(a) * 0.12)); }
  return at(group(g), 0, 0, 0, Math.PI / 2, 0, 0);
}, { ry: -0.6, rx: -0.15 });

// ---------------------------------------------------------------- plastic
add('plastic', () => {
  const g = group();
  const sheets = [0x3b82f6, 0xf8fafc, 0x22c55e];
  sheets.forEach((c, i) => {
    const m = new THREE.MeshPhysicalMaterial({ color: c, roughness: 0.25, transmission: i === 1 ? 0.2 : 0.35, thickness: 0.05, clearcoat: 0.6 });
    g.add(at(rbox(1.1, 0.045, 0.75, 0.015, m), i * 0.03, i * 0.05, -i * 0.02, 0, i * 0.12 - 0.12));
  });
  // a heap of pellets on top
  const pm = new THREE.MeshPhysicalMaterial({ color: 0xeef2f5, roughness: 0.3, transmission: 0.45, thickness: 0.05, clearcoat: 0.5 });
  const geo = new THREE.SphereGeometry(0.026, 16, 12);
  let seed = 7; const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
  const placed = [];
  for (let k = 0; k < 4000 && placed.length < 170; k++) {
    const r = Math.sqrt(rnd()) * 0.34, a = rnd() * Math.PI * 2;
    const x = Math.cos(a) * r + 0.05, z = Math.sin(a) * r * 0.85;
    const y = 0.14 + (1 - r / 0.34) * 0.16 + rnd() * 0.02;
    if (placed.some(([px, py, pz]) => (px - x) ** 2 + (py - y) ** 2 + (pz - z) ** 2 < 0.052 ** 2)) continue;
    placed.push([x, y, z]);
    const p = new THREE.Mesh(geo, pm); p.castShadow = p.receiveShadow = true;
    p.scale.set(1, 0.75, 1.3);
    g.add(at(p, x, y, z, rnd() * 3, rnd() * 3, rnd() * 3));
  }
  return g;
}, { ry: -0.4, rx: -0.05, camY: 0.5 });

// ---------------------------------------------------------------- glass
add('glass', () => {
  const pane = (w, h) => {
    const m = new THREE.MeshPhysicalMaterial({ color: 0xe4f6ee, roughness: 0.02, transmission: 1, thickness: 0.05, ior: 1.52 });
    const edge = new THREE.MeshPhysicalMaterial({ color: 0x5fbf9a, roughness: 0.05, transmission: 0.6, thickness: 0.3, ior: 1.52 });
    const g = group(rbox(w, h, 0.05, 0.008, m));
    for (const [x, y, ew, eh] of [[0, h / 2, w, 0.012], [0, -h / 2, w, 0.012], [w / 2, 0, 0.012, h], [-w / 2, 0, 0.012, h]]) g.add(at(box(ew + 0.004, eh + 0.004, 0.052, edge), x, y, 0));
    return g;
  };
  const labelT = tex(256, 128, (c, w, h) => {
    c.fillStyle = '#fff'; c.fillRect(0, 0, w, h); c.fillStyle = '#1f6feb'; c.fillRect(0, 0, w, 34);
    c.fillStyle = '#fff'; c.font = 'bold 24px Arial'; c.fillText('FLOAT GLASS', 14, 25);
    c.fillStyle = '#333'; c.font = '20px Arial'; c.fillText('6 mm  CLEAR', 14, 70); c.fillText('HANDLE WITH CARE', 14, 104);
  });
  const label = new THREE.Mesh(new THREE.PlaneGeometry(0.26, 0.13), new THREE.MeshStandardMaterial({ map: labelT, roughness: 0.6 }));
  const front = at(pane(0.95, 0.7), 0.12, 0.35, 0.1, -0.12, 0.08, 0);
  front.add(at(label, 0.28, 0.22, 0.027));
  return group(
    at(pane(1.1, 0.8), 0, 0.4, -0.1, -0.22, 0, 0),
    front,
    at(rbox(1.3, 0.06, 0.5, 0.02, named(mat.matte(0x6b4f35, 0.8), 'worn')), 0.05, 0.0, 0),
  );
}, { ry: -0.6, rx: -0.12 });

// ---------------------------------------------------------------- sandwich
add('sandwich', () => {
  const breadM = named(mat.matte(0xf0dcb4, 0.9), 'stipple');
  const crustM = named(mat.matte(0xa8662c, 0.7), 'worn');
  const tri = fillet([[-0.55, -0.4], [0.6, -0.4], [-0.55, 0.62]], [0.12, 0.08, 0.1]);
  const slice = (y) => { const m = mesh(new THREE.ExtrudeGeometry(new THREE.Shape(tri.map(([x, z]) => new THREE.Vector2(x, z))), { depth: 0.09, bevelEnabled: true, bevelThickness: 0.025, bevelSize: 0.02, bevelSegments: 3 }), [breadM, crustM]); m.rotation.x = -Math.PI / 2; m.position.y = y; return m; };
  const layer = (y, scale, m, wavy) => {
    const pts = tri.map(([x, z]) => [x * scale, z * scale]);
    const sh = new THREE.Shape(pts.map(([x, z]) => new THREE.Vector2(x, z)));
    const geo = new THREE.ExtrudeGeometry(sh, { depth: 0.03, bevelEnabled: true, bevelThickness: 0.01, bevelSize: 0.01, bevelSegments: 2 });
    if (wavy) { const p = geo.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, p.getZ(i) + 0.03 * Math.sin(p.getX(i) * 18) * Math.cos(p.getY(i) * 15)); geo.computeVertexNormals(); }
    const ms = mesh(geo, m); ms.rotation.x = -Math.PI / 2; ms.position.y = y; return ms;
  };
  const half = group(
    slice(0),
    layer(0.12, 1.08, named(mat.matte(0x5fae3a, 0.6), 'fabric'), true),
    layer(0.16, 1.0, mat.matte(0xe7a7a0, 0.6)),
    layer(0.2, 1.03, mat.matte(0xf3c13b, 0.5)),
    slice(0.24),
  );
  // tomato slices showing at the cut edge
  for (const x of [-0.25, 0.1]) half.add(at(cyl(0.12, 0.12, 0.03, mat.gloss(0xd7301f, 0.25), 32), x, 0.205, -0.36));
  return group(at(half, -0.1, 0, 0.05, 0, 0.3, 0), at(group(...half.children.map((c) => c.clone())), 0.35, 0.0, -0.25, 0, Math.PI + 0.6, 0));
}, { ry: -0.3, rx: -0.15, camY: 0.6 });
