// ============================================================================
// Game State, Ocean & Island Physics, 3D Combat, Companions & Save/Load
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import {
  buildIslandScene, buildGalleonMesh, islandHeight,
  surfaceHeight, isOceanSafe, findHarborWater,
} from './world.js';
import { createCharacter3D } from './characters3d.js';
import { createPixelTileTex } from './materials.js';
import { getPropTexture } from './sprites.js';
import { getActiveQuest, SEAL_REGIONS, ENDINGS, STORY_ART } from './story.js';
import { createWatchState, stepWatch, toggleWatchView, collectNearestFlotsam } from './map2_watch.js';
import { getRealHours } from './env24h.js';
import { sfx } from './audio.js';

const { sin, cos, atan2, hypot, max, min, floor, random, PI } = Math;
const SAVE_KEY = 'tidebound_px_save_v2';
const SETTINGS_KEY = 'tidebound_px_settings_v2';

export const RECIPES = [
  { id: 'hut',    name: 'Timber Hut',     cost: { wood: 5, stone: 2 }, desc: 'Shelter that boosts camp warmth & healing.' },
  { id: 'tower',  name: 'Watchtower',     cost: { wood: 6, stone: 3 }, desc: 'Reveals distant ships & guards the cove.' },
  { id: 'tonic',  name: 'Maren Tonic',    cost: { food: 2 },           desc: 'Restores +45 HP & +30 Warmth immediately.' },
  { id: 'sword',  name: 'Tempered Blade', cost: { wood: 3, stone: 4 }, desc: '+1 Melee Sword Damage.' },
  { id: 'hull',   name: 'Repair Galleon', cost: { wood: 5, gold: 15 }, desc: 'Restores +40 Ship Hull.' },
  { id: 'cannon', name: 'Heavy Cannons',  cost: { wood: 6, gold: 30 }, desc: '+1 Naval Broadside Damage.' },
];

export function createGame(scene, ui) {
  const defaultSettings = { pixelWidth: 360, liveClock: true, difficulty: 'normal', camSens: 1.0, sfx: true, touchpadMode: false, viewMode: '3d' };
  let loadedSettings = {};
  try { loadedSettings = JSON.parse(localStorage.getItem(SETTINGS_KEY) || '{}') || {}; } catch {}

  let shoalWarnCd = 0;

  const g = {
    started: false,
    paused: false,
    activeLevel: 1,
    settings: Object.assign({}, defaultSettings, loadedSettings),
    hours: getRealHours(),
    day: 1,
    stage: 0,
    seals: 0,
    islandNum: 1,
    regionIdx: 0,
    mode: 'land',
    pathChoice: '',
    hp: 100, hunger: 90, warmth: 92,
    swordDmg: 1,
    res: { wood: 0, stone: 0, food: 0, gold: 0 },
    structs: [],
    companions: [],
    enemies: [],
    enemyShips: [],
    cannonballs: [],
    fxList: [],
    particles: [],
    popups: [],
    shipOwned: false,
    ship: { x: 24, z: 34, yaw: -2.4, hp: 100, maxHp: 100, dmg: 1, cd: 0, mesh: null },
    player: { x: -2, y: 0, z: 14, yaw: 0, swing: 0, animT: 0, entity: null },
    world: null,
    watch: createWatchState(1),
    fireLight: new THREE.PointLight(0xff8c3b, 0, 18, 1.5),
    dynGroup: new THREE.Group(),
    camYaw: -0.08,
    camPit: 0.30,
    camDist: 12.5,
    introT: 0,
    introDone: false,

    saveSettings() {
      try { localStorage.setItem(SETTINGS_KEY, JSON.stringify(this.settings)); } catch {}
    },
    hasSave() { try { return !!localStorage.getItem(SAVE_KEY); } catch { return false; } },
    save() {
      try {
        localStorage.setItem(SAVE_KEY, JSON.stringify({
          activeLevel: this.activeLevel, day: this.day, hours: this.hours, stage: this.stage, seals: this.seals,
          islandNum: this.islandNum, regionIdx: this.regionIdx, mode: this.mode, pathChoice: this.pathChoice,
          hp: this.hp, hunger: this.hunger, warmth: this.warmth, swordDmg: this.swordDmg,
          res: this.res, shipOwned: this.shipOwned, shipDmg: this.ship.dmg,
          shipX: this.ship.x, shipZ: this.ship.z, shipYaw: this.ship.yaw,
          compKeys: this.companions.map((c) => c.key),
        }));
      } catch {}
    },
    load() {
      try {
        const raw = localStorage.getItem(SAVE_KEY);
        if (!raw) return false;
        const d = JSON.parse(raw);
        this.activeLevel = d.activeLevel === 3 ? 3 : d.activeLevel === 2 ? 2 : 1;
        if (this.activeLevel >= 2) this.watch = createWatchState(this.activeLevel === 3 ? 3 : 1);
        this.day = d.day || 1;
        if (!this.settings.liveClock && typeof d.hours === 'number') this.hours = d.hours;
        this.stage = d.stage || 0; this.seals = d.seals || 0;
        this.islandNum = d.islandNum || 1; this.regionIdx = d.regionIdx || 0;
        this.mode = d.mode === 'sea' ? 'sea' : 'land';
        this.pathChoice = d.pathChoice || '';
        this.hp = d.hp ?? 100; this.hunger = d.hunger ?? 90; this.warmth = d.warmth ?? 92;
        this.swordDmg = d.swordDmg || 1; this.res = Object.assign({ wood: 0, stone: 0, food: 0, gold: 0 }, d.res);
        this.shipOwned = !!d.shipOwned || this.stage >= 10; this.ship.dmg = d.shipDmg || 1;
        const hw = findHarborWater(this.islandNum === 1 ? 1 : this.islandNum * 17 + 3);
        this.ship.x = typeof d.shipX === 'number' ? d.shipX : hw.x;
        this.ship.z = typeof d.shipZ === 'number' ? d.shipZ : hw.z;
        this.ship.yaw = typeof d.shipYaw === 'number' ? d.shipYaw : -2.4;
        this.companions = []; this.enemies = []; this.enemyShips = []; this.structs = [];
        this.initWorld(this.islandNum === 1 ? 1 : this.islandNum * 17 + 3, this.regionIdx);
        if (this.stage >= 2 && this.regionIdx === 0) this.buildStruct('fire', 0, 7);
        if (this.stage >= 3 && this.regionIdx === 0) this.buildStruct('brazier', 0, -15.6);
        if (this.stage >= 7 && this.regionIdx === 0) { this.buildStruct('hut', -4.2, 5.5); this.buildStruct('tower', 5.8, 9.0); }
        if (this.stage >= 9 && this.regionIdx === 0) this.buildStruct('beacon', 16.0, 22.0);
        const names = { lyra: 'Lyra', kael: 'Kael', maren: 'Maren', toma: 'Toma' };
        (d.compKeys || []).forEach((k) => this.recruitCompanion(k, names[k] || k, { x: this.player.x, z: this.player.z }));
        if (this.stage === 3) this.spawnNightMonsters();
        if (this.stage === 9) this.spawnCaptainVaneRaid();
        if (this.mode === 'sea') this.spawnRivalShip();
        return true;
      } catch { return false; }
    },
    resetSave() { try { localStorage.removeItem(SAVE_KEY); } catch {} },

    addPopup(text, x, y, z, color = '#fde68a') {
      this.popups.push({ text, x, y: y + 2.1, z, color, life: 1.15 });
    },

    spawnFX(kind, x, y, z, vx = 0, vz = 0, life = 0.25, scale = 1.4) {
      const mat = new THREE.MeshBasicMaterial({ map: getPropTexture(kind), transparent: true, alphaTest: 0.4, side: THREE.DoubleSide });
      const mesh = new THREE.Mesh(new THREE.PlaneGeometry(scale, scale), mat);
      mesh.position.set(x, y + 0.9, z);
      this.dynGroup.add(mesh);
      this.fxList.push({ mesh, vx, vz, life });
    },

    spawnAmbientPixel(x, y, z, color, vy = 0.8, life = 1.4) {
      if (this.particles.length > 52) return;
      const mat = new THREE.MeshBasicMaterial({ color, side: THREE.DoubleSide });
      const mesh = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.18, 0.18), mat);
      mesh.position.set(x, y, z);
      this.dynGroup.add(mesh);
      this.particles.push({ mesh, vx: (random() - 0.5) * 0.6, vy, vz: (random() - 0.5) * 0.6, life });
    },

    initWorld(seed = 1, regionIdx = 0) {
      this.worldSeed = seed;
      if (this.world) this.world.dispose();
      this.dynGroup.clear();
      this.fxList = [];
      this.particles = [];
      this.world = buildIslandScene(scene, seed, regionIdx);
      scene.add(this.dynGroup);
      scene.add(this.fireLight);

      if (!this.player.entity) this.player.entity = createCharacter3D('rowan');
      this.dynGroup.add(this.player.entity.group);
      this.player.y = max(0.1, surfaceHeight(this.player.x, this.player.z, seed));
      this.player.entity.group.position.set(this.player.x, this.player.y, this.player.z);

      if (this.shipOwned) {
        if (!this.ship.mesh) this.ship.mesh = buildGalleonMesh(false);
        const hw = findHarborWater(seed);
        if (!isOceanSafe(this.ship.x, this.ship.z, seed, 3.6)) {
          this.ship.x = hw.x; this.ship.z = hw.z;
        }
        this.dynGroup.add(this.ship.mesh);
        this.ship.mesh.position.set(this.ship.x, -0.2, this.ship.z);
        this.ship.mesh.rotation.y = this.ship.yaw;
      }
      this.companions.forEach((c, i) => {
        c.x = this.player.x + cos(i * 1.9) * 2.0;
        c.z = this.player.z + sin(i * 1.9) * 2.0;
        c.y = max(0.1, surfaceHeight(c.x, c.z, seed));
        this.dynGroup.add(c.entity.group);
      });
    },

    enterLevel(lvl = 2) {
      if (lvl === 1) {
        this.activeLevel = 1;
        this.mode = 'land';
        this.popups = [];
        this.save();
        this.notify(`Level I · ${this.world?.reg?.name || 'Oakhaven Sanctuary'}`);
        return;
      }
      const isBoss = lvl === 3;
      this.activeLevel = isBoss ? 3 : 2;
      this.watch = createWatchState(isBoss ? 3 : 1);
      this.watch.touchpadMode = !!this.settings.touchpadMode;
      this.popups = [];
      this.save();
      this.showCutscene(
        isBoss ? 'LEVEL III // THE RELIQUARY LEVIATHAN' : 'LEVEL II // THE DROWNED WATCH',
        isBoss ? STORY_ART.heart : STORY_ART.beacon,
        isBoss
          ? 'The Reliquary Leviathan rises around Kael’s Sunfire Beacon! Hold Left Mouse to ignite Sunfire Burn across all 4 pulsing tentacles—press [Space] to swing down into Underwater Trench View!'
          : 'Beyond the Fourth Tide-Seal stands Kael’s Sunfire Lighthouse. Hold Left Mouse to ignite Sunfire Burn against Reef Drifters & Abyssal Horrors, press [Space] to dive underwater, and break Flotsam Casks for upgrades!'
      );
    },

    notify(msg) { ui.toast(msg); },
    showCutscene(title, art, text) { this.save(); this.paused = true; ui.showCutscene(title, art, text); },
    openDialogue(atlasKey, name, role, text, choices) {
      this.paused = true;
      ui.showDialogue(atlasKey, name, role, text, choices);
    },
    openEndingChoice() {
      this.paused = true;
      ui.showEndings(ENDINGS, (end) => {
        this.stage = 13;
        this.save();
        this.showCutscene(end.title, end.art, end.text);
        ui.onAfterCutscene = () => this.enterLevel(2);
      });
    },

    nearestNodePos(kinds) {
      let best = null, bd = 999;
      for (const nd of this.world.nodes) {
        if (!nd.alive || !kinds.includes(nd.kind)) continue;
        const d = hypot(nd.x - this.player.x, nd.z - this.player.z);
        if (d < bd) { bd = d; best = nd; }
      }
      return best;
    },

    getContextPrompt() {
      if (this.mode !== 'land' || this.paused) return null;
      let best = null, bd = 3.8;
      for (const nd of this.world.nodes) {
        if (!nd.alive) continue;
        const d = hypot(nd.x - this.player.x, nd.z - this.player.z);
        if (d < bd) { bd = d; best = nd; }
      }
      if (best) {
        return best.kind === 'stone' ? '[E] Mine Stone Boulder'
          : best.kind === 'tree' ? '[E] Chop Tree for Wood'
          : best.kind === 'wood' ? '[E] Collect Driftwood'
          : '[E] Pick Wild Berries';
      }
      for (const c of this.companions) {
        if (hypot(c.x - this.player.x, c.z - this.player.z) < 3.4) return `[E] Talk to ${c.name}`;
      }
      const fire = this.structs.find((s) => (s.kind === 'fire' || s.kind === 'brazier') && hypot(s.x - this.player.x, s.z - this.player.z) < 3.4);
      if (fire && this.res.food > 0 && (this.hp < 95 || this.hunger < 90)) return '[E] Cook Berry at Fire (+28 HP)';
      return null;
    },

    buildStruct(kind, x, z) {
      const y = max(0.1, surfaceHeight(x, z, this.worldSeed || 1));
      const grp = new THREE.Group();
      grp.position.set(x, y, z);
      const wood = new THREE.MeshStandardMaterial({ map: createPixelTileTex('wood', 1, 1), color: 0x8a5a36, roughness: 0.9 });
      const stone = new THREE.MeshStandardMaterial({ map: createPixelTileTex('stone', 1, 1), color: 0x8f989c, roughness: 0.9 });
      let animSprite = null;
      if (kind === 'fire' || kind === 'brazier' || kind === 'beacon') {
        const sc = kind === 'beacon' ? 2.6 : kind === 'brazier' ? 2.0 : 1.5;
        const fMat = new THREE.MeshBasicMaterial({ map: getPropTexture(kind === 'beacon' ? 'fire_beacon_0' : 'fire_0'), alphaTest: 0.45, side: THREE.DoubleSide });
        animSprite = new THREE.Mesh(new THREE.PlaneGeometry(sc, sc * 1.15), fMat);
        animSprite.position.y = sc * 0.52;
        grp.add(animSprite);
        this.fireLight.position.set(x, y + 1.5, z);
        this.fireLight.intensity = 4.5;
      } else if (kind === 'hut') {
        const base = new THREE.Mesh(new THREE.BoxGeometry(3.2, 2.0, 2.8), wood); base.position.y = 1.0; base.castShadow = true; grp.add(base);
        const roof = new THREE.Mesh(new THREE.ConeGeometry(2.6, 1.5, 4), new THREE.MeshStandardMaterial({ map: createPixelTileTex('wood', 2, 2), color: 0xb57c4a }));
        roof.position.y = 2.75; roof.rotation.y = PI / 4; roof.castShadow = true; grp.add(roof);
      } else if (kind === 'tower') {
        const post = new THREE.Mesh(new THREE.BoxGeometry(0.9, 5.2, 0.9), wood); post.position.y = 2.6; post.castShadow = true; grp.add(post);
        const top = new THREE.Mesh(new THREE.BoxGeometry(1.9, 1.0, 1.9), stone); top.position.y = 5.4; grp.add(top);
      }
      this.dynGroup.add(grp);
      this.structs.push({ kind, x, y, z, grp, animSprite, radius: (kind === 'hut' ? 2.0 : kind === 'tower' ? 0.8 : 0) });
    },

    recruitCompanion(atlasKey, name, pos) {
      if (this.companions.some((c) => c.key === atlasKey)) return;
      const ent = createCharacter3D(atlasKey);
      const y = max(0.1, surfaceHeight(pos.x, pos.z, this.worldSeed || 1));
      ent.group.position.set(pos.x, y, pos.z);
      this.dynGroup.add(ent.group);
      this.companions.push({ key: atlasKey, name, x: pos.x, y, z: pos.z, yaw: 0, entity: ent, animT: 0, cd: 0 });
    },

    spawnEnemy(atlasKey, x, z, hp, dmg) {
      const ent = createCharacter3D(atlasKey);
      const y = max(0.1, surfaceHeight(x, z, this.worldSeed || 1));
      ent.group.position.set(x, y, z);
      this.dynGroup.add(ent.group);
      this.enemies.push({ key: atlasKey, x, y, z, yaw: 0, hp, maxHp: hp, dmg, entity: ent, animT: 0, cd: 1.0 });
    },

    spawnNightMonsters() {
      this.spawnEnemy('crab', 4.5, 11, 2, 5);
      this.spawnEnemy('lurker', -5.5, 9, 2, 6);
    },

    spawnCaptainVaneRaid() {
      const hw = findHarborWater(this.worldSeed || 1);
      if (!this.ship.mesh) {
        this.ship.mesh = buildGalleonMesh(true);
        this.dynGroup.add(this.ship.mesh);
      }
      // Always moor Vane's ship in deep cove water, never on sand
      this.ship.x = hw.x; this.ship.z = hw.z; this.ship.yaw = 0.65;
      this.ship.mesh.position.set(hw.x, -0.2, hw.z);
      this.ship.mesh.rotation.y = this.ship.yaw;
      this.spawnEnemy('pirate', 13, 18, 3, 7);
      this.spawnEnemy('pirate', 15, 16, 3, 7);
      this.spawnEnemy('vane', 4, -4, 7, 10);
    },

    boardShip() {
      const seed = this.worldSeed || 1;
      this.shipOwned = true;
      this.mode = 'sea';
      if (this.ship.mesh) this.dynGroup.remove(this.ship.mesh);
      this.ship.mesh = buildGalleonMesh(false);
      this.dynGroup.add(this.ship.mesh);
      const hw = findHarborWater(seed);
      this.ship.x = hw.x; this.ship.z = hw.z;
      // Face ship outward away from the island coast!
      this.ship.yaw = atan2(-hw.x, -hw.z) + PI;
      this.ship.mesh.position.set(this.ship.x, -0.2, this.ship.z);
      this.ship.mesh.rotation.y = this.ship.yaw;
      if (this.enemyShips.length === 0) this.spawnRivalShip();
      this.save();
    },

    spawnRivalShip() {
      const seed = this.worldSeed || 1;
      for (let attempt = 0; attempt < 16; attempt++) {
        const a = random() * PI * 2;
        const d = 52 + random() * 24;
        const sx = cos(a) * d, sz = sin(a) * d;
        if (isOceanSafe(sx, sz, seed, 4.0) && hypot(sx - this.ship.x, sz - this.ship.z) > 25) {
          const mesh = buildGalleonMesh(true);
          mesh.position.set(sx, -0.2, sz);
          this.dynGroup.add(mesh);
          this.enemyShips.push({ x: sx, z: sz, yaw: a + PI * 0.5, hp: 4 + this.seals, cd: 2.2, mesh });
          return;
        }
      }
    },

    travelToIsland(regionIdx, sealBoss = 1) {
      this.islandNum++;
      this.regionIdx = regionIdx;
      this.mode = 'land';
      this.enemies = []; this.enemyShips = []; this.structs = [];
      this.player.x = 0; this.player.z = 13;
      const seed = regionIdx === 0 ? 1 : this.islandNum * 17 + 3;
      this.initWorld(seed, regionIdx);
      this.buildStruct('fire', 0, 7);
      if (sealBoss && this.stage === 11 && this.seals < 4) {
        const reg = SEAL_REGIONS[this.seals];
        this.spawnEnemy('pirate', -3, -6, 3, 8);
        this.spawnEnemy('pirate', 3, -6, 3, 8);
        this.spawnEnemy('vane', 0, -10, 6 + this.seals * 2, 10);
        this.notify(`Landed at ${reg.region}! Defeat ${reg.boss} and claim the ${reg.seal}.`);
      } else if (this.stage >= 13) {
        this.spawnEnemy('pirate', -4, -4, 4, 8);
        this.spawnEnemy('crab', 5, -5, 3, 7);
        this.notify(`Anchored at Island #${this.islandNum}: ${this.world.reg.name}!`);
      }
      this.save();
    },

    interact() {
      if (this.paused) return;
      if (this.activeLevel >= 2) { collectNearestFlotsam(this); return; }
      const q = getActiveQuest(this);
      if (q && q.onInteract && q.interactLabel) {
        const d = hypot(q.target.x - this.player.x, q.target.z - this.player.z);
        if (d <= (q.interactRadius || 4.0)) {
          q.onInteract();
          this.save();
          return;
        }
      }
      if (this.mode === 'land') {
        let best = null, bd = 3.8;
        for (const nd of this.world.nodes) {
          if (!nd.alive) continue;
          const d = hypot(nd.x - this.player.x, nd.z - this.player.z);
          if (d < bd) { bd = d; best = nd; }
        }
        if (best) {
          this.player.swing = 1.0;
          best.hp--;
          if (sfx && this.settings.sfx) sfx.chop();
          this.spawnFX('slash', best.x, best.y, best.z, 0, 0, 0.2, 1.3);
          if (best.hp <= 0) {
            best.alive = false;
            best.respawnT = 32;
            best.group.visible = false;
            if (best.kind === 'tree' || best.kind === 'wood') {
              const amt = this.companions.some((c) => c.key === 'kael') ? 3 : 2;
              this.res.wood += amt;
              this.addPopup(`+${amt} WOOD`, best.x, best.y, best.z, '#e9c46a');
            } else if (best.kind === 'stone') {
              this.res.stone += 2;
              this.addPopup('+2 STONE', best.x, best.y, best.z, '#cbd5e1');
            } else if (best.kind === 'berry') {
              this.res.food += 2;
              this.addPopup('+2 BERRIES', best.x, best.y, best.z, '#ff6b6b');
            }
            if (this.stage === 0 && this.res.wood >= 3 && this.res.food >= 2) {
              this.stage = 1;
              if (sfx && this.settings.sfx) sfx.quest();
              this.notify('Supplies gathered! Follow the Golden Beacon to the Ancient Stone Ring.');
            }
            this.save();
          }
          return;
        }

        for (const c of this.companions) {
          if (hypot(c.x - this.player.x, c.z - this.player.z) < 3.4) {
            const lines = {
              lyra: 'Tidekeeper carvings link all four Tide-Seals to Oakhaven Sanctuary. Open Menu [ESC] to review your Story Journal & Tide-Seal Chart!',
              kael: 'I harvest extra timber from every tree felled. Open [C] Craft & Bag to raise Timber Huts and upgrade The Black Gull!',
              maren: 'Drink this wild herbal infusion! (+20 HP, +20 Warmth). Stay near campfires when Night Creatures emerge.',
              toma: 'Keep an eye on the Top Compass Star and Minimap! Once you capture The Black Gull, press [R] at the Pier to set sail.',
            };
            if (c.key === 'maren') { this.hp = min(100, this.hp + 20); this.warmth = min(100, this.warmth + 20); }
            this.openDialogue(c.key, c.name, 'Castaway Crew', lines[c.key] || 'Stay close to the campfire at night!', [
              { label: 'Got it—let\'s keep moving!', fn: () => {} },
            ]);
            return;
          }
        }

        const fire = this.structs.find((s) => (s.kind === 'fire' || s.kind === 'brazier') && hypot(s.x - this.player.x, s.z - this.player.z) < 3.4);
        if (fire && this.res.food > 0 && (this.hp < 95 || this.hunger < 90)) {
          this.res.food--;
          this.hp = min(100, this.hp + 28);
          this.hunger = min(100, this.hunger + 40);
          this.warmth = min(100, this.warmth + 30);
          this.addPopup('+28 HP COOKED!', this.player.x, this.player.y, this.player.z, '#52b788');
          if (sfx && this.settings.sfx) sfx.talk();
          this.save();
        }
      }
    },

    attack() {
      if (this.paused) return;
      if (this.activeLevel >= 2) { toggleWatchView(this); return; }
      if (this.mode === 'land') {
        this.player.swing = 1.0;
        if (sfx && this.settings.sfx) sfx.hit();
        const fxX = this.player.x + sin(this.player.yaw) * 1.4;
        const fxZ = this.player.z - cos(this.player.yaw) * 1.4;
        this.spawnFX('slash', fxX, this.player.y, fxZ, 0, 0, 0.22, 1.8);

        for (let i = this.enemies.length - 1; i >= 0; i--) {
          const e = this.enemies[i];
          const d = hypot(e.x - this.player.x, e.z - this.player.z);
          if (d < 3.8) {
            e.hp -= this.swordDmg;
            e.entity.flash();
            e.entity.setHP(e.hp, e.maxHp);
            const nx = (e.x - this.player.x) / (d || 1), nz = (e.z - this.player.z) / (d || 1);
            const pushX = e.x + nx * 1.2, pushZ = e.z + nz * 1.2;
            if (islandHeight(pushX, pushZ, this.worldSeed || 1) > -0.3) { e.x = pushX; e.z = pushZ; }
            this.addPopup(`-${this.swordDmg}`, e.x, e.y, e.z, '#ff4d6d');
            if (e.hp <= 0) {
              this.dynGroup.remove(e.entity.group);
              this.enemies.splice(i, 1);
              this.res.gold += 10;
              this.addPopup('+10 GOLD', e.x, e.y, e.z, '#f4b942');
              this.notify(`Defeated ${e.key.toUpperCase()}! (+10 Gold)`);
              this.save();
            }
          }
        }
      } else if (this.ship.cd <= 0) {
        this.ship.cd = 0.6;
        if (sfx && this.settings.sfx) sfx.cannon();
        const rx = cos(this.ship.yaw), rz = sin(this.ship.yaw);
        for (const side of [-1, 1]) {
          const ball = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.5, 0.5), new THREE.MeshBasicMaterial({ color: 0xffb703 }));
          ball.position.set(this.ship.x + rx * side * 1.6, 1.5, this.ship.z + rz * side * 1.6);
          this.dynGroup.add(ball);
          this.cannonballs.push({ mesh: ball, vx: rx * side * 28, vy: 2.0, vz: rz * side * 28, fromPlayer: true, life: 2.2 });
        }
      }
    },

    toggleSail() {
      if (this.activeLevel >= 2) { toggleWatchView(this); return; }
      if (!this.shipOwned) return;
      if (this.mode === 'land') {
        this.boardShip();
      } else {
        if (this.stage === 11 && this.seals < 4) this.travelToIsland(SEAL_REGIONS[this.seals].regionIdx, 1);
        else this.travelToIsland((this.islandNum % 4) + 1, 0);
      }
    },

    craft(id) {
      const r = RECIPES.find((x) => x.id === id);
      if (!r) return false;
      for (const [k, v] of Object.entries(r.cost)) if ((this.res[k] || 0) < v) return false;
      for (const [k, v] of Object.entries(r.cost)) this.res[k] -= v;
      if (id === 'tonic') { this.hp = min(100, this.hp + 45); this.warmth = min(100, this.warmth + 30); this.addPopup('+45 HP', this.player.x, this.player.y, this.player.z, '#52b788'); }
      else if (id === 'sword') this.swordDmg++;
      else if (id === 'hull') this.ship.hp = min(this.ship.maxHp, this.ship.hp + 40);
      else if (id === 'cannon') this.ship.dmg++;
      else this.buildStruct(id, this.player.x + sin(this.player.yaw) * 2.5, this.player.z - cos(this.player.yaw) * 2.5);
      if (sfx && this.settings.sfx) sfx.quest();
      this.save();
      return true;
    },

    eat() {
      if (this.res.food <= 0) { this.notify('No Berries/Food! Gather berry bushes [E].'); return false; }
      this.res.food--;
      this.hunger = min(100, this.hunger + 35);
      this.hp = min(100, this.hp + 15);
      this.addPopup('+15 HP', this.player.x, this.player.y, this.player.z, '#52b788');
      if (sfx && this.settings.sfx) sfx.talk();
      return true;
    },

    restWatch() {
      this.settings.liveClock = false;
      this.saveSettings();
      const prev = this.hours;
      this.hours = (this.hours + 4) % 24;
      if (this.hours < prev) this.day++;
      this.warmth = min(100, this.warmth + 25);
      this.hp = min(100, this.hp + 15);
      this.notify(`Rested 4 hours · Day ${this.day}`);
    },

    step(dt, keys, camYaw, aimNormX = null, aimNormY = null, burnHeld = false) {
      if (this.settings.liveClock) this.hours = getRealHours();
      else {
        const p = this.hours;
        this.hours = (this.hours + dt * 0.25) % 24;
        if (this.hours < p) this.day++;
      }

      if (this.activeLevel >= 2) {
        if (this.started && !this.paused) {
          this.watch.touchpadMode = !!this.settings.touchpadMode;
          stepWatch(dt, this, keys, aimNormX, aimNormY, burnHeld);
        }
        for (let i = this.popups.length - 1; i >= 0; i--) {
          this.popups[i].life -= dt; this.popups[i].y += dt * 1.4;
          if (this.popups[i].life <= 0) this.popups.splice(i, 1);
        }
        return;
      }

      const seed = this.worldSeed || 1;
      const nowSec = performance.now() * 0.001;
      if (this.world && this.world.updateBillboards) this.world.updateBillboards(camYaw, nowSec);
      if (shoalWarnCd > 0) shoalWarnCd -= dt;

      if (random() < dt * 7) this.spawnAmbientPixel(10.5 + (random() - 0.5) * 3, 0.8 + random() * 0.8, -11.8 + (random() - 0.5) * 2, 0xcaf0f8, 1.1, 0.8);
      if ((this.hours >= 18 || this.hours < 6) && random() < dt * 5) {
        this.spawnAmbientPixel((random() - 0.5) * 28, 1.4 + random() * 2, (random() - 0.5) * 28, 0xd8f36b, 0.2, 1.6);
      }

      const fireFrame = floor(nowSec * 7) % 4;
      for (const st of this.structs) {
        if (st.animSprite) {
          st.animSprite.rotation.y = camYaw;
          st.animSprite.material.map = getPropTexture((st.kind === 'beacon' ? 'fire_beacon_' : 'fire_') + fireFrame);
          if (random() < dt * 8) this.spawnAmbientPixel(st.x, st.y + 0.8, st.z, st.kind === 'beacon' ? 0x48cae4 : 0xff9f1c, 1.6, 0.9);
        }
      }

      for (let i = this.particles.length - 1; i >= 0; i--) {
        const p = this.particles[i];
        p.life -= dt;
        p.mesh.position.x += p.vx * dt; p.mesh.position.y += p.vy * dt; p.mesh.position.z += p.vz * dt;
        if (p.life <= 0) { this.dynGroup.remove(p.mesh); this.particles.splice(i, 1); }
      }

      if (!this.started || this.paused) return;

      for (let i = this.fxList.length - 1; i >= 0; i--) {
        const f = this.fxList[i];
        f.life -= dt;
        f.mesh.position.x += f.vx * dt; f.mesh.position.z += f.vz * dt;
        f.mesh.rotation.y = camYaw;
        if (f.life <= 0) { this.dynGroup.remove(f.mesh); this.fxList.splice(i, 1); }
      }
      for (let i = this.popups.length - 1; i >= 0; i--) {
        this.popups[i].life -= dt; this.popups[i].y += dt * 1.4;
        if (this.popups[i].life <= 0) this.popups.splice(i, 1);
      }

      if (this.world) {
        for (const nd of this.world.nodes) {
          if (!nd.alive) { nd.respawnT -= dt; if (nd.respawnT <= 0) { nd.alive = true; nd.hp = nd.maxHp; nd.group.visible = true; } }
        }
      }

      const diffMult = this.settings.difficulty === 'story' ? 0.5 : this.settings.difficulty === 'hard' ? 1.45 : 1.0;
      this.hunger = max(0, this.hunger - dt * 0.14 * diffMult);
      const nearFire = this.structs.some((s) => (s.kind === 'fire' || s.kind === 'brazier' || s.kind === 'beacon' || s.kind === 'hut') && hypot(s.x - this.player.x, s.z - this.player.z) < 7);
      this.warmth = nearFire ? min(100, this.warmth + dt * 6) : max(10, this.warmth - dt * 0.35 * diffMult);
      if (nearFire && this.hp < 100 && this.hunger > 0) this.hp = min(100, this.hp + dt * 2.2);
      if (this.mode === 'land' && (this.hunger <= 0 || this.warmth <= 12)) {
        this.hp -= dt * 1.4 * diffMult;
        if (this.hp <= 0) {
          this.hp = 70; this.hunger = 75; this.warmth = 80; this.day++;
          this.player.x = 0; this.player.z = 8.5;
          this.notify('Exhausted from hunger/cold — recovered at the Sanctuary Stone Ring!');
        }
      }

      const mf = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0);
      const mr = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
      if (this.player.swing > 0) this.player.swing = max(0, this.player.swing - dt * 3.5);
      if (this.ship.cd > 0) this.ship.cd = max(0, this.ship.cd - dt);

      if (this.mode === 'land') {
        let dx = -sin(camYaw) * mf + cos(camYaw) * mr;
        let dz = -cos(camYaw) * mf - sin(camYaw) * mr;
        const mag = hypot(dx, dz);
        const sprinting = keys.ShiftLeft || keys.ShiftRight;
        const sp = sprinting ? 10.5 : 6.8;
        if (mag > 0.01) {
          dx /= mag; dz /= mag;
          let nx = max(-34, min(34, this.player.x + dx * sp * dt));
          let nz = max(-34, min(34, this.player.z + dz * sp * dt));
          // Obstacle collision against crafted huts/towers
          for (const st of this.structs) {
            if (st.radius > 0) {
              const dSt = hypot(nx - st.x, nz - st.z);
              if (dSt < st.radius && dSt > 0.001) {
                nx = st.x + ((nx - st.x) / dSt) * st.radius;
                nz = st.z + ((nz - st.z) / dSt) * st.radius;
              }
            }
          }
          if (surfaceHeight(nx, nz, seed) > -0.35) { this.player.x = nx; this.player.z = nz; }
          this.player.yaw = atan2(dx, -dz);
          this.player.animT += dt * 9;
          if (sprinting && random() < dt * 10) this.spawnAmbientPixel(this.player.x, this.player.y + 0.15, this.player.z, 0xd4b475, 0.4, 0.4);
        } else {
          this.player.animT += dt * 3;
        }
        this.player.y = max(0, surfaceHeight(this.player.x, this.player.z, seed));
        this.player.entity.group.position.set(this.player.x, this.player.y, this.player.z);
        const pRow = this.player.swing > 0 ? 3 : mag > 0.01 ? 1 : 0;
        this.player.entity.setState(pRow, this.player.animT, camYaw, this.player.yaw, dt);

        this.companions.forEach((c, idx) => {
          let tx = this.player.x + cos(idx * 2.1) * 2.6, tz = this.player.z + sin(idx * 2.1) * 2.6;
          if (this.enemies.length) { tx = this.enemies[0].x; tz = this.enemies[0].z; }
          const d = hypot(tx - c.x, tz - c.z);
          const atkRange = c.key === 'lyra' ? 8.5 : 3.0;
          if (d > (this.enemies.length ? atkRange * 0.85 : 2.0)) {
            c.x += ((tx - c.x) / d) * 4.6 * dt; c.z += ((tz - c.z) / d) * 4.6 * dt;
            c.yaw = atan2(tx - c.x, -(tz - c.z)); c.animT += dt * 8;
          } else c.animT += dt * 3;

          if (this.enemies.length && d <= atkRange) {
            c.cd -= dt;
            if (c.cd <= 0) {
              c.cd = 1.15;
              const tgt = this.enemies[0];
              if (c.key === 'lyra') this.spawnFX('arrow', c.x, c.y, c.z, (tgt.x - c.x) * 4, (tgt.z - c.z) * 4, 0.25, 1.0);
              tgt.hp--; tgt.entity.flash(); tgt.entity.setHP(tgt.hp, tgt.maxHp);
              if (tgt.hp <= 0) {
                this.dynGroup.remove(tgt.entity.group); this.enemies.shift(); this.res.gold += 10;
                this.addPopup('+10 GOLD', tgt.x, tgt.y, tgt.z, '#f4b942');
              }
            }
          }
          c.y = max(0, surfaceHeight(c.x, c.z, seed));
          c.entity.group.position.set(c.x, c.y, c.z);
          c.entity.setState(this.enemies.length && d <= atkRange ? 3 : d > 2.0 ? 1 : 0, c.animT, camYaw, c.yaw, dt);
        });

        for (const e of this.enemies) {
          const d = hypot(this.player.x - e.x, this.player.z - e.z);
          if (d > 1.8) {
            e.x += ((this.player.x - e.x) / d) * 3.4 * dt; e.z += ((this.player.z - e.z) / d) * 3.4 * dt;
            e.yaw = atan2(this.player.x - e.x, -(this.player.z - e.z)); e.animT += dt * 8;
          } else {
            e.cd -= dt;
            if (e.cd <= 0) {
              e.cd = 1.4;
              const hurt = max(1, Math.round(e.dmg * diffMult));
              this.hp -= hurt;
              this.player.entity.flash();
              this.addPopup(`-${hurt}`, this.player.x, this.player.y, this.player.z, '#ff4d6d');
              if (sfx && this.settings.sfx) sfx.hit();
              if (this.hp <= 0) {
                this.hp = 70; this.day++;
                this.player.x = 0; this.player.z = 8.5;
                this.notify('Fainted in combat — rescued back to the Sanctuary Stone Ring!');
              }
            }
          }
          e.y = max(0, surfaceHeight(e.x, e.z, seed));
          e.entity.group.position.set(e.x, e.y, e.z);
          e.entity.setState(d <= 1.8 ? 3 : 1, e.animT, camYaw, e.yaw, dt);
        }

        if (this.stage === 3 && this.enemies.length === 0) {
          this.stage = 4;
          if (sfx && this.settings.sfx) sfx.quest();
          this.showCutscene('DAWN AFTER THE STORM', STORY_ART.ruins,
            'Sunlight breaks over the sanctuary. Near the waterfall lagoon, fresh footprints cross the wet sand. Someone else survived.');
        }
        if (this.stage === 9 && this.enemies.length === 0) {
          this.stage = 10;
          if (sfx && this.settings.sfx) sfx.quest();
          this.showCutscene('CAPTAIN VANE DEFEATED', STORY_ART.cove,
            'Captain Vane drops his cutlass: "You think those Tide-Seals are treasure? They\'re the only things keeping the deep asleep!" His black galleon, The Black Gull, is yours. Head to the Pier to hoist your flag!');
        }
      } else {
        // Sailing mode with full Coastline & Perimeter Collision!
        this.ship.yaw -= mr * 1.45 * dt;
        const speed = (0.35 + max(0, mf) * 0.9) * 14;
        const dx = -sin(this.ship.yaw) * speed * dt;
        const dz = -cos(this.ship.yaw) * speed * dt;
        const nx = this.ship.x + dx, nz = this.ship.z + dz;

        if (isOceanSafe(nx, nz, seed, 3.8)) {
          this.ship.x = nx; this.ship.z = nz;
        } else if (isOceanSafe(nx, this.ship.z, seed, 3.8)) {
          this.ship.x = nx;
        } else if (isOceanSafe(this.ship.x, nz, seed, 3.8)) {
          this.ship.z = nz;
        } else {
          // Push radially outward from rocky shoals + wake splash
          const r = hypot(this.ship.x, this.ship.z) || 1;
          this.ship.x += (this.ship.x / r) * 5.0 * dt;
          this.ship.z += (this.ship.z / r) * 5.0 * dt;
          if (shoalWarnCd <= 0) { shoalWarnCd = 2.8; this.notify('Rocky reef! Steer away from shore or press [R] to dock.'); }
        }

        // Keep open sea within archipelago boundary
        const seaR = hypot(this.ship.x, this.ship.z);
        if (seaR > 130) {
          this.ship.x *= 130 / seaR;
          this.ship.z *= 130 / seaR;
        }

        if (random() < dt * 14) {
          this.spawnAmbientPixel(this.ship.x + sin(this.ship.yaw) * 4.5, 0.25, this.ship.z + cos(this.ship.yaw) * 4.5, 0xd8f3ff, 0.2, 0.7);
        }

        if (this.ship.mesh) {
          this.ship.mesh.position.set(this.ship.x, -0.2 + sin(performance.now() * 0.002) * 0.15, this.ship.z);
          this.ship.mesh.rotation.y = this.ship.yaw;
        }

        for (const es of this.enemyShips) {
          const toPlayerX = this.ship.x - es.x, toPlayerZ = this.ship.z - es.z, d = hypot(toPlayerX, toPlayerZ) || 1;
          es.yaw = atan2(-toPlayerX, -toPlayerZ) + (d < 18 ? 1.3 : 0);
          const ecx = es.x - sin(es.yaw) * 7.5 * dt, ecz = es.z - cos(es.yaw) * 7.5 * dt;
          if (isOceanSafe(ecx, ecz, seed, 3.8)) {
            es.x = ecx; es.z = ecz;
          } else {
            // Orbit around island shoals cleanly in deep water
            const tangYaw = atan2(es.z, -es.x);
            es.yaw = tangYaw;
            es.x += (es.x / (hypot(es.x, es.z) || 1)) * 4.0 * dt - sin(tangYaw) * 6.0 * dt;
            es.z += (es.z / (hypot(es.x, es.z) || 1)) * 4.0 * dt - cos(tangYaw) * 6.0 * dt;
          }
          es.mesh.position.set(es.x, -0.2 + sin(performance.now() * 0.002 + es.x) * 0.15, es.z);
          es.mesh.rotation.y = es.yaw;
          es.cd -= dt;
          if (es.cd <= 0 && d < 36) {
            es.cd = 2.6;
            const ball = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.5, 0.5), new THREE.MeshBasicMaterial({ color: 0xff4d6d }));
            ball.position.set(es.x, 1.5, es.z);
            this.dynGroup.add(ball);
            this.cannonballs.push({ mesh: ball, vx: (toPlayerX / d) * 20, vy: 1.5, vz: (toPlayerZ / d) * 20, fromPlayer: false, life: 2.2 });
          }
        }
      }

      for (let i = this.cannonballs.length - 1; i >= 0; i--) {
        const b = this.cannonballs[i];
        b.life -= dt; b.vy -= 4.5 * dt;
        b.mesh.position.x += b.vx * dt; b.mesh.position.y += b.vy * dt; b.mesh.position.z += b.vz * dt;
        if (b.life <= 0 || b.mesh.position.y < -0.5) { this.dynGroup.remove(b.mesh); this.cannonballs.splice(i, 1); continue; }
        if (b.fromPlayer) {
          for (let j = this.enemyShips.length - 1; j >= 0; j--) {
            const es = this.enemyShips[j];
            if (hypot(es.x - b.mesh.position.x, es.z - b.mesh.position.z) < 4.5) {
              es.hp -= this.ship.dmg; this.dynGroup.remove(b.mesh); this.cannonballs.splice(i, 1);
              if (es.hp <= 0) {
                this.dynGroup.remove(es.mesh); this.enemyShips.splice(j, 1);
                this.res.gold += 35; this.res.wood += 6;
                this.addPopup('+35 GOLD', es.x, 1.5, es.z, '#f4b942');
                if (sfx && this.settings.sfx) sfx.quest();
                this.notify('Sunk enemy pirate vessel! (+35 Gold, +6 Wood) Press [R] to land!');
                this.save();
              }
              break;
            }
          }
        } else if (hypot(this.ship.x - b.mesh.position.x, this.ship.z - b.mesh.position.z) < 4.0) {
          this.ship.hp -= Math.round(8 * diffMult);
          this.dynGroup.remove(b.mesh); this.cannonballs.splice(i, 1);
          if (sfx && this.settings.sfx) sfx.hit();
          if (this.ship.hp <= 0) {
            this.ship.hp = 60;
            this.notify('Hull critical! Emergency repairs restored 60% Hull.');
          }
        }
      }
    },
  };

  return g;
}
