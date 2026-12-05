// ============================================================================
// Seeded PRNG, 2D Noise, Island Heightfield, and WebGL2 Matrix Math
// ============================================================================
const { sin, cos, sqrt, min, max, abs, floor, ceil, PI, atan2, hypot, exp, tan, round, pow } = Math;
const TAU = PI * 2;
const clamp = (x, a, b) => (x < a ? a : x > b ? b : x);
const mix = (a, b, t) => a + (b - a) * t;
const sstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

let _seed = 20261205;
const rseed = (s) => { _seed = (20261205 + Math.imul(s | 0, 7919)) | 0; };
const rnd = () => {
  _seed = (_seed + 0x6D2B79F5) | 0;
  let t = Math.imul(_seed ^ (_seed >>> 15), 1 | _seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const rr = (a, b) => a + (b - a) * rnd();

const ihash = (x, z, s) => {
  let h = (Math.imul(x, 374761393) + Math.imul(z, 668265263) + Math.imul(s, 1442695041)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};
const vnoise = (x, z, s = 1) => {
  const ix = floor(x), iz = floor(z);
  let fx = x - ix, fz = z - iz;
  fx = fx * fx * (3 - 2 * fx); fz = fz * fz * (3 - 2 * fz);
  return mix(
    mix(ihash(ix, iz, s), ihash(ix + 1, iz, s), fx),
    mix(ihash(ix, iz + 1, s), ihash(ix + 1, iz + 1, s), fx),
    fz
  );
};
const fbm = (x, z, s = 1, oct = 4) => {
  let a = 0.5, sum = 0, norm = 0;
  for (let i = 0; i < oct; i++) {
    sum += a * vnoise(x, z, s + i * 17);
    norm += a;
    const nx = x * 1.64 + z * 1.12 + 7.3;
    const nz = -x * 1.12 + z * 1.64 + 13.1;
    x = nx; z = nz; a *= 0.5;
  }
  return sum / norm;
};

// Procedural island elevation for any infinite island index (seed >= 1)
function islandY(x, z, seed, biome = 0) {
  const r = hypot(x, z);
  const ang = atan2(z, x);
  const coastWarp = (fbm(cos(ang) * 1.4 + seed, sin(ang) * 1.4, seed, 3) - 0.5) * 7.0;
  const maxR = 19.0 + coastWarp;
  const mask = 1.0 - sstep(maxR - 5.5, maxR + 1.5, r);
  const n = fbm(x * 0.08 + seed * 3.1, z * 0.08 - seed * 2.3, seed, 4);
  const peakScale = biome === 2 ? 7.2 : biome === 1 ? 5.6 : 4.2;
  const h = -0.85 + mask * (1.25 + n * peakScale * (1.0 - sstep(4, maxR - 2, r) * 0.65));
  return h;
}

function mat4Mul(a, b) {
  const o = new Float32Array(16);
  for (let c = 0; c < 4; c++) {
    const b0 = b[c * 4], b1 = b[c * 4 + 1], b2 = b[c * 4 + 2], b3 = b[c * 4 + 3];
    o[c * 4]     = a[0] * b0 + a[4] * b1 + a[8]  * b2 + a[12] * b3;
    o[c * 4 + 1] = a[1] * b0 + a[5] * b1 + a[9]  * b2 + a[13] * b3;
    o[c * 4 + 2] = a[2] * b0 + a[6] * b1 + a[10] * b2 + a[14] * b3;
    o[c * 4 + 3] = a[3] * b0 + a[7] * b1 + a[11] * b2 + a[15] * b3;
  }
  return o;
}

function makeLookPersp(eye, target, fovDeg, aspect, near = 2.0, far = 95) {
  let fx = target[0] - eye[0], fy = target[1] - eye[1], fz = target[2] - eye[2];
  const fl = hypot(fx, fy, fz) || 1;
  fx /= fl; fy /= fl; fz /= fl;
  let rx = -fz, rz = fx;
  const rl = hypot(rx, rz) || 1;
  rx /= rl; rz /= rl;
  const ux = -fy * rz, uy = rz * fx - rx * fz, uz = fy * rx;
  const ex = eye[0], ey = eye[1], ez = eye[2];
  const V = new Float32Array([
    rx, ux, -fx, 0,
    0,  uy, -fy, 0,
    rz, uz, -fz, 0,
    -(rx * ex + rz * ez), -(ux * ex + uy * ey + uz * ez), fx * ex + fy * ey + fz * ez, 1,
  ]);
  const f = 1 / tan((fovDeg * PI) / 360);
  const nf = 1 / (near - far);
  const P = new Float32Array([
    f / aspect, 0, 0, 0,
    0, f, 0, 0,
    0, 0, (far + near) * nf, -1,
    0, 0, 2 * far * near * nf, 0,
  ]);
  return { vp: mat4Mul(P, V), fwd: [fx, fy, fz], right: [rx, 0, rz], up: [ux, uy, uz] };
}
