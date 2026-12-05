// ============================================================================
// sprite-gen Integer-Pixel Atlas Baker (16-Bit 32x32 HD-2D Sprites & Props)
// Rows: 0=idle, 1=walk, 2=gather, 3=attack | Cols: 4 frames (32x32 each)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';

const OL = '#120e1a'; // Crisp 16-bit dark pixel outline

export const CHAR_SPECS = {
  rowan:  { name: 'Rowan',       coat: '#c87d3b', shade: '#8d4f20', hi: '#eab06e', accent: '#355c87', pants: '#232c3d', hair: '#3b2214', skin: '#f0c49a', cape: true,  hat: false,     weapon: 'sword' },
  lyra:   { name: 'Lyra',        coat: '#b83b54', shade: '#7d2236', hi: '#e36a7e', accent: '#ebb854', pants: '#2a2233', hair: '#542616', skin: '#f5ccb0', cape: false, hat: false,     weapon: 'bow' },
  kael:   { name: 'Kael',        coat: '#6c584c', shade: '#463830', hi: '#9c8374', accent: '#c99c67', pants: '#2b241f', hair: '#8d99ae', skin: '#dfb28c', cape: false, hat: false,     weapon: 'axe' },
  maren:  { name: 'Maren',       coat: '#346940', shade: '#1f4528', hi: '#5ea166', accent: '#b5e46c', pants: '#222b26', hair: '#252540', skin: '#ecc0a1', cape: false, hat: 'hood',    weapon: 'staff' },
  toma:   { name: 'Toma',        coat: '#295773', shade: '#18374a', hi: '#4b86a8', accent: '#f4a261', pants: '#1f2833', hair: '#1c1d24', skin: '#d89f74', cape: false, hat: 'bandana', weapon: 'rifle' },
  vane:   { name: 'Capt. Vane',  coat: '#421426', shade: '#240813', hi: '#732643', accent: '#f4b942', pants: '#171720', hair: '#15151a', skin: '#dcb08c', cape: true,  hat: 'tricorn', weapon: 'cutlass' },
  pirate: { name: 'Pirate',      coat: '#8a232b', shade: '#541117', hi: '#bf434c', accent: '#d9a441', pants: '#212026', hair: '#1c1917', skin: '#dfb18c', cape: false, hat: 'bandana', weapon: 'cutlass' },
  crab:   { name: 'Shadow Crab', coat: '#3c1f54', shade: '#220f33', hi: '#6d3c94', accent: '#c77dff', eye: '#ff2a7a', monster: 'crab' },
  lurker: { name: 'Reef Lurker', coat: '#164a46', shade: '#0b2927', hi: '#2b8278', accent: '#52e3a8', eye: '#aaff44', monster: 'lurker' },
};

// Integer pixel helper: enforces razor-sharp grid-aligned pixels
function px(ctx, x, y, w, h, c) {
  ctx.fillStyle = c;
  ctx.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
}

function outlinedRect(ctx, x, y, w, h, fill, hi = null, shade = null) {
  px(ctx, x - 1, y, w + 2, h, OL);
  px(ctx, x, y - 1, w, h + 2, OL);
  px(ctx, x, y, w, h, fill);
  if (hi) px(ctx, x, y, Math.max(1, Math.floor(w * 0.45)), Math.max(1, h - 1), hi);
  if (shade) px(ctx, x + w - 1, y + 1, 1, Math.max(1, h - 1), shade);
}

function drawHumanPixelFrame(ctx, ox, oy, spec, row, col) {
  const stepA = col === 1 ? -1 : col === 3 ? 1 : 0;
  const bob = row === 0 ? (col === 1 || col === 2 ? 1 : 0) : row === 1 ? (col % 2 === 1 ? -1 : 0) : 0;
  const swing = row === 2 ? (col === 1 ? 1 : col === 2 ? 2 : 0) : row === 3 ? (col === 1 ? 2 : col === 2 ? 3 : col === 3 ? 1 : 0) : 0;

  const bx = ox + 16;
  const by = oy + 17 + bob;

  // Cape silhouette behind body (Rowan / Vane)
  if (spec.cape) {
    const sway = row === 1 ? (col % 2 === 0 ? -1 : 1) : 0;
    px(ctx, bx - 7 + sway, by - 2, 14, 11, OL);
    px(ctx, bx - 6 + sway, by - 1, 12, 9, spec.accent);
    px(ctx, bx - 5 + sway, by + 6, 10, 2, '#1d324d');
  }

  // Legs & boots
  const lOff = row === 1 ? stepA : 0;
  const rOff = row === 1 ? -stepA : 0;
  outlinedRect(ctx, bx - 4, by + 6 + lOff, 3, 5, spec.pants);
  outlinedRect(ctx, bx + 1, by + 6 + rOff, 3, 5, spec.pants);
  px(ctx, bx - 5, by + 10 + lOff, 4, 2, OL);
  px(ctx, bx - 4, by + 10 + lOff, 3, 1, '#5a3a22');
  px(ctx, bx + 1, by + 10 + rOff, 4, 2, OL);
  px(ctx, bx + 1, by + 10 + rOff, 3, 1, '#5a3a22');

  // Tunic / Coat torso + belt
  outlinedRect(ctx, bx - 5, by - 3, 10, 9, spec.coat, spec.hi, spec.shade);
  px(ctx, bx - 5, by + 3, 10, 2, '#24170e');
  px(ctx, bx - 1, by + 3, 2, 2, spec.accent);

  // Back arm
  outlinedRect(ctx, bx - 7, by - 2 + (row === 1 ? -stepA : 0), 2, 6, spec.coat, null, spec.shade);
  px(ctx, bx - 7, by + 3 + (row === 1 ? -stepA : 0), 2, 2, spec.skin);

  // Head + face + expressive pixel eyes
  outlinedRect(ctx, bx - 4, by - 11, 8, 8, spec.skin);
  px(ctx, bx - 2, by - 7, 1, 2, '#15121e');
  px(ctx, bx + 2, by - 7, 1, 2, '#15121e');
  // Subtle cheek blush/shadow
  px(ctx, bx - 4, by - 4, 8, 1, '#d99e75');

  // Hair & Hats
  px(ctx, bx - 5, by - 13, 10, 3, OL);
  px(ctx, bx - 4, by - 12, 8, 3, spec.hair);
  px(ctx, bx - 5, by - 10, 2, 4, spec.hair);
  if (spec.hat === 'tricorn') {
    px(ctx, bx - 8, by - 13, 16, 3, OL);
    px(ctx, bx - 5, by - 16, 10, 3, OL);
    px(ctx, bx - 7, by - 12, 14, 2, '#1d1b26');
    px(ctx, bx - 4, by - 15, 8, 3, '#2b2738');
    px(ctx, bx - 1, by - 14, 2, 2, spec.accent);
  } else if (spec.hat === 'bandana') {
    px(ctx, bx - 5, by - 12, 10, 3, OL);
    px(ctx, bx - 4, by - 11, 8, 2, '#c81e2b');
    px(ctx, bx - 6, by - 10, 2, 2, '#8f121d');
  } else if (spec.hat === 'hood') {
    px(ctx, bx - 5, by - 13, 10, 4, OL);
    px(ctx, bx - 4, by - 12, 8, 3, spec.coat);
  }

  // Front arm & weapon
  const wy = by - 2 + swing;
  outlinedRect(ctx, bx + 5, by - 2 + (row === 1 ? stepA : 0), 2, 6, spec.coat, spec.hi);
  px(ctx, bx + 5, by + 3 + (row === 1 ? stepA : 0), 2, 2, spec.skin);

  if (spec.weapon === 'sword' || spec.weapon === 'cutlass') {
    const sx = bx + 7 + (swing > 0 ? 1 : 0);
    const sy = swing >= 2 ? wy + 2 : by - 9;
    px(ctx, sx, sy - 1, 3, 9, OL);
    px(ctx, sx + 1, sy, 1, 7, spec.weapon === 'cutlass' ? '#dbeafe' : '#f1f5f9');
    px(ctx, sx - 1, sy + 7, 5, 2, OL);
    px(ctx, sx, sy + 7, 3, 1, '#f4b942');
  } else if (spec.weapon === 'axe') {
    px(ctx, bx + 6, by - 7 + swing, 2, 11, OL);
    px(ctx, bx + 6, by - 6 + swing, 1, 9, '#7f4f24');
    px(ctx, bx + 7, by - 7 + swing, 4, 4, OL);
    px(ctx, bx + 7, by - 6 + swing, 3, 2, '#cbd5e1');
  } else if (spec.weapon === 'bow') {
    px(ctx, bx + 7, by - 6, 3, 11, OL);
    px(ctx, bx + 8, by - 5, 1, 9, '#9c6644');
    px(ctx, bx + 7, by - 4, 1, 7, '#e2e8f0');
  } else if (spec.weapon === 'staff') {
    px(ctx, bx + 7, by - 9 + swing, 2, 16, OL);
    px(ctx, bx + 7, by - 8 + swing, 1, 14, '#7f4f24');
    px(ctx, bx + 6, by - 11 + swing, 4, 3, OL);
    px(ctx, bx + 7, by - 10 + swing, 2, 2, '#52e3a8');
  } else if (spec.weapon === 'rifle') {
    px(ctx, bx + 5, by + 1, 9, 3, OL);
    px(ctx, bx + 6, by + 2, 4, 1, '#7f4f24');
    px(ctx, bx + 10, by + 2, 3, 1, '#94a3b8');
  }
}

function drawMonsterPixelFrame(ctx, ox, oy, spec, row, col) {
  const hop = (col % 2 === 1 ? -1 : 0) - (row === 3 && col === 2 ? 2 : 0);
  const bx = ox + 16;
  const by = oy + 20 + hop;

  if (spec.monster === 'crab') {
    const legLift = col % 2;
    // Pixel legs
    for (let s = -1; s <= 1; s += 2) {
      px(ctx, bx + s * 6, by + 2 - legLift, 3, 3, OL);
      px(ctx, bx + s * 8, by + 4 + legLift, 3, 3, OL);
      px(ctx, bx + s * 6, by + 2 - legLift, 2, 2, spec.accent);
      px(ctx, bx + s * 8, by + 4 + legLift, 2, 2, spec.accent);
    }
    // Shell
    outlinedRect(ctx, bx - 7, by - 4, 14, 8, spec.coat, spec.hi, spec.shade);
    // Claws
    outlinedRect(ctx, bx - 10, by - 6 - (row === 3 ? 2 : 0), 4, 4, spec.accent, spec.hi);
    outlinedRect(ctx, bx + 6, by - 6 - (row === 3 ? 2 : 0), 4, 4, spec.accent, spec.hi);
    // Glowing pixel eyes
    px(ctx, bx - 3, by - 1, 2, 2, spec.eye);
    px(ctx, bx + 1, by - 1, 2, 2, spec.eye);
  } else {
    // Reef Lurker: hunched amphibious stalker with glowing crest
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

  // 4x4 grid of 32x32 frames = 128x128 integer-pixel sheet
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

  // Portrait crop of frame (0, 0) zoomed crisply to 64x64 for dialogue modal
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
// Integer-Pixel World Prop Sprites (Trees, Bushes, Logs, Boulders, Flames, FX)
// ============================================================================
const propCache = {};
export function getPropTexture(kind) {
  if (propCache[kind]) return propCache[kind];
  const c = document.createElement('canvas');
  const ctx = c.getContext('2d');

  if (kind.startsWith('tree')) {
    const tint = kind === 'tree_ash' ? ['#87402c', '#b35b3d', '#54261a']
      : kind === 'tree_frost' ? ['#6fa3c9', '#9fd0f2', '#446d8c']
      : kind === 'tree_dusk' ? ['#257a6f', '#3eb09f', '#144a44']
      : ['#2f8f3f', '#52ba59', '#1b5e28'];
    c.width = 32; c.height = 44;
    ctx.imageSmoothingEnabled = false;
    // Gnarled trunk with outline & bark highlights
    px(ctx, 13, 21, 6, 22, OL);
    px(ctx, 14, 22, 4, 20, '#6b4226');
    px(ctx, 14, 22, 2, 19, '#8c5a37');
    px(ctx, 12, 39, 8, 4, OL);
    px(ctx, 13, 40, 6, 2, '#54321c');
    // Tiered pixel canopy clusters
    const blobs = [[16, 14, 12, 10], [8, 17, 7, 6], [24, 17, 7, 6], [16, 8, 9, 7]];
    for (const [cx, cy, rw, rh] of blobs) px(ctx, cx - rw - 1, cy - rh - 1, rw * 2 + 2, rh * 2 + 2, OL);
    for (const [cx, cy, rw, rh] of blobs) px(ctx, cx - rw, cy - rh, rw * 2, rh * 2, tint[2]);
    for (const [cx, cy, rw, rh] of blobs) px(ctx, cx - rw + 1, cy - rh, rw * 2 - 2, rh * 2 - 2, tint[0]);
    px(ctx, 10, 4, 12, 6, tint[1]);
    px(ctx, 6, 12, 8, 5, tint[1]);
    px(ctx, 18, 13, 7, 4, tint[1]);
  } else if (kind === 'berry') {
    c.width = 24; c.height = 24;
    ctx.imageSmoothingEnabled = false;
    px(ctx, 3, 7, 18, 14, OL); px(ctx, 6, 4, 12, 17, OL);
    px(ctx, 4, 8, 16, 12, '#174722');
    px(ctx, 5, 7, 14, 10, '#276b35');
    px(ctx, 7, 5, 9, 7, '#3da14a');
    for (const [bx, by] of [[7, 10], [11, 8], [15, 11], [9, 14], [14, 15]]) {
      px(ctx, bx, by, 3, 3, '#e63946');
      px(ctx, bx, by, 1, 1, '#ffb3c1');
    }
  } else if (kind === 'wood') {
    c.width = 24; c.height = 16;
    ctx.imageSmoothingEnabled = false;
    px(ctx, 2, 7, 20, 7, OL);
    px(ctx, 3, 8, 18, 5, '#6b4226');
    px(ctx, 4, 8, 15, 2, '#96613b');
    px(ctx, 18, 8, 3, 5, '#c99b6d');
    px(ctx, 7, 6, 4, 2, '#2d7a3a'); // moss patch
  } else if (kind === 'stone') {
    c.width = 24; c.height = 20;
    ctx.imageSmoothingEnabled = false;
    px(ctx, 3, 6, 18, 12, OL); px(ctx, 6, 4, 12, 14, OL);
    px(ctx, 4, 7, 16, 10, '#4f5a63');
    px(ctx, 6, 5, 11, 9, '#73818c');
    px(ctx, 7, 6, 6, 4, '#98a6b0');
    px(ctx, 11, 5, 5, 2, '#2d7a3a');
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
