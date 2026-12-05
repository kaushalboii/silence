// ============================================================================
// Real-time 24-Hour Clock & Atmospheric Lighting (Morning, Midday, Sunset, Night)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';

const KEYS = [
  { h: 0.0,  name: 'Midnight', sky: 0x070d1a, fog: 0x0a1324, sun: 0x4b6ba8, sunI: 0.45, amb: 0x1a2844, ambI: 0.55 },
  { h: 5.5,  name: 'Dawn',     sky: 0x3b355c, fog: 0xd9805b, sun: 0xff9e66, sunI: 1.55, amb: 0x5c475e, ambI: 0.72 },
  { h: 8.5,  name: 'Morning',  sky: 0x4e96db, fog: 0x9ecce8, sun: 0xfff1d6, sunI: 2.35, amb: 0x6b8ba8, ambI: 0.85 },
  { h: 13.0, name: 'Midday',   sky: 0x3a88d8, fog: 0x8cc8ec, sun: 0xfff9eb, sunI: 2.65, amb: 0x769bb8, ambI: 0.92 },
  { h: 17.6, name: 'Sunset',   sky: 0x2d2952, fog: 0xe27246, sun: 0xff7b3b, sunI: 1.85, amb: 0x66404a, ambI: 0.75 },
  { h: 20.5, name: 'Night',    sky: 0x081020, fog: 0x0c182e, sun: 0x5c80c4, sunI: 0.52, amb: 0x1c2b4a, ambI: 0.58 },
  { h: 24.0, name: 'Midnight', sky: 0x070d1a, fog: 0x0a1324, sun: 0x4b6ba8, sunI: 0.45, amb: 0x1a2844, ambI: 0.55 },
];

const cA = new THREE.Color(), cB = new THREE.Color();

export function getRealHours() {
  const d = new Date();
  return d.getHours() + d.getMinutes() / 60 + d.getSeconds() / 3600;
}

export function fmtClock(hr) {
  const m = Math.floor((((hr % 24) + 24) % 24) * 60);
  return `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
}

export function eval24hEnv(hours) {
  const h = ((hours % 24) + 24) % 24;
  let k0 = KEYS[0], k1 = KEYS[1];
  for (let i = 0; i < KEYS.length - 1; i++) {
    if (h >= KEYS[i].h && h <= KEYS[i + 1].h) { k0 = KEYS[i]; k1 = KEYS[i + 1]; break; }
  }
  const t = Math.max(0, Math.min(1, (h - k0.h) / Math.max(0.001, k1.h - k0.h)));
  const s = t * t * (3 - 2 * t);
  const isDay = h >= 5.5 && h <= 18.5;
  const ang = isDay
    ? ((h - 6.0) / 12.0) * Math.PI
    : (((h >= 18.5 ? h - 18.5 : h + 5.5) / 11.0)) * Math.PI;
  const dir = new THREE.Vector3(
    Math.cos(ang) * (isDay ? -0.82 : 0.72),
    Math.max(0.18, Math.sin(ang) * 0.92),
    -0.42
  ).normalize();

  return {
    phase: isDay ? (h < 7.3 ? 'Dawn' : h < 11.5 ? 'Morning' : h < 16.0 ? 'Midday' : 'Sunset') : 'Night',
    isNight: !isDay,
    skyColor: cA.setHex(k0.sky).lerp(cB.setHex(k1.sky), s).clone(),
    fogColor: cA.setHex(k0.fog).lerp(cB.setHex(k1.fog), s).clone(),
    sunColor: cA.setHex(k0.sun).lerp(cB.setHex(k1.sun), s).clone(),
    ambColor: cA.setHex(k0.amb).lerp(cB.setHex(k1.amb), s).clone(),
    sunIntensity: k0.sunI + (k1.sunI - k0.sunI) * s,
    ambIntensity: k0.ambI + (k1.ambI - k0.ambI) * s,
    sunDir: dir,
  };
}
