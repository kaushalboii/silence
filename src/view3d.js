// ============================================================================
// TIDEBOUND: THE DROWNED WATCH — Smooth Stylized 3D WebGL Renderer (Ctrl+3)
// Matches Last Light's 3D camera, ocean shader, beam wedge, underwater split,
// organic sea horrors & Leviathan — ZERO blocky voxels!
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { LAMP_POS } from './map2_watch.js';

const { sin, cos, atan2, hypot, max, min, abs, PI } = Math;

const SEA_VS = `
uniform float uTime;
uniform float uSideCut;
uniform float uCalm;
varying vec3 vWorldPos;
varying vec3 vWaveNorm;
varying float vWaveH;

float waveFn(vec2 p, float t) {
  float a = sin(p.x * 0.24 + t * 1.45) * cos(p.y * 0.21 + t * 1.1);
  float b = sin((p.x * 0.42 - p.y * 0.35) + t * 2.15) * 0.55;
  float c = cos((p.x * 0.68 + p.y * 0.62) - t * 2.75) * 0.28;
  return (a + b + c) * 0.26;
}

void main() {
  vec4 wp = modelMatrix * vec4(position, 1.0);
  float cutZ = mix(130.0, 0.05, uSideCut);
  float cutDamp = 1.0 - uSideCut * smoothstep(2.6, 0.0, abs(wp.z - cutZ));
  float amp = mix(1.0, 0.24, uCalm) * cutDamp;

  float h0 = waveFn(wp.xz, uTime);
  float hx = waveFn(wp.xz + vec2(0.7, 0.0), uTime);
  float hz = waveFn(wp.xz + vec2(0.0, 0.7), uTime);

  vec3 pos = position;
  pos.y += h0 * amp;
  vec4 finalWp = modelMatrix * vec4(pos, 1.0);
  vWorldPos = finalWp.xyz;
  vWaveH = h0;
  vWaveNorm = normalize(vec3((h0 - hx) * amp / 0.7, 1.0, (h0 - hz) * amp / 0.7));
  gl_Position = projectionMatrix * viewMatrix * finalWp;
}
`;

const SEA_FS = `
uniform float uTime;
uniform float uSideCut;
uniform float uDawn;
uniform float uLightning;
uniform float uThreat;
uniform float uIslandRadius;
uniform vec3 uBeamOrigin;
uniform vec3 uBeamDir;
uniform float uBeamReach;
uniform float uBeamHalfAng;
uniform float uBeamStrength;
uniform float uBeamBurn;
uniform float uSunVis;

varying vec3 vWorldPos;
varying vec3 vWaveNorm;
varying float vWaveH;

void main() {
  float cutZ = mix(130.0, 0.05, uSideCut);
  if (vWorldPos.z > cutZ) discard;

  vec2 xz = vWorldPos.xz;
  float r = length(xz);
  float rip1 = sin(xz.x * 1.13 + xz.y * 0.47 + uTime * 2.15) * cos(xz.y * 1.41 - xz.x * 0.39 - uTime * 1.75);
  float rip2 = sin(xz.x * 2.37 - xz.y * 1.89 + uTime * 3.10) * cos(xz.x * 0.71 + xz.y * 2.73 - uTime * 2.40);
  vec3 N = normalize(vWaveNorm + vec3((rip1 * 0.65 + rip2 * 0.45) * 0.14, 0.0, (rip1 * 0.55 - rip2 * 0.55) * 0.14));

  vec3 deepCol = mix(vec3(0.024, 0.094, 0.155), vec3(0.06, 0.22, 0.30), uDawn);
  vec3 shalCol = mix(vec3(0.06, 0.29, 0.33), vec3(0.14, 0.44, 0.46), uDawn);
  float shallowMix = smoothstep(uIslandRadius + 6.5, uIslandRadius, r);
  vec3 col = mix(deepCol, shalCol, shallowMix);

  // Wave crest tint
  col = mix(col, shalCol * 1.25, smoothstep(0.08, 0.26, vWaveH) * 0.45);

  // Moonlight / Dawn sunrise specular glint path
  vec3 viewDir = normalize(cameraPosition - vWorldPos);
  vec3 moonDir = normalize(vec3(-0.22, 0.26, -0.94));
  vec3 sunDir  = normalize(vec3(0.28, max(0.08, uDawn * 0.28), -0.94));
  vec3 halfM = normalize(moonDir + viewDir);
  float moonSpec = pow(max(0.0, dot(N, halfM)), 48.0);
  col += vec3(0.70, 0.85, 1.0) * moonSpec * (1.0 - uDawn * 0.8) * 0.65;

  vec3 halfS = normalize(sunDir + viewDir);
  float sunSpec = pow(max(0.0, dot(N, halfS)), 36.0);
  col += vec3(1.0, 0.78, 0.44) * sunSpec * uSunVis * 0.9;

  // Lighthouse Sunfire beam highlight & warm caustics on water
  vec3 toFrag = vWorldPos - uBeamOrigin;
  float dist = length(toFrag);
  if (dist > 0.2 && dist < uBeamReach * 1.25 && uBeamStrength > 0.01) {
    vec3 dir = toFrag / dist;
    float ang = acos(clamp(dot(dir, normalize(uBeamDir)), -1.0, 1.0));
    float cone = smoothstep(uBeamHalfAng * 1.15, uBeamHalfAng * 0.35, ang);
    float fall = 1.0 - smoothstep(uBeamReach * 0.55, uBeamReach * 1.2, dist);
    float specW = pow(max(0.0, dot(N, normalize(vec3(-toFrag.x, 2.0, -toFrag.z)))), 18.0);
    vec3 bCol = mix(vec3(0.95, 0.70, 0.25), vec3(1.0, 0.90, 0.62), uBeamBurn);
    col += bCol * cone * fall * uBeamStrength * (0.28 + specW * 0.55);
  }

  // Shoreline foam ring
  float wob = 1.0 + 0.08 * sin(atan(xz.y, xz.x + 0.0001) * 3.0 + uTime * 0.6);
  float dShore = r - uIslandRadius * wob;
  float foamNoise = 0.5 + 0.5 * sin(xz.x * 2.6 + uTime * 2.2) * cos(xz.y * 2.6 - uTime * 1.7);
  float foam = smoothstep(1.35, 0.0, abs(dShore - 0.15)) * (0.45 + 0.55 * foamNoise);
  col = mix(col, vec3(0.84, 0.92, 0.95), clamp(foam, 0.0, 0.85));

  // Lightning & threat darkening
  col += vec3(0.24, 0.34, 0.52) * uLightning * 0.65;
  col *= (1.0 - uThreat * 0.22);

  // Distance fog fade into sky
  float fog = smoothstep(28.0, 92.0, length(vWorldPos.xz));
  vec3 fogCol = mix(vec3(0.055, 0.10, 0.16), vec3(0.76, 0.54, 0.38), smoothstep(0.2, 1.0, uDawn)) + vec3(0.26, 0.36, 0.54) * uLightning;
  col = mix(col, fogCol, fog);

  gl_FragColor = vec4(col, mix(0.92, 0.98, shallowMix));
}
`;

const BEAM_VS = `
varying vec2 vUv;
varying float vFade;
void main() {
  vUv = uv;
  vFade = 1.0 - uv.y;
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}
`;

const BEAM_FS = `
uniform vec3 uColor;
uniform float uAlpha;
varying vec2 vUv;
varying float vFade;
void main() {
  float edge = pow(1.0 - abs(vUv.x - 0.5) * 2.0, 1.35);
  float along = smoothstep(0.0, 0.12, vUv.y) * pow(clamp(vFade, 0.0, 1.0), 0.72);
  gl_FragColor = vec4(uColor, edge * along * uAlpha);
}
`;

export function createView3D(canvasEl) {
  let renderer, ok = false;
  try {
    renderer = new THREE.WebGLRenderer({ canvas: canvasEl, antialias: true, powerPreference: 'high-performance' });
    renderer.setPixelRatio(min(devicePixelRatio || 1, 2));
    renderer.setSize(innerWidth, innerHeight, false);
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.05;
    ok = true;
  } catch (err) {
    console.warn('3D WebGL unavailable, staying in 2D view:', err);
    return null;
  }

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x060d18);
  scene.fog = new THREE.Fog(0x101c2d, 32, 110);

  const camera = new THREE.PerspectiveCamera(54, innerWidth / max(1, innerHeight), 0.5, 240);

  const ambLight = new THREE.AmbientLight(0x3a546e, 1.55);
  scene.add(ambLight);
  const hemiLight = new THREE.HemisphereLight(0x6d93b8, 0x162432, 0.85);
  scene.add(hemiLight);

  const moonLight = new THREE.DirectionalLight(0xa6c8e8, 1.65);
  moonLight.position.set(12, 26, 18);
  scene.add(moonLight);

  const moonMesh = new THREE.Mesh(
    new THREE.SphereGeometry(2.6, 20, 16),
    new THREE.MeshBasicMaterial({ color: 0xc2d8ec, fog: false, transparent: true, opacity: 0.92 })
  );
  moonMesh.position.set(-16, 18, -76);
  scene.add(moonMesh);

  // Shared Ocean Shader Plane
  const seaUniforms = {
    uTime: { value: 0 },
    uSideCut: { value: 0 },
    uDawn: { value: 0 },
    uCalm: { value: 0 },
    uLightning: { value: 0 },
    uThreat: { value: 0 },
    uIslandRadius: { value: 4.35 },
    uBeamOrigin: { value: new THREE.Vector3(0, LAMP_POS.y, 0) },
    uBeamDir: { value: new THREE.Vector3(1, -0.2, 0) },
    uBeamReach: { value: 19 },
    uBeamHalfAng: { value: 0.2 },
    uBeamStrength: { value: 0.4 },
    uBeamBurn: { value: 0 },
    uSunVis: { value: 0 },
  };
  const seaMat = new THREE.ShaderMaterial({
    vertexShader: SEA_VS,
    fragmentShader: SEA_FS,
    uniforms: seaUniforms,
    transparent: true,
    side: THREE.DoubleSide,
  });
  const seaMesh = new THREE.Mesh(new THREE.PlaneGeometry(240, 240, 72, 72), seaMat);
  seaMesh.rotation.x = -PI / 2;
  scene.add(seaMesh);

  // =========================================================================
  // MAP 2 SCENE GROUP (The Drowned Watch — Stylized Crag + Lighthouse + Abyss)
  // =========================================================================
  const m2Group = new THREE.Group();
  scene.add(m2Group);

  const rockMat = new THREE.MeshStandardMaterial({ color: 0x26323d, roughness: 0.88, flatShading: true });
  const mossMat = new THREE.MeshStandardMaterial({ color: 0x2d543e, roughness: 0.85, flatShading: true });
  const stoneMat = new THREE.MeshStandardMaterial({ color: 0x8f948e, roughness: 0.78 });
  const bandMat = new THREE.MeshStandardMaterial({ color: 0x8d2b24, roughness: 0.72 });
  const roofMat = new THREE.MeshStandardMaterial({ color: 0x1d252e, roughness: 0.65 });
  const woodMat = new THREE.MeshStandardMaterial({ color: 0x5c3c24, roughness: 0.84 });

  // Sculpted Island Crag + Underwater Abyss Pillar
  const cragTop = new THREE.Mesh(new THREE.CylinderGeometry(3.8, 4.7, 1.8, 18), rockMat);
  cragTop.position.y = 0.25;
  m2Group.add(cragTop);
  const mossCap = new THREE.Mesh(new THREE.CylinderGeometry(3.55, 3.85, 0.35, 18), mossMat);
  mossCap.position.y = 1.25;
  m2Group.add(mossCap);

  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * PI * 2;
    const b = new THREE.Mesh(new THREE.DodecahedronGeometry(0.65 + (i % 3) * 0.28, 0), rockMat);
    b.position.set(cos(a) * (4.1 + (i % 2) * 0.45), 0.15, sin(a) * (4.1 + (i % 2) * 0.45));
    b.scale.set(1.2, 0.75, 1.1);
    b.rotation.set(i * 0.5, i * 0.9, 0);
    m2Group.add(b);
  }

  // Tapered Cylindrical Lighthouse Tower
  const towerLower = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 1.22, 3.0, 16), stoneMat);
  towerLower.position.y = 2.85;
  m2Group.add(towerLower);
  const towerBand = new THREE.Mesh(new THREE.CylinderGeometry(0.86, 0.95, 1.2, 16), bandMat);
  towerBand.position.y = 4.9;
  m2Group.add(towerBand);
  const towerUpper = new THREE.Mesh(new THREE.CylinderGeometry(0.78, 0.86, 0.8, 16), stoneMat);
  towerUpper.position.y = 5.85;
  m2Group.add(towerUpper);
  const gallery = new THREE.Mesh(new THREE.CylinderGeometry(1.06, 1.02, 0.24, 16), roofMat);
  gallery.position.y = 6.25;
  m2Group.add(gallery);
  const domeRoof = new THREE.Mesh(new THREE.ConeGeometry(0.96, 1.25, 16), roofMat);
  domeRoof.position.y = 7.75;
  m2Group.add(domeRoof);
  // Fluttering Crimson Flag & Rising Cottage Chimney Smoke
  const roofFlag = new THREE.Mesh(new THREE.ConeGeometry(0.28, 0.72, 4), new THREE.MeshBasicMaterial({ color: 0xe63946 }));
  roofFlag.rotation.z = -PI / 2;
  roofFlag.position.set(0.38, 8.38, 0);
  m2Group.add(roofFlag);
  const smokePuffs = [];
  const smokeMat = new THREE.MeshBasicMaterial({ color: 0x8ea4b8, transparent: true, opacity: 0.36 });
  for (let i = 0; i < 6; i++) {
    const sp = new THREE.Mesh(new THREE.SphereGeometry(0.22 + i * 0.04, 8, 6), smokeMat);
    sp.position.set(1.9, 3.6 + i * 0.6, 0.55);
    m2Group.add(sp);
    smokePuffs.push(sp);
  }

  const lampCoreMat = new THREE.MeshBasicMaterial({ color: 0xffe484 });
  const lampCore = new THREE.Mesh(new THREE.SphereGeometry(0.45, 14, 12), lampCoreMat);
  lampCore.position.y = LAMP_POS.y + 0.18;
  m2Group.add(lampCore);
  const lampPoint = new THREE.PointLight(0xffc95e, 4.5, 22, 1.6);
  lampPoint.position.set(0, LAMP_POS.y + 0.2, 0);
  m2Group.add(lampPoint);

  // 5 Individually Shatterable Lantern Panes
  const paneMeshes = [];
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * PI * 2 - PI * 0.5;
    const pMat = new THREE.MeshBasicMaterial({ color: 0xf2b33d, transparent: true, opacity: 0.82, side: THREE.DoubleSide });
    const pm = new THREE.Mesh(new THREE.PlaneGeometry(0.68, 0.82), pMat);
    pm.position.set(cos(a) * 0.72, LAMP_POS.y + 0.18, sin(a) * 0.72);
    pm.lookAt(cos(a) * 4, LAMP_POS.y + 0.18, sin(a) * 4);
    m2Group.add(pm);
    paneMeshes.push(pm);
  }

  // Keeper's Cottage + Glowing Window + Wooden Jetty
  const cottage = new THREE.Mesh(new THREE.CylinderGeometry(1.15, 1.2, 1.35, 8), stoneMat);
  cottage.position.set(1.55, 1.85, 0.75);
  cottage.rotation.y = PI / 8;
  m2Group.add(cottage);
  const cotRoof = new THREE.Mesh(new THREE.ConeGeometry(1.38, 0.95, 8), roofMat);
  cotRoof.position.set(1.55, 2.95, 0.75);
  cotRoof.rotation.y = PI / 8;
  m2Group.add(cotRoof);
  const cotWin = new THREE.Mesh(new THREE.CircleGeometry(0.24, 10), new THREE.MeshBasicMaterial({ color: 0xffb347 }));
  cotWin.position.set(1.55, 1.9, 1.86);
  m2Group.add(cotWin);

  const jettyDeck = new THREE.Mesh(new THREE.CylinderGeometry(0.32, 0.35, 3.2, 8), woodMat);
  jettyDeck.rotation.z = PI / 2;
  jettyDeck.position.set(3.2, 0.38, 1.65);
  m2Group.add(jettyDeck);
  const jettyPost = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.1, 1.25, 8), woodMat);
  jettyPost.position.set(4.55, 0.75, 1.65);
  m2Group.add(jettyPost);
  const jettyOrb = new THREE.Mesh(new THREE.SphereGeometry(0.16, 10, 8), new THREE.MeshBasicMaterial({ color: 0xffcc55 }));
  jettyOrb.position.set(4.55, 1.38, 1.65);
  m2Group.add(jettyOrb);

  // Volumetric Additive Lighthouse Beam Wedge Cone (Outer + Bright Core)
  const outerBeamMat = new THREE.ShaderMaterial({
    vertexShader: BEAM_VS,
    fragmentShader: BEAM_FS,
    uniforms: { uColor: { value: new THREE.Color(0xf2b33d) }, uAlpha: { value: 0.24 } },
    transparent: true,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide,
  });
  const coreBeamMat = new THREE.ShaderMaterial({
    vertexShader: BEAM_VS,
    fragmentShader: BEAM_FS,
    uniforms: { uColor: { value: new THREE.Color(0xfff1c4) }, uAlpha: { value: 0.38 } },
    transparent: true,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide,
  });
  const beamOuterGeo = new THREE.ConeGeometry(1, 1, 20, 1, true);
  beamOuterGeo.translate(0, -0.5, 0);
  beamOuterGeo.rotateX(-PI / 2);
  const beamOuter = new THREE.Mesh(beamOuterGeo, outerBeamMat);
  beamOuter.position.set(0, LAMP_POS.y + 0.18, 0);
  m2Group.add(beamOuter);

  const beamCore = new THREE.Mesh(beamOuterGeo, coreBeamMat);
  beamCore.position.set(0, LAMP_POS.y + 0.18, 0);
  m2Group.add(beamCore);

  // Volumetric Beam Dust Motes & Slanted 3D Storm Rain Streaks
  const beamMotes = [];
  const moteMat = new THREE.MeshBasicMaterial({ color: 0xfff3c4, transparent: true, opacity: 0.8 });
  for (let i = 0; i < 24; i++) {
    const bm = new THREE.Mesh(new THREE.SphereGeometry(0.11, 6, 6), moteMat);
    bm.userData = { frac: 0.15 + (i / 24) * 0.78, ang: i * 1.9, rad: (i % 5) * 0.16 };
    m2Group.add(bm);
    beamMotes.push(bm);
  }
  const rainGeo = new THREE.BufferGeometry();
  const rainPos = new Float32Array(120 * 6);
  for (let i = 0; i < 120; i++) {
    const rx = ((i * 7.3) % 52) - 26;
    const ry = ((i * 4.7) % 24) - 2;
    const rz = ((i * 9.1) % 36) - 18;
    rainPos[i * 6] = rx; rainPos[i * 6 + 1] = ry; rainPos[i * 6 + 2] = rz;
    rainPos[i * 6 + 3] = rx - 0.35; rainPos[i * 6 + 4] = ry - 1.4; rainPos[i * 6 + 5] = rz;
  }
  rainGeo.setAttribute('position', new THREE.BufferAttribute(rainPos, 3));
  const rainMat = new THREE.LineBasicMaterial({ color: 0x9ac4e2, transparent: true, opacity: 0.34 });
  const rainLines = new THREE.LineSegments(rainGeo, rainMat);
  m2Group.add(rainLines);

  // Underwater Abyss Cutaway Group (visible when sideT > 0.01)
  const abyssGroup = new THREE.Group();
  abyssGroup.visible = false;
  m2Group.add(abyssGroup);

  const underRock = new THREE.Mesh(
    new THREE.CylinderGeometry(4.4, 8.6, 28, 18),
    new THREE.MeshStandardMaterial({ color: 0x10222d, roughness: 0.92, flatShading: true })
  );
  underRock.position.y = -14.2;
  abyssGroup.add(underRock);

  const abyssWall = new THREE.Mesh(
    new THREE.PlaneGeometry(240, 80),
    new THREE.MeshBasicMaterial({ color: 0x031a29, side: THREE.DoubleSide })
  );
  abyssWall.position.set(0, -28, -32);
  abyssGroup.add(abyssWall);

  const kelpMeshes = [];
  const kelpMat = new THREE.MeshBasicMaterial({ color: 0x0a4959, transparent: true, opacity: 0.78, side: THREE.DoubleSide });
  for (let k = 0; k < 18; k++) {
    const km = new THREE.Mesh(new THREE.ConeGeometry(0.45, 7 + (k % 4) * 2.2, 6), kelpMat);
    km.position.set(-22 + k * 2.55, -13.5 + (k % 3) * 1.1, -6 - (k % 3) * 2.8);
    abyssGroup.add(km);
    kelpMeshes.push(km);
  }

  // Pooled 3D Entity Map for Map 2 Creatures, Flotsam & Boss
  const m2CreatureMap = new Map();
  const m2FlotsamMap = new Map();

  // Boss Tentacles + Leviathan Head
  const bossGroup = new THREE.Group();
  m2Group.add(bossGroup);
  const tentMeshes = [];
  const tentMat = new THREE.MeshStandardMaterial({ color: 0x2a142d, roughness: 0.68 });
  const boilMat = new THREE.MeshBasicMaterial({ color: 0xd6336c });
  for (let i = 0; i < 4; i++) {
    const tg = new THREE.Group();
    const segs = [];
    for (let s = 0; s < 5; s++) {
      const seg = new THREE.Mesh(new THREE.CylinderGeometry(0.55 - s * 0.08, 0.72 - s * 0.08, 1.5, 10), tentMat);
      seg.position.y = 0.7 + s * 1.3;
      tg.add(seg);
      segs.push(seg);
    }
    const boil = new THREE.Mesh(new THREE.SphereGeometry(0.68, 12, 10), boilMat.clone());
    boil.position.y = 3.2;
    tg.add(boil);
    bossGroup.add(tg);
    tentMeshes.push({ tg, segs, boil });
  }

  const headGroup = new THREE.Group();
  const krakenBody = new THREE.Mesh(new THREE.DodecahedronGeometry(2.6, 1), new THREE.MeshStandardMaterial({ color: 0x261228, roughness: 0.65 }));
  krakenBody.scale.set(1.1, 1.35, 1.0);
  headGroup.add(krakenBody);
  const crownGlow = new THREE.Mesh(new THREE.SphereGeometry(0.95, 14, 12), new THREE.MeshBasicMaterial({ color: 0xff3d84 }));
  crownGlow.position.set(0, 1.4, 1.5);
  headGroup.add(crownGlow);
  const eyeL = new THREE.Mesh(new THREE.SphereGeometry(0.42, 10, 8), new THREE.MeshBasicMaterial({ color: 0xffc040 }));
  eyeL.position.set(-1.1, 0.3, 2.05);
  const eyeR = eyeL.clone();
  eyeR.position.x = 1.1;
  headGroup.add(eyeL, eyeR);
  headGroup.visible = false;
  bossGroup.add(headGroup);

  // =========================================================================
  // MAP 1 SCENE GROUP (Smooth Organic Tidebound Sanctuary & Archipelago)
  // =========================================================================
  const m1Group = new THREE.Group();
  scene.add(m1Group);

  const islandBase = new THREE.Mesh(new THREE.CylinderGeometry(23.5, 25.8, 1.6, 36), new THREE.MeshStandardMaterial({ color: 0xdec27f, roughness: 0.9 }));
  islandBase.position.y = -0.35;
  m1Group.add(islandBase);
  const meadow = new THREE.Mesh(new THREE.CylinderGeometry(19.2, 22.8, 1.1, 32), new THREE.MeshStandardMaterial({ color: 0x3b7a42, roughness: 0.88 }));
  meadow.position.y = 0.25;
  m1Group.add(meadow);

  // Stepped Stone Sanctuary & Temple North (world scale = px/10)
  const sanctGroup = new THREE.Group();
  sanctGroup.position.set(0, 0.8, -13.5);
  for (let step = 0; step < 3; step++) {
    const plat = new THREE.Mesh(
      new THREE.CylinderGeometry(3.4 - step * 0.65, 3.6 - step * 0.65, 0.65, 12),
      new THREE.MeshStandardMaterial({ color: 0x9aa296, roughness: 0.82 })
    );
    plat.position.y = step * 0.6;
    sanctGroup.add(plat);
  }
  const brazierGlow = new THREE.Mesh(new THREE.SphereGeometry(0.42, 12, 10), new THREE.MeshBasicMaterial({ color: 0x38bdf8 }));
  brazierGlow.position.y = 2.1;
  sanctGroup.add(brazierGlow);
  m1Group.add(sanctGroup);

  // Waterfall East Lagoon
  const wfCliff = new THREE.Mesh(new THREE.ConeGeometry(3.2, 4.6, 12), rockMat);
  wfCliff.position.set(12.2, 2.3, -8.5);
  m1Group.add(wfCliff);
  const wfStream = new THREE.Mesh(
    new THREE.CylinderGeometry(0.65, 0.85, 3.6, 10),
    new THREE.MeshBasicMaterial({ color: 0x56cfe1, transparent: true, opacity: 0.78 })
  );
  wfStream.position.set(11.6, 1.8, -7.2);
  m1Group.add(wfStream);

  // Pier South-East
  const m1Pier = new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.65, 4.8, 8), woodMat);
  m1Pier.rotation.z = PI / 2;
  m1Pier.rotation.y = -0.6;
  m1Pier.position.set(14.5, 0.5, 14.8);
  m1Group.add(m1Pier);

  // Smooth Stylized Trees around Sanctuary Island
  const m1StaticTrees = [];
  const trunkMat = new THREE.MeshStandardMaterial({ color: 0x6f482b, roughness: 0.88 });
  const leafMat = new THREE.MeshStandardMaterial({ color: 0x2b6e35, roughness: 0.78 });
  for (let i = 0; i < 24; i++) {
    const a = i * 2.39996;
    const rad = 5.5 + (i % 5) * 2.5;
    const tx = cos(a) * rad, tz = sin(a) * rad;
    if (hypot(tx, tz + 13.5) < 4.5 || hypot(tx - 11.8, tz + 7.6) < 4) continue;
    const tg = new THREE.Group();
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.18, 0.3, 2.2, 8), trunkMat);
    trunk.position.y = 1.6;
    const crown = new THREE.Mesh(new THREE.DodecahedronGeometry(1.15, 1), leafMat);
    crown.position.y = 3.0;
    tg.add(trunk, crown);
    tg.position.set(tx, 0, tz);
    m1Group.add(tg);
    m1StaticTrees.push(tg);
  }

  // Player (Rowan) Stylized Smooth 3D Figure (NO blocky Minecraft cubes!)
  const makeCharMesh = (cloakHex, scarfHex) => {
    const ch = new THREE.Group();
    const cloak = new THREE.Mesh(new THREE.ConeGeometry(0.45, 1.15, 12), new THREE.MeshStandardMaterial({ color: cloakHex, roughness: 0.7 }));
    cloak.position.y = 0.62;
    const head = new THREE.Mesh(new THREE.SphereGeometry(0.28, 12, 10), new THREE.MeshStandardMaterial({ color: 0xf4c7a1, roughness: 0.6 }));
    head.position.y = 1.38;
    const scarf = new THREE.Mesh(new THREE.TorusGeometry(0.24, 0.07, 8, 12), new THREE.MeshStandardMaterial({ color: scarfHex }));
    scarf.rotation.x = PI / 2;
    scarf.position.y = 1.15;
    ch.add(cloak, head, scarf);
    return ch;
  };
  const rowan3D = makeCharMesh(0x285580, 0xf2b33d);
  m1Group.add(rowan3D);

  // The Black Gull Stylized Curved Galleon
  const gullGroup = new THREE.Group();
  const hull = new THREE.Mesh(new THREE.CylinderGeometry(0.75, 0.45, 3.8, 12), new THREE.MeshStandardMaterial({ color: 0x3b2416, roughness: 0.8 }));
  hull.rotation.x = PI / 2;
  hull.scale.set(1.2, 1.0, 0.65);
  const mast = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.1, 3.2, 8), woodMat);
  mast.position.y = 1.6;
  const sail = new THREE.Mesh(new THREE.ConeGeometry(1.15, 2.2, 4), new THREE.MeshStandardMaterial({ color: 0x161e2a, roughness: 0.7, side: THREE.DoubleSide }));
  sail.position.set(0, 1.85, 0.25);
  sail.scale.set(1.1, 1.0, 0.18);
  gullGroup.add(hull, mast, sail);
  m1Group.add(gullGroup);

  // Quest Objective Beacon Ring in Level I 3D View
  const questBeacon = new THREE.Mesh(
    new THREE.TorusGeometry(0.75, 0.08, 8, 20),
    new THREE.MeshBasicMaterial({ color: 0xf2b33d })
  );
  questBeacon.rotation.x = PI / 2;
  m1Group.add(questBeacon);

  const m1DynMap = new Map();
  const m1StructMap = new Map();

  function makeStruct3D(st) {
    const sg = new THREE.Group();
    if (st.kind === 'fire' || st.kind === 'brazier') {
      const fl = new THREE.Mesh(new THREE.ConeGeometry(0.42, 0.88, 8), new THREE.MeshBasicMaterial({ color: st.kind === 'brazier' ? 0x38bdf8 : 0xff9f1c }));
      fl.position.y = 1.25;
      const ring = new THREE.Mesh(new THREE.TorusGeometry(0.55, 0.12, 6, 10), stoneMat);
      ring.rotation.x = PI / 2; ring.position.y = 0.85;
      sg.add(ring, fl);
    } else if (st.kind === 'hut') {
      const base = new THREE.Mesh(new THREE.CylinderGeometry(1.05, 1.15, 1.35, 8), woodMat);
      base.position.y = 1.4;
      const roof = new THREE.Mesh(new THREE.ConeGeometry(1.35, 1.0, 8), new THREE.MeshStandardMaterial({ color: 0x8d5b2d }));
      roof.position.y = 2.55;
      sg.add(base, roof);
    } else {
      const col = st.kind === 'beacon' ? 0x48cae4 : 0xd4a359;
      const tw = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.58, 2.8, 10), stoneMat);
      tw.position.y = 2.1;
      const orb = new THREE.Mesh(new THREE.SphereGeometry(0.35, 10, 8), new THREE.MeshBasicMaterial({ color: col }));
      orb.position.y = 3.65;
      sg.add(tw, orb);
    }
    return sg;
  }

  function makeCreature3D(c) {
    const grp = new THREE.Group();
    if (c.kind === 'moth' || c.kind === 'ember_moth') {
      const col = c.kind === 'ember_moth' ? 0xff7b29 : 0xe05d2c;
      const body = new THREE.Mesh(new THREE.SphereGeometry(0.32, 10, 8), new THREE.MeshStandardMaterial({ color: 0x2b1d24 }));
      body.scale.set(0.8, 0.8, 1.6);
      const wingMat = new THREE.MeshBasicMaterial({ color: col, side: THREE.DoubleSide, transparent: true, opacity: 0.92 });
      const wL = new THREE.Mesh(new THREE.ConeGeometry(0.72, 1.1, 3), wingMat);
      wL.rotation.z = PI / 2; wL.position.x = -0.55;
      const wR = new THREE.Mesh(new THREE.ConeGeometry(0.72, 1.1, 3), wingMat);
      wR.rotation.z = -PI / 2; wR.position.x = 0.55;
      grp.add(body, wL, wR);
      grp.userData = { wL, wR };
    } else if (c.kind === 'eel') {
      const segs = [];
      const emMat = new THREE.MeshStandardMaterial({ color: 0x142c3b, emissive: 0x1d708a, emissiveIntensity: 0.7 });
      for (let s = 0; s < 5; s++) {
        const sg = new THREE.Mesh(new THREE.SphereGeometry(0.36 - s * 0.05, 10, 8), emMat);
        sg.position.z = -s * 0.52;
        grp.add(sg);
        segs.push(sg);
      }
      const lure = new THREE.Mesh(new THREE.SphereGeometry(0.16, 8, 8), new THREE.MeshBasicMaterial({ color: 0x64dfdf }));
      lure.position.set(0, 0.35, 0.42);
      grp.add(lure);
      grp.userData = { segs };
    } else if (c.kind === 'ray') {
      const rayBody = new THREE.Mesh(new THREE.ConeGeometry(1.15, 0.4, 4), new THREE.MeshStandardMaterial({ color: 0x1f364d, emissive: 0x26658c, emissiveIntensity: 0.45 }));
      rayBody.scale.set(1.4, 0.65, 1.1);
      grp.add(rayBody);
    } else {
      const col = c.kind === 'mossback' ? 0x3b4d3e : c.kind === 'skitter' ? 0x6b2d44 : 0x1d3549;
      const rad = c.kind === 'mossback' ? 1.05 : c.kind === 'skitter' ? 0.46 : 0.78;
      const dome = new THREE.Mesh(new THREE.SphereGeometry(rad, 12, 10), new THREE.MeshStandardMaterial({ color: col, roughness: 0.75 }));
      dome.scale.set(1.1, 0.6, 1.35);
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.14, 8, 6), new THREE.MeshBasicMaterial({ color: 0xff6b6b }));
      eye.position.set(0, 0.25, rad * 0.9);
      grp.add(dome, eye);
    }
    return grp;
  }

  function makeFlotsam3D(f) {
    const grp = new THREE.Group();
    if (f.kind === 'cask') {
      const m = new THREE.Mesh(new THREE.CylinderGeometry(0.45, 0.45, 0.95, 12), new THREE.MeshStandardMaterial({ color: 0x9c5a25, roughness: 0.78 }));
      m.rotation.z = PI / 2;
      const rim = new THREE.Mesh(new THREE.TorusGeometry(0.45, 0.05, 6, 12), new THREE.MeshBasicMaterial({ color: 0xf2b33d }));
      rim.rotation.y = PI / 2;
      grp.add(m, rim);
    } else if (f.kind === 'chest') {
      const m = new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.6, 0.62, 6), new THREE.MeshStandardMaterial({ color: 0xd99b26, emissive: 0x5c3d04, roughness: 0.45 }));
      grp.add(m);
    } else {
      const col = f.kind === 'crate' ? 0x4f8c84 : 0xa37846;
      const m = new THREE.Mesh(new THREE.CylinderGeometry(0.68, 0.72, 0.42, 8), new THREE.MeshStandardMaterial({ color: col, roughness: 0.8 }));
      grp.add(m);
    }
    return grp;
  }

  function syncSet(map, items, parentGroup, factory) {
    const alive = new Set(items);
    for (const [k, mesh] of map.entries()) {
      if (!alive.has(k)) {
        parentGroup.remove(mesh);
        map.delete(k);
      }
    }
    for (const item of items) {
      let mesh = map.get(item);
      if (!mesh) {
        mesh = factory(item);
        map.set(item, mesh);
        parentGroup.add(mesh);
      }
    }
  }

  function resize() {
    if (!ok) return;
    renderer.setSize(innerWidth, innerHeight, false);
    camera.aspect = innerWidth / max(1, innerHeight);
    camera.updateProjectionMatrix();
  }

  function render(g, env, t, q = null) {
    if (!ok) return;

    const isMap2 = g.activeLevel >= 2;
    m2Group.visible = isMap2;
    m1Group.visible = !isMap2;

    if (isMap2) {
      const dw = g.watch;
      const sideT = dw.sideT;
      const dawn = dw.dawnT;

      seaUniforms.uTime.value = t;
      seaUniforms.uSideCut.value = sideT;
      seaUniforms.uDawn.value = dawn;
      seaUniforms.uCalm.value = max(dawn, dw.night === 3 ? 0.65 : 0);
      seaUniforms.uLightning.value = dw.lightningAlpha;
      seaUniforms.uThreat.value = dw.dangerClose;
      seaUniforms.uIslandRadius.value = 4.35;
      seaUniforms.uBeamOrigin.value.set(0, LAMP_POS.y, 0);
      seaUniforms.uBeamDir.value.set(dw.aimDir.x, dw.aimDir.y, dw.aimDir.z);
      seaUniforms.uBeamReach.value = dw.beamReach;
      seaUniforms.uBeamHalfAng.value = dw.beamHalfAngle;
      seaUniforms.uBeamStrength.value = dw.isBurning ? 1.15 : 0.34 * dw.flicker;
      seaUniforms.uBeamBurn.value = dw.isBurning ? 1.0 : 0.0;
      seaUniforms.uSunVis.value = max(0, (dawn - 0.3) / 0.7);

      // Sky & Lighting
      const bgCol = new THREE.Color(0x060d18).lerp(new THREE.Color(0x3a2433), min(1, dawn * 2)).lerp(new THREE.Color(0x705642), max(0, dawn * 2 - 1));
      if (dw.lightningAlpha > 0.02) bgCol.lerp(new THREE.Color(0x3e597c), dw.lightningAlpha * 0.75);
      scene.background.copy(bgCol);
      scene.fog.color.copy(bgCol);
      moonLight.intensity = 1.2 + dw.lightningAlpha * 2.2 + dawn * 1.1;
      moonMesh.position.y = 18 - dawn * 18.5;

      // Camera 55deg Above <-> 0deg Side Underwater Cutaway + subtle lean toward aim
      const elev = (1 - sideT) * ((dw.night === 3 ? 51 : 55) * PI / 180) + dw.dawnT * (13 * PI / 180);
      const dist = (1 - sideT) * (dw.night === 3 ? 52 : 43) + sideT * (dw.night === 3 ? 54 : 49);
      const leanX = dw.aimDir.x * (sideT > 0.5 ? 1.2 : 1.6);
      const leanZ = sideT > 0.5 ? 0 : dw.aimDir.z * 1.6;
      const target = new THREE.Vector3(leanX, (1 - sideT) * 1.0 + dawn * 2.6, (1 - sideT) * -1.0 + leanZ);
      let camX = target.x;
      let camY = target.y + sin(elev) * dist;
      let camZ = target.z + cos(elev) * dist;
      if (dw.shakeT > 0) {
        const s = dw.shakeAmp * (dw.shakeT / 0.45);
        camX += (Math.random() - 0.5) * s;
        camY += (Math.random() - 0.5) * s;
      }
      camera.position.set(camX, camY, camZ);
      camera.lookAt(target);

      abyssGroup.visible = sideT > 0.01;
      kelpMeshes.forEach((km, idx) => { km.rotation.z = sin(t * 1.6 + idx) * 0.14; });

      // Panes & Beacon Flame
      paneMeshes.forEach((pm, i) => {
        const alive = i < dw.panesLeft;
        pm.material.color.setHex(alive ? (dw.isBurning ? 0xfff0aa : 0xf2b33d) : 0x1a1e24);
        pm.material.opacity = alive ? 0.88 : 0.25;
      });
      lampPoint.intensity = dw.gameOver ? 0.2 : dw.isBurning ? 7.5 : 3.8 * dw.flicker;
      lampCoreMat.color.setHex(dw.gameOver ? 0x222222 : dw.isBurning ? 0xffffff : 0xffd166);

      // Orient Volumetric Cone
      const aimVec = new THREE.Vector3(dw.aimDir.x, dw.aimDir.y, dw.aimDir.z).normalize();
      const targetPt = beamOuter.position.clone().add(aimVec);
      beamOuter.lookAt(targetPt);
      beamCore.lookAt(targetPt);
      const rBeam = Math.tan(dw.beamHalfAngle) * dw.beamReach;
      beamOuter.scale.set(rBeam, rBeam, dw.beamReach);
      beamCore.scale.set(rBeam * 0.46, rBeam * 0.46, dw.beamReach * 0.96);
      outerBeamMat.uniforms.uAlpha.value = dw.gameOver ? 0 : (dw.isBurning ? 0.52 : 0.24 * dw.flicker);
      coreBeamMat.uniforms.uAlpha.value = dw.gameOver ? 0 : (dw.isBurning ? 0.78 : 0.30 * dw.flicker);

      // Animate Flag, Chimney Smoke, Storm Rain & Beam Dust Motes
      roofFlag.rotation.y = sin(t * 7.2) * 0.35;
      smokePuffs.forEach((sp, i) => {
        const cyc = (t * 0.35 + i / 6) % 1;
        sp.position.set(1.9 - cyc * 1.4, 3.4 + cyc * 3.2, 0.55 + sin(t + i) * 0.2);
        sp.scale.setScalar(0.8 + cyc * 1.1);
      });
      rainLines.visible = dawn < 0.75;
      rainMat.opacity = 0.34 * (1 - dawn);
      rainLines.position.set(-(t * 2.5) % 4, -(t * 14) % 8, 0);
      beamMotes.forEach((bm) => {
        const d = bm.userData.frac * dw.beamReach;
        const spread = Math.tan(dw.beamHalfAngle) * d * bm.userData.rad;
        const spin = bm.userData.ang + t * 1.5;
        bm.position.set(
          aimVec.x * d + cos(spin) * spread,
          LAMP_POS.y + 0.18 + aimVec.y * d + sin(spin) * spread * 0.6,
          aimVec.z * d + sin(spin) * spread
        );
        bm.visible = !dw.gameOver && (dw.isBurning || bm.userData.frac < 0.55);
      });

      // Sync Flotsam & Creatures
      syncSet(m2FlotsamMap, dw.flotsams, m2Group, makeFlotsam3D);
      for (const f of dw.flotsams) {
        const m = m2FlotsamMap.get(f);
        m.position.set(f.x, f.y + 0.25 + sin(t * 2.5 + f.t) * 0.12, f.z);
        m.rotation.y += 0.015;
      }

      syncSet(m2CreatureMap, dw.creatures, m2Group, makeCreature3D);
      for (const c of dw.creatures) {
        const m = m2CreatureMap.get(c);
        m.position.set(c.x, c.y + 0.35 + (c.kind === 'moth' || c.kind === 'ember_moth' ? sin(t * 7 + c.t) * 0.35 : 0), c.z);
        m.rotation.y = c.yaw;
        if (m.userData.wL) {
          const flap = sin(t * 16 + c.t) * 0.55;
          m.userData.wL.rotation.x = flap;
          m.userData.wR.rotation.x = -flap;
        }
        if (m.userData.segs) {
          m.userData.segs.forEach((sg, idx) => { sg.position.x = sin(t * 6 - idx * 0.7 + c.t) * 0.25; });
        }
        const burnScale = 1 + c.burn * 0.25;
        m.scale.setScalar(burnScale);
      }

      // Boss Tentacles & Head
      bossGroup.visible = dw.night === 3 && !dw.victory;
      if (bossGroup.visible) {
        dw.tentacles.forEach((tk, idx) => {
          const tm = tentMeshes[idx];
          tm.tg.visible = tk.active && !tk.severed;
          if (!tm.tg.visible) return;
          tm.tg.position.set(tk.x, 0, tk.z);
          tm.segs.forEach((sg, s) => {
            sg.position.x = sin(tk.phase + s * 0.45) * (0.28 + tk.windup * 0.5);
          });
          tm.boil.material.color.setHex(tk.burnHit > 0.2 ? 0xff9ec4 : 0xd6336c);
        });
        headGroup.visible = dw.finalPhase;
        if (dw.finalPhase) {
          headGroup.position.set(dw.headX, dw.headY, dw.headZ);
          headGroup.lookAt(0, 4, 0);
        }
      }
    } else {
      // =====================================================================
      // MAP 1 — TIDEBOUND SANCTUARY & SEAS IN SMOOTH STYLIZED 3D (Ctrl+3)
      // =====================================================================
      const px = (g.mode === 'sea' ? g.ship.x : g.player.x) * 0.1;
      const pz = (g.mode === 'sea' ? g.ship.z : g.player.z) * 0.1;

      const dawnVal = clamp(1 - Math.abs(g.hours - 12) / 10, 0.08, 1);
      seaUniforms.uTime.value = t;
      seaUniforms.uSideCut.value = 0;
      seaUniforms.uDawn.value = dawnVal;
      seaUniforms.uCalm.value = 0.65;
      seaUniforms.uLightning.value = 0;
      seaUniforms.uThreat.value = 0;
      seaUniforms.uIslandRadius.value = 23.2;
      seaUniforms.uBeamStrength.value = 0;
      seaUniforms.uSunVis.value = dawnVal;

      const skyCol = new THREE.Color(env.skyBot);
      scene.background.copy(skyCol);
      scene.fog.color.copy(skyCol);
      moonLight.intensity = 1.15 + dawnVal * 0.9;

      const camDist = g.mode === 'sea' ? 28 : 20;
      camera.position.set(px, camDist * 0.72, pz + camDist * 0.68);
      camera.lookAt(px, 1.0, pz);

      rowan3D.visible = g.mode !== 'sea';
      rowan3D.position.set(g.player.x * 0.1, 0.75 + abs(sin(g.player.animT * 7)) * 0.12, g.player.z * 0.1);
      rowan3D.rotation.y = g.player.yaw || 0;

      gullGroup.visible = g.shipOwned || g.stage >= 9;
      gullGroup.position.set(g.ship.x * 0.1, 0.35 + sin(t * 2.1) * 0.08, g.ship.z * 0.1);
      gullGroup.rotation.y = -(g.ship.yaw || 0) + PI / 2;

      const dyn = [
        ...g.companions.map((c) => ({ tag: 'comp', ref: c })),
        ...g.enemies.map((e) => ({ tag: 'enemy', ref: e })),
        ...g.enemyShips.map((es) => ({ tag: 'ship', ref: es })),
      ];
      syncSet(m1DynMap, dyn.map((d) => d.ref), m1Group, (ref) => {
        if (g.companions.includes(ref)) return makeCharMesh(0x4f8c84, 0xf2b33d);
        if (g.enemies.includes(ref)) {
          const em = new THREE.Mesh(new THREE.SphereGeometry(0.48, 10, 8), new THREE.MeshStandardMaterial({ color: 0x9b2226 }));
          em.position.y = 0.5;
          return em;
        }
        const sp = gullGroup.clone();
        sp.children[0].material = new THREE.MeshStandardMaterial({ color: 0x1e2028 });
        return sp;
      });
      for (const d of dyn) {
        const m = m1DynMap.get(d.ref);
        m.position.set(d.ref.x * 0.1, d.tag === 'ship' ? 0.35 : 0.75, d.ref.z * 0.1);
      }

      syncSet(m1StructMap, g.structs, m1Group, makeStruct3D);
      for (const st of g.structs) {
        m1StructMap.get(st).position.set(st.x * 0.1, 0, st.z * 0.1);
      }
      if (q && q.target) {
        questBeacon.visible = true;
        questBeacon.position.set(q.target.x * 0.1, 1.15 + sin(t * 4) * 0.18, q.target.z * 0.1);
      } else questBeacon.visible = false;
    }

    renderer.render(scene, camera);
  }

  return { render, resize, dispose() { renderer.dispose(); } };
}

function clamp(v, a, b) { return v < a ? a : v > b ? b : v; }
