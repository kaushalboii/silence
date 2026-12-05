// ============================================================================
// Articulated 3D Characters (Rowan, Lyra, Kael, Maren, Toma, Vane, Pirates)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { CHAR_SPECS } from './sprites.js';

export function createCharacter3D(atlasKey) {
  const spec = CHAR_SPECS[atlasKey] || CHAR_SPECS.rowan;
  const g = new THREE.Group();

  if (spec.monster) {
    const bodyMat = new THREE.MeshStandardMaterial({ color: spec.coat, roughness: 0.6 });
    const accMat = new THREE.MeshStandardMaterial({ color: spec.accent, emissive: spec.accent, emissiveIntensity: 0.5, roughness: 0.4 });
    const shell = new THREE.Mesh(new THREE.DodecahedronGeometry(0.65, 1), bodyMat);
    shell.scale.set(1.2, 0.72, 1.0); shell.position.y = 0.55; shell.castShadow = true;
    g.add(shell);
    for (const s of [-1, 1]) {
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.10, 6, 6), accMat);
      eye.position.set(s * 0.25, 0.72, -0.52);
      g.add(eye);
      for (let k = 0; k < 3; k++) {
        const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.03, 0.6, 5), accMat);
        leg.position.set(s * 0.68, 0.28, -0.3 + k * 0.3);
        leg.rotation.z = -s * 0.65;
        g.add(leg);
      }
    }
    return {
      group: g,
      setState(mode, t) {
        shell.position.y = 0.55 + Math.abs(Math.sin(t * 2)) * (mode === 1 ? 0.14 : 0.04);
        shell.rotation.y = mode === 3 ? Math.sin(t * 6) * 0.3 : 0;
      },
    };
  }

  const coatMat = new THREE.MeshStandardMaterial({ color: spec.coat, roughness: 0.78 });
  const accMat = new THREE.MeshStandardMaterial({ color: spec.accent, roughness: 0.65 });
  const skinMat = new THREE.MeshStandardMaterial({ color: spec.skin, roughness: 0.72 });
  const hairMat = new THREE.MeshStandardMaterial({ color: spec.hair, roughness: 0.85 });
  const bootMat = new THREE.MeshStandardMaterial({ color: 0x241914, roughness: 0.85 });
  const metalMat = new THREE.MeshStandardMaterial({ color: 0xd9e2ec, metalness: 0.75, roughness: 0.25 });

  // Articulated rig
  const legL = new THREE.Group(); legL.position.set(-0.14, 0.62, 0);
  const legR = new THREE.Group(); legR.position.set(0.14, 0.62, 0);
  for (const l of [legL, legR]) {
    const m = new THREE.Mesh(new THREE.CylinderGeometry(0.10, 0.09, 0.62, 7), bootMat);
    m.position.y = -0.31; m.castShadow = true; l.add(m); g.add(l);
  }

  const torso = new THREE.Mesh(new THREE.CylinderGeometry(0.24, 0.29, 0.74, 8), coatMat);
  torso.position.y = 0.98; torso.castShadow = true; g.add(torso);

  const sash = new THREE.Mesh(new THREE.CylinderGeometry(0.27, 0.27, 0.14, 8), accMat);
  sash.position.y = 0.75; g.add(sash);

  // Flowing explorer cloak on Rowan & Vane
  let cape = null;
  if (atlasKey === 'rowan' || atlasKey === 'vane') {
    cape = new THREE.Mesh(new THREE.BoxGeometry(0.50, 0.82, 0.07), accMat);
    cape.position.set(0, 0.92, 0.22); cape.rotation.x = 0.12; cape.castShadow = true;
    g.add(cape);
  }

  const armL = new THREE.Group(); armL.position.set(-0.32, 1.24, 0);
  const armR = new THREE.Group(); armR.position.set(0.32, 1.24, 0);
  for (const a of [armL, armR]) {
    const am = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.07, 0.56, 6), coatMat);
    am.position.y = -0.24; am.castShadow = true; a.add(am); g.add(a);
  }

  // Weapon / tool in right hand
  if (spec.weapon === 'sword' || spec.weapon === 'cutlass') {
    const blade = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.08, 0.88), metalMat);
    blade.position.set(0, -0.46, -0.42); blade.castShadow = true;
    armR.add(blade);
  } else if (spec.weapon === 'axe') {
    const haft = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.9, 6), bootMat);
    haft.rotation.x = Math.PI / 2; haft.position.set(0, -0.45, -0.35);
    armR.add(haft);
  } else if (spec.weapon === 'staff') {
    const st = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.035, 1.4, 6), bootMat);
    st.position.set(0, -0.2, -0.15); armR.add(st);
  }

  const head = new THREE.Mesh(new THREE.SphereGeometry(0.22, 10, 8), skinMat);
  head.position.y = 1.56; head.castShadow = true; g.add(head);

  const hair = new THREE.Mesh(new THREE.SphereGeometry(0.24, 10, 8), hairMat);
  hair.scale.set(1.02, 0.72, 1.05); hair.position.set(0, 1.65, 0.03); g.add(hair);

  if (spec.hat === 'tricorn') {
    const hat = new THREE.Mesh(new THREE.ConeGeometry(0.42, 0.24, 3), new THREE.MeshStandardMaterial({ color: 0x18181b, roughness: 0.7 }));
    hat.position.y = 1.82; hat.castShadow = true; g.add(hat);
  } else if (spec.hat === 'bandana') {
    const band = new THREE.Mesh(new THREE.CylinderGeometry(0.24, 0.24, 0.12, 8), new THREE.MeshStandardMaterial({ color: 0xc1121f }));
    band.position.y = 1.68; g.add(band);
  }

  return {
    group: g,
    setState(mode, t) {
      const walk = mode === 1 ? Math.sin(t) * 0.65 : 0;
      const swing = (mode === 2 || mode === 3) ? Math.sin(t * 2.4) * 1.25 : 0;
      legL.rotation.x = walk;
      legR.rotation.x = -walk;
      armL.rotation.x = -walk * 0.8;
      armR.rotation.x = mode >= 2 ? -0.9 + swing : walk * 0.8;
      if (cape) cape.rotation.x = 0.12 + (mode === 1 ? 0.22 + Math.sin(t * 2) * 0.08 : Math.sin(t * 0.5) * 0.05);
    },
  };
}
