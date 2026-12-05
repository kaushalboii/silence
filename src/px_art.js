// ============================================================================
// Pure 16-Bit Pixel Art Sprite & World Painter (Zero Three.js / Zero Cubes!)
// Handcrafted Piskel silhouettes, dithering, Last Light creatures & Sanctuary
// ============================================================================
const OL = '#120d1d';
const { sin, cos, abs, floor, PI } = Math;

export const CHAR_SPECS = {
  rowan:  { name: 'Rowan',       coat: '#cf823c', shade: '#87461d', hi: '#f2ba74', accent: '#3b6ca8', pants: '#25314a', hair: '#4a2615', hairHi: '#784225', skin: '#f5c79e', cape: true,  hat: false,     weapon: 'sword' },
  lyra:   { name: 'Lyra',        coat: '#c43b57', shade: '#7d1e36', hi: '#eb758b', accent: '#f4c45d', pants: '#2f233d', hair: '#5c2917', hairHi: '#8f4429', skin: '#fad1b4', cape: false, hat: 'clasp',   weapon: 'bow' },
  kael:   { name: 'Kael',        coat: '#786153', shade: '#4a3930', hi: '#ab9080', accent: '#d9a76a', pants: '#2d2621', hair: '#93a0b5', hairHi: '#c4cede', skin: '#e3b690', cape: false, hat: false,     weapon: 'axe' },
  maren:  { name: 'Maren',       coat: '#367846', shade: '#1e4a2d', hi: '#68b870', accent: '#bdf075', pants: '#222d2b', hair: '#272745', hairHi: '#4a4a7a', skin: '#f0c3a5', cape: false, hat: 'hood',    weapon: 'staff' },
  toma:   { name: 'Toma',        coat: '#2c6285', shade: '#183a54', hi: '#5599c4', accent: '#f4a261', pants: '#202a38', hair: '#1e1f28', hairHi: '#3d3f4f', skin: '#dba276', cape: false, hat: 'bandana', weapon: 'rifle' },
  vane:   { name: 'Capt. Vane',  coat: '#571530', shade: '#2b0917', hi: '#8c2b52', accent: '#f4b942', pants: '#191926', hair: '#17171f', hairHi: '#363647', skin: '#deb28e', cape: true,  hat: 'tricorn', weapon: 'cutlass' },
  pirate: { name: 'Pirate',      coat: '#9c2730', shade: '#591219', hi: '#d14e58', accent: '#e6b145', pants: '#22212b', hair: '#1f1b19', hairHi: '#3f3936', skin: '#e0b38d', cape: false, hat: 'bandana', weapon: 'cutlass' },
  crab:   { name: 'Shadow Crab' },
  lurker: { name: 'Reef Lurker' },
  moth:   { name: 'Ember Moth' },
  eel:    { name: 'Shadow Eel' },
  angler: { name: 'Lantern Angler' },
  ray:    { name: 'Gloom Ray' },
  maw:    { name: 'Abyssal Maw' },
};

const p = (ctx, x, y, w, h, c) => { ctx.fillStyle = c; ctx.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h)); };

// Dialogue portrait baker (32x32 -> 64x64 crisp dataURL)
const portCache = {};
export function getPortraitUrl(key) {
  if (portCache[key]) return portCache[key];
  const c = document.createElement('canvas'); c.width = 64; c.height = 64;
  const ctx = c.getContext('2d'); ctx.imageSmoothingEnabled = false;
  p(ctx, 0, 0, 64, 64, '#0d1929');
  p(ctx, 2, 2, 60, 60, '#13243b');
  ctx.save(); ctx.scale(2, 2);
  drawHuman(ctx, 16, 26, key, 0, false, 0, false);
  ctx.restore();
  portCache[key] = c.toDataURL();
  return portCache[key];
}

// ============================================================================
// Expressive 16-Bit Characters (Non-Minecraft Rounded RPG Proportions)
// ============================================================================
export function drawHuman(ctx, x, y, key, animT = 0, flip = false, swing = 0, hurt = false) {
  const s = CHAR_SPECS[key] || CHAR_SPECS.rowan;
  const f = floor(animT) & 3;
  const walking = animT > 0.05 && swing <= 0 && (f === 1 || f === 3);
  const bob = walking ? -1 : (f === 2 ? 1 : 0);
  const stepL = walking ? (f === 1 ? -1 : 1) : 0;
  const stepR = -stepL;

  ctx.save();
  ctx.translate(Math.round(x), Math.round(y));

  // Soft pixel shadow oval
  p(ctx, -6, -1, 12, 3, 'rgba(9,13,20,0.42)');
  if (flip) ctx.scale(-1, 1);

  const by = -10 + bob;

  // Flowing tapered wind cape
  if (s.cape) {
    const sw = (f & 1) ? -1 : 0;
    p(ctx, -6 + sw, by - 2, 11, 10, OL);
    p(ctx, -5 + sw, by - 1, 9, 8, s.accent);
    p(ctx, -5 + sw, by + 5, 9, 2, '#1d3659');
  }

  // Legs + cuffed leather boots
  p(ctx, -4, by + 4 + stepL, 3, 5, OL); p(ctx, -3, by + 4 + stepL, 2, 4, s.pants);
  p(ctx, -4, by + 7 + stepL, 3, 2, '#694024');
  p(ctx, 1, by + 4 + stepR, 3, 5, OL); p(ctx, 1, by + 4 + stepR, 2, 4, s.pants);
  p(ctx, 1, by + 7 + stepR, 3, 2, '#694024');

  // Tunic torso with collar, highlight & gold belt buckle
  p(ctx, -5, by - 4, 10, 9, OL);
  p(ctx, -4, by - 3, 8, 7, hurt ? '#ff5555' : s.coat);
  p(ctx, -4, by - 3, 3, 6, hurt ? '#ff9999' : s.hi);
  p(ctx, 2, by - 2, 2, 5, s.shade);
  p(ctx, -2, by - 3, 4, 1, '#efe4d4');
  p(ctx, -4, by + 2, 8, 2, '#24170e');
  p(ctx, -1, by + 2, 2, 2, '#f4b942');

  // Rounded pixel head + hair + expressive eyes
  p(ctx, -4, by - 12, 8, 8, OL);
  p(ctx, -3, by - 11, 6, 6, hurt ? '#ff8888' : s.skin);
  p(ctx, -3, by - 6, 6, 1, '#d69e74');
  p(ctx, -1, by - 9, 1, 2, '#15101f');
  p(ctx, 2, by - 9, 1, 2, '#15101f');

  // Hair silhouette & hats
  p(ctx, -4, by - 13, 8, 3, OL);
  p(ctx, -3, by - 12, 6, 3, s.hair);
  p(ctx, -2, by - 12, 3, 1, s.hairHi || s.hair);
  p(ctx, -4, by - 10, 1, 4, s.hair);
  if (s.hat === 'clasp') p(ctx, -3, by - 11, 2, 1, '#f4b942');
  else if (s.hat === 'bandana') { p(ctx, -4, by - 12, 8, 2, '#c81e2b'); p(ctx, -5, by - 11, 2, 2, '#8f121d'); }
  else if (s.hat === 'hood') { p(ctx, -4, by - 13, 8, 4, OL); p(ctx, -3, by - 12, 6, 3, s.coat); }
  else if (s.hat === 'tricorn') {
    p(ctx, -7, by - 13, 14, 3, OL); p(ctx, -6, by - 12, 12, 2, '#242033');
    p(ctx, -4, by - 15, 8, 3, '#1a1726'); p(ctx, -1, by - 14, 2, 2, '#f4b942');
  }

  // Front arm & weapon
  const wy = by - 2 + (swing > 0 ? -3 : 0);
  p(ctx, 4, wy, 2, 5, OL); p(ctx, 4, wy + 1, 2, 3, s.coat); p(ctx, 4, wy + 4, 2, 1, s.skin);

  if (s.weapon === 'sword' || s.weapon === 'cutlass') {
    const swY = swing > 0 ? wy + 3 : wy - 7;
    const swX = swing > 0 ? 7 : 6;
    p(ctx, swX, swY - 1, 3, 8, OL);
    p(ctx, swX + 1, swY, 1, 6, s.weapon === 'cutlass' ? '#bae6fd' : '#f8fafc');
    p(ctx, swX - 1, swY + 6, 4, 2, '#f4b942');
  } else if (s.weapon === 'bow') {
    p(ctx, 6, wy - 4, 2, 9, OL); p(ctx, 7, wy - 3, 1, 7, '#a66d46');
    p(ctx, 6, wy - 2, 1, 5, '#e2e8f0');
  } else if (s.weapon === 'axe') {
    p(ctx, 6, wy - 5, 2, 9, '#7f4f24'); p(ctx, 7, wy - 5, 3, 4, '#cbd5e1');
  } else if (s.weapon === 'staff') {
    p(ctx, 6, wy - 6, 2, 12, '#7f4f24'); p(ctx, 6, wy - 8, 2, 2, '#52e3a8');
  } else if (s.weapon === 'rifle') {
    p(ctx, 5, wy + 2, 8, 2, '#694024'); p(ctx, 9, wy + 2, 5, 1, '#94a3b8');
  }

  ctx.restore();
}

// ============================================================================
// Monsters (Map 1 Crabs/Lurkers + Map 2 Last Light Abyssal Creatures!)
// ============================================================================
export function drawMonster(ctx, x, y, key, t = 0, hp = 1, maxHp = 1, burnPct = 0, hurt = false) {
  ctx.save();
  ctx.translate(Math.round(x), Math.round(y));
  const hop = floor(abs(sin(t * 4)) * 2);

  // Drop shadow / water ripple
  p(ctx, -7, -1, 14, 3, 'rgba(9,13,20,0.42)');

  const bodyTint = burnPct > 0.25 ? (burnPct > 0.65 ? '#ff922b' : '#e8590c') : null;

  if (key === 'crab') {
    const leg = floor(t * 6) & 1;
    for (const s of [-1, 1]) {
      p(ctx, s * 6, -4 - leg, 3, 2, '#9d4edd');
      p(ctx, s * 8, -2 + leg, 3, 2, '#c77dff');
    }
    p(ctx, -7, -9 - hop, 14, 7, OL);
    p(ctx, -6, -8 - hop, 12, 5, hurt ? '#ff4d6d' : (bodyTint || '#4e2670'));
    p(ctx, -5, -8 - hop, 8, 2, '#854eb5');
    p(ctx, -4, -6 - hop, 2, 2, '#ff2a7a');
    p(ctx, 2, -6 - hop, 2, 2, '#ff2a7a');
  } else if (key === 'lurker') {
    p(ctx, -5, -13 - hop, 10, 12, OL);
    p(ctx, -4, -12 - hop, 8, 10, hurt ? '#ff4d6d' : (bodyTint || '#195c57'));
    p(ctx, -1, -15 - hop + (floor(t * 4) & 1), 2, 4, '#52e3a8');
    p(ctx, -3, -9 - hop, 2, 2, '#b5ff4d'); p(ctx, 1, -9 - hop, 2, 2, '#b5ff4d');
  } else if (key === 'moth') {
    // Last Light: Ember Moth fluttering wings + amber glow
    const flap = floor(sin(t * 14) * 3);
    p(ctx, -8, -11 + flap, 7, 5, OL); p(ctx, 1, -11 + flap, 7, 5, OL);
    p(ctx, -7, -10 + flap, 5, 3, bodyTint || '#ff922b');
    p(ctx, 2, -10 + flap, 5, 3, bodyTint || '#ff922b');
    p(ctx, -2, -12, 4, 8, '#3d1c0a');
    p(ctx, -1, -11, 2, 3, '#ffd43b');
  } else if (key === 'eel') {
    // Last Light: Sinuous Shadow Eel
    for (let i = 0; i < 6; i++) {
      const sy = sin(t * 7 + i * 0.9) * 3;
      const sx = -10 + i * 4;
      p(ctx, sx - 1, -7 + sy - 1, 5, 5, OL);
      p(ctx, sx, -7 + sy, 3, 3, bodyTint || (i === 5 ? '#36235e' : '#1b1433'));
      if (i % 2 === 0) p(ctx, sx + 1, -8 + sy, 1, 1, '#9775fa');
    }
    p(ctx, 11, -7 + sin(t * 7 + 4.5) * 3, 2, 2, '#ff2a7a');
  } else if (key === 'angler') {
    // Last Light: Lantern Angler with cyan lure halo
    p(ctx, -8, -12, 15, 11, OL);
    p(ctx, -7, -11, 13, 9, bodyTint || '#192a40');
    p(ctx, -4, -9, 6, 4, '#2c4869');
    p(ctx, -2, -5, 7, 2, '#f1f5f9'); // jagged teeth
    // Glowing cyan lure dangling ahead
    p(ctx, 6, -15, 4, 2, '#94a3b8');
    p(ctx, 9, -13, 4, 4, '#48cae4');
    p(ctx, 10, -12, 2, 2, '#e0f7ff');
  } else if (key === 'ray' || key === 'maw') {
    p(ctx, -10, -8, 20, 7, OL);
    p(ctx, -9, -7, 18, 5, bodyTint || (key === 'ray' ? '#173852' : '#3a1b2e'));
    p(ctx, -6, -6, 12, 2, key === 'ray' ? '#38bdf8' : '#e63946');
    p(ctx, -3, -6, 2, 1, '#e0f7ff'); p(ctx, 2, -6, 2, 1, '#e0f7ff');
  }

  // Burn ring + HP bar if damaged
  if (burnPct > 0.05) {
    p(ctx, -7, 3, 14, 2, '#241005');
    p(ctx, -7, 3, Math.round(14 * Math.min(1, burnPct)), 2, '#ff922b');
  } else if (maxHp > 1 && hp < maxHp) {
    p(ctx, -7, -17, 14, 3, '#0b0e14');
    p(ctx, -6, -16, Math.round(12 * Math.max(0.05, hp / maxHp)), 1, '#e63946');
  }
  ctx.restore();
}

// ============================================================================
// Handcrafted Organic Pixel Trees, Sanctuary Ruins, Waterfall & Vessels
// ============================================================================
const TREE_PAL = {
  oak:   ['#9ae66e', '#4ab34f', '#25703a', '#133d28'],
  ash:   ['#eba067', '#bd5a35', '#78301f', '#401815'],
  frost: ['#dbf4ff', '#8bc2e6', '#568bb3', '#2d4b69'],
  dusk:  ['#80f5d2', '#3bb59a', '#1d786a', '#0e3d3d'],
};

export function drawLushTree(ctx, x, y, t, kind = 'oak') {
  const pal = TREE_PAL[kind] || TREE_PAL.oak;
  const sw = Math.round(sin(t * 1.4 + x * 0.05) * 1);
  ctx.save();
  ctx.translate(Math.round(x), Math.round(y));

  // Ground shadow
  p(ctx, -13, -3, 26, 6, 'rgba(9,15,20,0.34)');

  // Tapered curved trunk & flared roots (zero blocky cube!)
  p(ctx, -5, -3, 10, 3, OL);
  p(ctx, -3, -19, 6, 17, OL);
  p(ctx, -4, -2, 8, 2, '#7d4a29');
  p(ctx, -2, -18, 4, 16, '#6e3f23');
  p(ctx, -2, -17, 2, 14, '#9c5f38');

  // Overlapping rounded lush pixel canopy clusters
  const drawCluster = (cx, cy, rx, ry) => {
    for (let dy = -ry - 1; dy <= ry + 1; dy++) {
      for (let dx = -rx - 1; dx <= rx + 1; dx++) {
        const d = (dx / rx) ** 2 + (dy / ry) ** 2;
        if (d > 1.18) continue;
        if (d > 0.92) { p(ctx, cx + dx, cy + dy, 1, 1, OL); continue; }
        const lit = -dy * 0.12 - dx * 0.06;
        const ch = (dx + dy) & 1;
        const col = lit > 0.65 ? pal[0] : lit > 0.2 ? (ch ? pal[0] : pal[1]) : lit > -0.35 ? pal[1] : lit > -0.7 ? (ch ? pal[1] : pal[2]) : pal[3];
        p(ctx, cx + dx, cy + dy, 1, 1, col);
      }
    }
  };
  drawCluster(sw - 7, -23, 8, 6);
  drawCluster(sw + 7, -22, 8, 6);
  drawCluster(sw, -28, 10, 7);
  ctx.restore();
}

export function drawNodeProp(ctx, nd, t) {
  const x = Math.round(nd.x), y = Math.round(nd.y);
  if (nd.kind === 'tree') { drawLushTree(ctx, x, y, t, nd.treeKind || 'oak'); return; }
  ctx.save(); ctx.translate(x, y);
  p(ctx, -7, -2, 14, 4, 'rgba(9,14,20,0.35)');
  if (nd.kind === 'berry') {
    for (const [cx, cy, r] of [[-4, -5, 5], [4, -5, 5], [0, -8, 6]]) {
      p(ctx, cx - r - 1, cy - r, r * 2 + 2, r * 2, OL);
      p(ctx, cx - r, cy - r + 1, r * 2, r * 2 - 2, '#246b35');
      p(ctx, cx - r + 1, cy - r + 1, r + 2, r, '#47ad50');
    }
    for (const [bx, by] of [[-4, -8], [1, -9], [4, -5], [-2, -4], [2, -5]]) {
      p(ctx, bx, by, 2, 2, '#e63946'); p(ctx, bx, by, 1, 1, '#ffd6e0');
    }
  } else if (nd.kind === 'wood') {
    p(ctx, -9, -5, 18, 6, OL);
    p(ctx, -8, -4, 16, 4, '#6e4226');
    p(ctx, -7, -4, 12, 2, '#a36b41');
    p(ctx, 6, -4, 2, 4, '#d9ad7c');
    p(ctx, -4, -5, 4, 1, '#4ab34f');
  } else if (nd.kind === 'stone') {
    p(ctx, -8, -8, 16, 9, OL); p(ctx, -6, -10, 12, 11, OL);
    p(ctx, -7, -7, 14, 7, '#58646e');
    p(ctx, -5, -9, 10, 6, '#7a8994');
    p(ctx, -4, -9, 5, 3, '#a9b8c2');
    p(ctx, 0, -9, 4, 2, '#4ab34f');
  }
  ctx.restore();
}

export function drawCampfire(ctx, x, y, t, isBeacon = false) {
  ctx.save(); ctx.translate(Math.round(x), Math.round(y));
  // 8 stones around fire ring
  for (let k = 0; k < 8; k++) {
    const a = (k / 8) * PI * 2;
    p(ctx, cos(a) * 8 - 2, sin(a) * 5 - 1, 4, 3, OL);
    p(ctx, cos(a) * 8 - 1, sin(a) * 5, 2, 2, '#8b99a3');
  }
  const fl = floor(t * 9) & 3;
  const c1 = isBeacon ? '#0284c7' : '#d9480f';
  const c2 = isBeacon ? '#38bdf8' : '#f59e0b';
  const c3 = isBeacon ? '#e0f7ff' : '#fef08a';
  const sc = isBeacon ? 1.5 : 1;
  ctx.scale(sc, sc);
  p(ctx, -4, -2, 8, 3, '#5c3c24');
  p(ctx, -4 + (fl & 1), -11, 8, 10, OL);
  p(ctx, -3 + (fl & 1), -10, 6, 8, c1);
  p(ctx, -2 - (fl & 1), -13, 4, 9, c2);
  p(ctx, -1, -9 + (fl & 1), 2, 5, c3);
  ctx.restore();
}

export function drawSanctuary(ctx, x, y, t, hasBrazier) {
  ctx.save(); ctx.translate(Math.round(x), Math.round(y));
  // Stepped mossy Tidekeeper Sanctuary pyramid
  p(ctx, -48, -28, 96, 44, OL);
  p(ctx, -47, -27, 94, 42, '#5e665c');
  p(ctx, -46, -26, 92, 4, '#8d9689');
  p(ctx, -36, -42, 72, 18, OL);
  p(ctx, -35, -41, 70, 16, '#717a6e');
  p(ctx, -34, -40, 68, 3, '#a4ad9f');
  p(ctx, -24, -56, 48, 16, OL);
  p(ctx, -23, -55, 46, 14, '#848f80');
  // Carved brick seams & moss patches
  for (let bx = -42; bx <= 34; bx += 14) {
    p(ctx, bx, -20, 12, 1, '#3b423a');
    p(ctx, bx + 4, -26, 4, 2, '#3d7d3a');
  }
  // Stone columns & Solar Crest Arch
  for (const sx of [-18, -10, 8, 16]) {
    p(ctx, sx, -76, 5, 22, OL); p(ctx, sx + 1, -75, 3, 20, '#b5ac94');
  }
  p(ctx, -22, -82, 44, 7, OL); p(ctx, -21, -81, 42, 5, '#c9bfa6');
  // Glowing cyan Heart of the Tide crystal hovering above altar
  const bob = Math.round(sin(t * 2.5) * 2);
  p(ctx, -4, -69 + bob, 8, 12, '#0284c7');
  p(ctx, -3, -68 + bob, 6, 10, '#48cae4');
  p(ctx, -1, -66 + bob, 2, 5, '#e0f7ff');
  // Processional carved stairs down front
  for (let s = 0; s < 9; s++) {
    p(ctx, -13, -52 + s * 6, 26, 5, OL);
    p(ctx, -12, -51 + s * 6, 24, 3, s % 2 === 0 ? '#b5ac94' : '#9c937c');
  }
  if (hasBrazier) drawCampfire(ctx, 0, -54, t, false);
  ctx.restore();
}

export function drawWaterfall(ctx, x, y, t) {
  ctx.save(); ctx.translate(Math.round(x), Math.round(y));
  // Cliff ledge + cascading pixel streaks
  p(ctx, -18, -32, 36, 10, '#47524a');
  p(ctx, -14, -24, 28, 36, '#147a8c');
  for (let k = 0; k < 14; k++) {
    const sx = -12 + ((k * 5) % 23);
    const sy = -24 + (((k * 9 + floor(t * 24)) % 34));
    p(ctx, sx, sy, 2, 5, k % 2 === 0 ? '#48cae4' : '#e0f7ff');
  }
  // Foaming lagoon pool
  p(ctx, -24, 10, 48, 22, '#0e5b6b');
  p(ctx, -20, 12, 40, 16, '#157d8f');
  const r = floor(t * 5) % 4;
  p(ctx, -14 - r, 12, 28 + r * 2, 2, '#caf0f8');
  ctx.restore();
}

export function drawWreck(ctx, x, y) {
  ctx.save(); ctx.translate(Math.round(x), Math.round(y));
  p(ctx, -26, -8, 52, 18, 'rgba(9,14,20,0.35)');
  p(ctx, -24, -10, 48, 16, OL);
  p(ctx, -23, -9, 46, 14, '#5e3820');
  p(ctx, -20, -7, 40, 4, '#8c5835');
  // Exposed ship ribs & leaning broken mast
  for (let rx = -16; rx <= 16; rx += 8) p(ctx, rx, -13, 3, 8, '#402514');
  p(ctx, -2, -32, 4, 24, OL); p(ctx, -1, -31, 2, 22, '#7d4c2c');
  p(ctx, 1, -28, 12, 9, '#d6ccb8');
  ctx.restore();
}

export function drawPier(ctx, x, y, t, repaired, hasBeacon) {
  ctx.save(); ctx.translate(Math.round(x), Math.round(y));
  p(ctx, -16, -6, 36, 18, OL);
  p(ctx, -15, -5, 34, 16, '#6e4226');
  for (let px = -12; px <= 14; px += 5) p(ctx, px, -5, 4, 16, '#965e38');
  for (const [mx, my] of [[-14, -7], [16, -7], [-14, 9], [16, 9]]) p(ctx, mx, my, 4, 5, '#472916');
  if (repaired) { p(ctx, -6, -8, 12, 3, '#f4b942'); }
  if (hasBeacon) drawCampfire(ctx, 12, -2, t, true);
  ctx.restore();
}

export function drawStructProp(ctx, st, t) {
  if (st.kind === 'fire' || st.kind === 'brazier' || st.kind === 'beacon') {
    drawCampfire(ctx, st.x, st.y, t, st.kind === 'beacon');
    return;
  }
  ctx.save(); ctx.translate(Math.round(st.x), Math.round(st.y));
  if (st.kind === 'hut') {
    p(ctx, -17, -24, 34, 24, OL);
    p(ctx, -16, -15, 32, 14, '#6e4226');
    p(ctx, -18, -26, 36, 13, OL);
    p(ctx, -17, -25, 34, 11, '#a87042');
    p(ctx, -4, -10, 8, 9, '#2b190d');
    p(ctx, 7, -12, 6, 5, '#fbbf24');
  } else if (st.kind === 'tower') {
    p(ctx, -9, -40, 18, 40, OL);
    p(ctx, -6, -30, 12, 29, '#6e4226');
    p(ctx, -10, -42, 20, 12, '#8b99a3');
    p(ctx, -4, -39, 8, 4, '#fbbf24');
  }
  ctx.restore();
}

export function drawGalleon(ctx, x, y, yaw, isEnemy, t) {
  ctx.save();
  ctx.translate(Math.round(x), Math.round(y));
  ctx.rotate(yaw);

  // Frothy trailing surf wake
  const wf = floor(t * 8) & 1;
  p(ctx, -6, 18 + wf, 2, 9, 'rgba(224,247,255,0.55)');
  p(ctx, 4, 18 - wf, 2, 9, 'rgba(224,247,255,0.55)');

  // Tapered curved galleon hull (top-down facing -Y at yaw=0)
  p(ctx, -9, -18, 18, 36, OL);
  p(ctx, -8, -16, 16, 33, isEnemy ? '#3d1c1c' : '#734427');
  p(ctx, -6, -19, 12, 6, isEnemy ? '#291212' : '#5e351c');
  p(ctx, -6, -12, 12, 25, isEnemy ? '#572a2a' : '#965d38');
  p(ctx, -7, 8, 14, 8, isEnemy ? '#c1121f' : '#f4b942'); // Stern filigree trim

  // Two curved billowing sails
  for (const sy of [-6, 5]) {
    p(ctx, -13, sy - 3, 26, 6, OL);
    p(ctx, -12, sy - 2, 24, 4, isEnemy ? '#1f1d2b' : '#faf3df');
    p(ctx, -10, sy - 1, 20, 2, isEnemy ? '#37344a' : '#ffffff');
  }
  // Pirate skull or gold flag
  p(ctx, -1, -2, 6, 4, isEnemy ? '#e63946' : '#f4b942');
  ctx.restore();
}

// ============================================================================
// Map 2: LAST LIGHT — Storm Lighthouse Crag, Cottages, Kelp Abyss & Kraken
// ============================================================================
export function drawLighthouseCrag(ctx, cx, cy, t, panesLeft, oilPct, beamAng, flare, isAbyssView) {
  ctx.save(); ctx.translate(Math.round(cx), Math.round(cy));

  // Breaking wave surf foam ring around rocky island
  const surf = floor(t * 5) % 4;
  p(ctx, -46 - surf, -22, 92 + surf * 2, 44, 'rgba(202,240,248,0.22)');
  p(ctx, -38, -18, 76, 36, OL);
  p(ctx, -36, -16, 72, 32, '#2d3b38');
  p(ctx, -32, -13, 64, 24, '#3a5743');
  p(ctx, -26, -10, 48, 16, '#48734d');

  // Jetty Pier & hanging golden lantern
  p(ctx, 22, 8, 30, 9, OL);
  p(ctx, 23, 9, 28, 7, '#6e4226');
  p(ctx, 48, 3, 3, 9, '#3d2415');
  p(ctx, 48, 1, 4, 4, '#ffd43b');

  // Keeper's Cottage with warm window & chimney smoke
  p(ctx, 6, -16, 22, 16, OL);
  p(ctx, 7, -11, 20, 10, '#787f74');
  p(ctx, 5, -18, 24, 8, '#362d30');
  p(ctx, 13, -9, 6, 5, '#ffb703');
  const smk = floor(t * 6) % 8;
  p(ctx, 21, -21 - smk, 3, 3, 'rgba(200,220,235,0.55)');

  // Towering Brick Storm Lighthouse
  p(ctx, -10, -46, 20, 44, OL);
  p(ctx, -9, -45, 18, 42, '#8b9387');
  p(ctx, -8, -44, 7, 40, '#aeb8a8');
  // Red/gold storm bands
  p(ctx, -9, -28, 18, 6, '#8f2929');
  // Glass Lantern Room (5 panes!)
  p(ctx, -9, -56, 18, 10, OL);
  for (let i = 0; i < 5; i++) {
    const intact = i < panesLeft;
    p(ctx, -7 + i * 3, -54, 2, 7, intact ? (flare > 0 ? '#ffffff' : '#ffe066') : '#1c2430');
  }
  // Domed cupola + whipping flag
  p(ctx, -10, -60, 20, 5, '#2b323b');
  p(ctx, -4, -64, 8, 4, '#525f70');
  p(ctx, 0, -68, 6 + (floor(t * 10) & 1), 3, '#f4b942');

  ctx.restore();

  // Underwater Bioluminescent Kelp silhouettes when Abyss View is active
  if (isAbyssView) {
    for (let k = 0; k < 14; k++) {
      const kx = (k * 37 + 16) % 480;
      const sway = sin(t * 2.2 + k) * 4;
      for (let seg = 0; seg < 7; seg++) {
        p(ctx, kx + sway * (seg / 6), 270 - seg * 9, 4, 8, seg % 2 === 0 ? '#0d6e6e' : '#2ec4b6');
      }
    }
  }

  // Radiant Pixel Searchlight Cone from Lantern Room!
  if (oilPct > 1) {
    const lx = cx, ly = cy - 51;
    const reach = flare > 0 ? 340 : 255;
    const halfAng = flare > 0 ? 0.34 : 0.24;
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    ctx.fillStyle = flare > 0 ? 'rgba(255, 224, 110, 0.36)' : 'rgba(255, 198, 72, 0.24)';
    ctx.beginPath();
    ctx.moveTo(lx, ly);
    ctx.lineTo(lx + cos(beamAng - halfAng) * reach, ly + sin(beamAng - halfAng) * reach);
    ctx.lineTo(lx + cos(beamAng + halfAng) * reach, ly + sin(beamAng + halfAng) * reach);
    ctx.closePath();
    ctx.fill();

    // Inner bright core beam
    ctx.fillStyle = flare > 0 ? 'rgba(255, 250, 205, 0.38)' : 'rgba(255, 240, 170, 0.22)';
    ctx.beginPath();
    ctx.moveTo(lx, ly);
    ctx.lineTo(lx + cos(beamAng - halfAng * 0.42) * reach, ly + sin(beamAng - halfAng * 0.42) * reach);
    ctx.lineTo(lx + cos(beamAng + halfAng * 0.42) * reach, ly + sin(beamAng + halfAng * 0.42) * reach);
    ctx.closePath();
    ctx.fill();

    // Floating dust motes along the beam
    for (let m = 0; m < 10; m++) {
      const dist = 30 + ((m * 29 + floor(t * 45)) % (reach - 40));
      const aOff = sin(t * 2 + m * 1.7) * halfAng * 0.7;
      p(ctx, lx + cos(beamAng + aOff) * dist, ly + sin(beamAng + aOff) * dist, 2, 2, '#fff9db');
    }
    ctx.restore();
  }
}

export function drawKraken(ctx, head, tentacles, t) {
  // 4 Towering Kraken Tentacles with weak-point orbs
  for (const tn of tentacles) {
    if (tn.severed) continue;
    ctx.save(); ctx.translate(Math.round(tn.x), Math.round(tn.y));
    const sw = sin(t * 3 + tn.id) * 4;
    for (let seg = 0; seg < 6; seg++) {
      const w = 11 - seg;
      const sx = sw * (seg / 5) - w * 0.5;
      const sy = -seg * 7;
      p(ctx, sx - 1, sy - 1, w + 2, 8, OL);
      p(ctx, sx, sy, w, 6, tn.burnPct > 0.3 ? '#e8590c' : '#2d1e42');
      p(ctx, sx + 2, sy + 2, 2, 2, '#f06595'); // sucker disc
    }
    // Pulsing weak point core
    p(ctx, sw - 3, -38, 6, 6, floor(t * 6) & 1 ? '#ff2a7a' : '#ff8787');
    p(ctx, -8, 6, 16, 3, '#10141d');
    p(ctx, -7, 7, Math.round(14 * (tn.hp / tn.maxHp)), 1, '#e63946');
    ctx.restore();
  }

  // Kraken Head rising at storm horizon
  if (head.active) {
    ctx.save(); ctx.translate(Math.round(head.x), Math.round(head.y));
    const bob = Math.round(sin(t * 2.2) * 2);
    p(ctx, -20, -34 + bob, 40, 36, OL);
    p(ctx, -18, -32 + bob, 36, 32, head.burnPct > 0.3 ? '#d9480f' : '#221836');
    p(ctx, -14, -30 + bob, 28, 12, '#3c2a5e');
    // Glowing amber predator eyes
    p(ctx, -11, -16 + bob, 5, 4, '#ffb703'); p(ctx, 6, -16 + bob, 5, 4, '#ffb703');
    p(ctx, -9, -15 + bob, 2, 2, '#fff3bf'); p(ctx, 8, -15 + bob, 2, 2, '#fff3bf');
    // Boss HP Bar
    p(ctx, -24, -40, 48, 4, '#090d14');
    p(ctx, -23, -39, Math.round(46 * Math.max(0, head.hp / head.maxHp)), 2, '#e63946');
    ctx.restore();
  }
}
