// ============================================================================
// Math, reversed-Z perspective, camera basis, AABB collision & MeshBuilder
// ============================================================================
const { sin, cos, sqrt, min, max, abs, floor, ceil, PI, atan2, hypot, exp, tan } = Math;
const TAU = PI * 2;
const clamp = (x, a, b) => (x < a ? a : x > b ? b : x);
const mix = (a, b, t) => a + (b - a) * t;
const sstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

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

function makeCamMatrices(eye, yaw, pitch, fovDeg, aspect, near = 0.08) {
  const cp = cos(pitch), sp = sin(pitch), sy = sin(yaw), cy = cos(yaw);
  const fwd = [sy * cp, sp, -cy * cp];
  const right = [cy, 0, sy];
  const up = [
    right[1] * fwd[2] - right[2] * fwd[1],
    right[2] * fwd[0] - right[0] * fwd[2],
    right[0] * fwd[1] - right[1] * fwd[0],
  ];
  const ex = eye[0], ey = eye[1], ez = eye[2];
  const V = new Float32Array([
    right[0], up[0], -fwd[0], 0,
    right[1], up[1], -fwd[1], 0,
    right[2], up[2], -fwd[2], 0,
    -(right[0] * ex + right[1] * ey + right[2] * ez),
    -(up[0] * ex + up[1] * ey + up[2] * ez),
    fwd[0] * ex + fwd[1] * ey + fwd[2] * ez,
    1,
  ]);
  const thf = tan((fovDeg * PI) / 360);
  const f = 1 / thf;
  const P = new Float32Array([
    f / aspect, 0, 0, 0,
    0, f, 0, 0,
    0, 0, 0, -1,
    0, 0, near, 0,
  ]);
  return { vp: mat4Mul(P, V), fwd, right, up, thf };
}

// Resolve circle-vs-AABB collision in XZ plane so player cannot walk through solid furniture
function resolveXZ(x, z, r, boxes) {
  for (let i = 0; i < boxes.length; i++) {
    const b = boxes[i];
    const cx = clamp(x, b[0], b[1]);
    const cz = clamp(z, b[2], b[3]);
    const dx = x - cx, dz = z - cz;
    const d2 = dx * dx + dz * dz;
    if (d2 < r * r) {
      if (d2 > 1e-6) {
        const d = sqrt(d2);
        x = cx + (dx / d) * r;
        z = cz + (dz / d) * r;
      } else {
        const dl = abs(x - b[0]), dr = abs(b[1] - x), dt = abs(z - b[2]), db = abs(b[3] - z);
        const m = min(dl, dr, dt, db);
        if (m === dl) x = b[0] - r;
        else if (m === dr) x = b[1] + r;
        else if (m === dt) z = b[2] - r;
        else z = b[3] + r;
      }
    }
  }
  return [x, z];
}

// Vertex layout (32 bytes / 8 floats): px, py, pz, nx, ny, nz, matId, meta
class MeshBuilder {
  constructor() { this.v = []; this.i = []; }
  get nv() { return this.v.length / 8; }
  add(x, y, z, nx, ny, nz, mat = 0, meta = 0) {
    const idx = this.nv;
    this.v.push(x, y, z, nx, ny, nz, mat, meta);
    return idx;
  }
  tri(a, b, c) { this.i.push(a, b, c); }
  quad(a, b, c, d) { this.i.push(a, b, c, a, c, d); }

  box(cx, cy, cz, sx, sy, sz, mat = 0, meta = 0, yaw = 0) {
    const hx = sx * 0.5, hy = sy * 0.5, hz = sz * 0.5;
    const c = cos(yaw), s = sin(yaw);
    const xf = (x, y, z, dir) => {
      const rx = x * c + z * s, rz = -x * s + z * c;
      return dir ? [rx, y, rz] : [cx + rx, cy + y, cz + rz];
    };
    const faces = [
      [[0, 0, 1], [-hx, -hy, hz], [hx, -hy, hz], [hx, hy, hz], [-hx, hy, hz]],
      [[0, 0, -1], [hx, -hy, -hz], [-hx, -hy, -hz], [-hx, hy, -hz], [hx, hy, -hz]],
      [[1, 0, 0], [hx, -hy, hz], [hx, -hy, -hz], [hx, hy, -hz], [hx, hy, hz]],
      [[-1, 0, 0], [-hx, -hy, -hz], [-hx, -hy, hz], [-hx, hy, hz], [-hx, hy, -hz]],
      [[0, 1, 0], [-hx, hy, hz], [hx, hy, hz], [hx, hy, -hz], [-hx, hy, -hz]],
      [[0, -1, 0], [-hx, -hy, -hz], [hx, -hy, -hz], [hx, -hy, hz], [-hx, -hy, hz]],
    ];
    for (const [n, a, b, c2, d] of faces) {
      const wn = xf(n[0], n[1], n[2], true);
      const base = this.nv;
      for (const p of [a, b, c2, d]) {
        const wp = xf(p[0], p[1], p[2], false);
        this.add(wp[0], wp[1], wp[2], wn[0], wn[1], wn[2], mat, meta);
      }
      this.quad(base, base + 1, base + 2, base + 3);
    }
  }

  cyl(cx, cy, cz, r0, r1, h, seg = 16, mat = 0, meta = 0, cap = true) {
    const base = this.nv, dr = r0 - r1, nl = hypot(h, dr) || 1;
    const nr = h / nl, ny = dr / nl;
    for (let yk = 0; yk <= 1; yk++) {
      const y = cy + (yk - 0.5) * h, r = yk ? r1 : r0;
      for (let s = 0; s <= seg; s++) {
        const a = (s / seg) * TAU, ca = cos(a), sa = sin(a);
        this.add(cx + r * ca, y, cz + r * sa, nr * ca, ny, nr * sa, mat, meta);
      }
    }
    const row = seg + 1;
    for (let s = 0; s < seg; s++) {
      const a = base + s;
      this.quad(a, a + row, a + row + 1, a + 1);
    }
    if (cap) {
      if (r1 > 1e-4) {
        const tc = this.add(cx, cy + h * 0.5, cz, 0, 1, 0, mat, meta);
        for (let s = 0; s < seg; s++) {
          const a0 = (s / seg) * TAU, a1 = ((s + 1) / seg) * TAU;
          const v0 = this.add(cx + r1 * cos(a0), cy + h * 0.5, cz + r1 * sin(a0), 0, 1, 0, mat, meta);
          const v1 = this.add(cx + r1 * cos(a1), cy + h * 0.5, cz + r1 * sin(a1), 0, 1, 0, mat, meta);
          this.tri(tc, v1, v0);
        }
      }
      if (r0 > 1e-4) {
        const bc = this.add(cx, cy - h * 0.5, cz, 0, -1, 0, mat, meta);
        for (let s = 0; s < seg; s++) {
          const a0 = (s / seg) * TAU, a1 = ((s + 1) / seg) * TAU;
          const v0 = this.add(cx + r0 * cos(a0), cy - h * 0.5, cz + r0 * sin(a0), 0, -1, 0, mat, meta);
          const v1 = this.add(cx + r0 * cos(a1), cy - h * 0.5, cz + r0 * sin(a1), 0, -1, 0, mat, meta);
          this.tri(bc, v0, v1);
        }
      }
    }
  }

  cone(cx, cy, cz, dirYaw, len, halfAng, mat = 0, meta = 0) {
    const tip = this.add(cx, cy, cz, 0, 1, 0, mat, meta);
    const seg = 22, r = len * tan(halfAng);
    const fx = sin(dirYaw), fz = -cos(dirYaw), rx = cos(dirYaw), rz = sin(dirYaw);
    const ringBase = this.nv;
    for (let s = 0; s <= seg; s++) {
      const a = (s / seg) * TAU, ca = cos(a), sa = sin(a);
      const px = cx + fx * len + rx * r * ca;
      const py = cy + r * sa * 0.55;
      const pz = cz + fz * len + rz * r * ca;
      this.add(px, py, pz, rx * ca, sa * 0.6, rz * ca, mat, meta);
    }
    for (let s = 0; s < seg; s++) this.tri(tip, ringBase + s, ringBase + s + 1);
  }

  ghost(mat = 8, meta = 0) {
    this.cyl(0, 0.55, 0, 0.28, 0.19, 1.08, 14, mat, meta, true);
    this.cyl(0, 1.24, 0, 0.22, 0.14, 0.30, 14, mat, meta, true);
    this.cyl(0, 1.56, 0, 0.12, 0.11, 0.24, 14, mat, meta, true);
    this.box(0, 1.18, -0.04, 0.50, 0.16, 0.20, mat, meta, 0);
  }

  pack() { return { vb: new Float32Array(this.v), ib: new Uint32Array(this.i) }; }
}
