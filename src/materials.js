// ============================================================================
// Procedural PBR Materials (verdant-reliquary style): World-Space Noise,
// Derivative Micro-Bump, Moss Blending, Animated Waterfall & 24h Sky Dome
// ============================================================================
import * as THREE from '../lib/three.module.min.js';

export const SHARED_U = {
  uTime: { value: 0 },
  uSunDir: { value: new THREE.Vector3(-0.6, 0.7, -0.4).normalize() },
  uSkyTop: { value: new THREE.Color(0x2a6fc9) },
  uSkyHor: { value: new THREE.Color(0x9bd0eb) },
  uSunCol: { value: new THREE.Color(0xfff4dc) },
  uIsNight: { value: 0 },
};

const GLSL_NOISE = /* glsl */ `
varying vec3 vWPos;
varying vec3 vWNrm;
uniform float uTime;

float h31(vec3 p) {
  p = fract(p * 0.1031);
  p += dot(p, p.yzx + 33.33);
  return fract((p.x + p.y) * p.z);
}
float n3(vec3 x) {
  vec3 i = floor(x), f = fract(x);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
    mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y),
    f.z
  );
}
float fbm3(vec3 p) {
  float s = 0.0, a = 0.5;
  for (int i = 0; i < 4; i++) { s += a * n3(p); p *= 2.03; a *= 0.5; }
  return s;
}
`;

const FRAG_BUMP = /* glsl */ `
vec3 bumpView(vec3 vp, vec3 n, float h, float str) {
  vec3 dpdx = dFdx(vp), dpdy = dFdy(vp);
  float dhdx = dFdx(h), dhdy = dFdy(h);
  vec3 r1 = cross(dpdy, n), r2 = cross(n, dpdx);
  float det = dot(dpdx, r1);
  vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
  return normalize(abs(det) * n - str * grad);
}
`;

export function patchPBR(mat, { scale = 0.8, bump = 0.25, moss = 0.0, wind = 0.0 } = {}) {
  mat.customProgramCacheKey = () => `pbr_${scale}_${bump}_${moss}_${wind}`;
  mat.onBeforeCompile = (sh) => {
    sh.uniforms.uTime = SHARED_U.uTime;
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', `#include <common>\n${GLSL_NOISE}`)
      .replace(
        '#include <project_vertex>',
        /* glsl */ `
        vec4 wp4 = vec4(transformed, 1.0);
        #ifdef USE_INSTANCING
          wp4 = instanceMatrix * wp4;
        #endif
        wp4 = modelMatrix * wp4;
        ${wind > 0 ? `float wv = sin(uTime * 1.9 + wp4.x * 0.4 + wp4.z * 0.35) * ${wind.toFixed(3)} * max(0.0, transformed.y); wp4.x += wv; wp4.z += wv * 0.6;` : ''}
        vWPos = wp4.xyz;
        vec3 wn = objectNormal;
        #ifdef USE_INSTANCING
          wn = mat3(instanceMatrix) * wn;
        #endif
        vWNrm = normalize(mat3(modelMatrix) * wn);
        vec4 mvPosition = viewMatrix * wp4;
        gl_Position = projectionMatrix * mvPosition;`
      );

    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', `#include <common>\n${GLSL_NOISE}\n${FRAG_BUMP}`)
      .replace(
        '#include <color_fragment>',
        /* glsl */ `#include <color_fragment>
        float f1 = fbm3(vWPos * ${scale.toFixed(2)});
        float f2 = n3(vWPos * ${(scale * 3.8).toFixed(2)});
        diffuseColor.rgb *= (0.76 + 0.44 * f1) * (0.90 + 0.18 * f2);
        ${moss > 0 ? `float mAmt = smoothstep(0.45, 0.82, normalize(vWNrm).y + f1 * 0.35 - 0.15) * ${moss.toFixed(2)}; diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.14, 0.31, 0.12) * (0.7 + 0.5 * f2), mAmt);` : ''}`
      )
      .replace(
        '#include <normal_fragment_maps>',
        /* glsl */ `#include <normal_fragment_maps>
        float bh = fbm3(vWPos * ${(scale * 2.4).toFixed(2)});
        normal = bumpView(-vViewPosition, normal, bh, ${bump.toFixed(2)});`
      );
  };
  return mat;
}

export function createSkyDome() {
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthWrite: false,
    uniforms: SHARED_U,
    vertexShader: /* glsl */ `
      varying vec3 vDir;
      void main() {
        vDir = normalize(position);
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }`,
    fragmentShader: /* glsl */ `
      varying vec3 vDir;
      uniform float uTime, uIsNight;
      uniform vec3 uSunDir, uSkyTop, uSkyHor, uSunCol;
      float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
      float vn(vec2 p) {
        vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
        return mix(mix(h21(i), h21(i + vec2(1,0)), f.x), mix(h21(i + vec2(0,1)), h21(i + vec2(1,1)), f.x), f.y);
      }
      float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * vn(p); p *= 2.05; a *= 0.5; } return s; }
      void main() {
        vec3 d = normalize(vDir);
        float h = clamp(d.y * 0.9 + 0.12, 0.0, 1.0);
        vec3 col = mix(uSkyHor, uSkyTop, pow(h, 0.62));
        float sd = max(dot(d, normalize(uSunDir)), 0.0);
        col += uSunCol * pow(sd, 12.0) * 0.42;
        col += uSunCol * smoothstep(0.996, 0.9994, sd) * 1.6;
        if (d.y > 0.02) {
          vec2 cuv = d.xz / (d.y + 0.22) * 1.4 + vec2(uTime * 0.012, uTime * 0.005);
          float cl = smoothstep(0.46, 0.80, fbm(cuv)) * smoothstep(0.02, 0.28, d.y);
          col = mix(col, mix(uSkyHor * 1.15, vec3(1.0), 0.35 - uIsNight * 0.28), cl * 0.58);
        }
        if (uIsNight > 0.5 && d.y > 0.08) {
          float st = h21(floor(d.xz / (d.y + 0.1) * 140.0));
          if (st > 0.994) col += vec3(0.85, 0.92, 1.0) * smoothstep(0.08, 0.35, d.y);
        }
        gl_FragColor = vec4(col, 1.0);
      }`,
  });
  return new THREE.Mesh(new THREE.SphereGeometry(210, 24, 16), mat);
}

export function createWaterfallMat() {
  return new THREE.ShaderMaterial({
    transparent: true,
    side: THREE.DoubleSide,
    uniforms: { uTime: SHARED_U.uTime, uSunCol: SHARED_U.uSunCol },
    vertexShader: /* glsl */ `
      varying vec2 vUv;
      void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
    fragmentShader: /* glsl */ `
      varying vec2 vUv;
      uniform float uTime;
      uniform vec3 uSunCol;
      float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
      float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
      void main() {
        float flow = n(vec2(vUv.x * 11.0, vUv.y * 5.5 + uTime * 2.4)) * 0.6 + n(vec2(vUv.x * 22.0, vUv.y * 12.0 + uTime * 3.8)) * 0.4;
        float foam = smoothstep(0.42, 0.85, flow) + smoothstep(0.18, 0.0, vUv.y) * 0.65;
        vec3 col = mix(vec3(0.14, 0.56, 0.68), vec3(0.92, 0.98, 1.0), clamp(foam, 0.0, 1.0)) * (0.55 + 0.45 * uSunCol);
        float edge = smoothstep(0.0, 0.14, vUv.x) * smoothstep(1.0, 0.86, vUv.x);
        gl_FragColor = vec4(col, clamp((0.55 + foam * 0.45) * edge, 0.0, 0.92));
      }`,
  });
}
