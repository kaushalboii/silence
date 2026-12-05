// ============================================================================
// sprite-gen Component-Row Atlas Baker (4x4 HD-2D sprite sheets + portraits)
// Rows: 0=idle, 1=walk, 2=gather, 3=attack | Cols: 4 animation frames (64x64)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';

export const CHAR_SPECS = {
  rowan:  { name: 'Rowan',        coat: '#c88a4b', accent: '#3d5a80', hair: '#2e1d12', skin: '#ecc29b', hat: false, weapon: 'sword' },
  lyra:   { name: 'Lyra',         coat: '#b84255', accent: '#e0b05c', hair: '#4a2315', skin: '#f0c8a4', hat: false, weapon: 'bow' },
  kael:   { name: 'Kael',         coat: '#6c584c', accent: '#a98467', hair: '#8d99ae', skin: '#dcb08a', hat: false, weapon: 'axe' },
  maren:  { name: 'Maren',        coat: '#386641', accent: '#a7c957', hair: '#22223b', skin: '#e6b89c', hat: false, weapon: 'staff' },
  toma:   { name: 'Toma',         coat: '#2b5973', accent: '#f4a261', hair: '#1d1e22', skin: '#d49d74', hat: 'bandana', weapon: 'rifle' },
  vane:   { name: 'Capt. Vane',   coat: '#3b1525', accent: '#f4b942', hair: '#15151a', skin: '#d8ab8a', hat: 'tricorn', weapon: 'cutlass' },
  pirate: { name: 'Pirate',       coat: '#7d2027', accent: '#26262c', hair: '#1c1917', skin: '#dfb18c', hat: 'bandana', weapon: 'cutlass' },
  crab:   { name: 'Shadow Crab',  coat: '#2d1e3e', accent: '#9d4edd', hair: '#10002b', skin: '#3c096c', monster: 'crab' },
  lurker: { name: 'Reef Lurker',  coat: '#133c3b', accent: '#38b000', hair: '#081c15', skin: '#2d6a4f', monster: 'lurker' },
};

function drawHumanFrame(ctx, cx, cy, spec, row, col) {
  const phase = (col / 4) * Math.PI * 2;
  const bob = row === 0 ? Math.sin(phase) * 1.4 : row === 1 ? Math.abs(Math.sin(phase)) * -2.2 : 0;
  const stride = row === 1 ? Math.sin(phase) * 5.5 : 0;
  const act = (row === 2 || row === 3) ? Math.sin((col / 3) * Math.PI) : 0;

  ctx.save();
  ctx.translate(cx, cy + bob);

  // Drop shadow on ground
  ctx.fillStyle = 'rgba(0,0,0,0.32)';
  ctx.beginPath();
  ctx.ellipse(0, 26 - bob, 11, 4, 0, 0, Math.PI * 2);
  ctx.fill();

  // Back cape/cloak for Rowan & Vane
  if (spec.coat === '#c88a4b' || spec.hat === 'tricorn') {
    ctx.fillStyle = spec.accent;
    ctx.beginPath();
    ctx.moveTo(-7, -2);
    ctx.lineTo(-11 - Math.sin(phase) * 2, 19);
    ctx.lineTo(10, 18);
    ctx.lineTo(7, -2);
    ctx.closePath();
    ctx.fill();
  }

  // Boots & legs
  ctx.fillStyle = '#1d2430';
  ctx.fillRect(-6 + stride * 0.5, 11, 5, 13);
  ctx.fillRect(1 - stride * 0.5, 11, 5, 13);
  ctx.fillStyle = '#3d2817';
  ctx.fillRect(-7 + stride * 0.5, 20, 6, 5);
  ctx.fillRect(1 - stride * 0.5, 20, 6, 5);

  // Torso tunic / coat with belt & highlight
  ctx.fillStyle = spec.coat;
  ctx.fillRect(-8, -5, 16, 17);
  ctx.fillStyle = 'rgba(255,255,255,0.14)';
  ctx.fillRect(-7, -4, 6, 13);
  ctx.fillStyle = '#2b1d12';
  ctx.fillRect(-8, 6, 16, 3);
  ctx.fillStyle = spec.accent;
  ctx.fillRect(-2, 6, 4, 3);

  // Arms & weapon/tool
  ctx.fillStyle = spec.coat;
  ctx.fillRect(-11, -3 + stride * 0.3, 4, 11);
  ctx.save();
  ctx.translate(9, -1);
  ctx.rotate(-0.3 + act * 1.45);
  ctx.fillStyle = spec.coat;
  ctx.fillRect(-1, -1, 4, 11);
  ctx.fillStyle = spec.skin;
  ctx.fillRect(-1, 9, 4, 3);
  if (spec.weapon === 'sword' || spec.weapon === 'cutlass') {
    ctx.fillStyle = '#e2e8f0';
    ctx.fillRect(1, 7, 3, -18);
    ctx.fillStyle = '#f4b942';
    ctx.fillRect(-2, 6, 8, 3);
  } else if (spec.weapon === 'axe') {
    ctx.fillStyle = '#7f4f24';
    ctx.fillRect(0, -10, 3, 20);
    ctx.fillStyle = '#cbd5e1';
    ctx.fillRect(2, -10, 6, 6);
  } else if (spec.weapon === 'bow') {
    ctx.strokeStyle = '#9c6644';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    ctx.arc(2, 2, 10, -1.2, 1.2);
    ctx.stroke();
  } else if (spec.weapon === 'staff') {
    ctx.fillStyle = '#6f4e37';
    ctx.fillRect(0, -12, 3, 24);
    ctx.fillStyle = '#52b788';
    ctx.beginPath(); ctx.arc(1.5, -13, 3.5, 0, Math.PI * 2); ctx.fill();
  } else if (spec.weapon === 'rifle') {
    ctx.fillStyle = '#582f0e';
    ctx.fillRect(-1, 5, 13, 3.5);
    ctx.fillStyle = '#94a3b8';
    ctx.fillRect(6, 5, 10, 2);
  }
  ctx.restore();

  // Head & expressive eyes
  ctx.fillStyle = spec.skin;
  ctx.fillRect(-6, -18, 12, 13);
  ctx.fillStyle = '#111827';
  ctx.fillRect(-3, -13, 2, 3);
  ctx.fillRect(2, -13, 2, 3);

  // Hair / Hat
  ctx.fillStyle = spec.hair;
  ctx.fillRect(-7, -21, 14, 5);
  ctx.fillRect(-7, -18, 2, 8);
  if (spec.hat === 'tricorn') {
    ctx.fillStyle = '#18181b';
    ctx.beginPath();
    ctx.moveTo(-13, -18); ctx.lineTo(0, -29); ctx.lineTo(13, -18); ctx.closePath();
    ctx.fill();
    ctx.fillStyle = '#f4b942';
    ctx.fillRect(-3, -23, 6, 2);
  } else if (spec.hat === 'bandana') {
    ctx.fillStyle = '#c1121f';
    ctx.fillRect(-7, -20, 14, 4);
  }

  ctx.restore();
}

function drawMonsterFrame(ctx, cx, cy, spec, row, col) {
  const phase = (col / 4) * Math.PI * 2;
  const lunge = row === 3 ? Math.sin((col / 3) * Math.PI) * 6 : 0;
  ctx.save();
  ctx.translate(cx, cy + 8 - lunge * 0.4);
  ctx.fillStyle = 'rgba(0,0,0,0.38)';
  ctx.beginPath(); ctx.ellipse(0, 16, 15, 5, 0, 0, Math.PI * 2); ctx.fill();

  if (spec.monster === 'crab') {
    ctx.fillStyle = spec.coat;
    ctx.beginPath(); ctx.ellipse(0, 2, 13, 9, 0, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = spec.accent; ctx.lineWidth = 2.5;
    for (let s = -1; s <= 1; s += 2) {
      for (let k = 0; k < 3; k++) {
        ctx.beginPath();
        ctx.moveTo(s * 8, 2 + k * 2);
        ctx.lineTo(s * (15 + Math.sin(phase + k) * 3), 10 + k * 2);
        ctx.stroke();
      }
    }
    ctx.fillStyle = '#ff006e';
    ctx.fillRect(-5, -2, 3, 3); ctx.fillRect(2, -2, 3, 3);
  } else {
    ctx.fillStyle = spec.coat;
    ctx.beginPath(); ctx.moveTo(-10, 14); ctx.lineTo(-6, -12); ctx.lineTo(6, -12); ctx.lineTo(10, 14); ctx.closePath(); ctx.fill();
    ctx.fillStyle = spec.accent;
    ctx.fillRect(-5, -7, 3, 3); ctx.fillRect(2, -7, 3, 3);
  }
  ctx.restore();
}

const cache = {};
export function getCharacterAtlas(key) {
  if (cache[key]) return cache[key];
  const spec = CHAR_SPECS[key] || CHAR_SPECS.rowan;
  const c = document.createElement('canvas');
  c.width = 256; c.height = 256;
  const ctx = c.getContext('2d');
  for (let row = 0; row < 4; row++) {
    for (let col = 0; col < 4; col++) {
      const fx = col * 64 + 32, fy = row * 64 + 36;
      if (spec.monster) drawMonsterFrame(ctx, fx, fy, spec, row, col);
      else drawHumanFrame(ctx, fx, fy, spec, row, col);
    }
  }
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.magFilter = THREE.NearestFilter;
  tex.minFilter = THREE.LinearMipmapLinearFilter;
  tex.repeat.set(0.25, 0.25);

  // Also bake crisp 128x128 portrait dataURL for dialogue UI
  const pc = document.createElement('canvas');
  pc.width = 128; pc.height = 128;
  const pctx = pc.getContext('2d');
  const grad = pctx.createLinearGradient(0, 0, 0, 128);
  grad.addColorStop(0, '#132436'); grad.addColorStop(1, '#09111c');
  pctx.fillStyle = grad; pctx.fillRect(0, 0, 128, 128);
  pctx.save();
  pctx.scale(2.8, 2.8);
  if (spec.monster) drawMonsterFrame(pctx, 22, 26, spec, 0, 0);
  else drawHumanFrame(pctx, 23, 33, spec, 0, 0);
  pctx.restore();

  return (cache[key] = { tex, portrait: pc.toDataURL(), spec });
}
