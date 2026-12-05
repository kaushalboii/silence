// ============================================================================
// REAL GODOT GLB & TEXTURE LOADER (last-light-copy assets ported to Three.js)
// Uses Three.js r172 GLTFLoader + DRACOLoader + SkeletonUtils with zero CDN deps
// ============================================================================
import * as THREE from 'three';
import { GLTFLoader } from '../lib/GLTFLoader.js';
import { DRACOLoader } from '../lib/DRACOLoader.js';
import { clone as cloneSkinned } from '../lib/SkeletonUtils.js';

const dracoLoader = new DRACOLoader();
dracoLoader.setDecoderPath('./lib/draco/');

const gltfLoader = new GLTFLoader();
gltfLoader.setDRACOLoader(dracoLoader);

const texLoader = new THREE.TextureLoader();

export const GODOT_MODEL_SPECS = {
  moth:          { file: 'ember_moth',     scale: 1.05, yOff: 0.45, emTint: 0xff8c38, emInt: 2.2 },
  ember_moth:    { file: 'ember_moth',     scale: 1.25, yOff: 0.55, emTint: 0xff6b24, emInt: 2.8 },
  eel:           { file: 'shadow_eel',     scale: 1.05, yOff: 0.0,  emTint: 0x35d6e8, emInt: 1.6 },
  gloom_eel:     { file: 'gloom_eel',      scale: 1.05, yOff: 0.0,  emTint: 0x45d9e8, emInt: 1.6 },
  ray:           { file: 'gloom_ray',      scale: 1.15, yOff: 0.0,  emTint: 0x42a8cc, emInt: 1.4 },
  drifter:       { file: 'abyssal_maw',    scale: 0.92, yOff: 0.0,  emTint: 0xe64866, emInt: 1.5 },
  mossback:      { file: 'mossback',       scale: 1.12, yOff: 0.0,  emTint: 0x52c47a, emInt: 1.2 },
  skitter:       { file: 'skitter',        scale: 0.95, yOff: 0.0,  emTint: 0xff5a7a, emInt: 1.8 },
  angler:        { file: 'lantern_angler', scale: 1.05, yOff: 0.0,  emTint: 0x4ee8d0, emInt: 2.0 },
  kraken_head:   { file: 'kraken_head',    scale: 1.45, yOff: -1.8, emTint: 0xff4076, emInt: 2.4 },
  kraken_tentacle:{ file:'kraken_tentacle',scale: 2.25, yOff: -12.0,emTint: 0xd6336c, emInt: 1.8 },
};

const cache = new Map();
const mixers = new Set();

function loadTex(url, srgb) {
  return new Promise((resolve) => {
    texLoader.load(
      url,
      (t) => {
        t.flipY = false;
        t.colorSpace = srgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
        t.needsUpdate = true;
        resolve(t);
      },
      undefined,
      () => resolve(null)
    );
  });
}

export function loadGodotModel(key) {
  const spec = GODOT_MODEL_SPECS[key] || GODOT_MODEL_SPECS.drifter;
  if (cache.has(spec.file)) return cache.get(spec.file);

  const base = `./assets/godot/textures/${spec.file}`;
  const prom = Promise.all([
    new Promise((resolve) => {
      gltfLoader.load(
        `./assets/godot/models/${spec.file}.glb`,
        (gltf) => resolve(gltf),
        undefined,
        () => resolve(null)
      );
    }),
    loadTex(`${base}_albedo.png`, true),
    loadTex(`${base}_emission.png`, true),
    loadTex(`${base}_roughness.png`, false),
  ]).then(([gltf, albedo, emission, roughness]) => {
    if (!gltf) return null;
    gltf.scene.traverse((obj) => {
      if (obj.isMesh) {
        obj.castShadow = false;
        obj.receiveShadow = false;
        const m = obj.material;
        const std = new THREE.MeshStandardMaterial({
          map: (m && m.map) || albedo || null,
          emissiveMap: (m && m.emissiveMap) || emission || null,
          emissive: new THREE.Color(emission ? 0xffffff : spec.emTint),
          emissiveIntensity: emission ? spec.emInt : 0.45,
          roughnessMap: (m && m.roughnessMap) || roughness || null,
          roughness: 0.78,
          metalness: 0.08,
          side: THREE.DoubleSide,
        });
        obj.material = std;
      }
    });
    return { scene: gltf.scene, animations: gltf.animations || [], spec };
  });

  cache.set(spec.file, prom);
  return prom;
}

export function preloadAllGodotModels() {
  for (const k of ['kraken_head', 'kraken_tentacle', 'ember_moth', 'shadow_eel', 'gloom_ray', 'abyssal_maw', 'mossback', 'skitter']) {
    loadGodotModel(k);
  }
}

export function attachGodotModel(targetGroup, key, onReady) {
  const spec = GODOT_MODEL_SPECS[key] || GODOT_MODEL_SPECS.drifter;
  loadGodotModel(key).then((asset) => {
    if (!asset || targetGroup.userData.disposed) return;
    while (targetGroup.children.length) targetGroup.remove(targetGroup.children[0]);

    const clone = cloneSkinned(asset.scene);
    clone.scale.setScalar(spec.scale);
    clone.position.y = spec.yOff;
    targetGroup.add(clone);
    targetGroup.userData.godotModel = clone;
    targetGroup.userData.wL = null;
    targetGroup.userData.wR = null;
    targetGroup.userData.segs = null;

    if (asset.animations.length > 0) {
      const mixer = new THREE.AnimationMixer(clone);
      const idleClip = asset.animations.find((a) => /idle|swim|fly|loop/i.test(a.name)) || asset.animations[0];
      if (idleClip) {
        const act = mixer.clipAction(idleClip);
        act.play();
      }
      targetGroup.userData.mixer = mixer;
      targetGroup.userData.clips = asset.animations;
      mixers.add(mixer);
    }
    if (onReady) onReady(clone, targetGroup);
  });
}

export function updateGodotMixers(dt) {
  for (const mx of mixers) mx.update(dt);
}

export function disposeGodotObject(group) {
  if (!group) return;
  group.userData.disposed = true;
  if (group.userData.mixer) {
    mixers.delete(group.userData.mixer);
    group.userData.mixer.stopAllAction();
  }
}
