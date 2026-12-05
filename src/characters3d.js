// ============================================================================
// True 3D Articulated Voxel-Pixel Characters (Rowan, Castaways, Pirates, Foes)
// Uses NearestFilter 16-bit pixel skin textures + real 3D shadows & combat anims
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { CHAR_SPECS, getCharacter3DSkins } from './sprites.js';

const shadowGeo = new THREE.CircleGeometry(0.55, 8);
shadowGeo.rotateX(-Math.PI / 2);
const shadowMat = new THREE.MeshBasicMaterial({ color: 0x090d14, transparent: true, opacity: 0.42, depthWrite: false });
const barBgMat = new THREE.MeshBasicMaterial({ color: 0x110e18, side: THREE.DoubleSide });
const barFgGeo = new THREE.PlaneGeometry(1.12, 0.14);

function pxMat(tex, extra = {}) {
  return new THREE.MeshLambertMaterial(Object.assign({
    map: tex || null,
    emissive: tex ? new THREE.Color(0x9fb2c7) : new THREE.Color(0x000000),
    emissiveMap: tex || null,
    emissiveIntensity: tex ? 0.35 : 0,
  }, extra));
}

export function createCharacter3D(atlasKey) {
  const spec = CHAR_SPECS[atlasKey] || CHAR_SPECS.rowan;
  const g = new THREE.Group();
  const flashMats = [];

  const trackMat = (m) => { flashMats.push({ mat: m, baseEm: m.emissive.clone(), baseI: m.emissiveIntensity }); return m; };

  // Ground pixel shadow disc
  const shadow = new THREE.Mesh(shadowGeo, shadowMat);
  shadow.position.y = 0.04;
  g.add(shadow);

  // Overhead HP bar
  const hpGroup = new THREE.Group();
  hpGroup.position.y = spec.monster ? 1.65 : 2.35;
  hpGroup.visible = false;
  const barBg = new THREE.Mesh(new THREE.PlaneGeometry(1.22, 0.22), barBgMat);
  const barFg = new THREE.Mesh(barFgGeo, new THREE.MeshBasicMaterial({ color: 0xe63946, side: THREE.DoubleSide }));
  barFg.position.z = 0.01;
  hpGroup.add(barBg, barFg);
  g.add(hpGroup);

  let flashT = 0;
  const applyFlash = (dt) => {
    if (flashT > 0) {
      flashT = Math.max(0, flashT - dt);
      for (const fm of flashMats) { fm.mat.emissive.setHex(0xff3333); fm.mat.emissiveIntensity = 1.25; }
    } else {
      for (const fm of flashMats) { fm.mat.emissive.copy(fm.baseEm); fm.mat.emissiveIntensity = fm.baseI; }
    }
  };
  const setHP = (hp, maxHp) => {
    if (!maxHp || hp >= maxHp) { hpGroup.visible = false; return; }
    hpGroup.visible = true;
    const pct = Math.max(0.05, Math.min(1, hp / maxHp));
    barFg.scale.x = pct;
    barFg.position.x = -(1 - pct) * 0.56;
  };

  if (spec.monster) {
    const bodyGroup = new THREE.Group();
    g.add(bodyGroup);
    const bodyMat = trackMat(new THREE.MeshLambertMaterial({ color: spec.coat, emissive: spec.shade, emissiveIntensity: 0.35 }));
    const hiMat   = trackMat(new THREE.MeshLambertMaterial({ color: spec.hi,   emissive: spec.coat,  emissiveIntensity: 0.35 }));
    const accMat  = trackMat(new THREE.MeshLambertMaterial({ color: spec.accent, emissive: spec.accent, emissiveIntensity: 0.45 }));
    const eyeMat  = new THREE.MeshBasicMaterial({ color: spec.eye });

    if (spec.monster === 'crab') {
      const shell = new THREE.Mesh(new THREE.BoxGeometry(1.25, 0.52, 0.95), bodyMat);
      shell.position.y = 0.52; shell.castShadow = true; bodyGroup.add(shell);
      const top = new THREE.Mesh(new THREE.BoxGeometry(0.95, 0.22, 0.72), hiMat);
      top.position.y = 0.82; bodyGroup.add(top);

      const claws = [];
      for (const s of [-1, 1]) {
        const eye = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.16, 0.14), eyeMat);
        eye.position.set(s * 0.26, 0.7, -0.49); bodyGroup.add(eye);
        const claw = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.32, 0.42), accMat);
        claw.position.set(s * 0.65, 0.58, -0.58); claw.castShadow = true;
        bodyGroup.add(claw); claws.push(claw);
        for (let k = 0; k < 3; k++) {
          const leg = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.46, 0.14), accMat);
          leg.position.set(s * 0.68, 0.24, -0.28 + k * 0.28);
          leg.rotation.z = -s * 0.42;
          bodyGroup.add(leg);
        }
      }
      return {
        group: g,
        flash() { flashT = 0.2; },
        setHP,
        setState(mode, t, camYaw = 0, entYaw = 0, dt = 0.016) {
          g.rotation.y = -entYaw;
          hpGroup.rotation.y = camYaw + entYaw;
          bodyGroup.position.y = Math.abs(Math.sin(t * 2)) * (mode === 1 ? 0.12 : 0.03);
          const snap = mode === 3 ? Math.sin(t * 5) * 0.35 : Math.sin(t) * 0.08;
          claws[0].position.z = -0.58 - Math.abs(snap) * 0.25;
          claws[1].position.z = -0.58 - Math.abs(snap) * 0.25;
          applyFlash(dt);
        },
      };
    } else {
      // 3D Reef Lurker
      const torso = new THREE.Mesh(new THREE.BoxGeometry(0.86, 1.05, 0.68), bodyMat);
      torso.position.y = 0.72; torso.castShadow = true; bodyGroup.add(torso);
      const fin = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.48, 0.52), accMat);
      fin.position.set(0, 1.38, 0.12); bodyGroup.add(fin);
      for (const s of [-1, 1]) {
        const eye = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.16, 0.14), eyeMat);
        eye.position.set(s * 0.2, 1.02, -0.35); bodyGroup.add(eye);
      }
      const armL = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.68, 0.24), hiMat); armL.position.set(-0.56, 0.75, -0.15); bodyGroup.add(armL);
      const armR = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.68, 0.24), hiMat); armR.position.set(0.56, 0.75, -0.15); bodyGroup.add(armR);
      return {
        group: g,
        flash() { flashT = 0.2; },
        setHP,
        setState(mode, t, camYaw = 0, entYaw = 0, dt = 0.016) {
          g.rotation.y = -entYaw;
          hpGroup.rotation.y = camYaw + entYaw;
          const sw = mode === 3 ? Math.sin(t * 5) * 0.9 : mode === 1 ? Math.sin(t) * 0.5 : 0.1;
          armL.rotation.x = sw; armR.rotation.x = -sw;
          bodyGroup.position.y = Math.abs(Math.sin(t)) * 0.08;
          applyFlash(dt);
        },
      };
    }
  }

  // 3D Articulated Pixel-Skinned Humanoid (facing -Z)
  const skins = getCharacter3DSkins(atlasKey);
  const scale = atlasKey === 'vane' ? 1.12 : 1.0;
  const body = new THREE.Group();
  body.scale.setScalar(scale);
  g.add(body);

  const mHeadFront = trackMat(pxMat(skins.headFront));
  const mHeadSide  = trackMat(pxMat(skins.headSide));
  const mHeadBack  = trackMat(pxMat(skins.headBack));
  const mHairTop   = trackMat(pxMat(null, { color: spec.hat === 'hood' ? spec.coat : spec.hat === 'bandana' ? '#c81e2b' : spec.hair, emissive: spec.shade || spec.coat, emissiveIntensity: 0.25 }));

  // Head (+x, -x, +y, -y, +z(back), -z(front))
  const head = new THREE.Mesh(new THREE.BoxGeometry(0.58, 0.58, 0.58), [
    mHeadSide, mHeadSide, mHairTop, mHeadSide, mHeadBack, mHeadFront,
  ]);
  head.position.y = 1.62;
  head.castShadow = true;
  body.add(head);

  // 3D Pirate Tricorn Hat on Capt. Vane
  if (spec.hat === 'tricorn') {
    const hatMat = trackMat(pxMat(null, { color: '#1b1826', emissive: '#110f1a', emissiveIntensity: 0.3 }));
    const brim = new THREE.Mesh(new THREE.BoxGeometry(0.95, 0.14, 0.92), hatMat);
    brim.position.y = 0.34; brim.rotation.y = Math.PI / 4; brim.castShadow = true; head.add(brim);
    const crown = new THREE.Mesh(new THREE.BoxGeometry(0.52, 0.24, 0.52), hatMat);
    crown.position.y = 0.48; head.add(crown);
    const emblem = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.16, 0.08), pxMat(null, { color: '#f4b942', emissive: '#f4b942', emissiveIntensity: 0.5 }));
    emblem.position.set(0, 0.48, -0.28); head.add(emblem);
  }

  // Torso (+x, -x, +y, -y, +z(back), -z(front))
  const mTorsoFront = trackMat(pxMat(skins.torsoFront));
  const mTorsoSide  = trackMat(pxMat(skins.torsoSide));
  const torso = new THREE.Mesh(new THREE.BoxGeometry(0.58, 0.68, 0.34), [
    mTorsoSide, mTorsoSide, mTorsoSide, mTorsoSide, mTorsoSide, mTorsoFront,
  ]);
  torso.position.y = 0.99;
  torso.castShadow = true;
  body.add(torso);

  // Flowing 3D Cape on back (+Z)
  let cape = null;
  if (spec.cape) {
    const capeMat = trackMat(pxMat(null, { color: spec.accent, emissive: spec.accent, emissiveIntensity: 0.22 }));
    cape = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.78, 0.07), capeMat);
    cape.position.set(0, 0.92, 0.21);
    cape.rotation.x = 0.14;
    cape.castShadow = true;
    body.add(cape);
  }

  // Legs (pivoted cleanly at hip y = 0.65)
  const legMat = trackMat(pxMat(skins.leg));
  const legL = new THREE.Group(); legL.position.set(-0.14, 0.65, 0);
  const legR = new THREE.Group(); legR.position.set(0.14, 0.65, 0);
  for (const l of [legL, legR]) {
    const lm = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.64, 0.26), legMat);
    lm.position.y = -0.32; lm.castShadow = true; l.add(lm); body.add(l);
  }

  // Arms (pivoted at shoulder y = 1.28)
  const armMat = trackMat(pxMat(skins.arm));
  const armL = new THREE.Group(); armL.position.set(-0.41, 1.28, 0);
  const armR = new THREE.Group(); armR.position.set(0.41, 1.28, 0);
  for (const a of [armL, armR]) {
    const am = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.60, 0.24), armMat);
    am.position.y = -0.26; am.castShadow = true; a.add(am); body.add(a);
  }

  // Crisp 3D Voxel Weapons in Right Hand (armR pointing forward toward -Z)
  const metalMat = pxMat(null, { color: '#e2e8f0', emissive: '#64748b', emissiveIntensity: 0.25 });
  const hiltMat  = pxMat(null, { color: '#f4b942', emissive: '#d97706', emissiveIntensity: 0.35 });
  const woodMat  = pxMat(null, { color: '#7f4f24', emissive: '#432818', emissiveIntensity: 0.2 });

  if (spec.weapon === 'sword' || spec.weapon === 'cutlass') {
    const guard = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.08, 0.10), hiltMat);
    guard.position.set(0, -0.52, -0.14); armR.add(guard);
    const blade = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.08, 0.78), metalMat);
    blade.position.set(0, -0.52, -0.52); blade.castShadow = true; armR.add(blade);
  } else if (spec.weapon === 'axe') {
    const haft = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.08, 0.85), woodMat);
    haft.position.set(0, -0.52, -0.38); armR.add(haft);
    const headA = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.32, 0.26), metalMat);
    headA.position.set(0, -0.44, -0.72); headA.castShadow = true; armR.add(headA);
  } else if (spec.weapon === 'bow') {
    const bow = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.85, 0.14), woodMat);
    bow.position.set(0, -0.45, -0.28); armR.add(bow);
  } else if (spec.weapon === 'staff') {
    const st = new THREE.Mesh(new THREE.BoxGeometry(0.08, 1.35, 0.08), woodMat);
    st.position.set(0, -0.15, -0.22); armR.add(st);
    const gem = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.18, 0.18), pxMat(null, { color: '#52e3a8', emissive: '#52e3a8', emissiveIntensity: 0.8 }));
    gem.position.set(0, 0.56, -0.22); armR.add(gem);
  } else if (spec.weapon === 'rifle') {
    const stock = new THREE.Mesh(new THREE.BoxGeometry(0.10, 0.14, 0.92), woodMat);
    stock.position.set(0, -0.46, -0.42); armR.add(stock);
  }

  return {
    group: g,
    flash() { flashT = 0.2; },
    setHP,
    setState(mode, t, camYaw = 0, entYaw = 0, dt = 0.016) {
      g.rotation.y = -entYaw;
      hpGroup.rotation.y = camYaw + entYaw;
      const walk = mode === 1 ? Math.sin(t) * 0.72 : 0;
      const swing = (mode === 2 || mode === 3) ? Math.sin(t * 2.8) * 1.15 : 0;
      legL.rotation.x = walk;
      legR.rotation.x = -walk;
      armL.rotation.x = -walk * 0.75;
      armR.rotation.x = mode >= 2 ? (0.45 + swing) : walk * 0.75;
      body.position.y = mode === 1 ? Math.abs(Math.sin(t)) * 0.08 : 0;
      if (cape) cape.rotation.x = 0.14 + (mode === 1 ? 0.28 + Math.sin(t * 2) * 0.08 : Math.sin(t * 0.6) * 0.04);
      applyFlash(dt);
    },
  };
}
