// ============================================================================
// Real-Time 24-Hour Clock & Atmospheric Pixel Lighting (Zero 3D Dependencies)
// ============================================================================
const KEYS = [
  { h: 0.0,  name: 'Midnight', skyTop: [10, 22, 48],  skyHor: [22, 44, 82],   shade: [14, 24, 52],   dark: 0.42 },
  { h: 5.5,  name: 'Dawn',     skyTop: [54, 48, 92],  skyHor: [224, 134, 92], shade: [68, 44, 62],   dark: 0.18 },
  { h: 8.5,  name: 'Morning',  skyTop: [68, 146, 220],skyHor: [158, 210, 240],shade: [255, 248, 225],dark: 0.0  },
  { h: 13.0, name: 'Midday',   skyTop: [52, 132, 218],skyHor: [142, 206, 242],shade: [255, 255, 245],dark: 0.0  },
  { h: 17.6, name: 'Sunset',   skyTop: [52, 38, 86],  skyHor: [238, 122, 68], shade: [220, 100, 48], dark: 0.22 },
  { h: 20.5, name: 'Night',    skyTop: [12, 26, 56],  skyHor: [24, 48, 90],   shade: [18, 30, 62],   dark: 0.40 },
  { h: 24.0, name: 'Midnight', skyTop: [10, 22, 48],  skyHor: [22, 44, 82],   shade: [14, 24, 52],   dark: 0.42 },
];

const lerp = (a, b, t) => a + (b - a) * t;
const lerpRGB = (c1, c2, t) => [
  Math.round(lerp(c1[0], c2[0], t)),
  Math.round(lerp(c1[1], c2[1], t)),
  Math.round(lerp(c1[2], c2[2], t)),
];
export const rgbCss = (c, a = 1) => a < 1 ? `rgba(${c[0]},${c[1]},${c[2]},${a.toFixed(2)})` : `rgb(${c[0]},${c[1]},${c[2]})`;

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
  return {
    phase: isDay ? (h < 7.3 ? 'Dawn' : h < 11.5 ? 'Morning' : h < 16.0 ? 'Midday' : 'Sunset') : 'Night',
    isNight: !isDay,
    skyTop: lerpRGB(k0.skyTop, k1.skyTop, s),
    skyHor: lerpRGB(k0.skyHor, k1.skyHor, s),
    shade: lerpRGB(k0.shade, k1.shade, s),
    dark: lerp(k0.dark, k1.dark, s),
  };
}
