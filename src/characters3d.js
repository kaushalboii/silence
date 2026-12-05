// ============================================================================
// HD-2D Billboarded Pixel-Art Characters (Rowan, Companions, Pirates, Monsters)
// Uses sprite-gen integer-pixel atlases + NearestFilter + dynamic shadows/bars
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { getCharacterAtlas, CHAR_SPECS } from './sprites.js';

const shadowGeo = new THREE.CircleGeometry(0.55, 8);
shadowGeo.rotateX(-Math.PI / 2);
const shadowMat = new THREE.MeshBasicMaterial({ color: 0x090d14, transparent: true, opacity: 0.44, depthWrite: false });
const barBgMat = new THREE.MeshBasicMaterial({ color: 0x110e18, side: THREE.DoubleSide });
const barFgGeo = new THREE.PlaneGeometry(1.12, 0.14);

export function createCharacter3D(atlasKey) {
  const spec = CHAR_SPECS[atlasKey] || CHAR_SPECS.rowan;
  const atlas = getCharacterAtlas(atlasKey);
  const tex = atlas.createTexture();

  const g = new THREE.Group();
  const scale = atlasKey === 'vane' ? 2.4 : spec.monster ? 1.85 : 2.15;

  // Ground pixel shadow disc
  const shadow = new THREE.Mesh(shadowGeo, shadowMat);
  shadow.position.y = 0.05;
  g.add(shadow);

  // Camera-facing HD-2D Sprite Plane (receives 24h directional light + crisp albedo lift)
  const mat = new THREE.MeshLambertMaterial({
    map: tex,
    emissive: new THREE.Color(0xd8e2ec),
    emissiveMap: tex,
    emissiveIntensity: 0.62,
    alphaTest: 0.45,
    transparent: false,
    side: THREE.DoubleSide,
  });
  const card = new THREE.Mesh(new THREE.PlaneGeometry(scale, scale), mat);
  card.position.y = scale * 0.47;
  g.add(card);

  // Overhead HP bar (shown for enemies / bosses when damaged)
  const hpGroup = new THREE.Group();
  hpGroup.position.y = scale * 0.98 + 0.18;
  hpGroup.visible = false;
  const barBg = new THREE.Mesh(new THREE.PlaneGeometry(1.22, 0.22), barBgMat);
  const barFgMat = new THREE.MeshBasicMaterial({ color: 0xe63946, side: THREE.DoubleSide });
  const barFg = new THREE.Mesh(barFgGeo, barFgMat);
  barFg.position.z = 0.01;
  hpGroup.add(barBg, barFg);
  g.add(hpGroup);

  let flashT = 0;

  return {
    group: g,
    flash() { flashT = 0.18; },
    setHP(hp, maxHp) {
      if (!maxHp || hp >= maxHp) { hpGroup.visible = false; return; }
      hpGroup.visible = true;
      const pct = Math.max(0.05, Math.min(1, hp / maxHp));
      barFg.scale.x = pct;
      barFg.position.x = -(1 - pct) * 0.56;
    },
    setState(mode, t, camYaw = 0, entYaw = 0, dt = 0.016) {
      const col = Math.floor(Math.max(0, t)) & 3;
      const row = Math.max(0, Math.min(3, mode | 0));
      tex.offset.set(col * 0.25, 0.75 - row * 0.25);

      // Keep vertical billboard facing camera yaw cleanly
      g.rotation.y = camYaw;

      // Flip sprite left/right relative to camera view direction
      const rel = Math.sin(entYaw - camYaw);
      card.scale.x = rel < -0.08 ? -1 : 1;

      if (flashT > 0) {
        flashT = Math.max(0, flashT - dt);
        mat.emissive.setHex(0xff3333);
        mat.emissiveIntensity = 1.4;
      } else {
        mat.emissive.setHex(0xd8e2ec);
        mat.emissiveIntensity = 0.62;
      }
    },
  };
}
