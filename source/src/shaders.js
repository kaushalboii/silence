// ============================================================================
// WGSL Shaders: Noir PBR Room, Volumetric Hologram Silhouettes, Acoustic FX
// ============================================================================
const W_COMMON = /*wgsl*/`
struct U {
  vp: mat4x4f,
  cam: vec4f,    // xyz = eye, w = wallTime
  light0: vec4f, // xyz = cool ceiling/moon light, w = intensity
  light1: vec4f, // xyz = warm accent light, w = intensity
  params: vec4f, // x = timeline t (0..30), y = hoverId, z = solved, w = aspect
};

fn h12(p: vec2f) -> f32 {
  var q = fract(p * vec2f(123.34, 456.21));
  q += dot(q, q + 45.32);
  return fract(q.x * q.y);
}
fn vn2(p: vec2f) -> f32 {
  let i = floor(p); let f = fract(p);
  let u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(h12(i), h12(i + vec2f(1.0, 0.0)), u.x),
    mix(h12(i + vec2f(0.0, 1.0)), h12(i + vec2f(1.0, 1.0)), u.x),
    u.y
  );
}
`;

const W_SOLID = W_COMMON + /*wgsl*/`
@group(0) @binding(0) var<uniform> u: U;

struct VSIn {
  @location(0) pos: vec3f,
  @location(1) nrm: vec3f,
  @location(2) mat: vec2f, // x = matId, y = witnessIdx (0 = none, 1..N = witness)
};
struct VSOut {
  @builtin(position) clip: vec4f,
  @location(0) wp: vec3f,
  @location(1) wn: vec3f,
  @location(2) mat: vec2f,
};

@vertex fn vs(v: VSIn) -> VSOut {
  var o: VSOut;
  o.clip = u.vp * vec4f(v.pos, 1.0);
  o.wp = v.pos;
  o.wn = v.nrm;
  o.mat = v.mat;
  return o;
}

@fragment fn fs(in: VSOut) -> @location(0) vec4f {
  let N = normalize(in.wn);
  let V = normalize(u.cam.xyz - in.wp);
  let m = i32(in.mat.x + 0.5);
  let wid = in.mat.y;

  var base = vec3f(0.09, 0.11, 0.14);
  var rough = 0.65;
  var emit = vec3f(0.0);

  if (m == 0) {
    // Parquet / slate floor with subtle plank grid
    let g = vn2(in.wp.xz * 2.2);
    let plank = smoothstep(0.03, 0.06, abs(fract(in.wp.x * 1.4) - 0.5))
              * smoothstep(0.02, 0.05, abs(fract(in.wp.z * 0.5 + floor(in.wp.x * 1.4) * 0.37) - 0.5));
    base = mix(vec3f(0.035, 0.042, 0.055), vec3f(0.065, 0.075, 0.095), g) * (0.72 + 0.28 * plank);
    rough = 0.36;
  } else if (m == 1) {
    // Architectural stone walls & pillars
    let st = vn2(in.wp.xy * 1.6 + in.wp.zy * 1.6);
    base = mix(vec3f(0.055, 0.068, 0.09), vec3f(0.09, 0.11, 0.14), st);
    rough = 0.78;
  } else if (m == 2) {
    // Walnut wood furniture
    let wg = vn2(vec2f(in.wp.x * 2.0 + in.wp.z * 2.0, in.wp.y * 8.0));
    base = mix(vec3f(0.08, 0.045, 0.028), vec3f(0.15, 0.085, 0.05), wg);
    rough = 0.45;
  } else if (m == 3) {
    // Deep crimson rug
    let wv = vn2(in.wp.xz * 12.0);
    base = mix(vec3f(0.14, 0.03, 0.04), vec3f(0.22, 0.05, 0.07), wv);
    rough = 0.88;
  } else if (m == 4) {
    // Polished marble / reflective basin
    let mb = vn2(in.wp.xz * 1.8);
    base = mix(vec3f(0.05, 0.09, 0.12), vec3f(0.12, 0.18, 0.22), mb);
    rough = 0.16;
  } else if (m == 5) {
    // Brass / silver witness trim
    base = vec3f(0.45, 0.36, 0.20);
    rough = 0.24;
  } else if (m == 6) {
    // Mirror silver glass
    base = vec3f(0.24, 0.34, 0.42);
    rough = 0.08;
    emit = vec3f(0.04, 0.11, 0.15);
  }

  // Dual atmospheric lighting: cool overhead moonlight + warm forensic lamp
  let l0v = u.light0.xyz - in.wp;
  let d0 = length(l0v);
  let L0 = l0v / max(d0, 0.001);
  let att0 = u.light0.w / (1.0 + 0.045 * d0 * d0);
  let diff0 = max(dot(N, L0), 0.0);
  let H0 = normalize(L0 + V);
  let spec0 = pow(max(dot(N, H0), 0.0), mix(64.0, 8.0, rough)) * (1.0 - rough * 0.85);

  let l1v = u.light1.xyz - in.wp;
  let d1 = length(l1v);
  let L1 = l1v / max(d1, 0.001);
  let att1 = u.light1.w / (1.0 + 0.08 * d1 * d1);
  let diff1 = max(dot(N, L1), 0.0);
  let H1 = normalize(L1 + V);
  let spec1 = pow(max(dot(N, H1), 0.0), mix(64.0, 8.0, rough)) * (1.0 - rough * 0.85);

  let amb = vec3f(0.028, 0.036, 0.052) * (0.65 + 0.35 * N.y);
  var col = base * (amb + vec3f(0.55, 0.76, 1.0) * diff0 * att0 + vec3f(1.0, 0.68, 0.34) * diff1 * att1);
  col += vec3f(0.65, 0.85, 1.0) * spec0 * att0 * 0.7 + vec3f(1.0, 0.74, 0.42) * spec1 * att1 * 0.6;

  // Rim highlight on interactive Witness Objects
  if (wid > 0.5) {
    let fres = pow(1.0 - max(dot(N, V), 0.0), 2.5);
    let hover = select(0.35, 1.0, abs(wid - u.params.y) < 0.25);
    let pulse = 0.65 + 0.35 * sin(u.cam.w * 3.2 + wid);
    emit += vec3f(0.14, 0.62, 0.78) * fres * hover * pulse;
  }

  col += emit;
  let dist = length(u.cam.xyz - in.wp);
  let fog = 1.0 - exp(-dist * 0.042);
  col = mix(col, vec3f(0.014, 0.020, 0.032), fog);
  // Subtle ACES-like filmic curve
  col = col / (col + vec3f(0.45));
  col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.1));
  return vec4f(col, 1.0);
}
`;

const W_HOLO = W_COMMON + /*wgsl*/`
@group(0) @binding(0) var<uniform> u: U;

struct VSIn {
  @location(0) pos: vec3f,
  @location(1) nrm: vec3f,
  @location(2) mat: vec2f,
  @location(3) iPosScale: vec4f, // xyz, scale
  @location(4) iColAlpha: vec4f, // rgb, alpha
  @location(5) iYawKind: vec4f,  // x = yaw, y = scanlines, z = unused, w = unused
};
struct VSOut {
  @builtin(position) clip: vec4f,
  @location(0) wp: vec3f,
  @location(1) wn: vec3f,
  @location(2) col: vec4f,
};

@vertex fn vs(v: VSIn) -> VSOut {
  let c = cos(v.iYawKind.x);
  let s = sin(v.iYawKind.x);
  let p = v.pos * v.iPosScale.w;
  let wp = v.iPosScale.xyz + vec3f(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
  let wn = vec3f(v.nrm.x * c - v.nrm.z * s, v.nrm.y, v.nrm.x * s + v.nrm.z * c);
  var o: VSOut;
  o.clip = u.vp * vec4f(wp, 1.0);
  o.wp = wp;
  o.wn = wn;
  o.col = v.iColAlpha;
  return o;
}

@fragment fn fs(in: VSOut) -> @location(0) vec4f {
  let N = normalize(in.wn);
  let V = normalize(u.cam.xyz - in.wp);
  let fres = pow(1.0 - abs(dot(N, V)), 1.6);
  let scan = 0.72 + 0.28 * sin(in.wp.y * 28.0 - u.cam.w * 4.5);
  let a = clamp((0.28 + 0.72 * fres) * scan * in.col.a, 0.0, 0.95);
  return vec4f(in.col.rgb * a, a);
}
`;

const W_FX = W_COMMON + /*wgsl*/`
@group(0) @binding(0) var<uniform> u: U;

struct VSIn {
  @builtin(vertex_index) vid: u32,
  @location(0) iPosRad: vec4f, // xyz, radius
  @location(1) iColMode: vec4f, // rgb, mode: 0=orb, 1=floorRing, 2=verticalRing
};
struct VSOut {
  @builtin(position) clip: vec4f,
  @location(0) uv: vec2f,
  @location(1) col: vec3f,
  @location(2) mode: f32,
};

@vertex fn vs(v: VSIn) -> VSOut {
  let q = vec2f(f32(i32(v.vid & 1u) * 2 - 1), f32(i32(v.vid >> 1u) * 2 - 1));
  let mode = floor(v.iColMode.w + 0.5);
  let r = v.iPosRad.w;
  var wp = v.iPosRad.xyz;
  if (mode > 0.5) {
    // Horizontal ring in XZ plane
    wp += vec3f(q.x * r, 0.0, q.y * r);
  } else {
    // Camera-facing glow orb
    let fwd = normalize(u.cam.xyz - wp);
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), fwd));
    let up = cross(fwd, right);
    wp += (right * q.x + up * q.y) * r;
  }
  var o: VSOut;
  o.clip = u.vp * vec4f(wp, 1.0);
  o.uv = q;
  o.col = v.iColMode.rgb;
  o.mode = mode;
  return o;
}

@fragment fn fs(in: VSOut) -> @location(0) vec4f {
  let d = length(in.uv);
  if (d > 1.0) { discard; }
  var a = 0.0;
  if (in.mode > 0.5) {
    // Crisp ring outline + soft inner wash
    let ring = exp(-pow((d - 0.86) / 0.075, 2.0));
    a = ring * 0.92 + (1.0 - d) * 0.08;
  } else {
    a = pow(1.0 - d, 2.2) * 0.85;
  }
  return vec4f(in.col * a, a);
}
`;
