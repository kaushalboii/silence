// ============================================================================
// WGSL Shaders: Real-World Noir PBR Room, UV Torch Reveal, Exterior Rain Sky
// ============================================================================
const W_COMMON = /*wgsl*/`
struct U {
  vp: mat4x4f,
  cam: vec4f,      // xyz = eye, w = wallTime
  camFwd: vec4f,   // xyz = look dir, w = torchMode (0=off, 1=warm, 2=UV)
  light0: vec4f,   // xyz = ceiling moonlight, w = intensity
  light1: vec4f,   // xyz = warm accent lamp/hearth, w = intensity
  params: vec4f,   // x = simT (0..30), y = hoverWitnessIdx, z = caseId, w = traumaShake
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

const W_SKY = W_COMMON + /*wgsl*/`
@group(0) @binding(0) var<uniform> u: U;

struct VSOut {
  @builtin(position) pos: vec4f,
  @location(0) dir: vec3f,
};

@vertex fn vs(@builtin(vertex_index) i: u32) -> VSOut {
  let x = f32(i32(i & 1u) * 4 - 1);
  let y = f32(i32(i >> 1u) * 4 - 1);
  // Reconstruct approximate world ray using camFwd + screen offset
  let f = normalize(u.camFwd.xyz);
  let r = normalize(cross(f, vec3f(0.0, 1.0, 0.0)));
  let up = cross(r, f);
  var o: VSOut;
  o.pos = vec4f(x, y, 0.0, 1.0);
  o.dir = f + r * x * 0.95 + up * y * 0.56;
  return o;
}

@fragment fn fs(in: VSOut) -> @location(0) vec4f {
  let d = normalize(in.dir);
  let h = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);
  var col = mix(vec3f(0.015, 0.025, 0.048), vec3f(0.005, 0.010, 0.024), pow(h, 0.7));
  // Distant moon glow & storm clouds seen through the arched windows
  let moonDir = normalize(vec3f(0.28, 0.42, -0.86));
  let md = max(dot(d, moonDir), 0.0);
  col += vec3f(0.32, 0.52, 0.72) * pow(md, 14.0) * 0.65;
  col += vec3f(0.85, 0.94, 1.0) * smoothstep(0.996, 0.999, md);
  let cl = vn2(d.xz / max(0.15, d.y + 0.25) * 3.0 + vec2f(u.cam.w * 0.04, 0.0));
  col += vec3f(0.03, 0.05, 0.08) * smoothstep(0.45, 0.85, cl) * smoothstep(0.0, 0.4, d.y);
  // Distant city/forest horizon silhouette below y=0.05
  if (d.y < 0.06) {
    let ridge = 0.02 + 0.045 * vn2(vec2f(atan2(d.x, d.z) * 12.0, 1.0));
    if (d.y < ridge) { col = vec3f(0.006, 0.010, 0.018); }
  }
  return vec4f(col, 1.0);
}
`;

const W_SOLID = W_COMMON + /*wgsl*/`
@group(0) @binding(0) var<uniform> u: U;

struct VSIn {
  @location(0) pos: vec3f,
  @location(1) nrm: vec3f,
  @location(2) mat: vec2f, // x = matId, y = witnessIdx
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
  let toCam = u.cam.xyz - in.wp;
  let dist = length(toCam);
  let V = toCam / max(dist, 0.001);
  let m = i32(in.mat.x + 0.5);
  let wid = in.mat.y;

  var base = vec3f(0.09, 0.11, 0.14);
  var rough = 0.65;
  var emit = vec3f(0.0);

  if (m == 0) {
    let g = vn2(in.wp.xz * 2.2);
    let plank = smoothstep(0.03, 0.06, abs(fract(in.wp.x * 1.4) - 0.5))
              * smoothstep(0.02, 0.05, abs(fract(in.wp.z * 0.5 + floor(in.wp.x * 1.4) * 0.37) - 0.5));
    base = mix(vec3f(0.04, 0.046, 0.06), vec3f(0.078, 0.086, 0.105), g) * (0.72 + 0.28 * plank);
    rough = 0.32;
  } else if (m == 1) {
    let st = vn2(in.wp.xy * 1.6 + in.wp.zy * 1.6);
    let panel = smoothstep(0.04, 0.09, abs(fract(in.wp.x * 0.5) - 0.5)) * smoothstep(0.04, 0.09, abs(fract(in.wp.z * 0.5) - 0.5));
    base = mix(vec3f(0.06, 0.075, 0.098), vec3f(0.098, 0.115, 0.142), st) * (0.85 + 0.15 * panel);
    rough = 0.74;
  } else if (m == 2) {
    let wg = vn2(vec2f(in.wp.x * 2.0 + in.wp.z * 2.0, in.wp.y * 8.0));
    base = mix(vec3f(0.09, 0.048, 0.028), vec3f(0.17, 0.095, 0.052), wg);
    rough = 0.42;
  } else if (m == 3) {
    let wv = vn2(in.wp.xz * 12.0);
    base = mix(vec3f(0.15, 0.032, 0.045), vec3f(0.24, 0.055, 0.075), wv);
    rough = 0.88;
  } else if (m == 4) {
    let mb = vn2(in.wp.xz * 1.8);
    base = mix(vec3f(0.06, 0.10, 0.14), vec3f(0.14, 0.21, 0.26), mb);
    rough = 0.14;
  } else if (m == 5) {
    base = vec3f(0.48, 0.38, 0.20);
    rough = 0.22;
  } else if (m == 6) {
    base = vec3f(0.24, 0.36, 0.46);
    rough = 0.06;
    emit = vec3f(0.04, 0.12, 0.17);
  } else if (m == 7) {
    // Bookshelf colorful spines / papers
    let bk = h12(floor(vec2f((in.wp.x + in.wp.z) * 14.0, in.wp.y * 3.0)));
    base = mix(vec3f(0.16, 0.06, 0.06), vec3f(0.07, 0.14, 0.19), bk);
    rough = 0.7;
  } else if (m == 8) {
    // Glowing hearth ember core
    base = vec3f(0.2, 0.05, 0.02);
    emit = vec3f(1.2, 0.42, 0.10) * (0.75 + 0.25 * sin(u.cam.w * 7.0 + in.wp.z * 5.0));
  }

  let l0v = u.light0.xyz - in.wp;
  let d0 = length(l0v);
  let L0 = l0v / max(d0, 0.001);
  let att0 = u.light0.w / (1.0 + 0.042 * d0 * d0);
  let diff0 = max(dot(N, L0), 0.0);
  let H0 = normalize(L0 + V);
  let spec0 = pow(max(dot(N, H0), 0.0), mix(64.0, 8.0, rough)) * (1.0 - rough * 0.85);

  let l1v = u.light1.xyz - in.wp;
  let d1 = length(l1v);
  let L1 = l1v / max(d1, 0.001);
  let att1 = u.light1.w / (1.0 + 0.075 * d1 * d1);
  let diff1 = max(dot(N, L1), 0.0);
  let H1 = normalize(L1 + V);
  let spec1 = pow(max(dot(N, H1), 0.0), mix(64.0, 8.0, rough)) * (1.0 - rough * 0.85);

  // Handheld Forensic Torch / UV Mode (u.camFwd.w: 0=off, 1=warm beam, 2=UV forensic spectrum)
  var torchLit = vec3f(0.0);
  let tMode = i32(u.camFwd.w + 0.5);
  if (tMode > 0) {
    let dirToFrag = -V;
    let coneCos = dot(dirToFrag, normalize(u.camFwd.xyz));
    let spot = smoothstep(0.86, 0.975, coneCos) / (1.0 + 0.055 * dist * dist);
    let diffT = max(dot(N, V), 0.0);
    if (tMode == 1) {
      torchLit = base * vec3f(1.25, 1.15, 0.95) * diffT * spot * 2.8;
    } else {
      // UV Mode reveals latent forensic drag/fingerprints on floor & surfaces!
      torchLit = base * vec3f(0.45, 0.25, 1.35) * diffT * spot * 2.4;
      if (m == 0 || m == 3) {
        var latent = 0.0;
        if (u.params.z < 1.5) {
          // Case 01: hidden UV drag streaks straight toward West Mirror (z ~ 0.1, x from -0.4 to -4.4)
          let lineD = abs(in.wp.z - (-0.2 + clamp((-in.wp.x) * 0.12, 0.0, 0.5))) + max(0.0, in.wp.x + 0.2) * 2.0 + max(0.0, -4.5 - in.wp.x) * 2.0;
          latent = smoothstep(0.48, 0.06, lineD) * (0.55 + 0.45 * sin(in.wp.x * 16.0));
        } else if (u.params.z < 2.5) {
          // Case 02: UV chalk marks near West Ladder (-4.9, -0.2), zero on East Marble!
          let ladD = length(in.wp.xz - vec2f(-4.8, 0.2));
          latent = smoothstep(1.3, 0.2, ladD) * (0.5 + 0.5 * vn2(in.wp.xz * 9.0));
        } else {
          // Case 03: UV boot prints leading Hearth -> Chronometer -> Vault
          let pD = min(length(in.wp.xz - vec2f(3.0, -1.6)), length(in.wp.xz - vec2f(0.0, -4.1)));
          latent = smoothstep(1.1, 0.15, pD);
        }
        emit += vec3f(0.22, 0.95, 1.0) * latent * spot * 2.2;
      }
    }
  }

  let amb = vec3f(0.032, 0.042, 0.062) * (0.65 + 0.35 * N.y);
  var col = base * (amb + vec3f(0.55, 0.78, 1.0) * diff0 * att0 + vec3f(1.0, 0.68, 0.34) * diff1 * att1) + torchLit;
  col += vec3f(0.65, 0.85, 1.0) * spec0 * att0 * 0.65 + vec3f(1.0, 0.74, 0.42) * spec1 * att1 * 0.55;

  if (wid > 0.5) {
    let fres = pow(1.0 - max(dot(N, V), 0.0), 2.3);
    let hover = select(0.38, 1.15, abs(wid - u.params.y) < 0.25);
    let pulse = 0.65 + 0.35 * sin(u.cam.w * 3.5 + wid);
    emit += select(vec3f(0.14, 0.65, 0.85), vec3f(1.0, 0.68, 0.18), abs(wid - u.params.y) < 0.25) * fres * hover * pulse;
  }

  col += emit;
  let fog = 1.0 - exp(-dist * 0.036);
  col = mix(col, vec3f(0.012, 0.020, 0.034), fog);
  col = col / (col + vec3f(0.42));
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
  @location(3) iPosScale: vec4f,
  @location(4) iColAlpha: vec4f,
  @location(5) iYawKind: vec4f,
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
  @location(0) iPosRad: vec4f,
  @location(1) iColMode: vec4f, // rgb, mode: 0=orb, 1=floorRing, 2=rainStreak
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
  if (mode > 1.5) {
    // Vertical rain streak outside windows
    wp += vec3f(q.x * 0.015, q.y * r, 0.0);
  } else if (mode > 0.5) {
    wp += vec3f(q.x * r, 0.0, q.y * r);
  } else {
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
  if (in.mode > 1.5) {
    let a = (1.0 - abs(in.uv.x)) * (1.0 - abs(in.uv.y)) * 0.45;
    return vec4f(in.col * a, a);
  }
  let d = length(in.uv);
  if (d > 1.0) { discard; }
  var a = 0.0;
  if (in.mode > 0.5) {
    let ring = exp(-pow((d - 0.86) / 0.075, 2.0));
    a = ring * 0.92 + (1.0 - d) * 0.08;
  } else {
    a = pow(1.0 - d, 2.2) * 0.85;
  }
  return vec4f(in.col * a, a);
}
`;
