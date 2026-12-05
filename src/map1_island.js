// ============================================================================
// MAP 1: TIDEBOUND — 16-Bit Pixel Art Archipelago, Sanctuary & Pirate Sailing
// Pre-baked organic coastline island tiles + Y-sorted Painter sprites + 24H light
// ============================================================================
import {
  drawHuman, drawMonster, drawNodeProp, drawSanctuary,
  drawWaterfall, drawWreck, drawPier, drawStructProp, drawGalleon,
} from './px_art.js';
import { rgbCss } from './env24h.js';

const { sin, cos, abs, floor, max, min, hypot, PI } = Math;

export const REGIONS = [
  { name: 'Oakhaven Sanctuary', sand: '#e3c888', sandDk: '#c9aa65', grass: '#3b7d3b', grassHi: '#4e9c46', grassDk: '#2b5e31', water: '#136e82', foam: '#bae6fd', tree: 'oak' },
  { name: 'Ashen Crown',        sand: '#6b5b56', sandDk: '#4f423e', grass: '#704431', grassHi: '#8f593f', grassDk: '#4f2d21', water: '#1e4254', foam: '#cbd5e1', tree: 'ash' },
  { name: 'Greenveil',          sand: '#d4bd82', sandDk: '#b39a62', grass: '#1f6338', grassHi: '#2f8249', grassDk: '#134227', water: '#11635c', foam: '#a7f3d0', tree: 'oak' },
  { name: 'Shiverreach',        sand: '#c2d5e8', sandDk: '#98b2cc', grass: '#81a4bf', grassHi: '#a4c4de', grassDk: '#5f7e99', water: '#15436b', foam: '#e0f2fe', tree: 'frost' },
  { name: 'Drowned Expanse',    sand: '#647687', sandDk: '#465463', grass: '#21545e', grassHi: '#2f737d', grassDk: '#143840', water: '#093447', foam: '#99f6e4', tree: 'dusk' },
];

const BAYER4 = [
  [0, 8, 2, 10],
  [12, 4, 14, 6],
  [3, 11, 1, 9],
  [15, 7, 13, 5],
];

const hash = (x, z, s) => {
  let h = (Math.imul(x | 0, 374761393) + Math.imul(z | 0, 668265263) + Math.imul(s | 0, 1442695041)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};

export function islandRadiusAt(x, z, seed = 1) {
  const a = Math.atan2(z, x);
  const wobble = sin(a * 3 + seed * 1.3) * 18 + cos(a * 5 - seed * 0.7) * 10 + sin(a * 2 + 0.5) * 14;
  return 240 + wobble;
}

export function isLand(x, z, seed = 1) {
  return hypot(x, z) < islandRadiusAt(x, z, seed) - 8;
}

export function isOnPier(x, z) {
  return x >= 132 && x <= 186 && z >= 134 && z <= 164;
}

export function isWalkable(x, z, seed = 1) {
  return isLand(x, z, seed) || isOnPier(x, z);
}

export function isOceanSafe(x, z, seed = 1, pad = 22) {
  const r = hypot(x, z);
  const maxR = islandRadiusAt(x, z, seed);
  return r > maxR + pad;
}

export function findHarborWater(seed = 1) {
  const dirX = 0.68, dirZ = 0.73;
  for (let d = 260; d <= 380; d += 12) {
    const wx = dirX * d, wz = dirZ * d;
    if (isOceanSafe(wx, wz, seed, 24)) return { x: wx, z: wz };
  }
  return { x: 220, z: 235 };
}

export function buildIslandWorld(seed = 1, regionIdx = 0) {
  const reg = REGIONS[regionIdx % REGIONS.length];

  // Bake crisp 680x680 offscreen pixel island map centered at (340, 340) -> world [-340, 340]
  const SIZE = 680, HALF = 340;
  const mapCanvas = document.createElement('canvas');
  mapCanvas.width = SIZE; mapCanvas.height = SIZE;
  const mctx = mapCanvas.getContext('2d');
  mctx.imageSmoothingEnabled = false;

  // Transparent water base; only draw layered sandy beach & grass contours in 2x2 crisp pixel tiles
  const px = 2;
  for (let py = 0; py < SIZE; py += px) {
    for (let pxX = 0; pxX < SIZE; pxX += px) {
      const wx = pxX - HALF, wz = py - HALF;
      const r = hypot(wx, wz);
      const maxR = islandRadiusAt(wx, wz, seed);
      if (r > maxR) continue;

      const edgeDist = maxR - r;
      const b = BAYER4[(py >> 1) & 3][(pxX >> 1) & 3] / 16.0;
      let col;
      if (edgeDist < 6) col = '#e8dec1';
      else if (edgeDist < 28 + b * 6) col = edgeDist < 16 ? reg.sand : (b > 0.55 ? reg.sandDk : reg.sand);
      else {
        // Organic grass & sanctuary mossy stone trail
        const onTrail = (abs(wx) < 12 + b * 4 && wz >= -120 && wz <= 36) || (hypot(wx - 70, wz - 85) < 12);
        if (onTrail && edgeDist > 34) {
          col = b > 0.45 ? '#9c937c' : '#857d68';
        } else {
          const n = sin(wx * 0.05 + seed) * cos(wz * 0.05 - seed);
          col = n + (b - 0.5) * 0.45 > 0.25 ? reg.grassHi : n + (b - 0.5) * 0.45 < -0.22 ? reg.grassDk : reg.grass;
          // Scattered pixel wildflowers & clover
          if (hash(pxX >> 1, py >> 1, seed + 5) > 0.992) col = '#fef08a';
        }
      }
      mctx.fillStyle = col;
      mctx.fillRect(pxX, py, px, px);
    }
  }

  // Generate organic trees, bushes, boulders & driftwood
  const nodes = [];
  for (let i = 0; i < 64; i++) {
    const a = hash(i, 1, seed) * PI * 2;
    const dist = 42 + hash(i, 2, seed) * 168;
    const x = cos(a) * dist, z = sin(a) * dist;
    if (!isLand(x, z, seed)) continue;
    // Keep camp ring, Sanctuary, Waterfall, Wreck, Pier & spawn corridor open
    if (
      hypot(x, z + 135) < 62 ||
      hypot(x - 118, z + 76) < 46 ||
      hypot(x, z - 32) < 34 ||
      hypot(x + 135, z - 118) < 42 ||
      hypot(x - 145, z - 148) < 46 ||
      hypot(x + 18, z - 74) < 36
    ) continue;

    const roll = hash(i, 3, seed);
    const kind = i < 5 ? 'stone' : roll < 0.40 ? 'tree' : roll < 0.62 ? 'wood' : roll < 0.85 ? 'stone' : 'berry';
    nodes.push({ id: i, kind, treeKind: reg.tree, x, y: z, z, hp: kind === 'tree' ? 2 : 1, maxHp: kind === 'tree' ? 2 : 1, alive: true, respawnT: 0 });
  }

  return {
    reg, seed, mapCanvas, HALF, nodes,
    templePos: { x: 0, z: -135 },
    lagoonPos: { x: 118, z: -76 },
    ringPos:   { x: 0, z: 32 },
    pierPos:   { x: 145, z: 148 },
    wreckPos:  { x: -135, z: 118 },
  };
}

export function renderMap1(ctx, W, H, g, env, q, t) {
  const world = g.world;
  const reg = world.reg;
  const camX = g.mode === 'sea' ? g.ship.x : g.player.x;
  const camZ = g.mode === 'sea' ? g.ship.z : g.player.z;
  const ox = Math.round(W * 0.5 - camX);
  const oy = Math.round(H * 0.5 - camZ);

  // 1. Animated Deep Ocean Backdrop + Sparkling Pixel Wave Crests
  ctx.fillStyle = reg.water;
  ctx.fillRect(0, 0, W, H);
  const waveShift = floor(t * 14);
  ctx.fillStyle = 'rgba(255,255,255,0.16)';
  for (let wy = -24; wy < H + 24; wy += 22) {
    for (let wx = -24; wx < W + 24; wx += 32) {
      const sx = ((wx + ox + waveShift + ((wy * 7) % 19)) % (W + 32) + W + 32) % (W + 32) - 16;
      const sy = ((wy + oy) % (H + 24) + H + 24) % (H + 24) - 12;
      ctx.fillRect(sx, sy, 6, 1);
      ctx.fillRect(sx + 10, sy + 7, 4, 1);
    }
  }

  // Animated frothy surf ring around island beach edge
  const surfPulse = floor(sin(t * 2.4) * 3);
  ctx.strokeStyle = reg.foam;
  ctx.lineWidth = 3;
  ctx.beginPath();
  for (let a = 0; a <= PI * 2 + 0.1; a += 0.12) {
    const r = islandRadiusAt(cos(a) * 100, sin(a) * 100, world.seed) + 3 + surfPulse;
    const sx = ox + cos(a) * r, sy = oy + sin(a) * r;
    if (a === 0) ctx.moveTo(sx, sy); else ctx.lineTo(sx, sy);
  }
  ctx.stroke();

  // 2. Baked Crisp Organic Pixel Island Ground
  ctx.drawImage(world.mapCanvas, ox - world.HALF, oy - world.HALF);

  // Harbor Pier & Shipwreck on coast
  drawPier(ctx, ox + world.pierPos.x, oy + world.pierPos.z, t, g.stage >= 7, g.stage >= 9);
  drawWreck(ctx, ox + world.wreckPos.x, oy + world.wreckPos.z);

  // Waterfall Lagoon
  drawWaterfall(ctx, ox + world.lagoonPos.x, oy + world.lagoonPos.z - 12, t);

  // Carved Sanctuary Ruins (north)
  drawSanctuary(ctx, ox + world.templePos.x, oy + world.templePos.z, t, g.structs.some((s) => s.kind === 'brazier'));

  // 3. Y-Sorted Entities for true 2.5D Pixel Depth (Painter's Algorithm!)
  const drawList = [];

  for (const nd of world.nodes) {
    if (!nd.alive) continue;
    drawList.push({ y: nd.z, fn: () => drawNodeProp(ctx, { ...nd, x: ox + nd.x, y: oy + nd.z }, t) });
  }
  for (const st of g.structs) {
    if (st.kind === 'brazier' || st.kind === 'beacon') continue;
    drawList.push({ y: st.z, fn: () => drawStructProp(ctx, { ...st, x: ox + st.x, y: oy + st.z }, t) });
  }
  for (const c of g.companions) {
    drawList.push({ y: c.z, fn: () => drawHuman(ctx, ox + c.x, oy + c.z, c.key, c.animT, c.facingLeft, c.swing, false) });
  }
  for (const e of g.enemies) {
    const isHuman = e.key === 'vane' || e.key === 'pirate';
    drawList.push({
      y: e.z,
      fn: () => isHuman
        ? drawHuman(ctx, ox + e.x, oy + e.z, e.key, e.animT, e.x > g.player.x, e.cd < 0.25, e.flashT > 0)
        : drawMonster(ctx, ox + e.x, oy + e.z, e.key, e.animT, e.hp, e.maxHp, 0, e.flashT > 0),
    });
  }

  if (g.mode === 'land') {
    drawList.push({
      y: g.player.z,
      fn: () => drawHuman(ctx, ox + g.player.x, oy + g.player.z, 'rowan', g.player.animT, g.player.facingLeft, g.player.swing, g.player.flashT > 0),
    });
  }

  // Moored or Sailing Galleons
  if (g.shipOwned || g.stage >= 9) {
    drawList.push({
      y: g.ship.z + 10,
      fn: () => drawGalleon(ctx, ox + g.ship.x, oy + g.ship.z, g.ship.yaw, g.stage === 9 && !g.shipOwned, t),
    });
  }
  for (const es of g.enemyShips) {
    drawList.push({ y: es.z + 10, fn: () => drawGalleon(ctx, ox + es.x, oy + es.z, es.yaw, true, t) });
  }

  drawList.sort((a, b) => a.y - b.y);
  for (const item of drawList) item.fn();

  // 4. Pixel FX (Sword Crescent Slash, Flying Arrows, Cannonballs, Ambient Particles)
  for (const fx of g.fxList) {
    const fxX = Math.round(ox + fx.x), fxY = Math.round(oy + fx.z - 10);
    if (fx.kind === 'slash') {
      ctx.fillStyle = '#fef08a';
      ctx.fillRect(fxX - 8, fxY - 3, 16, 2);
      ctx.fillRect(fxX - 6, fxY - 5, 12, 2);
      ctx.fillStyle = '#ffffff';
      ctx.fillRect(fxX - 5, fxY - 4, 10, 1);
    } else if (fx.kind === 'arrow') {
      ctx.fillStyle = '#38bdf8';
      ctx.fillRect(fxX - 2, fxY - 1, 5, 2);
    }
  }
  for (const b of g.cannonballs) {
    ctx.fillStyle = '#140f1c';
    ctx.fillRect(Math.round(ox + b.x) - 3, Math.round(oy + b.z) - 3, 6, 6);
    ctx.fillStyle = b.fromPlayer ? '#ffb703' : '#ff4d6d';
    ctx.fillRect(Math.round(ox + b.x) - 2, Math.round(oy + b.z) - 2, 4, 4);
  }

  // 5. Golden Objective Beacon Halo on Target
  if (q && q.target) {
    const tx = Math.round(ox + q.target.x), ty = Math.round(oy + q.target.z);
    const pulse = floor(t * 6) & 1;
    ctx.strokeStyle = '#f4b942';
    ctx.lineWidth = 1;
    ctx.strokeRect(tx - 10 - pulse, ty - 6 - pulse, 20 + pulse * 2, 12 + pulse * 2);
    ctx.fillStyle = 'rgba(244, 185, 66, 0.20)';
    ctx.fillRect(tx - 4, 0, 8, ty);
  }

  // 6. 24-Hour Atmospheric Night Tint + Warm Campfire / Player Lantern Halos
  if (env.dark > 0.02) {
    ctx.fillStyle = rgbCss(env.shade, env.dark);
    ctx.fillRect(0, 0, W, H);
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    const addGlow = (gx, gy, r, col) => {
      const grad = ctx.createRadialGradient(gx, gy, 2, gx, gy, r);
      grad.addColorStop(0, col);
      grad.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = grad;
      ctx.fillRect(gx - r, gy - r, r * 2, r * 2);
    };
    if (g.mode === 'land') addGlow(ox + g.player.x, oy + g.player.z - 8, 56, 'rgba(255, 210, 140, 0.28)');
    for (const st of g.structs) {
      if (st.kind === 'fire' || st.kind === 'brazier' || st.kind === 'beacon') {
        addGlow(ox + st.x, oy + st.z - 6, st.kind === 'beacon' ? 90 : 72, st.kind === 'beacon' ? 'rgba(72, 202, 228, 0.35)' : 'rgba(255, 160, 60, 0.35)');
      }
    }
    ctx.restore();
  }

  // 7. Ambient Pixels (Fireflies at Dusk/Night, Embers, Waterfall Spray)
  for (const pt of g.particles) {
    ctx.fillStyle = pt.color;
    ctx.fillRect(Math.round(ox + pt.x), Math.round(oy + pt.z), 2, 2);
  }
}
