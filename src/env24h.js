// ============================================================================
// Real-time 24-Hour Clock & Atmospheric Lighting (Morning, Midday, Sunset, Night)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';

const KEYS = [
  { h: 0.0,  name: 'Midnight', sky: 0x0a1529, fog: 0x10203b, sun: 0x6c92d4, sunI: 0.85, amb: 0x2f4b78, ambI: 0.95 },
  { h: 5.5,  name: 'Dawn',     sky: 0x3b355c, fog: 0xd9805b, sun: 0xff9e66, sunI: 1.65, amb: 0x5c475e, ambI: 0.92 },
  { h: 8.5,  name: 'Morning',  sky: 0x4e96db, fog: 0x9ecce8, sun: 0xfff1d6, sunI: 2.35, amb: 0x6b8ba8, ambI: 0.98 },
  { h: 13.0, name: 'Midday',   sky: 0x3a88d8, fog: 0x8cc8ec, sun: 0xfff9eb, sunI: 2.65, amb: 0x769bb8, ambI: 1.05 },
  { h: 17.6, name: 'Sunset',   sky: 0x382b5c, fog: 0xe87b4a, sun: 0xff8442, sunI: 1.95, amb: 0x784b54, ambI: 0.96 },
  { h: 20.5, name: 'Night',    sky: 0x0c182e, fog: 0x132440, sun: 0x769ce0, sunI: 0.90, amb: 0x324f7d, ambI: 0.98 },
  { h: 24.0, name: 'Midnight', sky: 0x0a1529, fog: 0x10203b, sun: 0x6c92d4, sunI: 0.85, amb: 0x2f4b78, ambI: 0.95 },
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
