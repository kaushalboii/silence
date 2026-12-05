// ============================================================================
// Procedural 3D Surfel World: Infinite Islands, Trees, Castaways & Pirate Ships
// ============================================================================
function pushSplat(arr, idx, x, y, z, r, nx, ny, nz, em, cr, cg, cb) {
  const o = idx * 11;
  arr[o] = x; arr[o + 1] = y; arr[o + 2] = z; arr[o + 3] = r;
  arr[o + 4] = nx; arr[o + 5] = ny; arr[o + 6] = nz; arr[o + 7] = em;
  arr[o + 8] = cr; arr[o + 9] = cg; arr[o + 10] = cb;
  return idx + 1;
}

function buildIslandTerrain(seed, biomeIdx) {
  const b = BIOMES[biomeIdx % BIOMES.length];
  const staticBuf = new Float32Array(7000 * 11);
  let n = 0;

  // Terrain surface surfels
  const step = 0.64;
  for (let x = -22; x <= 22; x += step) {
    for (let z = -22; z <= 22; z += step) {
      if (hypot(x, z) > 22.8) continue;
      const y = islandY(x, z, seed, biomeIdx);
      if (y < -0.78) continue;
      const e = 0.45;
      const hx = islandY(x - e, z, seed, biomeIdx) - islandY(x + e, z, seed, biomeIdx);
      const hz = islandY(x, z - e, seed, biomeIdx) - islandY(x, z + e, seed, biomeIdx);
      const nl = hypot(hx, 2 * e, hz) || 1;
      const nx = hx / nl, ny = (2 * e) / nl, nz = hz / nl;

      let col = b.sand;
      if (y > 2.8 || ny < 0.76) col = b.rock;
      else if (y > 0.55) col = b.grass;
      const jit = (vnoise(x * 1.3, z * 1.3, seed) - 0.5) * 0.08;
      n = pushSplat(staticBuf, n, x, y, z, 0.64, nx, ny, nz, 0, clamp(col[0] + jit, 0, 1), clamp(col[1] + jit, 0, 1), clamp(col[2] + jit, 0, 1));
    }
  }

  // Interactive Nodes: Trees, Rocks, Berry Bushes, Ruins/Chests
  rseed(seed * 97 + 13);
  const nodes = [];
  for (let i = 0; i < 42; i++) {
    const ang = rnd() * TAU, dist = rr(2.5, 17.5);
    const x = cos(ang) * dist, z = sin(ang) * dist;
    const y = islandY(x, z, seed, biomeIdx);
    if (y < 0.35) continue;
    if (nodes.some((o) => hypot(o.x - x, o.z - z) < 2.1)) continue;
    const roll = rnd();
    const kind = roll < 0.48 ? 'tree' : roll < 0.72 ? 'rock' : roll < 0.90 ? 'bush' : 'crate';
    nodes.push({ id: i, kind, x, y, z, hp: kind === 'rock' ? 3 : 2, alive: true, seed: floor(rnd() * 999) });
  }

  return { staticBuf, nStatic: n, nodes, biome: b };
}

function emitNodeSplats(buf, idx, node, biome, time) {
  if (!node.alive) return idx;
  const { x, y, z, kind } = node;
  if (kind === 'tree') {
    const h = 2.9 + (node.seed % 3) * 0.45;
    const lean = sin(time * 1.4 + x) * 0.08;
    for (let k = 0; k < 8; k++) {
      const f = k / 7;
      idx = pushSplat(buf, idx, x + f * lean, y + f * h, z, 0.30 - f * 0.05, 0, 0, 0, 0, 0.44, 0.27, 0.14);
    }
    const tx = x + lean, ty = y + h;
    for (let k = 0; k < 14; k++) {
      const a = (k / 14) * TAU + node.seed;
      const r = 0.75 + (k % 2) * 0.48;
      idx = pushSplat(buf, idx, tx + cos(a) * r, ty + (k % 3) * 0.24 - 0.1, z + sin(a) * r, 0.56, 0, 0, 0, 0, biome.leaf[0], biome.leaf[1], biome.leaf[2]);
    }
    idx = pushSplat(buf, idx, tx, ty + 0.48, z, 0.62, 0, 0, 0, 0, biome.leaf[0] * 1.1, biome.leaf[1] * 1.1, biome.leaf[2]);
  } else if (kind === 'rock') {
    for (let k = 0; k < 6; k++) {
      const ox = ((k % 3) - 1) * 0.26, oz = ((k >> 1) - 0.5) * 0.26;
      idx = pushSplat(buf, idx, x + ox, y + 0.22 + (k % 2) * 0.18, z + oz, 0.36, 0, 1, 0, 0, biome.rock[0], biome.rock[1], biome.rock[2]);
    }
  } else if (kind === 'bush') {
    for (let k = 0; k < 5; k++) {
      const a = (k / 5) * TAU;
      idx = pushSplat(buf, idx, x + cos(a) * 0.28, y + 0.28, z + sin(a) * 0.28, 0.30, 0, 0, 0, 0, 0.18, 0.48, 0.22);
    }
    idx = pushSplat(buf, idx, x, y + 0.42, z, 0.16, 0, 0, 0, 0.2, 0.92, 0.22, 0.28);
  } else if (kind === 'crate') {
    // Washed-up supply / treasure crate
    for (let dx = -1; dx <= 1; dx += 2) {
      for (let dz = -1; dz <= 1; dz += 2) {
        idx = pushSplat(buf, idx, x + dx * 0.22, y + 0.28, z + dz * 0.22, 0.28, 0, 1, 0, 0, 0.58, 0.38, 0.18);
      }
    }
    idx = pushSplat(buf, idx, x, y + 0.48, z, 0.22, 0, 1, 0, 0.3, 0.95, 0.76, 0.24);
  }
  return idx;
}

// Articulated 3D Pixel-Art Humanoid (Man, Girl, Crew, Pirates)
function emitHumanSplats(buf, idx, p, time) {
  const { x, y, z, yaw, walk, role, swing } = p;
  const fx = sin(yaw), fz = -cos(yaw), rx = cos(yaw), rz = sin(yaw);
  const leg = sin(walk) * 0.22;
  const col = role === 'girl' ? [0.88, 0.36, 0.46]
            : role === 'crew' ? [0.28, 0.64, 0.78]
            : role === 'pirate' ? [0.76, 0.16, 0.18]
            : role === 'captain' ? [0.58, 0.14, 0.62]
            : [0.88, 0.72, 0.48]; // Rowan (the Man)
  const skin = [0.92, 0.74, 0.60];
  const hair = role === 'girl' ? [0.42, 0.20, 0.12] : role === 'pirate' || role === 'captain' ? [0.12, 0.10, 0.12] : [0.24, 0.16, 0.10];

  // Legs
  idx = pushSplat(buf, idx, x - rx * 0.14 + fx * leg, y + 0.30, z - rz * 0.14 + fz * leg, 0.17, 0, 0, 0, 0, 0.18, 0.22, 0.30);
  idx = pushSplat(buf, idx, x + rx * 0.14 - fx * leg, y + 0.30, z + rz * 0.14 - fz * leg, 0.17, 0, 0, 0, 0, 0.18, 0.22, 0.30);
  // Torso
  idx = pushSplat(buf, idx, x, y + 0.70, z, 0.28, 0, 0, 0, 0, col[0], col[1], col[2]);
  idx = pushSplat(buf, idx, x, y + 0.96, z, 0.25, 0, 0, 0, 0, col[0] * 0.9, col[1] * 0.9, col[2] * 0.9);
  // Head & hair/hat
  idx = pushSplat(buf, idx, x, y + 1.32, z, 0.23, 0, 0, 0, 0, skin[0], skin[1], skin[2]);
  idx = pushSplat(buf, idx, x, y + 1.50, z, 0.24, 0, 0, 0, 0, hair[0], hair[1], hair[2]);
  if (role === 'captain' || (role === 'man' && p.isPirateCaptain)) {
    idx = pushSplat(buf, idx, x, y + 1.66, z, 0.38, 0, 1, 0, 0, 0.14, 0.12, 0.16);
    idx = pushSplat(buf, idx, x + fx * 0.18, y + 1.72, z + fz * 0.18, 0.14, 0, 0, 0, 0.2, 0.94, 0.74, 0.22);
  }
  // Weapon / tool swing
  if (swing > 0 || role === 'pirate' || role === 'captain') {
    const sw = swing > 0 ? sin(swing * PI) * 0.8 : 0.2;
    const wx = x + rx * 0.34 + fx * (0.35 + sw * 0.3), wz = z + rz * 0.34 + fz * (0.35 + sw * 0.3);
    idx = pushSplat(buf, idx, wx, y + 0.95 + sw * 0.2, wz, 0.14, 0, 0, 0, 0.2, 0.85, 0.88, 0.94);
    idx = pushSplat(buf, idx, wx + fx * 0.25, y + 1.02 + sw * 0.2, wz + fz * 0.25, 0.12, 0, 0, 0, 0.2, 0.88, 0.92, 0.98);
  }
  return idx;
}

// 3D Pixel-Art Pirate Ship / Galleon
function emitShipSplats(buf, idx, s, time) {
  const { x, z, yaw, isEnemy, hp, maxHp } = s;
  const bob = sin(time * 2.1 + x * 0.2) * 0.14;
  const fx = sin(yaw), fz = -cos(yaw), rx = cos(yaw), rz = sin(yaw);
  const hullCol = isEnemy ? [0.24, 0.14, 0.14] : [0.46, 0.28, 0.16];
  const sailCol = isEnemy ? [0.18, 0.16, 0.20] : [0.94, 0.90, 0.80];
  const flagCol = isEnemy ? [0.90, 0.18, 0.20] : [0.96, 0.75, 0.22];

  // Hull keel & gunwales
  for (let l = -3.0; l <= 3.2; l += 0.65) {
    const w = (1.0 - pow(abs(l) / 3.8, 1.8)) * 1.55;
    for (let side = -1; side <= 1; side += 0.5) {
      const px = x + fx * l + rx * side * w;
      const pz = z + fz * l + rz * side * w;
      const py = bob + 0.35 + abs(side) * 0.38;
      idx = pushSplat(buf, idx, px, py, pz, 0.45, 0, 1, 0, 0, hullCol[0], hullCol[1], hullCol[2]);
    }
  }
  // Masts & billowing pixel sails
  for (const mOff of [-0.9, 1.4]) {
    const mx = x + fx * mOff, mz = z + fz * mOff;
    for (let my = 0.8; my <= 4.4; my += 0.6) {
      idx = pushSplat(buf, idx, mx, bob + my, mz, 0.20, 0, 0, 0, 0, 0.36, 0.22, 0.12);
    }
    for (let sy = 1.8; sy <= 3.8; sy += 0.55) {
      for (let sw = -1.2; sw <= 1.2; sw += 0.55) {
        const billow = 0.35 * cos((sw / 1.4) * 1.2);
        idx = pushSplat(buf, idx, mx + rx * sw + fx * billow, bob + sy, mz + rz * sw + fz * billow, 0.42, fx, 0, fz, 0, sailCol[0], sailCol[1], sailCol[2]);
      }
    }
  }
  // Top flag & skull/emblem glow
  idx = pushSplat(buf, idx, x + fx * 1.4, bob + 4.8, z + fz * 1.4, 0.34, 0, 0, 0, 0.5, flagCol[0], flagCol[1], flagCol[2]);
  if (hp < maxHp) {
    idx = pushSplat(buf, idx, x, bob + 1.8, z, 0.55, 0, 0, 0, 0.9, 0.95, 0.42, 0.12);
  }
  return idx;
}

function emitStructSplats(buf, idx, st, time) {
  const { kind, x, y, z } = st;
  if (kind === 'fire' || kind === 'pyre') {
    const scale = kind === 'pyre' ? 1.5 : 1.0;
    for (let k = 0; k < 4; k++) {
      const a = (k / 4) * TAU;
      idx = pushSplat(buf, idx, x + cos(a) * 0.32 * scale, y + 0.14, z + sin(a) * 0.32 * scale, 0.24 * scale, 0, 1, 0, 0, 0.36, 0.24, 0.16);
    }
    for (let k = 0; k < 5; k++) {
      const lift = ((time * 2.2 + k * 0.22) % 1.0) * 1.1 * scale;
      idx = pushSplat(buf, idx, x + sin(time * 5 + k) * 0.12, y + 0.24 + lift, z + cos(time * 4 + k) * 0.12, (0.34 - lift * 0.2) * scale, 0, 0, 0, 1.0, 1.0, 0.55 - lift * 0.25, 0.12);
    }
  } else if (kind === 'hut') {
    for (let dx = -1; dx <= 1; dx += 0.65) {
      for (let dz = -1; dz <= 1; dz += 0.65) {
        if (abs(dx) < 0.5 && abs(dz) < 0.5) continue;
        idx = pushSplat(buf, idx, x + dx, y + 0.6, z + dz, 0.45, 0, 0, 0, 0, 0.52, 0.34, 0.20);
        idx = pushSplat(buf, idx, x + dx * 0.85, y + 1.35, z + dz * 0.85, 0.50, 0, 1, 0, 0, 0.78, 0.62, 0.32);
      }
    }
    idx = pushSplat(buf, idx, x, y + 1.85, z, 0.65, 0, 1, 0, 0, 0.82, 0.68, 0.36);
  } else if (kind === 'tower') {
    for (let ty = 0.4; ty <= 3.6; ty += 0.65) {
      idx = pushSplat(buf, idx, x - 0.35, y + ty, z - 0.35, 0.34, 0, 0, 0, 0, 0.48, 0.30, 0.18);
      idx = pushSplat(buf, idx, x + 0.35, y + ty, z + 0.35, 0.34, 0, 0, 0, 0, 0.48, 0.30, 0.18);
    }
    idx = pushSplat(buf, idx, x, y + 4.0, z, 0.55, 0, 0, 0, 1.0, 1.0, 0.72, 0.22);
  }
  return idx;
}
