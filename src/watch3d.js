// ============================================================================
// LEVELS II & III // THE DROWNED WATCH — Three.js 3D Lighthouse, Ocean,
// Volumetric Sunfire Beam, Underwater Abyss Cutaway & Reliquary Leviathan
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { LAMP_POS } from './map2_watch.js';
import { preloadAllGodotModels, attachGodotModel, updateGodotMixers, disposeGodotObject } from './godotAssets.js';

const { sin, cos, atan2, max, min, PI } = Math;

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
  col = mix(col, shalCol * 1.25, smoothstep(0.08, 0.26, vWaveH) * 0.45);

  vec3 viewDir = normalize(cameraPosition - vWorldPos);
  vec3 moonDir = normalize(vec3(-0.22, 0.26, -0.94));
  vec3 sunDir  = normalize(vec3(0.28, max(0.08, uDawn * 0.28), -0.94));
  float moonSpec = pow(max(0.0, dot(N, normalize(moonDir + viewDir))), 44.0);
  col += vec3(0.70, 0.85, 1.0) * moonSpec * (1.0 - uDawn * 0.8) * 0.65;
  float sunSpec = pow(max(0.0, dot(N, normalize(sunDir + viewDir))), 36.0);
  col += vec3(1.0, 0.78, 0.44) * sunSpec * uSunVis * 0.9;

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

  float wob = 1.0 + 0.08 * sin(atan(xz.y, xz.x + 0.0001) * 3.0 + uTime * 0.6);
  float dShore = r - uIslandRadius * wob;
  float foamNoise = 0.5 + 0.5 * sin(xz.x * 2.6 + uTime * 2.2) * cos(xz.y * 2.6 - uTime * 1.7);
  float foam = smoothstep(1.35, 0.0, abs(dShore - 0.15)) * (0.45 + 0.55 * foamNoise);
  col = mix(col, vec3(0.84, 0.92, 0.95), clamp(foam, 0.0, 0.85));

  col += vec3(0.24, 0.34, 0.52) * uLightning * 0.65;
  col *= (1.0 - uThreat * 0.22);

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

export function createWatchScene(scene) {
  preloadAllGodotModels();
  const group = new THREE.Group();
  group.visible = false;
  scene.add(group);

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
  const seaMesh = new THREE.Mesh(
    new THREE.PlaneGeometry(240, 240, 72, 72),
    new THREE.ShaderMaterial({ vertexShader: SEA_VS, fragmentShader: SEA_FS, uniforms: seaUniforms, transparent: true, side: THREE.DoubleSide })
  );
  seaMesh.rotation.x = -PI / 2;
  group.add(seaMesh);

  const moonMesh = new THREE.Mesh(
    new THREE.SphereGeometry(2.6, 18, 14),
    new THREE.MeshBasicMaterial({ color: 0xc2d8ec, fog: false, transparent: true, opacity: 0.92 })
  );
  moonMesh.position.set(-16, 18, -76);
  group.add(moonMesh);

  const rockMat = new THREE.MeshStandardMaterial({ color: 0x26323d, roughness: 0.88, flatShading: true });
  const mossMat = new THREE.MeshStandardMaterial({ color: 0x2d543e, roughness: 0.85, flatShading: true });
  const stoneMat = new THREE.MeshStandardMaterial({ color: 0x9e998a, roughness: 0.86 });
  const bandMat = new THREE.MeshStandardMaterial({ color: 0x33363b, roughness: 0.82 });
  const ironMat = new THREE.MeshStandardMaterial({ color: 0x171a1f, roughness: 0.48, metalness: 0.55 });
  const roofMat = new THREE.MeshStandardMaterial({ color: 0x1f3d36, roughness: 0.52, metalness: 0.35 });
  const woodMat = new THREE.MeshStandardMaterial({ color: 0x5c3c24, roughness: 0.84 });

  // Sculpted Vertex-Colored Island Crag & Plateau (ported from lighthouse.gd)
  const rings = 14, segs = 36;
  const cragGeo = new THREE.PlaneGeometry(1, 1, segs, rings);
  const posAttr = cragGeo.attributes.position;
  const cols = new Float32Array(posAttr.count * 3);
  const col = new THREE.Color();
  for (let ir = 0; ir <= rings; ir++) {
    const rFrac = ir / rings;
    for (let is = 0; is <= segs; is++) {
      const idx = ir * (segs + 1) + is;
      const ang = (is / segs) * PI * 2;
      const ridge = sin(ang * 5 + 0.6) * 0.5 + cos(ang * 8 - 1.1) * 0.5;
      const crag = sin(ang * 13 + rFrac * 6) * 0.35 + cos(ang * 7 - rFrac * 4.5) * 0.35;
      const rockWob = 1 + 0.09 * sin(ang * 3 + 4.5) + 0.05 * cos(ang * 5 - 3.15);
      let rad = 4.42 * Math.pow(rFrac, 0.92) * rockWob;
      if (rFrac > 0.35 && rFrac < 0.92) rad += crag * 0.16 * sin(rFrac * PI);
      let h = 1.48;
      if (rFrac <= 0.42) h = 1.48 - 0.16 * (rFrac / 0.42) + 0.05 * ridge * rFrac;
      else if (rFrac <= 0.72) { const t2 = (rFrac - 0.42) / 0.3; h = 1.32 - 0.48 * Math.pow(t2, 1.15) + 0.11 * crag * t2; }
      else { const t2 = (rFrac - 0.72) / 0.28; h = 0.84 - 1.18 * Math.pow(t2, 1.25) + 0.14 * ridge * (1 - t2 * 0.4); }
      posAttr.setXYZ(idx, cos(ang) * rad, h, sin(ang) * rad);
      if (rFrac < 0.56) col.setRGB(0.18 + crag * 0.05, 0.34, 0.15);
      else if (rFrac < 0.78) col.setRGB(0.24, 0.27, 0.22);
      else col.setRGB(0.11, 0.13, 0.16);
      cols[idx * 3] = col.r; cols[idx * 3 + 1] = col.g; cols[idx * 3 + 2] = col.b;
    }
  }
  cragGeo.setAttribute('color', new THREE.BufferAttribute(cols, 3));
  cragGeo.computeVertexNormals();
  const cragMesh = new THREE.Mesh(cragGeo, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.88, flatShading: true }));
  group.add(cragMesh);

  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * PI * 2;
    const b = new THREE.Mesh(new THREE.DodecahedronGeometry(0.65 + (i % 3) * 0.28, 0), rockMat);
    b.position.set(cos(a) * (4.1 + (i % 2) * 0.45), 0.15, sin(a) * (4.1 + (i % 2) * 0.45));
    b.scale.set(1.2, 0.75, 1.1);
    b.rotation.set(i * 0.5, i * 0.9, 0);
    group.add(b);
  }

  // Tapered Stone Lighthouse Tower + 3 Charcoal Bands + Iron Gallery + 5 Mullion Panes (lighthouse.gd)
  const plinth = new THREE.Mesh(new THREE.CylinderGeometry(1.32, 1.42, 0.65, 14), stoneMat);
  plinth.position.y = 1.35;
  const towerShaft = new THREE.Mesh(new THREE.CylinderGeometry(0.92, 1.22, 3.9, 14), stoneMat);
  towerShaft.position.y = 3.6;
  group.add(plinth, towerShaft);
  for (const [br, by] of [[1.19, 2.35], [1.09, 3.65], [0.99, 4.95]]) {
    const b = new THREE.Mesh(new THREE.CylinderGeometry(br, br, 0.2, 14), bandMat);
    b.position.y = by;
    group.add(b);
  }
  const tDoor = new THREE.Mesh(new THREE.BoxGeometry(0.55, 0.95, 0.22), woodMat);
  tDoor.position.set(0, 1.85, 1.15);
  group.add(tDoor);
  const towerWinMat = new THREE.MeshBasicMaterial({ color: 0xffd675 });
  for (const [wx, wy, wz] of [[-0.38, 2.95, 1.02], [0.35, 3.95, 0.93], [-0.15, 4.65, 0.93]]) {
    const tw = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.36, 0.14), towerWinMat);
    tw.position.set(wx, wy, wz);
    tw.lookAt(0, wy, 0);
    group.add(tw);
  }
  const gallery = new THREE.Mesh(new THREE.CylinderGeometry(1.32, 1.38, 0.18, 16), ironMat);
  gallery.position.y = 5.58;
  const railRing = new THREE.Mesh(new THREE.TorusGeometry(1.29, 0.05, 8, 18), ironMat);
  railRing.rotation.x = PI / 2;
  railRing.position.y = 6.02;
  const lampBase = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 0.95, 0.22, 12), ironMat);
  lampBase.position.y = 5.74;
  const lampCap = new THREE.Mesh(new THREE.CylinderGeometry(0.98, 0.98, 0.18, 12), ironMat);
  lampCap.position.y = 7.46;
  const domeRoof = new THREE.Mesh(new THREE.ConeGeometry(1.02, 1.15, 16), roofMat);
  domeRoof.position.y = 8.02;
  const roofFlag = new THREE.Mesh(new THREE.ConeGeometry(0.28, 0.72, 4), new THREE.MeshBasicMaterial({ color: 0xe63946 }));
  roofFlag.rotation.z = -PI / 2;
  roofFlag.position.set(0.38, 8.65, 0);
  group.add(gallery, railRing, lampBase, lampCap, domeRoof, roofFlag);

  const lampCoreMat = new THREE.MeshBasicMaterial({ color: 0xffe484 });
  const lampCore = new THREE.Mesh(new THREE.SphereGeometry(0.45, 14, 12), lampCoreMat);
  lampCore.position.y = LAMP_POS.y + 0.18;
  const lampHaloInner = new THREE.Mesh(
    new THREE.SphereGeometry(1.35, 12, 10),
    new THREE.MeshBasicMaterial({ color: 0xffeb9e, transparent: true, opacity: 0.28, blending: THREE.AdditiveBlending, depthWrite: false })
  );
  lampHaloInner.position.y = LAMP_POS.y + 0.18;
  const lampHaloOuter = new THREE.Mesh(
    new THREE.SphereGeometry(2.7, 14, 10),
    new THREE.MeshBasicMaterial({ color: 0xffc660, transparent: true, opacity: 0.14, blending: THREE.AdditiveBlending, depthWrite: false })
  );
  lampHaloOuter.position.y = LAMP_POS.y + 0.18;
  const lampPoint = new THREE.PointLight(0xffc95e, 5.5, 24, 1.5);
  lampPoint.position.set(0, LAMP_POS.y + 0.2, 0);
  group.add(lampCore, lampHaloInner, lampHaloOuter, lampPoint);

  const paneMeshes = [];
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * PI * 2 - PI * 0.5;
    const pm = new THREE.Mesh(
      new THREE.PlaneGeometry(0.68, 0.82),
      new THREE.MeshBasicMaterial({ color: 0xf2b33d, transparent: true, opacity: 0.86, side: THREE.DoubleSide })
    );
    pm.position.set(cos(a) * 0.72, LAMP_POS.y + 0.18, sin(a) * 0.72);
    pm.lookAt(cos(a) * 4, LAMP_POS.y + 0.18, sin(a) * 4);
    group.add(pm);
    paneMeshes.push(pm);
  }

  // Keeper's Cottage + Chimney Smoke + Jetty
  const cottage = new THREE.Mesh(new THREE.CylinderGeometry(1.15, 1.2, 1.35, 8), stoneMat);
  cottage.position.set(1.55, 1.85, 0.75); cottage.rotation.y = PI / 8;
  const cotRoof = new THREE.Mesh(new THREE.ConeGeometry(1.38, 0.95, 8), roofMat);
  cotRoof.position.set(1.55, 2.95, 0.75); cotRoof.rotation.y = PI / 8;
  const cotWin = new THREE.Mesh(new THREE.CircleGeometry(0.24, 10), new THREE.MeshBasicMaterial({ color: 0xffb347 }));
  cotWin.position.set(1.55, 1.9, 1.86);
  group.add(cottage, cotRoof, cotWin);

  const smokePuffs = [];
  const smokeMat = new THREE.MeshBasicMaterial({ color: 0x8ea4b8, transparent: true, opacity: 0.36 });
  for (let i = 0; i < 6; i++) {
    const sp = new THREE.Mesh(new THREE.SphereGeometry(0.22 + i * 0.04, 8, 6), smokeMat);
    group.add(sp);
    smokePuffs.push(sp);
  }

  const jettyDeck = new THREE.Mesh(new THREE.CylinderGeometry(0.32, 0.35, 3.2, 8), woodMat);
  jettyDeck.rotation.z = PI / 2; jettyDeck.position.set(3.2, 0.38, 1.65);
  const jettyPost = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.1, 1.25, 8), woodMat);
  jettyPost.position.set(4.55, 0.75, 1.65);
  const jettyOrb = new THREE.Mesh(new THREE.SphereGeometry(0.16, 10, 8), new THREE.MeshBasicMaterial({ color: 0xffcc55 }));
  jettyOrb.position.set(4.55, 1.38, 1.65);
  group.add(jettyDeck, jettyPost, jettyOrb);

  // Volumetric Additive Beam Wedge Cone + Motes + Rain
  const outerBeamMat = new THREE.ShaderMaterial({
    vertexShader: BEAM_VS, fragmentShader: BEAM_FS,
    uniforms: { uColor: { value: new THREE.Color(0xf2b33d) }, uAlpha: { value: 0.24 } },
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
  });
  const coreBeamMat = new THREE.ShaderMaterial({
    vertexShader: BEAM_VS, fragmentShader: BEAM_FS,
    uniforms: { uColor: { value: new THREE.Color(0xfff1c4) }, uAlpha: { value: 0.38 } },
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
  });
  const beamGeo = new THREE.ConeGeometry(1, 1, 20, 1, true);
  beamGeo.translate(0, -0.5, 0);
  beamGeo.rotateX(-PI / 2);
  const beamOuter = new THREE.Mesh(beamGeo, outerBeamMat);
  beamOuter.position.set(0, LAMP_POS.y + 0.18, 0);
  const beamCore = new THREE.Mesh(beamGeo, coreBeamMat);
  beamCore.position.set(0, LAMP_POS.y + 0.18, 0);
  group.add(beamOuter, beamCore);

  const beamMotes = [];
  const moteMat = new THREE.MeshBasicMaterial({ color: 0xfff3c4, transparent: true, opacity: 0.8 });
  for (let i = 0; i < 24; i++) {
    const bm = new THREE.Mesh(new THREE.SphereGeometry(0.11, 6, 6), moteMat);
    bm.userData = { frac: 0.15 + (i / 24) * 0.78, ang: i * 1.9, rad: (i % 5) * 0.16 };
    group.add(bm);
    beamMotes.push(bm);
  }

  const rainGeo = new THREE.BufferGeometry();
  const rainPos = new Float32Array(120 * 6);
  for (let i = 0; i < 120; i++) {
    const rx = ((i * 7.3) % 52) - 26, ry = ((i * 4.7) % 24) - 2, rz = ((i * 9.1) % 36) - 18;
    rainPos[i * 6] = rx; rainPos[i * 6 + 1] = ry; rainPos[i * 6 + 2] = rz;
    rainPos[i * 6 + 3] = rx - 0.35; rainPos[i * 6 + 4] = ry - 1.4; rainPos[i * 6 + 5] = rz;
  }
  rainGeo.setAttribute('position', new THREE.BufferAttribute(rainPos, 3));
  const rainMat = new THREE.LineBasicMaterial({ color: 0x9ac4e2, transparent: true, opacity: 0.34 });
  const rainLines = new THREE.LineSegments(rainGeo, rainMat);
  group.add(rainLines);

  // Underwater Abyss Cutaway Group
  const abyssGroup = new THREE.Group();
  abyssGroup.visible = false;
  group.add(abyssGroup);
  const underRock = new THREE.Mesh(
    new THREE.CylinderGeometry(4.4, 8.6, 28, 18),
    new THREE.MeshStandardMaterial({ color: 0x10222d, roughness: 0.92, flatShading: true })
  );
  underRock.position.y = -14.2;
  const abyssWall = new THREE.Mesh(new THREE.PlaneGeometry(240, 80), new THREE.MeshBasicMaterial({ color: 0x031a29, side: THREE.DoubleSide }));
  abyssWall.position.set(0, -28, -32);
  abyssGroup.add(underRock, abyssWall);
  const kelpMeshes = [];
  const kelpMat = new THREE.MeshBasicMaterial({ color: 0x0a4959, transparent: true, opacity: 0.78, side: THREE.DoubleSide });
  for (let k = 0; k < 18; k++) {
    const km = new THREE.Mesh(new THREE.ConeGeometry(0.45, 7 + (k % 4) * 2.2, 6), kelpMat);
    km.position.set(-22 + k * 2.55, -13.5 + (k % 3) * 1.1, -6 - (k % 3) * 2.8);
    abyssGroup.add(km);
    kelpMeshes.push(km);
  }

  // Boss Tentacles + Leviathan Head (Real Godot kraken_tentacle.glb & kraken_head.glb with fallback)
  const bossGroup = new THREE.Group();
  group.add(bossGroup);
  const tentMeshes = [];
  const tentMat = new THREE.MeshStandardMaterial({ color: 0x2a142d, roughness: 0.68 });
  for (let i = 0; i < 4; i++) {
    const tg = new THREE.Group();
    const fallbackGroup = new THREE.Group();
    const segs = [];
    for (let s = 0; s < 5; s++) {
      const seg = new THREE.Mesh(new THREE.CylinderGeometry(0.55 - s * 0.08, 0.72 - s * 0.08, 1.5, 10), tentMat);
      seg.position.y = 0.7 + s * 1.3;
      fallbackGroup.add(seg);
      segs.push(seg);
    }
    tg.add(fallbackGroup);
    const glbWrap = new THREE.Group();
    tg.add(glbWrap);
    attachGodotModel(glbWrap, 'kraken_tentacle', (model) => {
      fallbackGroup.visible = false;
      model.scale.set(2.2, 2.55, 2.2);
      model.position.set(0, -17.5, 0);
    });
    const boil = new THREE.Mesh(new THREE.SphereGeometry(0.68, 12, 10), new THREE.MeshBasicMaterial({ color: 0xd6336c }));
    boil.position.y = 3.2;
    tg.add(boil);
    bossGroup.add(tg);
    tentMeshes.push({ tg, segs, boil });
  }
  const headGroup = new THREE.Group();
  const headFallback = new THREE.Group();
  const krakenBody = new THREE.Mesh(new THREE.DodecahedronGeometry(2.6, 1), new THREE.MeshStandardMaterial({ color: 0x261228, roughness: 0.65 }));
  krakenBody.scale.set(1.1, 1.35, 1.0);
  const crownGlow = new THREE.Mesh(new THREE.SphereGeometry(0.95, 14, 12), new THREE.MeshBasicMaterial({ color: 0xff3d84 }));
  crownGlow.position.set(0, 1.4, 1.5);
  const eyeL = new THREE.Mesh(new THREE.SphereGeometry(0.42, 10, 8), new THREE.MeshBasicMaterial({ color: 0xffc040 }));
  eyeL.position.set(-1.1, 0.3, 2.05);
  const eyeR = eyeL.clone(); eyeR.position.x = 1.1;
  headFallback.add(krakenBody, crownGlow, eyeL, eyeR);
  headGroup.add(headFallback);
  const headGlb = new THREE.Group();
  headGroup.add(headGlb);
  attachGodotModel(headGlb, 'kraken_head', (model) => {
    headFallback.visible = false;
    model.scale.setScalar(1.45);
    model.position.y = -1.2;
  });
  headGroup.visible = false;
  bossGroup.add(headGroup);

  const creatureMap = new Map();
  const flotsamMap = new Map();

  function makeCreature(c) {
    const grp = new THREE.Group();
    if (c.kind === 'moth' || c.kind === 'ember_moth') {
      const body = new THREE.Mesh(new THREE.SphereGeometry(0.32, 10, 8), new THREE.MeshStandardMaterial({ color: 0x2b1d24 }));
      body.scale.set(0.8, 0.8, 1.6);
      const wingMat = new THREE.MeshBasicMaterial({ color: c.kind === 'ember_moth' ? 0xff7b29 : 0xe05d2c, side: THREE.DoubleSide, transparent: true, opacity: 0.92 });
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
      const rb = new THREE.Mesh(new THREE.ConeGeometry(1.15, 0.4, 4), new THREE.MeshStandardMaterial({ color: 0x1f364d, emissive: 0x26658c, emissiveIntensity: 0.45 }));
      rb.scale.set(1.4, 0.65, 1.1);
      grp.add(rb);
    } else {
      const col = c.kind === 'mossback' ? 0x3b4d3e : c.kind === 'skitter' ? 0x6b2d44 : 0x1d3549;
      const rad = c.kind === 'mossback' ? 1.05 : c.kind === 'skitter' ? 0.46 : 0.78;
      const dome = new THREE.Mesh(new THREE.SphereGeometry(rad, 12, 10), new THREE.MeshStandardMaterial({ color: col, roughness: 0.75 }));
      dome.scale.set(1.1, 0.6, 1.35);
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.14, 8, 6), new THREE.MeshBasicMaterial({ color: 0xff6b6b }));
      eye.position.set(0, 0.25, rad * 0.9);
      grp.add(dome, eye);
    }
    // Upgrade seamlessly to real sculpted Godot .glb model once loaded
    attachGodotModel(grp, c.kind, (model) => {
      // Auto-normalize creature GLB size if huge/tiny relative to collider radius
      const box = new THREE.Box3().setFromObject(model);
      const size = new THREE.Vector3();
      box.getSize(size);
      const maxDim = Math.max(size.x, size.y, size.z) || 1;
      const desired = (c.kind === 'mossback' ? 2.4 : c.kind === 'skitter' ? 1.25 : c.kind === 'ray' ? 2.6 : 1.9);
      if (maxDim < desired * 0.45 || maxDim > desired * 2.2) {
        model.scale.multiplyScalar(desired / maxDim);
      }
    });
    return grp;
  }

  function makeFlotsam(f) {
    const grp = new THREE.Group();
    if (f.kind === 'cask') {
      const m = new THREE.Mesh(new THREE.CylinderGeometry(0.45, 0.45, 0.95, 12), new THREE.MeshStandardMaterial({ color: 0x9c5a25, roughness: 0.78 }));
      m.rotation.z = PI / 2;
      const rim = new THREE.Mesh(new THREE.TorusGeometry(0.45, 0.05, 6, 12), new THREE.MeshBasicMaterial({ color: 0xf2b33d }));
      rim.rotation.y = PI / 2;
      grp.add(m, rim);
    } else if (f.kind === 'chest') {
      grp.add(new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.6, 0.62, 6), new THREE.MeshStandardMaterial({ color: 0xd99b26, emissive: 0x5c3d04, roughness: 0.45 })));
    } else {
      const col = f.kind === 'crate' ? 0x4f8c84 : 0xa37846;
      grp.add(new THREE.Mesh(new THREE.CylinderGeometry(0.68, 0.72, 0.42, 8), new THREE.MeshStandardMaterial({ color: col, roughness: 0.8 })));
    }
    return grp;
  }

  function syncSet(map, items, factory) {
    const alive = new Set(items);
    for (const [k, m] of map.entries()) {
      if (!alive.has(k)) { disposeGodotObject(m); group.remove(m); map.delete(k); }
    }
    for (const it of items) {
      if (!map.has(it)) {
        const m = factory(it);
        map.set(it, m);
        group.add(m);
      }
    }
  }

  let _lastT = 0;
  function update(g, camera, sunLight, ambLight, t) {
    const dt = _lastT > 0 ? Math.min(0.05, Math.max(0.001, t - _lastT)) : 0.016;
    _lastT = t;
    updateGodotMixers(dt);
    const dw = g.watch;
    const sideT = dw.sideT;
    const dawn = dw.dawnT;

    seaUniforms.uTime.value = t;
    seaUniforms.uSideCut.value = sideT;
    seaUniforms.uDawn.value = dawn;
    seaUniforms.uCalm.value = max(dawn, dw.night === 3 ? 0.65 : 0);
    seaUniforms.uLightning.value = dw.lightningAlpha;
    seaUniforms.uThreat.value = dw.dangerClose;
    seaUniforms.uBeamOrigin.value.set(0, LAMP_POS.y, 0);
    seaUniforms.uBeamDir.value.set(dw.aimDir.x, dw.aimDir.y, dw.aimDir.z);
    seaUniforms.uBeamReach.value = dw.beamReach;
    seaUniforms.uBeamHalfAng.value = dw.beamHalfAngle;
    seaUniforms.uBeamStrength.value = dw.isBurning ? 1.15 : 0.34 * dw.flicker;
    seaUniforms.uBeamBurn.value = dw.isBurning ? 1.0 : 0.0;
    seaUniforms.uSunVis.value = max(0, (dawn - 0.3) / 0.7);

    const bgCol = new THREE.Color(0x060d18).lerp(new THREE.Color(0x3a2433), min(1, dawn * 2)).lerp(new THREE.Color(0x705642), max(0, dawn * 2 - 1));
    if (dw.lightningAlpha > 0.02) bgCol.lerp(new THREE.Color(0x3e597c), dw.lightningAlpha * 0.75);
    scene.background = bgCol;
    scene.fog.color.copy(bgCol);
    scene.fog.near = 30;
    scene.fog.far = 110;
    sunLight.color.setHex(0x9ac0e5);
    sunLight.intensity = 1.45 + dw.lightningAlpha * 2.2 + dawn * 1.1;
    sunLight.position.set(12, 26, 18);
    ambLight.color.setHex(0x354d66);
    ambLight.intensity = 1.35 + dawn * 0.4;
    moonMesh.position.y = 18 - dawn * 18.5;

    const elev = (1 - sideT) * ((dw.night === 3 ? 51 : 55) * PI / 180) + dw.dawnT * (13 * PI / 180);
    const dist = (1 - sideT) * (dw.night === 3 ? 52 : 43) + sideT * (dw.night === 3 ? 54 : 49);
    const leanX = dw.aimDir.x * (sideT > 0.5 ? 1.2 : 1.6);
    const leanZ = sideT > 0.5 ? 0 : dw.aimDir.z * 1.6;
    const target = new THREE.Vector3(leanX, (1 - sideT) * 1.0 + dawn * 2.6, (1 - sideT) * -1.0 + leanZ);
    let camX = target.x, camY = target.y + sin(elev) * dist, camZ = target.z + cos(elev) * dist;
    if (dw.shakeT > 0) {
      const s = dw.shakeAmp * (dw.shakeT / 0.45);
      camX += (Math.random() - 0.5) * s;
      camY += (Math.random() - 0.5) * s;
    }
    camera.position.set(camX, camY, camZ);
    camera.lookAt(target);

    abyssGroup.visible = sideT > 0.01;
    kelpMeshes.forEach((km, idx) => { km.rotation.z = sin(t * 1.6 + idx) * 0.14; });

    paneMeshes.forEach((pm, i) => {
      const alive = i < dw.panesLeft;
      pm.material.color.setHex(alive ? (dw.isBurning ? 0xfff0aa : 0xf2b33d) : 0x1a1e24);
      pm.material.opacity = alive ? 0.88 : 0.25;
    });
    lampPoint.intensity = dw.gameOver ? 0.2 : dw.isBurning ? 7.5 : 4.2 * dw.flicker;
    lampCoreMat.color.setHex(dw.gameOver ? 0x222222 : dw.isBurning ? 0xffffff : 0xffd166);
    lampHaloInner.visible = !dw.gameOver;
    lampHaloOuter.visible = !dw.gameOver;
    const hPulse = 0.94 + 0.06 * sin(t * 3.8);
    lampHaloInner.scale.setScalar((dw.isBurning ? 1.35 : 1.0) * hPulse * (1 - dawn * 0.6));
    lampHaloOuter.scale.setScalar((dw.isBurning ? 1.4 : 1.0) * hPulse * (1 - dawn * 0.65));

    const aimVec = new THREE.Vector3(dw.aimDir.x, dw.aimDir.y, dw.aimDir.z).normalize();
    const pt = beamOuter.position.clone().add(aimVec);
    beamOuter.lookAt(pt);
    beamCore.lookAt(pt);
    const rBeam = Math.tan(dw.beamHalfAngle) * dw.beamReach;
    beamOuter.scale.set(rBeam, rBeam, dw.beamReach);
    beamCore.scale.set(rBeam * 0.46, rBeam * 0.46, dw.beamReach * 0.96);
    outerBeamMat.uniforms.uAlpha.value = dw.gameOver ? 0 : (dw.isBurning ? 0.52 : 0.24 * dw.flicker);
    coreBeamMat.uniforms.uAlpha.value = dw.gameOver ? 0 : (dw.isBurning ? 0.78 : 0.30 * dw.flicker);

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

    syncSet(flotsamMap, dw.flotsams, makeFlotsam);
    for (const f of dw.flotsams) {
      const m = flotsamMap.get(f);
      m.position.set(f.x, f.y + 0.25 + sin(t * 2.5 + f.t) * 0.12, f.z);
      m.rotation.y += 0.015;
    }

    syncSet(creatureMap, dw.creatures, makeCreature);
    for (const c of dw.creatures) {
      const m = creatureMap.get(c);
      m.position.set(c.x, c.y + 0.35 + (c.kind === 'moth' || c.kind === 'ember_moth' ? sin(t * 7 + c.t) * 0.35 : 0), c.z);
      m.rotation.y = c.yaw;
      if (m.userData.wL) {
        const flap = sin(t * 16 + c.t) * 0.55;
        m.userData.wL.rotation.x = flap;
        m.userData.wR.rotation.x = -flap;
      }
      if (m.userData.segs) m.userData.segs.forEach((sg, idx) => { sg.position.x = sin(t * 6 - idx * 0.7 + c.t) * 0.25; });
      m.scale.setScalar(1 + c.burn * 0.25);
    }

    bossGroup.visible = dw.night === 3 && !dw.victory;
    if (bossGroup.visible) {
      dw.tentacles.forEach((tk, idx) => {
        const tm = tentMeshes[idx];
        tm.tg.visible = tk.active && !tk.severed;
        if (!tm.tg.visible) return;
        tm.tg.position.set(tk.x, 0, tk.z);
        tm.segs.forEach((sg, s) => { sg.position.x = sin(tk.phase + s * 0.45) * (0.28 + tk.windup * 0.5); });
        tm.boil.material.color.setHex(tk.burnHit > 0.2 ? 0xff9ec4 : 0xd6336c);
      });
      headGroup.visible = dw.finalPhase;
      if (dw.finalPhase) {
        headGroup.position.set(dw.headX, dw.headY, dw.headZ);
        headGroup.lookAt(0, 4, 0);
      }
    }
  }

  return { group, update };
}
