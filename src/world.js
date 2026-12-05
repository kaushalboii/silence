// ============================================================================
// HD-2D 3D Pixel World: 3D Foliage/Props, Carved Sanctuary Stairs Surface,
// Coastline Ocean Safety Collisions & Harbor Pier
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { patchPBR, createWaterfallMat, createPixelTileTex } from './materials.js';
import { getPropTexture } from './sprites.js';

const { sin, cos, min, max, abs, floor, PI, atan2, hypot } = Math;

export const REGIONS = [
  { name: 'Oakhaven Sanctuary', sand: 0xe3ca8d, grass: 0x3b7838, rock: 0x5c666e, leaf: 0x245e2b, water: 0x157485, leafTex: 'leaf_oak' },
  { name: 'Ashen Crown',        sand: 0x635752, grass: 0x704330, rock: 0x2f2b30, leaf: 0x693422, water: 0x224659, leafTex: 'leaf_ash' },
  { name: 'Greenveil',          sand: 0xd4bd84, grass: 0x216337, rock: 0x46574e, leaf: 0x144024, water: 0x136962, leafTex: 'leaf_oak' },
  { name: 'Shiverreach',        sand: 0xc2d5e8, grass: 0x82a3bf, rock: 0x425369, leaf: 0x477396, water: 0x184875, leafTex: 'leaf_frost' },
  { name: 'Drowned Expanse',    sand: 0x68798a, grass: 0x235963, rock: 0x2a3647, leaf: 0x1a6864, water: 0x0b394d, leafTex: 'leaf_dusk' },
];

const hash = (x, z, s) => {
  let h = (Math.imul(x | 0, 374761393) + Math.imul(z | 0, 668265263) + Math.imul(s | 0, 1442695041)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};
const noise2 = (x, z, s = 1) => {
  const ix = floor(x), iz = floor(z);
  let fx = x - ix, fz = z - iz;
  fx = fx * fx * (3 - 2 * fx); fz = fz * fz * (3 - 2 * fz);
  const mix = (a, b, t) => a + (b - a) * t;
  return mix(mix(hash(ix, iz, s), hash(ix + 1, iz, s), fx), mix(hash(ix, iz + 1, s), hash(ix + 1, iz + 1, s), fx), fz);
};
const fbm = (x, z, s = 1) => {
  let a = 0.5, sum = 0, norm = 0;
  for (let i = 0; i < 4; i++) { sum += a * noise2(x, z, s + i * 19); norm += a; x *= 1.8; z *= 1.8; a *= 0.5; }
  return sum / norm;
};
const sstep = (a, b, x) => { const t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

export function islandHeight(x, z, seed = 1) {
  const r = hypot(x, z);
  const ang = atan2(z, x);
  const coast = (fbm(cos(ang) * 1.5 + seed, sin(ang) * 1.5, seed) - 0.5) * 8.0;
  const maxR = 30.0 + coast;
  const mask = 1.0 - sstep(maxR - 7.5, maxR + 2.5, r);
  const hills = fbm(x * 0.055 + seed * 2.1, z * 0.055 - seed * 1.7, seed) * 4.8;
  const templeMound = Math.exp(-((x * x) / 96 + ((z + 17) * (z + 17)) / 56)) * 4.8;
  const lagoonDip = -Math.exp(-(((x - 11) ** 2 + (z + 10) ** 2) / 28)) * 1.5;
  return -1.4 + mask * (1.7 + hills * 0.72 + templeMound) + lagoonDip;
}

// Surface height matching solid Sanctuary Terraces, Stone Stairs & Harbor Pier
export function surfaceHeight(x, z, seed = 1) {
  let h = islandHeight(x, z, seed);
  const baseY = islandHeight(0, -17, seed) - 0.5;
  // Solid Temple Terraces
  if (abs(x) <= 7.0 && z <= -12.0 && z >= -22.0) h = max(h, baseY + 2.25);
  if (abs(x) <= 5.25 && z <= -13.6 && z >= -21.2) h = max(h, baseY + 4.50);
  if (abs(x) <= 3.7 && z <= -15.1 && z >= -20.5) h = max(h, baseY + 6.00);
  // Solid Processional Stone Stairs (x in [-2.0, 2.0], z in [-16.9, -10.4])
  if (abs(x) <= 2.0 && z <= -10.4 && z >= -16.9) {
    const progress = min(1, max(0, (-10.4 - z) / 6.3));
    h = max(h, baseY + progress * 5.75 + 0.25);
  }
  // Walkable Harbor Pier Planks extending from (16, 22) toward cove water (localRot = -0.62)
  const dx = x - 16.0, dz = z - 22.0;
  const c = cos(0.62), s = sin(0.62);
  const lx = dx * c - dz * s, lz = dx * s + dz * c;
  if (abs(lx) <= 1.55 && lz >= -1.2 && lz <= 10.6) {
    h = max(h, 0.92);
  }
  return h;
}

// Ship Collision Check: true ONLY when full ship hull footprint is in open ocean
export function isOceanSafe(x, z, seed = 1, pad = 3.6) {
  const pts = [[0, 0], [pad, 0], [-pad, 0], [0, pad], [0, -pad]];
  for (const [ox, oz] of pts) {
    const px = x + ox, pz = z + oz;
    if (hypot(px, pz) < 30.5) return false;
    if (islandHeight(px, pz, seed) > -0.62) return false;
  }
  return true;
}

export function findHarborWater(seed = 1) {
  const dirX = 0.58, dirZ = 0.81;
  for (let d = 34; d <= 56; d += 1.5) {
    const wx = dirX * d, wz = dirZ * d;
    if (isOceanSafe(wx, wz, seed, 4.2)) return { x: wx, z: wz };
  }
  return { x: 24, z: 34 };
}

export function buildGalleonMesh(isEnemy = false) {
  const g = new THREE.Group();
  const woodMat = patchPBR(new THREE.MeshStandardMaterial({
    map: createPixelTileTex('wood', 2, 2),
    color: isEnemy ? 0x452424 : 0x8a5836,
    roughness: 0.85,
  }), { scale: 1.5 });
  const trimMat = new THREE.MeshStandardMaterial({ color: isEnemy ? 0xc1121f : 0xf4b942, roughness: 0.5 });
  const sailMat = patchPBR(new THREE.MeshStandardMaterial({
    map: createPixelTileTex('sail', 2, 2),
    color: isEnemy ? 0x262630 : 0xfaf3df,
    roughness: 0.9,
    side: THREE.DoubleSide,
  }), { scale: 1.2 });

  const hull = new THREE.Mesh(new THREE.BoxGeometry(3.4, 1.7, 9.2), woodMat);
  hull.position.y = 0.75; hull.castShadow = true; hull.receiveShadow = true; g.add(hull);
  const bow = new THREE.Mesh(new THREE.ConeGeometry(1.7, 3.2, 4), woodMat);
  bow.rotation.x = -PI / 2; bow.rotation.z = PI / 4; bow.position.set(0, 0.85, -5.6); g.add(bow);
  const stern = new THREE.Mesh(new THREE.BoxGeometry(3.3, 1.5, 2.4), woodMat);
  stern.position.set(0, 1.85, 3.4); stern.castShadow = true; g.add(stern);
  const bowsprit = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.18, 4.4), woodMat);
  bowsprit.rotation.x = -0.3; bowsprit.position.set(0, 1.9, -6.8); g.add(bowsprit);

  for (const mz of [-1.4, 1.8]) {
    const mast = new THREE.Mesh(new THREE.BoxGeometry(0.24, 8.6, 0.24), woodMat);
    mast.position.set(0, 5.1, mz); mast.castShadow = true; g.add(mast);
    const sail = new THREE.Mesh(new THREE.PlaneGeometry(4.4, 4.0, 4, 4), sailMat);
    const pos = sail.geometry.attributes.position;
    for (let i = 0; i < pos.count; i++) pos.setZ(i, -0.55 * cos((pos.getX(i) / 2.3) * 1.1));
    sail.geometry.computeVertexNormals();
    sail.position.set(0, 5.3, mz - 0.25); sail.castShadow = true; g.add(sail);
  }
  const flag = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.95, 1.7), trimMat);
  flag.position.set(0, 9.3, -0.7); g.add(flag);
  return g;
}

export function buildIslandScene(scene, seed, regionIdx) {
  const root = new THREE.Group();
  const reg = REGIONS[regionIdx % REGIONS.length];

  // 1. Pixel-Tiled Procedural Island Terrain
  const geo = new THREE.PlaneGeometry(82, 82, 96, 96);
  geo.rotateX(-PI / 2);
  const pos = geo.attributes.position;
  const cols = new Float32Array(pos.count * 3);
  const cSand = new THREE.Color(reg.sand), cGrass = new THREE.Color(reg.grass), cRock = new THREE.Color(reg.rock), tmp = new THREE.Color();

  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i), z = pos.getZ(i);
    const y = islandHeight(x, z, seed);
    pos.setY(i, y);
    if (y < 0.72) tmp.copy(cSand);
    else if (y > 4.2) tmp.copy(cRock);
    else tmp.copy(cGrass).lerp(cRock, max(0, (y - 2.6) / 2.1));
    cols[i * 3] = tmp.r; cols[i * 3 + 1] = tmp.g; cols[i * 3 + 2] = tmp.b;
  }
  geo.setAttribute('color', new THREE.BufferAttribute(cols, 3));
  geo.computeVertexNormals();
  const terrainMat = patchPBR(new THREE.MeshStandardMaterial({
    map: createPixelTileTex('terrain', 34, 34),
    vertexColors: true,
    roughness: 0.94,
  }), { scale: 0.4 });
  const terrainMesh = new THREE.Mesh(geo, terrainMat);
  terrainMesh.receiveShadow = true;
  root.add(terrainMesh);

  // 2. Distant Stepped Pixel Mountains
  const distMat = patchPBR(new THREE.MeshStandardMaterial({
    map: createPixelTileTex('stone', 4, 4),
    color: reg.leaf,
    roughness: 0.95,
  }), { scale: 0.14, moss: 0.45 });
  for (let i = 0; i < 14; i++) {
    const a = -PI * 0.95 + (i / 13) * PI * 1.1;
    const dist = 76 + (i % 3) * 14;
    const h = 16 + (i % 4) * 6;
    const mtn = new THREE.Mesh(new THREE.ConeGeometry(24 + (i % 3) * 5, h, 6), distMat);
    mtn.position.set(cos(a) * dist, h * 0.36 - 1.5, sin(a) * dist - 14);
    mtn.rotation.y = i * 0.7;
    root.add(mtn);
  }

  // 3. Pixel-Wave Ocean & Animated Cascading Pixel Waterfall
  const waterTex = createPixelTileTex('water', 90, 90);
  const waterMat = new THREE.MeshStandardMaterial({
    map: waterTex,
    color: reg.water,
    roughness: 0.32,
    metalness: 0.15,
    transparent: true,
    opacity: 0.90,
  });
  const waterGeo = new THREE.PlaneGeometry(380, 380, 32, 32);
  waterGeo.rotateX(-PI / 2);
  const water = new THREE.Mesh(waterGeo, waterMat);
  water.receiveShadow = true;
  root.add(water);

  const fallMat = createWaterfallMat();
  const fall1 = new THREE.Mesh(new THREE.PlaneGeometry(3.2, 5.2, 4, 8), fallMat);
  fall1.position.set(10.5, 3.8, -14.2); fall1.rotation.y = -0.35; fall1.rotation.x = 0.14;
  root.add(fall1);
  const fall2 = new THREE.Mesh(new THREE.PlaneGeometry(3.8, 3.2, 4, 6), fallMat);
  fall2.position.set(10.8, 1.3, -12.3); fall2.rotation.y = -0.35; fall2.rotation.x = 0.18;
  root.add(fall2);

  // 4. Carved Pixel-Brick Masonry Sanctuary & Silent Reliquary
  const stoneTex = createPixelTileTex('stone', 1, 1);
  const stoneMat = patchPBR(new THREE.MeshStandardMaterial({ map: stoneTex, color: 0xaab3a5, roughness: 0.88 }), { scale: 1.4, moss: 0.42 });
  const trimStone = patchPBR(new THREE.MeshStandardMaterial({ map: stoneTex, color: 0xd1c5aa, roughness: 0.82 }), { scale: 1.8, moss: 0.25 });
  const temple = new THREE.Group();
  temple.position.set(0, islandHeight(0, -17, seed) - 0.5, -17);
  // Deep foundation plinth anchoring the stone sanctuary solidly into the hill slope
  const plinth = new THREE.Mesh(new THREE.BoxGeometry(14.2, 3.2, 10.2), stoneMat);
  plinth.position.set(0, -1.6, 0);
  plinth.castShadow = true; plinth.receiveShadow = true;
  temple.add(plinth);

  const blocks = [];
  const dummy = new THREE.Object3D();
  const addTerrace = (cx, cy, cz, w, d, rows) => {
    const h = rows * 0.75;
    // Solid carved stone core + floor deck so characters NEVER float in empty air
    const core = new THREE.Mesh(new THREE.BoxGeometry(w - 0.25, h, d - 0.25), stoneMat);
    core.position.set(cx, cy + h * 0.5, cz);
    core.castShadow = true; core.receiveShadow = true;
    temple.add(core);

    for (let r = 0; r < rows; r++) {
      const y = cy + r * 0.75 + 0.375;
      const nX = max(2, floor(w / 1.55));
      for (let i = 0; i < nX; i++) {
        const bx = cx - w * 0.5 + (i + 0.5) * (w / nX);
        for (const bz of [cz - d * 0.5, cz + d * 0.5]) {
          dummy.position.set(bx, y, bz);
          dummy.rotation.set(0, 0, 0);
          dummy.scale.set((w / nX) * 0.96, 0.72, 0.95);
          dummy.updateMatrix();
          blocks.push(dummy.matrix.clone());
        }
      }
      const nZ = max(2, floor(d / 1.55));
      for (let i = 0; i < nZ; i++) {
        const bz = cz - d * 0.5 + (i + 0.5) * (d / nZ);
        for (const bx of [cx - w * 0.5, cx + w * 0.5]) {
          dummy.position.set(bx, y, bz);
          dummy.rotation.set(0, 0, 0);
          dummy.scale.set(0.95, 0.72, (d / nZ) * 0.96);
          dummy.updateMatrix();
          blocks.push(dummy.matrix.clone());
        }
      }
    }
  };
  addTerrace(0, 0, 0, 14, 10, 3);
  addTerrace(0, 2.25, -0.4, 10.5, 7.6, 3);
  addTerrace(0, 4.5, -0.8, 7.4, 5.4, 2);

  const stoneInst = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), stoneMat, blocks.length);
  blocks.forEach((m, i) => stoneInst.setMatrixAt(i, m));
  stoneInst.castShadow = true; stoneInst.receiveShadow = true;
  temple.add(stoneInst);

  for (let s = 0; s < 12; s++) {
    const step = new THREE.Mesh(new THREE.BoxGeometry(3.8, 0.50, 0.95), trimStone);
    step.position.set(0, s * 0.50 + 0.25, 6.2 - s * 0.56);
    step.castShadow = true; step.receiveShadow = true;
    temple.add(step);
  }
  for (const sx of [-2.4, -1.3, 1.3, 2.4]) {
    const col = new THREE.Mesh(new THREE.BoxGeometry(0.75, 4.0, 0.75), trimStone);
    col.position.set(sx, 8.0, 1.0); col.castShadow = true; temple.add(col);
  }
  const lintel = new THREE.Mesh(new THREE.BoxGeometry(6.4, 1.1, 1.4), trimStone);
  lintel.position.set(0, 10.2, 1.0); lintel.castShadow = true; temple.add(lintel);
  const crest = new THREE.Mesh(new THREE.TorusGeometry(1.1, 0.24, 6, 12), stoneMat);
  crest.position.set(0, 11.8, 1.0); crest.castShadow = true; temple.add(crest);

  const relCrystal = new THREE.Mesh(
    new THREE.OctahedronGeometry(0.75, 0),
    new THREE.MeshStandardMaterial({ color: 0x48cae4, emissive: 0x00b4d8, emissiveIntensity: 1.8, roughness: 0.2 })
  );
  relCrystal.position.set(0, 7.7, 0.2);
  temple.add(relCrystal);
  root.add(temple);

  // 5. Shipwreck of The Astrolabe & Shoreline Harbor Pier (extends into cove water!)
  const woodMat = patchPBR(new THREE.MeshStandardMaterial({ map: createPixelTileTex('wood', 2, 2), color: 0x8a5836, roughness: 0.9 }), { scale: 1.6, moss: 0.22 });
  const wreck = new THREE.Group();
  wreck.position.set(-15.5, 0.2, 15.5); wreck.rotation.set(0.18, 0.65, -0.26);
  const wHull = new THREE.Mesh(new THREE.BoxGeometry(3.0, 1.5, 7.6), woodMat); wHull.castShadow = true; wreck.add(wHull);
  const wMast = new THREE.Mesh(new THREE.BoxGeometry(0.24, 5.6, 0.24), woodMat); wMast.position.set(0, 2.3, 0.4); wMast.rotation.z = 0.24; wreck.add(wMast);
  root.add(wreck);

  const pier = new THREE.Group();
  pier.position.set(16.0, 0.35, 22.0);
  pier.rotation.y = -0.62;
  for (let k = 0; k < 5; k++) {
    const deck = new THREE.Mesh(new THREE.BoxGeometry(2.8, 0.3, 2.2), woodMat);
    deck.position.set(0, 0.45, k * 2.3); deck.castShadow = true; deck.receiveShadow = true; pier.add(deck);
    for (const pxOff of [-1.2, 1.2]) {
      const post = new THREE.Mesh(new THREE.BoxGeometry(0.28, 1.6, 0.28), woodMat);
      post.position.set(pxOff, -0.35, k * 2.3); pier.add(post);
    }
  }
  root.add(pier);

  const ringY = islandHeight(0, 7, seed);
  for (let k = 0; k < 8; k++) {
    const a = (k / 8) * PI * 2;
    const st = new THREE.Mesh(new THREE.BoxGeometry(0.45, 0.32, 0.45), stoneMat);
    st.position.set(cos(a) * 0.95, ringY + 0.14, 7 + sin(a) * 0.95);
    st.rotation.y = a;
    root.add(st);
  }

  // 6. True 3D Pixel-Textured Trees, Berry Bushes, Driftwood & Boulders (Non-Flat!)
  const nodes = [];
  const leafTex = getPropTexture(reg.leafTex || 'leaf_oak');
  const rockTex = getPropTexture('rock');
  const leafMat3D = new THREE.MeshLambertMaterial({ map: leafTex, emissive: new THREE.Color(0x406040), emissiveMap: leafTex, emissiveIntensity: 0.35 });
  const trunkMat3D = new THREE.MeshLambertMaterial({ map: createPixelTileTex('wood', 1, 2), color: 0x7d4c2c, emissive: 0x3b2212, emissiveIntensity: 0.25 });
  const rockMat3D = new THREE.MeshLambertMaterial({ map: rockTex, emissive: 0x454f57, emissiveMap: rockTex, emissiveIntensity: 0.32 });
  const berryMat3D = new THREE.MeshBasicMaterial({ color: 0xe63946 });

  for (let i = 0; i < 48; i++) {
    const a = hash(i, 1, seed) * PI * 2;
    const dist = 4.5 + hash(i, 2, seed) * 20.5;
    const x = cos(a) * dist, z = sin(a) * dist;
    if (
      hypot(x, z + 17) < 8.4 ||
      hypot(x - 10.5, z + 10.5) < 5.4 ||
      hypot(x, z - 7) < 4.2 ||
      hypot(x + 2, z - 15) < 6.5 ||
      (abs(x + 1.5) < 6.5 && z > 10)
    ) continue;
    const y = islandHeight(x, z, seed);
    if (y < 0.45) continue;

    const roll = hash(i, 3, seed);
    const kind = i < 3 ? 'stone' : roll < 0.38 ? 'tree' : roll < 0.60 ? 'wood' : roll < 0.86 ? 'stone' : 'berry';
    const meshGroup = new THREE.Group();
    meshGroup.position.set(x, y, z);

    if (kind === 'tree') {
      const h = 2.6 + hash(i, 4, seed) * 1.1;
      const trunk = new THREE.Mesh(new THREE.BoxGeometry(0.54, h, 0.54), trunkMat3D);
      trunk.position.y = h * 0.5;
      trunk.castShadow = true; trunk.receiveShadow = true;
      meshGroup.add(trunk);
      // 3-tier crisp 3D voxel leaf crown
      const c1 = new THREE.Mesh(new THREE.BoxGeometry(2.6, 1.35, 2.4), leafMat3D);
      c1.position.y = h + 0.55; c1.castShadow = true; c1.receiveShadow = true; meshGroup.add(c1);
      const c2 = new THREE.Mesh(new THREE.BoxGeometry(2.1, 1.1, 2.0), leafMat3D);
      c2.position.set(0.2, h + 1.25, -0.15); c2.castShadow = true; meshGroup.add(c2);
      const c3 = new THREE.Mesh(new THREE.BoxGeometry(1.3, 0.75, 1.3), leafMat3D);
      c3.position.set(-0.1, h + 1.9, 0.1); c3.castShadow = true; meshGroup.add(c3);
    } else if (kind === 'wood') {
      const log = new THREE.Mesh(new THREE.BoxGeometry(1.85, 0.44, 0.48), trunkMat3D);
      log.position.y = 0.22; log.rotation.y = hash(i, 5, seed) * PI; log.castShadow = true;
      meshGroup.add(log);
      const stub = new THREE.Mesh(new THREE.BoxGeometry(0.45, 0.22, 0.35), leafMat3D);
      stub.position.set(0.2, 0.48, 0); log.add(stub);
    } else if (kind === 'stone') {
      const b1 = new THREE.Mesh(new THREE.BoxGeometry(1.15, 0.78, 1.05), rockMat3D);
      b1.position.y = 0.38; b1.rotation.y = hash(i, 6, seed) * PI; b1.castShadow = true; b1.receiveShadow = true;
      meshGroup.add(b1);
      const b2 = new THREE.Mesh(new THREE.BoxGeometry(0.68, 0.52, 0.65), rockMat3D);
      b2.position.set(0.32, 0.62, 0.18); b2.castShadow = true;
      meshGroup.add(b2);
    } else {
      const bush = new THREE.Mesh(new THREE.BoxGeometry(1.18, 0.86, 1.18), leafMat3D);
      bush.position.y = 0.43; bush.castShadow = true; bush.receiveShadow = true;
      meshGroup.add(bush);
      const bushTop = new THREE.Mesh(new THREE.BoxGeometry(0.82, 0.35, 0.82), leafMat3D);
      bushTop.position.y = 0.92; meshGroup.add(bushTop);
      for (const [bx, by, bz] of [[0.58, 0.55, 0.2], [-0.58, 0.48, -0.22], [0.18, 0.58, 0.58], [-0.22, 0.52, -0.58], [0.15, 0.98, 0.15]]) {
        const ber = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.18, 0.18), berryMat3D);
        ber.position.set(bx, by, bz); meshGroup.add(ber);
      }
    }
    root.add(meshGroup);
    nodes.push({ id: i, kind, x, y, z, hp: kind === 'tree' ? 2 : 1, maxHp: kind === 'tree' ? 2 : 1, alive: true, respawnT: 0, group: meshGroup });
  }

  // 7. Golden Pixel-Beacon Beam
  const beaconGroup = new THREE.Group();
  const beamMat = new THREE.MeshBasicMaterial({ color: 0xf4b942, transparent: true, opacity: 0.36, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide });
  const beam = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.45, 22, 6, 1, true), beamMat);
  beam.position.y = 11; beaconGroup.add(beam);
  const halo = new THREE.Mesh(new THREE.RingGeometry(0.8, 1.25, 8), new THREE.MeshBasicMaterial({ color: 0xffd166, side: THREE.DoubleSide, transparent: true, opacity: 0.85 }));
  halo.rotation.x = -PI / 2; halo.position.y = 0.16; beaconGroup.add(halo);
  root.add(beaconGroup);

  scene.add(root);

  return {
    root, water, waterTex, relCrystal, beaconGroup, nodes, reg,
    templePos: { x: 0, y: surfaceHeight(0, -15.6, seed), z: -15.6 },
    lagoonPos: { x: 8.5, y: islandHeight(8.5, -9, seed), z: -9 },
    ringPos: { x: 0, y: ringY, z: 7 },
    pierPos: { x: 16.0, y: surfaceHeight(16.0, 22.0, seed), z: 22.0 },
    wreckPos: { x: -13.5, y: islandHeight(-13.5, 13.5, seed), z: 13.5 },
    updateBillboards(_camYaw, t) {
      waterTex.offset.set(t * 0.04, t * 0.025);
    },
    dispose() { scene.remove(root); },
  };
}
