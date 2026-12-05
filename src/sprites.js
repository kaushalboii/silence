// ============================================================================
// Piskel-Depth Integer-Pixel Atlas & Prop Baker (Hue-Shifted Ramps + Dither)
// Rows: 0=idle, 1=walk, 2=gather, 3=attack | Cols: 4 frames (32x32 each)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';

const OL = '#120d1d'; // Deep indigo-black selective pixel outline

export const CHAR_SPECS = {
  rowan:  { name: 'Rowan',       coat: '#cf823c', shade: '#87461d', hi: '#f2ba74', accent: '#3b6ca8', pants: '#232c42', hair: '#452414', hairHi: '#6e3d24', skin: '#f2c59b', cape: true,  hat: false,     weapon: 'sword' },
  lyra:   { name: 'Lyra',        coat: '#c43b57', shade: '#7d1e36', hi: '#eb758b', accent: '#f4c45d', pants: '#2c2238', hair: '#592716', hairHi: '#8a4027', skin: '#f7cfb2', cape: false, hat: false,     weapon: 'bow' },
  kael:   { name: 'Kael',        coat: '#735d50', shade: '#45352d', hi: '#a68b7c', accent: '#d6a469', pants: '#2b241f', hair: '#8d99ae', hairHi: '#bcc6d6', skin: '#e0b38d', cape: false, hat: false,     weapon: 'axe' },
  maren:  { name: 'Maren',       coat: '#367545', shade: '#1d472c', hi: '#66b36e', accent: '#bdf075', pants: '#212b29', hair: '#252542', hairHi: '#454573', skin: '#ecc0a1', cape: false, hat: 'hood',    weapon: 'staff' },
  toma:   { name: 'Toma',        coat: '#2b5f80', shade: '#173852', hi: '#5293bd', accent: '#f4a261', pants: '#1f2836', hair: '#1d1e26', hairHi: '#393b4a', skin: '#d89f74', cape: false, hat: 'bandana', weapon: 'rifle' },
  vane:   { name: 'Capt. Vane',  coat: '#4d142b', shade: '#260814', hi: '#82284d', accent: '#f4b942', pants: '#171722', hair: '#15151c', hairHi: '#313142', skin: '#dcb08c', cape: true,  hat: 'tricorn', weapon: 'cutlass' },
  pirate: { name: 'Pirate',      coat: '#94252d', shade: '#541118', hi: '#cc4b54', accent: '#e0ac43', pants: '#212029', hair: '#1c1917', hairHi: '#3b3532', skin: '#dfb18c', cape: false, hat: 'bandana', weapon: 'cutlass' },
  crab:   { name: 'Shadow Crab', coat: '#452263', shade: '#240e3b', hi: '#7b46a8', accent: '#d08aff', eye: '#ff2a7a', monster: 'crab' },
  lurker: { name: 'Reef Lurker', coat: '#18544f', shade: '#0b2b2b', hi: '#34998c', accent: '#62f2b8', eye: '#b5ff4d', monster: 'lurker' },
};

function px(ctx, x, y, w, h, c) {
  ctx.fillStyle = c;
  ctx.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
}

function outlinedRect(ctx, x, y, w, h, fill, hi = null, shade = null) {
  px(ctx, x - 1, y, w + 2, h, OL);
  px(ctx, x, y - 1, w, h + 2, OL);
  px(ctx, x, y, w, h, fill);
  if (hi) px(ctx, x, y, Math.max(1, Math.floor(w * 0.45)), 1, hi);
  if (hi && h > 2) px(ctx, x, y + 1, 1, h - 2, hi);
  if (shade) {
    px(ctx, x + w - 1, y + 1, 1, Math.max(1, h - 1), shade);
    px(ctx, x + 1, y + h - 1, Math.max(1, w - 1), 1, shade);
  }
}

function drawHumanPixelFrame(ctx, ox, oy, spec, row, col) {
  const stepA = col === 1 ? -1 : col === 3 ? 1 : 0;
  const bob = row === 0 ? (col === 1 || col === 2 ? 1 : 0) : row === 1 ? (col % 2 === 1 ? -1 : 0) : 0;
  const swing = row === 2 ? (col === 1 ? 1 : col === 2 ? 2 : 0) : row === 3 ? (col === 1 ? 2 : col === 2 ? 3 : col === 3 ? 1 : 0) : 0;

  const bx = ox + 16;
  const by = oy + 17 + bob;

  // Cape with Piskel fold dither
  if (spec.cape) {
    const sway = row === 1 ? (col % 2 === 0 ? -1 : 1) : 0;
    px(ctx, bx - 7 + sway, by - 2, 14, 11, OL);
    px(ctx, bx - 6 + sway, by - 1, 12, 9, spec.accent);
    px(ctx, bx - 5 + sway, by + 6, 10, 2, '#1a2f4d');
    px(ctx, bx - 4 + sway, by + 2, 1, 3, '#6395d1');
    px(ctx, bx + 2 + sway, by + 1, 1, 4, '#244775');
  }

  // Legs & boots with pixel cuff highlight
  const lOff = row === 1 ? stepA : 0;
  const rOff = row === 1 ? -stepA : 0;
  outlinedRect(ctx, bx - 4, by + 6 + lOff, 3, 5, spec.pants);
  outlinedRect(ctx, bx + 1, by + 6 + rOff, 3, 5, spec.pants);
  px(ctx, bx - 5, by + 10 + lOff, 4, 2, OL);
  px(ctx, bx - 4, by + 10 + lOff, 3, 1, '#7a4f2d');
  px(ctx, bx + 1, by + 10 + rOff, 4, 2, OL);
  px(ctx, bx + 1, by + 10 + rOff, 3, 1, '#7a4f2d');

  // Shaded Tunic + Collar + Belt Buckle
  outlinedRect(ctx, bx - 5, by - 3, 10, 9, spec.coat, spec.hi, spec.shade);
  px(ctx, bx - 2, by - 3, 4, 1, '#e8dfd1');
  px(ctx, bx - 5, by + 3, 10, 2, '#24170e');
  px(ctx, bx - 1, by + 3, 2, 2, '#f4b942');

  // Back arm
  outlinedRect(ctx, bx - 7, by - 2 + (row === 1 ? -stepA : 0), 2, 6, spec.coat, null, spec.shade);
  px(ctx, bx - 7, by + 3 + (row === 1 ? -stepA : 0), 2, 2, spec.skin);

  // Head + shaded cheek + 1px eye sparkle
  outlinedRect(ctx, bx - 4, by - 11, 8, 8, spec.skin, '#ffe1c2', '#d69e74');
  px(ctx, bx - 2, by - 7, 1, 2, '#140f1d');
  px(ctx, bx + 2, by - 7, 1, 2, '#140f1d');

  // Layered Hair & Hats
  px(ctx, bx - 5, by - 13, 10, 3, OL);
  px(ctx, bx - 4, by - 12, 8, 3, spec.hair);
  px(ctx, bx - 3, by - 12, 4, 1, spec.hairHi || spec.hair);
  px(ctx, bx - 5, by - 10, 2, 4, spec.hair);
  if (spec.hat === 'tricorn') {
    px(ctx, bx - 8, by - 13, 16, 3, OL);
    px(ctx, bx - 5, by - 16, 10, 3, OL);
    px(ctx, bx - 7, by - 12, 14, 2, '#1e1b29');
    px(ctx, bx - 4, by - 15, 8, 3, '#312c42');
    px(ctx, bx - 1, by - 14, 2, 2, spec.accent);
  } else if (spec.hat === 'bandana') {
    px(ctx, bx - 5, by - 12, 10, 3, OL);
    px(ctx, bx - 4, by - 11, 8, 2, '#d62433');
    px(ctx, bx - 6, by - 10, 2, 2, '#8f121d');
  } else if (spec.hat === 'hood') {
    px(ctx, bx - 5, by - 13, 10, 4, OL);
    px(ctx, bx - 4, by - 12, 8, 3, spec.coat);
    px(ctx, bx - 3, by - 12, 4, 1, spec.hi);
  }

  // Front arm & glinting weapon
  const wy = by - 2 + swing;
  outlinedRect(ctx, bx + 5, by - 2 + (row === 1 ? stepA : 0), 2, 6, spec.coat, spec.hi);
  px(ctx, bx + 5, by + 3 + (row === 1 ? stepA : 0), 2, 2, spec.skin);

  if (spec.weapon === 'sword' || spec.weapon === 'cutlass') {
    const sx = bx + 7 + (swing > 0 ? 1 : 0);
    const sy = swing >= 2 ? wy + 2 : by - 9;
    px(ctx, sx, sy - 1, 3, 9, OL);
    px(ctx, sx + 1, sy, 1, 7, spec.weapon === 'cutlass' ? '#bae6fd' : '#f8fafc');
    px(ctx, sx + 1, sy, 1, 2, '#ffffff');
    px(ctx, sx - 1, sy + 7, 5, 2, OL);
    px(ctx, sx, sy + 7, 3, 1, '#f4b942');
  } else if (spec.weapon === 'axe') {
    px(ctx, bx + 6, by - 7 + swing, 2, 11, OL);
    px(ctx, bx + 6, by - 6 + swing, 1, 9, '#7f4f24');
    px(ctx, bx + 7, by - 7 + swing, 4, 4, OL);
    px(ctx, bx + 7, by - 6 + swing, 3, 2, '#e2e8f0');
  } else if (spec.weapon === 'bow') {
    px(ctx, bx + 7, by - 6, 3, 11, OL);
    px(ctx, bx + 8, by - 5, 1, 9, '#a66d46');
    px(ctx, bx + 7, by - 4, 1, 7, '#f1f5f9');
  } else if (spec.weapon === 'staff') {
    px(ctx, bx + 7, by - 9 + swing, 2, 16, OL);
    px(ctx, bx + 7, by - 8 + swing, 1, 14, '#7f4f24');
    px(ctx, bx + 6, by - 11 + swing, 4, 3, OL);
    px(ctx, bx + 7, by - 10 + swing, 2, 2, '#62f2b8');
  } else if (spec.weapon === 'rifle') {
    px(ctx, bx + 5, by + 1, 9, 3, OL);
    px(ctx, bx + 6, by + 2, 4, 1, '#7f4f24');
    px(ctx, bx + 10, by + 2, 3, 1, '#cbd5e1');
  }
}

function drawMonsterPixelFrame(ctx, ox, oy, spec, row, col) {
  const hop = (col % 2 === 1 ? -1 : 0) - (row === 3 && col === 2 ? 2 : 0);
  const bx = ox + 16;
  const by = oy + 20 + hop;

  if (spec.monster === 'crab') {
    const legLift = col % 2;
    for (let s = -1; s <= 1; s += 2) {
      px(ctx, bx + s * 6, by + 2 - legLift, 3, 3, OL);
      px(ctx, bx + s * 8, by + 4 + legLift, 3, 3, OL);
      px(ctx, bx + s * 6, by + 2 - legLift, 2, 2, spec.accent);
      px(ctx, bx + s * 8, by + 4 + legLift, 2, 2, spec.accent);
    }
    outlinedRect(ctx, bx - 7, by - 4, 14, 8, spec.coat, spec.hi, spec.shade);
    outlinedRect(ctx, bx - 10, by - 6 - (row === 3 ? 2 : 0), 4, 4, spec.accent, '#f2d9ff');
    outlinedRect(ctx, bx + 6, by - 6 - (row === 3 ? 2 : 0), 4, 4, spec.accent, '#f2d9ff');
    px(ctx, bx - 3, by - 1, 2, 2, spec.eye);
    px(ctx, bx + 1, by - 1, 2, 2, spec.eye);
  } else {
    const fin = col % 2;
    outlinedRect(ctx, bx - 5, by - 9, 10, 14, spec.coat, spec.hi, spec.shade);
    px(ctx, bx - 1, by - 12 + fin, 2, 4, spec.accent);
    px(ctx, bx - 7, by - 2 + (row === 3 ? -3 : 0), 3, 5, spec.shade);
    px(ctx, bx + 4, by - 2 + (row === 3 ? -3 : 0), 3, 5, spec.shade);
    px(ctx, bx - 3, by - 6, 2, 2, spec.eye);
    px(ctx, bx + 1, by - 6, 2, 2, spec.eye);
  }
}

const atlasCache = {};
export function getCharacterAtlas(key) {
  if (atlasCache[key]) return atlasCache[key];
  const spec = CHAR_SPECS[key] || CHAR_SPECS.rowan;

  const c = document.createElement('canvas');
  c.width = 128; c.height = 128;
  const ctx = c.getContext('2d');
  ctx.imageSmoothingEnabled = false;

  for (let row = 0; row < 4; row++) {
    for (let col = 0; col < 4; col++) {
      const fx = col * 32, fy = row * 32;
      if (spec.monster) drawMonsterPixelFrame(ctx, fx, fy, spec, row, col);
      else drawHumanPixelFrame(ctx, fx, fy, spec, row, col);
    }
  }

  const p = document.createElement('canvas');
  p.width = 64; p.height = 64;
  const pctx = p.getContext('2d');
  pctx.imageSmoothingEnabled = false;
  pctx.fillStyle = '#0d1929';
  pctx.fillRect(0, 0, 64, 64);
  pctx.strokeStyle = '#314f70';
  pctx.lineWidth = 4;
  pctx.strokeRect(2, 2, 60, 60);
  pctx.drawImage(c, 4, 2, 24, 24, 4, 4, 56, 56);

  const createTexture = () => {
    const tex = new THREE.CanvasTexture(c);
    tex.colorSpace = THREE.SRGBColorSpace;
    tex.magFilter = THREE.NearestFilter;
    tex.minFilter = THREE.NearestFilter;
    tex.generateMipmaps = false;
    tex.repeat.set(0.25, 0.25);
    tex.needsUpdate = true;
    return tex;
  };

  atlasCache[key] = { canvas: c, portrait: p.toDataURL(), createTexture };
  return atlasCache[key];
}

// ============================================================================
// Piskel-Depth Pixel World Prop Sprites (Clustered Leaves + Dithered Bark/Stone)
// ============================================================================
const propCache = {};
export function getPropTexture(kind) {
  if (propCache[kind]) return propCache[kind];
  const c = document.createElement('canvas');
  const ctx = c.getContext('2d');

  if (kind.startsWith('tree')) {
    // 4-step hue-shifted Piskel foliage ramp: [tipHi, litMid, coreMid, deepShade]
    const ramp = kind === 'tree_ash'
      ? ['#e08955', '#b35536', '#7a3322', '#421a17']
      : kind === 'tree_frost'
      ? ['#d4f0ff', '#8bc2e6', '#568bb3', '#2e4e6e']
      : kind === 'tree_dusk'
      ? ['#7ef2cf', '#3bb59a', '#1d786a', '#0e3d3d']
      : ['#9ae66e', '#49ab4e', '#26733b', '#14422a'];

    c.width = 32; c.height = 44;
    ctx.imageSmoothingEnabled = false;

    // Gnarled roots & textured bark trunk
    px(ctx, 13, 21, 6, 21, OL);
    px(ctx, 11, 40, 10, 3, OL);
    px(ctx, 14, 22, 4, 19, '#6e4226');
    px(ctx, 14, 22, 2, 18, '#99603b');
    px(ctx, 17, 23, 1, 17, '#472816');
    px(ctx, 12, 41, 8, 1, '#7a4b2c');
    // Bark pixel knots
    px(ctx, 15, 29, 1, 2, '#472816');
    px(ctx, 16, 35, 1, 2, '#b87d52');

    // Organic rounded leaf silhouette (mask-based Piskel cluster tree)
    const inLeaf = (x, y) => {
      const d1 = ((x - 16) / 11.5) ** 2 + ((y - 14) / 8.5) ** 2;
      const d2 = ((x - 9) / 6.8) ** 2 + ((y - 16) / 5.8) ** 2;
      const d3 = ((x - 23) / 6.8) ** 2 + ((y - 16) / 5.8) ** 2;
      const d4 = ((x - 16) / 8.2) ** 2 + ((y - 7.5) / 5.5) ** 2;
      return d1 <= 1 || d2 <= 1 || d3 <= 1 || d4 <= 1;
    };
    for (let y = 1; y <= 26; y++) {
      for (let x = 1; x <= 30; x++) {
        if (!inLeaf(x, y)) continue;
        // 1px dark outline around non-leaf neighbors
        if (!inLeaf(x - 1, y) || !inLeaf(x + 1, y) || !inLeaf(x, y - 1) || !inLeaf(x, y + 1)) {
          px(ctx, x, y, 1, 1, OL);
          continue;
        }
        // Directional top-left sunlight + Piskel checkerboard dither leaf clusters
        const light = (16 - y) * 0.08 + (16 - x) * 0.04 + (((x * 3 + y * 5) & 3) * 0.08);
        const checker = (x + y) & 1;
        let col = ramp[2];
        if (light > 0.85) col = ramp[0];
        else if (light > 0.55) col = checker ? ramp[0] : ramp[1];
        else if (light > 0.15) col = ramp[1];
        else if (light > -0.25) col = checker ? ramp[1] : ramp[2];
        else if (light > -0.60) col = ramp[2];
        else col = checker ? ramp[2] : ramp[3];
        px(ctx, x, y, 1, 1, col);
      }
    }
  } else if (kind === 'berry') {
    c.width = 24; c.height = 24;
    ctx.imageSmoothingEnabled = false;
    const inBush = (x, y) => ((x - 12) / 9) ** 2 + ((y - 13) / 7.5) ** 2 <= 1 || ((x - 8) / 5) ** 2 + ((y - 14) / 4.5) ** 2 <= 1 || ((x - 16) / 5) ** 2 + ((y - 14) / 4.5) ** 2 <= 1;
    for (let y = 4; y <= 22; y++) {
      for (let x = 2; x <= 21; x++) {
        if (!inBush(x, y)) continue;
        if (!inBush(x - 1, y) || !inBush(x + 1, y) || !inBush(x, y - 1) || !inBush(x, y + 1)) { px(ctx, x, y, 1, 1, OL); continue; }
        const shade = (y < 11 ? ((x + y) & 1 ? '#57bd59' : '#3a9143') : y > 16 ? '#174d2c' : ((x + y) & 1 ? '#297538' : '#3a9143'));
        px(ctx, x, y, 1, 1, shade);
      }
    }
    for (const [bx, by] of [[7, 10], [12, 8], [16, 11], [9, 15], [14, 15]]) {
      px(ctx, bx - 1, by, 4, 2, OL); px(ctx, bx, by - 1, 2, 4, OL);
      px(ctx, bx, by, 2, 2, '#e63946');
      px(ctx, bx, by, 1, 1, '#ffd6e0');
    }
  } else if (kind === 'wood') {
    c.width = 24; c.height = 16;
    ctx.imageSmoothingEnabled = false;
    px(ctx, 2, 7, 20, 7, OL);
    px(ctx, 3, 8, 18, 5, '#6e4326');
    px(ctx, 4, 8, 14, 2, '#a36b41');
    px(ctx, 4, 12, 14, 1, '#472816');
    px(ctx, 18, 8, 3, 5, '#d6aa78');
    px(ctx, 19, 10, 1, 1, '#8c5a37');
    px(ctx, 7, 6, 5, 2, '#49ab4e');
    px(ctx, 8, 6, 2, 1, '#9ae66e');
  } else if (kind === 'stone') {
    c.width = 24; c.height = 20;
    ctx.imageSmoothingEnabled = false;
    const inRock = (x, y) => ((x - 12) / 8.5) ** 2 + ((y - 12) / 6) ** 2 <= 1;
    for (let y = 5; y <= 19; y++) {
      for (let x = 2; x <= 21; x++) {
        if (!inRock(x, y)) continue;
        if (!inRock(x - 1, y) || !inRock(x + 1, y) || !inRock(x, y - 1) || !inRock(x, y + 1)) { px(ctx, x, y, 1, 1, OL); continue; }
        const col = y < 9 && x < 14 ? '#aebcc7' : y > 14 ? '#404a54' : ((x + y) & 1 ? '#788894' : '#64727d');
        px(ctx, x, y, 1, 1, col);
      }
    }
    px(ctx, 9, 6, 6, 2, '#3a9143');
    px(ctx, 10, 6, 3, 1, '#82d964');
  } else if (kind.startsWith('fire')) {
    c.width = 24; c.height = 28;
    ctx.imageSmoothingEnabled = false;
    const isBlue = kind.includes('beacon');
    const colA = isBlue ? '#0284c7' : '#d9480f';
    const colB = isBlue ? '#38bdf8' : '#f59e0b';
    const colC = isBlue ? '#e0f2fe' : '#fef08a';
    const f = Number(kind.slice(-1)) || 0;
    const ox = f % 2 === 0 ? 0 : 1;
    px(ctx, 5, 19, 14, 6, OL);
    px(ctx, 6, 20, 12, 4, '#5c3c24');
    px(ctx, 7 - ox, 9, 10, 13, OL);
    px(ctx, 8 - ox, 10, 8, 11, colA);
    px(ctx, 9 + ox, 7, 6, 12, colB);
    px(ctx, 10, 11 + (f % 2), 4, 8, colC);
  } else if (kind === 'slash') {
    c.width = 32; c.height = 32;
    ctx.imageSmoothingEnabled = false;
    for (let i = 0; i < 16; i++) {
      const a = -0.9 + (i / 15) * 1.8;
      const sx = 14 + Math.cos(a) * 11, sy = 16 + Math.sin(a) * 11;
      px(ctx, sx - 2, sy - 2, 4, 4, '#fef08a');
      px(ctx, sx - 1, sy - 1, 2, 2, '#ffffff');
    }
  } else if (kind === 'arrow') {
    c.width = 16; c.height = 16;
    ctx.imageSmoothingEnabled = false;
    px(ctx, 2, 7, 10, 2, '#fde68a');
    px(ctx, 11, 6, 3, 4, '#38bdf8');
  } else {
    c.width = 16; c.height = 16;
    ctx.imageSmoothingEnabled = false;
    px(ctx, 4, 4, 8, 8, '#f4b942');
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.magFilter = THREE.NearestFilter;
  tex.minFilter = THREE.NearestFilter;
  tex.generateMipmaps = false;
  propCache[kind] = tex;
  return tex;
}
