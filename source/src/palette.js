// ============================================================================
// 24-Hour Live Clock Sky/Sun/Moon Lighting & Pixel-Art Palette Snapper
// ============================================================================
const KEYS_24H = [
  { h: 0.0,  name: 'MIDNIGHT', skyT: [.02,.04,.09], skyH: [.05,.10,.18], sun: [.32,.46,.72], amb: [.14,.20,.34], water: [.04,.10,.20] },
  { h: 5.5,  name: 'DAWN',     skyT: [.12,.16,.34], skyH: [.88,.48,.34], sun: [1.0,.62,.38], amb: [.32,.26,.34], water: [.12,.22,.36] },
  { h: 8.5,  name: 'MORNING',  skyT: [.18,.48,.86], skyH: [.66,.84,.96], sun: [1.0,.92,.78], amb: [.45,.52,.60], water: [.12,.42,.66] },
  { h: 13.0, name: 'MIDDAY',   skyT: [.14,.46,.90], skyH: [.56,.82,.96], sun: [1.0,.97,.90], amb: [.50,.56,.62], water: [.10,.46,.74] },
  { h: 17.8, name: 'SUNSET',   skyT: [.16,.18,.42], skyH: [.94,.42,.22], sun: [1.0,.48,.22], amb: [.38,.24,.28], water: [.18,.22,.36] },
  { h: 20.5, name: 'NIGHT',    skyT: [.02,.05,.11], skyH: [.06,.12,.22], sun: [.36,.52,.80], amb: [.15,.22,.36], water: [.05,.11,.22] },
  { h: 24.0, name: 'MIDNIGHT', skyT: [.02,.04,.09], skyH: [.05,.10,.18], sun: [.32,.46,.72], amb: [.14,.20,.34], water: [.04,.10,.20] },
];

const mix3 = (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)];

function get24hEnv(hours) {
  const h = ((hours % 24) + 24) % 24;
  let k0 = KEYS_24H[0], k1 = KEYS_24H[1];
  for (let i = 0; i < KEYS_24H.length - 1; i++) {
    if (h >= KEYS_24H[i].h && h <= KEYS_24H[i + 1].h) { k0 = KEYS_24H[i]; k1 = KEYS_24H[i + 1]; break; }
  }
  const t = sstep(k0.h, k1.h, h);
  const sunAng = ((h - 6) / 12) * PI; // 06:00 sunrise -> 12:00 zenith -> 18:00 sunset
  const isDay = h >= 5.5 && h <= 18.5;
  let sx, sy, sz;
  if (isDay) {
    sx = cos(sunAng) * -0.82; sy = max(0.14, sin(sunAng) * 0.92); sz = -0.36;
  } else {
    // Moon arc during night
    const mAng = ((h >= 18.5 ? h - 18.5 : h + 5.5) / 11.0) * PI;
    sx = cos(mAng) * 0.72; sy = max(0.18, sin(mAng) * 0.85); sz = -0.45;
  }
  const sl = hypot(sx, sy, sz) || 1;
  return {
    phase: isDay ? (h < 7.5 ? 'DAWN' : h < 11.5 ? 'MORNING' : h < 16 ? 'MIDDAY' : 'SUNSET') : 'NIGHT',
    isNight: !isDay,
    skyT: mix3(k0.skyT, k1.skyT, t),
    skyH: mix3(k0.skyH, k1.skyH, t),
    sunCol: mix3(k0.sun, k1.sun, t),
    ambCol: mix3(k0.amb, k1.amb, t),
    waterCol: mix3(k0.water, k1.water, t),
    sunDir: [sx / sl, sy / sl, sz / sl],
  };
}

// 4 Biome Material Color Tables (sand, grass, rock, wood, leaf, shipWood, sail, metal, gold)
const BIOMES = [
  { name: 'Coral Shoals',    sand: [.88,.76,.52], grass: [.34,.66,.32], rock: [.42,.46,.52], leaf: [.22,.56,.26] },
  { name: 'Emerald Pines',   sand: [.78,.68,.48], grass: [.22,.52,.28], rock: [.36,.40,.46], leaf: [.14,.38,.22] },
  { name: 'Basalt Reef',     sand: [.48,.44,.42], grass: [.38,.48,.26], rock: [.24,.24,.28], leaf: [.44,.52,.24] },
  { name: 'Golden Atoll',    sand: [.94,.82,.54], grass: [.48,.68,.28], rock: [.52,.44,.38], leaf: [.26,.58,.24] },
];
