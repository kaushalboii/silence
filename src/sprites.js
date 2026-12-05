// ============================================================================
// Piskel-Depth Pixel Skin & Prop Texture Baker (3D Voxel Skins + Portraits)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';

const OL = '#120d1d';

export const CHAR_SPECS = {
  rowan:  { name: 'Rowan',       coat: '#cf823c', shade: '#87461d', hi: '#f2ba74', accent: '#3b6ca8', pants: '#25314a', hair: '#4a2615', hairHi: '#784225', skin: '#f5c79e', cape: true,  hat: false,     weapon: 'sword' },
  lyra:   { name: 'Lyra',        coat: '#c43b57', shade: '#7d1e36', hi: '#eb758b', accent: '#f4c45d', pants: '#2f233d', hair: '#5c2917', hairHi: '#8f4429', skin: '#fad1b4', cape: false, hat: false,     weapon: 'bow' },
  kael:   { name: 'Kael',        coat: '#786153', shade: '#4a3930', hi: '#ab9080', accent: '#d9a76a', pants: '#2d2621', hair: '#93a0b5', hairHi: '#c4cede', skin: '#e3b690', cape: false, hat: false,     weapon: 'axe' },
  maren:  { name: 'Maren',       coat: '#367846', shade: '#1e4a2d', hi: '#68b870', accent: '#bdf075', pants: '#222d2b', hair: '#272745', hairHi: '#4a4a7a', skin: '#f0c3a5', cape: false, hat: 'hood',    weapon: 'staff' },
  toma:   { name: 'Toma',        coat: '#2c6285', shade: '#183a54', hi: '#5599c4', accent: '#f4a261', pants: '#202a38', hair: '#1e1f28', hairHi: '#3d3f4f', skin: '#dba276', cape: false, hat: 'bandana', weapon: 'rifle' },
  vane:   { name: 'Capt. Vane',  coat: '#571530', shade: '#2b0917', hi: '#8c2b52', accent: '#f4b942', pants: '#191926', hair: '#17171f', hairHi: '#363647', skin: '#deb28e', cape: true,  hat: 'tricorn', weapon: 'cutlass' },
  pirate: { name: 'Pirate',      coat: '#9c2730', shade: '#591219', hi: '#d14e58', accent: '#e6b145', pants: '#22212b', hair: '#1f1b19', hairHi: '#3f3936', skin: '#e0b38d', cape: false, hat: 'bandana', weapon: 'cutlass' },
  crab:   { name: 'Shadow Crab', coat: '#4e2670', shade: '#281040', hi: '#854eb5', accent: '#d694ff', eye: '#ff2a7a', monster: 'crab' },
  lurker: { name: 'Reef Lurker', coat: '#195c57', shade: '#0c2e2e', hi: '#3aa395', accent: '#68f7be', eye: '#baff4d', monster: 'lurker' },
};

function mkCanvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  const ctx = c.getContext('2d');
  ctx.imageSmoothingEnabled = false;
  return { c, ctx };
}

function px(ctx, x, y, w, h, col) {
  ctx.fillStyle = col;
  ctx.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
}

function texFromCanvas(c) {
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.magFilter = THREE.NearestFilter;
  tex.minFilter = THREE.NearestFilter;
  tex.generateMipmaps = false;
  tex.needsUpdate = true;
  return tex;
}

// Bake 3D Cube Face Textures (16x16 per face) for crisp 3D pixel-art humans
const skinCache = {};
export function getCharacter3DSkins(key) {
  if (skinCache[key]) return skinCache[key];
  const s = CHAR_SPECS[key] || CHAR_SPECS.rowan;

  // 1. Head Front (8x8 pixel grid): face, shading, eyes, brows, hair bangs
  const { c: cHF, ctx: hf } = mkCanvas(8, 8);
  px(hf, 0, 0, 8, 8, s.skin);
  px(hf, 0, 7, 8, 1, '#d49a70');
  px(hf, 0, 0, 8, 2, s.hair);
  px(hf, 1, 0, 4, 1, s.hairHi || s.hair);
  px(hf, 0, 2, 1, 2, s.hair);
  px(hf, 7, 2, 1, 2, s.hair);
  if (s.hat === 'bandana') { px(hf, 0, 0, 8, 3, '#c81e2b'); px(hf, 1, 1, 6, 1, '#ef4444'); }
  if (s.hat === 'hood')    { px(hf, 0, 0, 8, 2, s.coat); px(hf, 0, 2, 1, 5, s.coat); px(hf, 7, 2, 1, 5, s.coat); }
  // Crisp 1px RPG eyes with white sclera gleam
  px(hf, 2, 4, 1, 2, '#140f1d'); px(hf, 5, 4, 1, 2, '#140f1d');
  px(hf, 1, 4, 1, 1, '#ffffff'); px(hf, 4, 4, 1, 1, '#ffffff');
  px(hf, 3, 6, 2, 1, '#b87654');

  // 2. Head Side / Back (8x8)
  const { c: cHS, ctx: hs } = mkCanvas(8, 8);
  px(hs, 0, 0, 8, 8, s.hair);
  for (let i = 0; i < 8; i += 2) px(hs, i, 1, 1, 2, s.hairHi || s.hair);
  px(hs, 0, 4, 3, 4, s.skin);
  if (s.hat === 'bandana') px(hs, 0, 0, 8, 3, '#c81e2b');
  if (s.hat === 'hood')    px(hs, 0, 0, 8, 8, s.coat);

  const { c: cHB, ctx: hb } = mkCanvas(8, 8);
  px(hb, 0, 0, 8, 8, s.hair);
  for (let y = 1; y < 7; y += 2) for (let x = 1; x < 7; x += 2) px(hb, x, y, 1, 1, s.hairHi || s.hair);
  if (s.hat === 'bandana') { px(hb, 0, 0, 8, 3, '#c81e2b'); px(hb, 3, 3, 2, 3, '#8f121d'); }
  if (s.hat === 'hood')    px(hb, 0, 0, 8, 8, s.shade);

  // 3. Torso Front (8x10): collar, tunic, coat dither, belt + gold buckle
  const { c: cTF, ctx: tf } = mkCanvas(8, 10);
  px(tf, 0, 0, 8, 10, s.coat);
  px(tf, 0, 0, 1, 10, s.shade); px(tf, 7, 0, 1, 10, s.shade);
  px(tf, 1, 1, 2, 5, s.hi);
  px(tf, 2, 0, 4, 2, '#f0e6d8');
  px(tf, 3, 1, 2, 1, s.accent);
  px(tf, 0, 7, 8, 2, '#24170e');
  px(tf, 3, 7, 2, 2, '#f4b942');

  const { c: cTS, ctx: ts } = mkCanvas(6, 10);
  px(ts, 0, 0, 6, 10, s.coat);
  px(ts, 0, 0, 1, 10, s.hi); px(ts, 5, 0, 1, 10, s.shade);
  px(ts, 0, 7, 6, 2, '#24170e');

  // 4. Limb / Leg+Boot Texture (4x8) & Arm Sleeve+Hand (4x8)
  const { c: cLG, ctx: lg } = mkCanvas(4, 8);
  px(lg, 0, 0, 4, 6, s.pants);
  px(lg, 0, 0, 1, 6, '#384666');
  px(lg, 0, 6, 4, 2, '#5c3820');
  px(lg, 0, 6, 2, 1, '#855331');

  const { c: cAR, ctx: ar } = mkCanvas(4, 8);
  px(ar, 0, 0, 4, 5, s.coat);
  px(ar, 0, 0, 1, 5, s.hi);
  px(ar, 0, 5, 4, 1, s.accent);
  px(ar, 0, 6, 4, 2, s.skin);

  skinCache[key] = {
    headFront: texFromCanvas(cHF),
    headSide:  texFromCanvas(cHS),
    headBack:  texFromCanvas(cHB),
    torsoFront: texFromCanvas(cTF),
    torsoSide:  texFromCanvas(cTS),
    leg: texFromCanvas(cLG),
    arm: texFromCanvas(cAR),
  };
  return skinCache[key];
}

// Keep 2D dialogue portrait + title badge atlas helper
const atlasCache = {};
function drawPortraitSprite(ctx, s) {
  px(ctx, 11, 20, 4, 7, OL); px(ctx, 17, 20, 4, 7, OL);
  px(ctx, 12, 20, 2, 6, s.pants); px(ctx, 18, 20, 2, 6, s.pants);
  px(ctx, 10, 11, 12, 10, OL); px(ctx, 11, 12, 10, 8, s.coat);
  px(ctx, 11, 17, 10, 2, '#24170e'); px(ctx, 15, 17, 2, 2, '#f4b942');
  px(ctx, 11, 4, 10, 9, OL); px(ctx, 12, 5, 8, 7, s.skin);
  px(ctx, 13, 8, 2, 2, '#140f1d'); px(ctx, 17, 8, 2, 2, '#140f1d');
  px(ctx, 11, 2, 10, 4, OL); px(ctx, 12, 3, 8, 3, s.hair);
  if (s.hat === 'tricorn') { px(ctx, 8, 2, 16, 3, OL); px(ctx, 9, 3, 14, 2, '#1e1b29'); }
  if (s.hat === 'bandana') { px(ctx, 12, 3, 8, 2, '#c81e2b'); }
  if (s.weapon === 'sword' || s.weapon === 'cutlass') {
    px(ctx, 23, 8, 3, 9, OL); px(ctx, 24, 9, 1, 7, '#f8fafc');
    px(ctx, 22, 15, 5, 2, '#f4b942');
  } else if (s.weapon === 'bow') {
    px(ctx, 23, 9, 3, 10, OL); px(ctx, 24, 10, 1, 8, '#a66d46');
  }
}

export function getCharacterAtlas(key) {
  if (atlasCache[key]) return atlasCache[key];
  const spec = CHAR_SPECS[key] || CHAR_SPECS.rowan;
  const { c, ctx } = mkCanvas(128, 32);
  for (let col = 0; col < 4; col++) {
    ctx.save();
    ctx.translate(col * 32, col % 2 === 1 ? -1 : 0);
    drawPortraitSprite(ctx, spec);
    ctx.restore();
  }
  const { c: p, ctx: pctx } = mkCanvas(64, 64);
  pctx.fillStyle = '#0d1929'; pctx.fillRect(0, 0, 64, 64);
  pctx.strokeStyle = '#f4b942'; pctx.lineWidth = 4; pctx.strokeRect(2, 2, 60, 60);
  pctx.drawImage(c, 4, 1, 24, 24, 4, 4, 56, 56);
  atlasCache[key] = { canvas: c, portrait: p.toDataURL() };
  return atlasCache[key];
}

// ============================================================================
// Crisp 3D Voxel Foliage & FX Textures
// ============================================================================
const propCache = {};
export function getPropTexture(kind) {
  if (propCache[kind]) return propCache[kind];
  const { c, ctx } = mkCanvas(16, 16);

  if (kind.startsWith('leaf')) {
    const ramp = kind === 'leaf_ash'
      ? ['#e08955', '#b35536', '#7a3322', '#421a17']
      : kind === 'leaf_frost'
      ? ['#d4f0ff', '#8bc2e6', '#568bb3', '#2e4e6e']
      : kind === 'leaf_dusk'
      ? ['#7ef2cf', '#3bb59a', '#1d786a', '#0e3d3d']
      : ['#8ee862', '#3fa347', '#216e36', '#134227'];
    px(ctx, 0, 0, 16, 16, ramp[2]);
    for (let y = 0; y < 16; y++) {
      for (let x = 0; x < 16; x++) {
        const edge = x === 0 || y === 0 || x === 15 || y === 15;
        if (edge) { px(ctx, x, y, 1, 1, ramp[3]); continue; }
        const n = ((x * 7 + y * 13) & 7);
        if (n < 2) px(ctx, x, y, 1, 1, ramp[0]);
        else if (n < 5) px(ctx, x, y, 1, 1, ramp[1]);
      }
    }
  } else if (kind === 'rock') {
    px(ctx, 0, 0, 16, 16, '#64727d');
    for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
      if (x === 0 || y === 0 || x === 15 || y === 15) px(ctx, x, y, 1, 1, '#363f47');
      else if (((x * 5 + y * 9) & 7) < 2) px(ctx, x, y, 1, 1, '#9eb0bd');
      else if (y < 4 && ((x + y) & 1)) px(ctx, x, y, 1, 1, '#49ab4e');
    }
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
    px(ctx, 2, 7, 10, 2, '#fde68a');
    px(ctx, 11, 6, 3, 4, '#38bdf8');
  }

  propCache[kind] = texFromCanvas(c);
  return propCache[kind];
}
