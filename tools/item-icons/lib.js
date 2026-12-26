// Shared studio, materials and geometry helpers for the item icons.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';

export { THREE };
export const SIZE = 512;

export const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
renderer.setPixelRatio(1);
renderer.setSize(SIZE, SIZE);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.setClearColor(0x000000, 0);
document.body.appendChild(renderer.domElement);

const pmrem = new THREE.PMREMGenerator(renderer);
const envTex = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;

// ---------- materials
export const mat = {
  plastic: (c, r = 0.38) => new THREE.MeshPhysicalMaterial({ color: c, roughness: r, metalness: 0, clearcoat: 0.3, clearcoatRoughness: 0.4 }),
  gloss: (c, r = 0.18) => new THREE.MeshPhysicalMaterial({ color: c, roughness: r, metalness: 0, clearcoat: 1, clearcoatRoughness: 0.08 }),
  paint: (c) => new THREE.MeshPhysicalMaterial({ color: c, roughness: 0.25, metalness: 0.45, clearcoat: 1, clearcoatRoughness: 0.05 }),
  metal: (c = 0xc8ccd2, r = 0.28) => new THREE.MeshStandardMaterial({ color: c, roughness: r, metalness: 1 }),
  matte: (c, r = 0.8) => new THREE.MeshStandardMaterial({ color: c, roughness: r, metalness: 0 }),
  rubber: (c = 0x1b1c1f) => new THREE.MeshStandardMaterial({ color: c, roughness: 0.92, metalness: 0 }),
  glass: (c = 0xddeeff, t = 0.92) => new THREE.MeshPhysicalMaterial({ color: c, roughness: 0.05, metalness: 0, transmission: t, thickness: 0.3, ior: 1.45, clearcoat: 1, transparent: true, opacity: 1 }),
  emissive: (c, i = 1.6) => new THREE.MeshStandardMaterial({ color: c, emissive: c, emissiveIntensity: i, roughness: 0.4 }),
  map: (texture, r = 0.4, extra = {}) => new THREE.MeshPhysicalMaterial({ map: texture, roughness: r, metalness: 0, clearcoat: 0.4, clearcoatRoughness: 0.3, ...extra }),
};

// ---------- canvas textures
export function tex(w, h, draw) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  const g = c.getContext('2d');
  draw(g, w, h);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 8;
  return t;
}
export function rr(g, x, y, w, h, r) {
  g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath();
}

// ---------- geometry
export function mesh(geo, m, cast = true) {
  const o = new THREE.Mesh(geo, m);
  o.castShadow = cast; o.receiveShadow = true;
  return o;
}
export const rbox = (w, h, d, r, m, seg = 5) => mesh(new RoundedBoxGeometry(w, h, d, seg, Math.min(r, w / 2, h / 2, d / 2) * 0.999), m);
export const box = (w, h, d, m) => mesh(new THREE.BoxGeometry(w, h, d), m);
export const cyl = (rt, rb, h, m, seg = 64, open = false) => mesh(new THREE.CylinderGeometry(rt, rb, h, seg, 1, open), m);
export const sphere = (r, m, ws = 48, hs = 32) => mesh(new THREE.SphereGeometry(r, ws, hs), m);
export const torus = (r, t, m, rs = 24, ts = 96, arc = Math.PI * 2) => mesh(new THREE.TorusGeometry(r, t, rs, ts, arc), m);
/** points: [[radius, y], ...] bottom to top */
export const lathe = (pts, m, seg = 96) => {
  const g = new THREE.LatheGeometry(pts.map(([x, y]) => new THREE.Vector2(x, y)), seg);
  g.computeVertexNormals();
  return mesh(g, m);
};
/** Smooth lathe from control points (Catmull-Rom) */
export const slathe = (pts, m, n = 80, seg = 96) => {
  const curve = new THREE.SplineCurve(pts.map(([x, y]) => new THREE.Vector2(x, y)));
  return lathe(curve.getPoints(n).map((p) => [Math.max(0, p.x), p.y]), m, seg);
};
/** 2D outline [[x,y],...] (or a THREE.Shape) extruded along z and centred on z */
export function extrude(outline, depth, m, bevel = 0.02, holes = [], curveSegs = 12) {
  let shape = outline;
  if (Array.isArray(outline)) {
    shape = new THREE.Shape(outline.map(([x, y]) => new THREE.Vector2(x, y)));
  }
  for (const h of holes) shape.holes.push(Array.isArray(h) ? new THREE.Path(h.map(([x, y]) => new THREE.Vector2(x, y))) : h);
  const g = new THREE.ExtrudeGeometry(shape, {
    depth, bevelEnabled: bevel > 0, bevelThickness: bevel, bevelSize: bevel * 0.9, bevelSegments: 4, curveSegments: curveSegs,
  });
  g.translate(0, 0, -depth / 2);
  g.computeVertexNormals();
  return mesh(g, m);
}
export function circlePath(cx, cy, r, n = 48, cw = false) {
  const p = new THREE.Path();
  p.absarc(cx, cy, r, 0, Math.PI * 2, cw);
  return p;
}
export function tube(points, r, m, seg = 128, rs = 16) {
  const c = new THREE.CatmullRomCurve3(points.map((p) => new THREE.Vector3(...p)));
  return mesh(new THREE.TubeGeometry(c, seg, r, rs, false), m);
}
export function group(...children) {
  const gr = new THREE.Group();
  for (const c of children) if (c) gr.add(c);
  return gr;
}
export function at(o, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, s = 1) {
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  if (Array.isArray(s)) o.scale.set(...s); else o.scale.setScalar(s);
  return o;
}

// ---------- render one item
export async function render(build, view = {}) {
  const scene = new THREE.Scene();
  scene.environment = envTex;
  scene.environmentIntensity = view.env ?? 0.9;

  const item = build();
  const holder = new THREE.Group();
  holder.add(item);
  holder.rotation.set(view.rx ?? -0.15, view.ry ?? -0.55, view.rz ?? 0);
  scene.add(holder);
  holder.updateMatrixWorld(true);

  // centre and size to a unit sphere
  const bb = new THREE.Box3().setFromObject(holder);
  const centre = bb.getCenter(new THREE.Vector3());
  holder.position.sub(centre);
  holder.updateMatrixWorld(true);
  const bb2 = new THREE.Box3().setFromObject(holder);
  const sizeV = bb2.getSize(new THREE.Vector3());

  // camera: front, a little above; fit the projected box
  const cam = new THREE.PerspectiveCamera(26, 1, 0.01, 100);
  const dir = new THREE.Vector3(0, view.camY ?? 0.32, 1).normalize();
  const radius = sizeV.length() / 2;
  const dist = (radius / Math.sin(THREE.MathUtils.degToRad(26 / 2))) * (view.zoom ?? 0.86);
  cam.position.copy(dir.multiplyScalar(dist));
  cam.lookAt(0, 0, 0);

  // lights
  const key = new THREE.DirectionalLight(0xffffff, 2.4);
  key.position.set(-dist * 0.6, dist * 1.4, dist * 0.9);
  key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048);
  const sc = key.shadow.camera;
  sc.left = sc.bottom = -radius * 2; sc.right = sc.top = radius * 2; sc.near = 0.01; sc.far = dist * 5;
  key.shadow.radius = 6; key.shadow.blurSamples = 16; key.shadow.bias = -0.0004; key.shadow.normalBias = 0.01;
  scene.add(key);
  const rim = new THREE.DirectionalLight(0xbfd4ff, 1.4);
  rim.position.set(dist, dist * 0.6, -dist);
  scene.add(rim);
  scene.add(new THREE.HemisphereLight(0xffffff, 0x404858, 0.55));

  // soft ground shadow
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(radius * 8, radius * 8), new THREE.ShadowMaterial({ opacity: 0.22 }));
  ground.rotation.x = -Math.PI / 2;
  ground.position.y = bb2.min.y - 0.001;
  ground.receiveShadow = true;
  scene.add(ground);
  // contact shadow blob
  const blob = new THREE.Mesh(new THREE.PlaneGeometry(sizeV.x * 1.3, sizeV.z * 1.3 + 0.001),
    new THREE.MeshBasicMaterial({ map: blobTex, transparent: true, depthWrite: false, opacity: 0.55 }));
  blob.rotation.x = -Math.PI / 2;
  blob.position.y = bb2.min.y + 0.0005;
  scene.add(blob);

  renderer.render(scene, cam);
  const url = renderer.domElement.toDataURL('image/png');
  scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); });
  return url;
}

const blobTex = tex(128, 128, (g, w, h) => {
  const gr = g.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
  gr.addColorStop(0, 'rgba(0,0,0,0.55)'); gr.addColorStop(0.6, 'rgba(0,0,0,0.18)'); gr.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = gr; g.fillRect(0, 0, w, h);
});

// ---- export for the Blender/Cycles renderer: same pose and camera as render()
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
export async function exportGLB(build, view = {}) {
  const scene = new THREE.Scene();
  const item = build();
  const holder = new THREE.Group();
  holder.name = 'ITEM';
  holder.add(item);
  holder.rotation.set(view.rx ?? -0.15, view.ry ?? -0.55, view.rz ?? 0);
  scene.add(holder);
  holder.updateMatrixWorld(true);
  const bb = new THREE.Box3().setFromObject(holder);
  holder.position.sub(bb.getCenter(new THREE.Vector3()));
  holder.updateMatrixWorld(true);
  const bb2 = new THREE.Box3().setFromObject(holder);
  const sizeV = bb2.getSize(new THREE.Vector3());
  const cam = new THREE.PerspectiveCamera(26, 1, 0.01, 100);
  cam.name = 'CAM';
  const dir = new THREE.Vector3(0, view.camY ?? 0.32, 1).normalize();
  const radius = sizeV.length() / 2;
  const dist = (radius / Math.sin(THREE.MathUtils.degToRad(13))) * (view.zoom ?? 0.86);
  cam.position.copy(dir.multiplyScalar(dist));
  cam.lookAt(0, 0, 0);
  scene.add(cam);
  scene.userData = { groundY: bb2.min.y, radius, dist };
  const glb = await new GLTFExporter().parseAsync(scene, { binary: true, maxTextureSize: 2048 });
  scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); });
  let s = ''; const u = new Uint8Array(glb);
  for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000));
  return { glb: btoa(s), groundY: bb2.min.y, radius, dist };
}

// Round every corner of a 2D outline. r: radius, or an array of radii per point (0 = keep sharp).
export function fillet(pts, r = 0.03, segs = 5) {
  const out = [];
  const n = pts.length;
  for (let i = 0; i < n; i++) {
    const P = pts[i], A = pts[(i - 1 + n) % n], B = pts[(i + 1) % n];
    const rad = Array.isArray(r) ? r[i] : r;
    if (!rad) { out.push(P); continue; }
    const la = Math.hypot(A[0] - P[0], A[1] - P[1]), lb = Math.hypot(B[0] - P[0], B[1] - P[1]);
    const d = Math.min(rad, la / 2.05, lb / 2.05);
    const p1 = [P[0] + ((A[0] - P[0]) / la) * d, P[1] + ((A[1] - P[1]) / la) * d];
    const p2 = [P[0] + ((B[0] - P[0]) / lb) * d, P[1] + ((B[1] - P[1]) / lb) * d];
    for (let s = 0; s <= segs; s++) {
      const t = s / segs, u = 1 - t;
      out.push([u * u * p1[0] + 2 * u * t * P[0] + t * t * p2[0], u * u * p1[1] + 2 * u * t * P[1] + t * t * p2[1]]);
    }
  }
  return out;
}
// Tag a material for the Cycles renderer's surface detail: stipple, brushed, knurl, cast, fabric, worn.
export function named(m, name) { m.name = name; return m; }
