// ============================================================================
// Pixel-Art HD-2D Materials: NearestFilter Tile Textures, Quantized World-Space
// Pixel Shading, Pixelated 24h Sky Dome & Animated Pixel Waterfall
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

const texCache = {};
export function createPixelTileTex(kind, rx = 1, ry = 1) {
  const key = `${kind}_${rx}_${ry}`;
  if (texCache[key]) return texCache[key];

  const c = document.createElement('canvas');
  c.width = 16; c.height = 16;
  const ctx = c.getContext('2d');
  ctx.imageSmoothingEnabled = false;
  const px = (x, y, w, h, col) => { ctx.fillStyle = col; ctx.fillRect(x, y, w, h); };

  if (kind === 'terrain') {
    // Neutral luminance tile multiplied by sand/grass/rock vertex colors
    px(0, 0, 16, 16, '#dcdcdc');
    for (let i = 0; i < 24; i++) {
      const gx = (i * 7 + 3) % 16, gy = (i * 11 + 5) % 16;
      px(gx, gy, 1, 1, i % 3 === 0 ? '#ffffff' : '#b8b8b8');
      if (i % 4 === 0) px((gx + 1) % 16, gy, 1, 1, '#c8c8c8');
    }
    // Crisp grass blade / pebble tufts
    for (const [x, y] of [[2, 3], [9, 6], [5, 12], [13, 10]]) {
      px(x, y, 1, 2, '#9a9a9a');
      px(x + 1, y - 1, 1, 1, '#efefef');
    }
  } else if (kind === 'stone') {
    px(0, 0, 16, 16, '#82897f');
    // Staggered chiseled stone masonry courses
    px(0, 0, 16, 1, '#3d423b');
    px(0, 8, 16, 1, '#3d423b');
    px(7, 1, 1, 7, '#3d423b');
    px(15, 9, 1, 7, '#3d423b');
    px(1, 1, 5, 1, '#a7afa3');
    px(8, 9, 6, 1, '#a7afa3');
    // Pixel moss tufts
    px(2, 1, 3, 2, '#49733c');
    px(11, 8, 3, 2, '#49733c');
  } else if (kind === 'wood') {
    px(0, 0, 16, 16, '#7f5539');
    for (let y = 0; y < 16; y += 4) {
      px(0, y, 16, 1, '#432818');
      px(0, y + 1, 16, 1, '#9c6644');
      px((y * 3 + 2) % 14, y + 2, 1, 1, '#2b1b12');
    }
  } else if (kind === 'sail') {
    px(0, 0, 16, 16, '#ede6d3');
    px(0, 7, 16, 1, '#c9be9f');
    px(7, 0, 1, 16, '#c9be9f');
    px(1, 1, 5, 5, '#faf6eb');
  } else if (kind === 'water') {
    px(0, 0, 16, 16, '#c4ecf4');
    px(2, 3, 5, 1, '#ffffff');
    px(3, 4, 2, 1, '#e8fbff');
    px(9, 10, 6, 1, '#ffffff');
    px(1, 13, 3, 1, '#94d2df');
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.magFilter = THREE.NearestFilter;
  tex.minFilter = THREE.NearestFilter;
  tex.generateMipmaps = false;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(rx, ry);
  texCache[key] = tex;
  return tex;
}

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
  for (int i = 0; i < 3; i++) { s += a * n3(p); p *= 2.03; a *= 0.5; }
  return s;
}
`;

export function patchPBR(mat, { scale = 0.8, moss = 0.0, wind = 0.0 } = {}) {
  mat.customProgramCacheKey = () => `pxpbr_${scale}_${moss}_${wind}`;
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
        ${wind > 0 ? `float wv = floor(sin(uTime * 2.2 + wp4.x * 0.4 + wp4.z * 0.35) * 4.0) * 0.25 * ${wind.toFixed(3)} * max(0.0, transformed.y); wp4.x += wv;` : ''}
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
      .replace('#include <common>', `#include <common>\n${GLSL_NOISE}`)
      .replace(
        '#include <color_fragment>',
        /* glsl */ `#include <color_fragment>
        // Snap procedural variation onto crisp pixel texel cells
        vec3 qPos = floor(vWPos * 3.0) / 3.0;
        float f1 = floor(fbm3(qPos * ${scale.toFixed(2)}) * 5.0) / 5.0;
        diffuseColor.rgb *= (0.84 + 0.30 * f1);
        ${moss > 0 ? `float mAmt = step(0.54, normalize(vWNrm).y + f1 * 0.28 - 0.1) * ${moss.toFixed(2)}; diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.18, 0.42, 0.16), mAmt);` : ''}`
      )
      .replace(
        '#include <dithering_fragment>',
        /* glsl */ `#include <dithering_fragment>
        {
          vec2 bp = mod(floor(gl_FragCoord.xy), 4.0);
          int bi = int(bp.x) + int(bp.y) * 4;
          float bt = 0.0;
          if (bi==1) bt=8.0; else if (bi==2) bt=2.0; else if (bi==3) bt=10.0;
          else if (bi==4) bt=12.0; else if (bi==5) bt=4.0; else if (bi==6) bt=14.0; else if (bi==7) bt=6.0;
          else if (bi==8) bt=3.0; else if (bi==9) bt=11.0; else if (bi==10) bt=1.0; else if (bi==11) bt=9.0;
          else if (bi==12) bt=15.0; else if (bi==13) bt=7.0; else if (bi==14) bt=13.0; else if (bi==15) bt=5.0;
          float dOff = (bt / 16.0 - 0.5) * 0.082;
          gl_FragColor.rgb = floor(clamp(gl_FragColor.rgb + dOff, 0.0, 1.0) * 14.0 + 0.5) / 14.0;
        }`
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
      float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 3; i++) { s += a * vn(p); p *= 2.05; a *= 0.5; } return s; }
      void main() {
        vec3 d = normalize(vDir);
        // Quantized 16-bit pixel sky bands
        float h = clamp(d.y * 0.9 + 0.12, 0.0, 1.0);
        float qh = floor(h * 12.0) / 12.0;
        vec3 col = mix(uSkyHor, uSkyTop, pow(qh, 0.65));

        // Pixelated sun / moon disc
        float sd = max(dot(d, normalize(uSunDir)), 0.0);
        col += uSunCol * floor(pow(sd, 10.0) * 4.0) / 4.0 * 0.4;
        if (sd > 0.996) col = uSunCol * 1.5;

        // Chunky pixel-grid clouds
        if (d.y > 0.03) {
          vec2 cuv = floor((d.xz / (d.y + 0.24) * 1.8 + vec2(uTime * 0.012, uTime * 0.005)) * 12.0) / 12.0;
          float cl = step(0.56, fbm(cuv)) * step(0.04, d.y);
          col = mix(col, mix(uSkyHor * 1.12, vec3(0.98), 0.42 - uIsNight * 0.34), cl * 0.62);
        }
        // Pixel stars at night
        if (uIsNight > 0.5 && d.y > 0.06) {
          float st = h21(floor(d.xz / (d.y + 0.1) * 90.0));
          if (st > 0.991) col += vec3(0.92, 0.96, 1.0) * step(0.08, d.y);
        }
        // Piskel 4x4 Bayer sky dither
        vec2 sbp = mod(floor(gl_FragCoord.xy), 4.0);
        int sbi = int(sbp.x) + int(sbp.y) * 4;
        float sbt = 0.0;
        if (sbi==1) sbt=8.0; else if (sbi==2) sbt=2.0; else if (sbi==3) sbt=10.0;
        else if (sbi==4) sbt=12.0; else if (sbi==5) sbt=4.0; else if (sbi==6) sbt=14.0; else if (sbi==7) sbt=6.0;
        else if (sbi==8) sbt=3.0; else if (sbi==9) sbt=11.0; else if (sbi==10) sbt=1.0; else if (sbi==11) sbt=9.0;
        else if (sbi==12) sbt=15.0; else if (sbi==13) sbt=7.0; else if (sbi==14) sbt=13.0; else if (sbi==15) sbt=5.0;
        col = floor(clamp(col + (sbt / 16.0 - 0.5) * 0.09, 0.0, 1.0) * 12.0 + 0.5) / 12.0;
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
      void main() {
        // Discrete pixel waterfall streaks
        vec2 puv = floor(vUv * vec2(14.0, 22.0)) / vec2(14.0, 22.0);
        float flow = h(vec2(puv.x * 14.0, floor(puv.y * 22.0 + uTime * 7.5)));
        float foam = step(0.62, flow) + step(puv.y, 0.14) * 0.85;
        vec3 baseWater = vec3(0.16, 0.60, 0.74);
        vec3 foamCol = vec3(0.92, 0.98, 1.0);
        vec3 col = mix(baseWater, foamCol, clamp(foam, 0.0, 1.0)) * (0.62 + 0.38 * uSunCol);
        float edge = step(0.07, puv.x) * step(puv.x, 0.93);
        gl_FragColor = vec4(col, edge > 0.5 ? (foam > 0.5 ? 0.96 : 0.78) : 0.0);
      }`,
  });
}
