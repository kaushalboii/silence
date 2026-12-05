// ============================================================================
// Dual-View Campaign Engine: Level I (Oakhaven) · Level II (Drowned Watch) · Level III (Leviathan)
// ============================================================================
import {
  buildIslandWorld, isWalkable, isLand, isOceanSafe, findHarborWater,
} from './map1_island.js';
import {
  createWatchState, stepWatch, toggleWatchView, collectNearestFlotsam,
} from './map2_watch.js';
import { getActiveQuest, SEAL_REGIONS, ENDINGS, STORY_ART } from './story.js';
import { getRealHours } from './env24h.js';
import { sfx } from './audio.js';

const { sin, cos, atan2, hypot, max, min, floor, random, PI } = Math;
const SAVE_KEY = 'tidebound_2dpx_save_v1';
const SETTINGS_KEY = 'tidebound_2dpx_settings_v1';

export const RECIPES = [
  { id: 'hut',    name: 'Timber Hut',     cost: { wood: 5, stone: 2 }, desc: 'Shelter that boosts camp warmth & healing.' },
  { id: 'tower',  name: 'Watchtower',     cost: { wood: 6, stone: 3 }, desc: 'Reveals distant ships & guards the cove.' },
  { id: 'tonic',  name: 'Maren Tonic',    cost: { food: 2 },           desc: 'Restores +45 HP & +30 Warmth immediately.' },
  { id: 'sword',  name: 'Tempered Blade', cost: { wood: 3, stone: 4 }, desc: '+1 Melee Sword Damage.' },
  { id: 'hull',   name: 'Repair Galleon', cost: { wood: 5, gold: 15 }, desc: 'Restores +40 Ship Hull.' },
  { id: 'cannon', name: 'Solar Lens / Cannons', cost: { wood: 6, gold: 30 }, desc: '+1 Broadside & Lighthouse Burn Power.' },
];

export function createGame(ui) {
  const defaultSettings = { pixelWidth: 480, liveClock: true, difficulty: 'normal', sfx: true, touchpadMode: false, viewMode: '3d' };
  let loadedSettings = {};
  try { loadedSettings = JSON.parse(localStorage.getItem(SETTINGS_KEY) || '{}') || {}; } catch {}

  let shoalWarnCd = 0;

  const g = {
    started: false,
    paused: false,
    activeLevel: 1, // 1 = Oakhaven Sanctuary | 2 = The Drowned Watch | 3 = Reliquary Leviathan
    settings: Object.assign({}, defaultSettings, loadedSettings),
    hours: getRealHours(),
    day: 1,
    stage: 0,
    seals: 0,
    islandNum: 1,
    regionIdx: 0,
    worldSeed: 1,
    mode: 'land', // 'land' | 'sea'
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
    ship: { x: 220, z: 235, yaw: -0.7, hp: 100, maxHp: 100, dmg: 1, cd: 0 },
    player: { x: -16, z: 78, yaw: 0, facingLeft: false, swing: 0, animT: 0, flashT: 0 },
    world: null,
    watch: createWatchState(1),
    introT: 0,
    introDone: true,

    saveSettings() { try { localStorage.setItem(SETTINGS_KEY, JSON.stringify(this.settings)); } catch {} },
    hasSave() { try { return !!localStorage.getItem(SAVE_KEY); } catch { return false; } },
    save() {
      try {
        localStorage.setItem(SAVE_KEY, JSON.stringify({
          activeLevel: this.activeLevel, day: this.day, hours: this.hours,
          stage: this.stage, seals: this.seals, islandNum: this.islandNum, regionIdx: this.regionIdx,
          mode: this.mode, pathChoice: this.pathChoice, hp: this.hp, hunger: this.hunger, warmth: this.warmth,
          swordDmg: this.swordDmg, res: this.res, shipOwned: this.shipOwned, shipDmg: this.ship.dmg,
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
        const seed = this.islandNum === 1 ? 1 : this.islandNum * 17 + 3;
        const hw = findHarborWater(seed);
        this.ship.x = typeof d.shipX === 'number' ? d.shipX : hw.x;
        this.ship.z = typeof d.shipZ === 'number' ? d.shipZ : hw.z;
        this.ship.yaw = typeof d.shipYaw === 'number' ? d.shipYaw : -0.7;
        this.companions = []; this.enemies = []; this.enemyShips = []; this.structs = [];
        this.initWorld(seed, this.regionIdx);
        if (this.stage >= 2 && this.regionIdx === 0) this.buildStruct('fire', 0, 32);
        if (this.stage >= 3 && this.regionIdx === 0) this.buildStruct('brazier', 0, -135);
        if (this.stage >= 7 && this.regionIdx === 0) { this.buildStruct('hut', -42, 48); this.buildStruct('tower', 52, 62); }
        if (this.stage >= 9 && this.regionIdx === 0) this.buildStruct('beacon', 145, 148);
        const names = { lyra: 'Lyra', kael: 'Kael', maren: 'Maren', toma: 'Toma' };
        (d.compKeys || []).forEach((k) => this.recruitCompanion(k, names[k] || k, { x: this.player.x, z: this.player.z }));
        if (this.stage === 3) this.spawnNightMonsters();
        if (this.stage === 9) this.spawnCaptainVaneRaid();
        if (this.mode === 'sea' && this.activeLevel === 1) this.spawnRivalShip();
        return true;
      } catch { return false; }
    },
    resetSave() { try { localStorage.removeItem(SAVE_KEY); } catch {} },

    initWorld(seed = 1, regionIdx = 0) {
      this.worldSeed = seed;
      this.world = buildIslandWorld(seed, regionIdx);
      this.fxList = [];
      this.particles = [];
      const hw = findHarborWater(seed);
      if (this.shipOwned && !isOceanSafe(this.ship.x, this.ship.z, seed, 20)) {
        this.ship.x = hw.x; this.ship.z = hw.z;
      }
    },

    enterLevel(lvl = 2) {
      if (lvl === 1) {
        this.activeLevel = 1;
        this.mode = 'land';
        this.player.x = -16; this.player.z = 78;
        this.popups = [];
        this.save();
        this.notify(`Level I · ${this.world.reg.name}`);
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
          ? 'The Reliquary Leviathan rises around Kael’s Sunfire Beacon! Hold Left Mouse to ignite Sunfire Burn across all 4 pulsing tentacles—press [Space] to swing down for underwater threats!'
          : 'Beyond the Fourth Tide-Seal stands Kael’s Sunfire Lighthouse. Hold Left Mouse to ignite Sunfire Burn against Reef Drifters & Abyssal Horrors, press [Space] to dive into the Underwater Trench, and break Flotsam Casks for Oil & Seal Upgrades!'
      );
    },

    addPopup(text, x, _y, z, color = '#fde68a') {
      this.popups.push({ text, x, z, color, life: 1.15 });
    },
    spawnFX(kind, x, z, vx = 0, vz = 0, life = 0.22) {
      this.fxList.push({ kind, x, z, vx, vz, life });
    },
    spawnParticle(x, z, color, vx = 0, vz = -12, life = 0.9) {
      if (this.particles.length > 56) return;
      this.particles.push({ x, z, color, vx, vz, life });
    },

    notify(msg) { ui.toast(msg); },
    showCutscene(title, art, text) { this.save(); this.paused = true; ui.showCutscene(title, art, text); },
    openDialogue(key, name, role, text, choices) { this.paused = true; ui.showDialogue(key, name, role, text, choices); },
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
      let best = null, bd = 9999;
      for (const nd of this.world.nodes) {
        if (!nd.alive || !kinds.includes(nd.kind)) continue;
        const d = hypot(nd.x - this.player.x, nd.z - this.player.z);
        if (d < bd) { bd = d; best = nd; }
      }
      return best;
    },

    getContextPrompt() {
      if (this.activeLevel >= 2) {
        return this.watch.flotsams.length ? '[E] Salvage Drifting Flotsam' : null;
      }
      if (this.mode !== 'land' || this.paused) return null;
      let best = null, bd = 34;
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
        if (hypot(c.x - this.player.x, c.z - this.player.z) < 30) return `[E] Talk to ${c.name}`;
      }
      const fire = this.structs.find((s) => (s.kind === 'fire' || s.kind === 'brazier') && hypot(s.x - this.player.x, s.z - this.player.z) < 32);
      if (fire && this.res.food > 0 && (this.hp < 95 || this.hunger < 90)) return '[E] Cook Berry at Fire (+28 HP)';
      return null;
    },

    buildStruct(kind, x, z) {
      this.structs.push({ kind, x, z, radius: (kind === 'hut' ? 18 : kind === 'tower' ? 10 : 0) });
    },
    recruitCompanion(key, name, pos) {
      if (this.companions.some((c) => c.key === key)) return;
      this.companions.push({ key, name, x: pos.x, z: pos.z, facingLeft: false, swing: 0, animT: 0, cd: 0 });
    },
    spawnEnemy(key, x, z, hp, dmg) {
      this.enemies.push({ key, x, z, hp, maxHp: hp, dmg, animT: 0, cd: 1.0, flashT: 0 });
    },
    spawnNightMonsters() {
      this.spawnEnemy('crab', 48, 86, 2, 5);
      this.spawnEnemy('lurker', -52, 74, 2, 6);
    },
    spawnCaptainVaneRaid() {
      const hw = findHarborWater(this.worldSeed || 1);
      this.ship.x = hw.x; this.ship.z = hw.z; this.ship.yaw = -0.7;
      this.spawnEnemy('pirate', 108, 128, 3, 7);
      this.spawnEnemy('pirate', 132, 114, 3, 7);
      this.spawnEnemy('vane', 34, 4, 7, 10);
    },
    boardShip() {
      const seed = this.worldSeed || 1;
      this.shipOwned = true;
      this.mode = 'sea';
      const hw = findHarborWater(seed);
      this.ship.x = hw.x; this.ship.z = hw.z;
      this.ship.yaw = atan2(hw.x, -hw.z);
      if (this.enemyShips.length === 0) this.spawnRivalShip();
      this.save();
    },
    spawnRivalShip() {
      const seed = this.worldSeed || 1;
      for (let i = 0; i < 12; i++) {
        const a = random() * PI * 2;
        const d = 310 + random() * 90;
        const sx = cos(a) * d, sz = sin(a) * d;
        if (isOceanSafe(sx, sz, seed, 24)) {
          this.enemyShips.push({ x: sx, z: sz, yaw: a + PI * 0.5, hp: 4 + this.seals, cd: 2.2 });
          return;
        }
      }
    },
    travelToIsland(regionIdx, sealBoss = 1) {
      this.islandNum++;
      this.regionIdx = regionIdx;
      this.mode = 'land';
      this.enemies = []; this.enemyShips = []; this.structs = [];
      this.player.x = 0; this.player.z = 95;
      const seed = regionIdx === 0 ? 1 : this.islandNum * 17 + 3;
      this.initWorld(seed, regionIdx);
      this.buildStruct('fire', 0, 32);
      if (sealBoss && this.stage === 11 && this.seals < 4) {
        const reg = SEAL_REGIONS[this.seals];
        this.spawnEnemy('pirate', -28, -50, 3, 8);
        this.spawnEnemy('pirate', 28, -50, 3, 8);
        this.spawnEnemy('vane', 0, -82, 6 + this.seals * 2, 10);
        this.notify(`Landed at ${reg.region}! Defeat ${reg.boss} and claim the ${reg.seal}.`);
      } else if (this.stage >= 13) {
        this.spawnEnemy('pirate', -38, -32, 4, 8);
        this.spawnEnemy('crab', 42, -38, 3, 7);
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
        if (d <= (q.interactRadius || 42)) { q.onInteract(); this.save(); return; }
      }
      if (this.mode === 'land') {
        let best = null, bd = 36;
        for (const nd of this.world.nodes) {
          if (!nd.alive) continue;
          const d = hypot(nd.x - this.player.x, nd.z - this.player.z);
          if (d < bd) { bd = d; best = nd; }
        }
        if (best) {
          this.player.swing = 0.3;
          best.hp--;
          if (sfx && this.settings.sfx) sfx.chop();
          this.spawnFX('slash', best.x, best.z, 0, 0, 0.2);
          if (best.hp <= 0) {
            best.alive = false;
            best.respawnT = 32;
            if (best.kind === 'tree' || best.kind === 'wood') {
              const amt = this.companions.some((c) => c.key === 'kael') ? 3 : 2;
              this.res.wood += amt;
              this.addPopup(`+${amt} WOOD`, best.x, 0, best.z, '#e9c46a');
            } else if (best.kind === 'stone') {
              this.res.stone += 2;
              this.addPopup('+2 STONE', best.x, 0, best.z, '#cbd5e1');
            } else if (best.kind === 'berry') {
              this.res.food += 2;
              this.addPopup('+2 BERRIES', best.x, 0, best.z, '#ff6b6b');
            }
            if (this.stage === 0 && this.res.wood >= 3 && this.res.food >= 2) {
              this.stage = 1;
              if (sfx && this.settings.sfx) sfx.quest();
              this.notify('Supplies gathered! Follow the Golden Star to the Ancient Stone Ring.');
            }
            this.save();
          }
          return;
        }
        for (const c of this.companions) {
          if (hypot(c.x - this.player.x, c.z - this.player.z) < 32) {
            const lines = {
              lyra: 'The Tidekeeper glyphs warn of Kael’s Sunfire Lighthouse north of the reef—sail to Level II: The Drowned Watch anytime from Level Select [M]!',
              kael: 'I harvest extra timber from every tree! Use [C] Craft & Bag to raise Timber Huts and upgrade The Black Gull.',
              maren: 'Here—wild herb infusion (+20 HP, +20 Warmth)!',
              toma: 'Keep an eye on the Top Compass Star & Minimap! Press [R] to sail once The Black Gull is yours.',
            };
            if (c.key === 'maren') { this.hp = min(100, this.hp + 20); this.warmth = min(100, this.warmth + 20); }
            this.openDialogue(c.key, c.name, 'Castaway Crew', lines[c.key] || 'Stay close to the campfire!', [
              { label: 'Thanks! Let\'s keep moving.', fn: () => {} },
            ]);
            return;
          }
        }
        const fire = this.structs.find((s) => (s.kind === 'fire' || s.kind === 'brazier') && hypot(s.x - this.player.x, s.z - this.player.z) < 34);
        if (fire && this.res.food > 0 && (this.hp < 95 || this.hunger < 90)) {
          this.res.food--;
          this.hp = min(100, this.hp + 28);
          this.hunger = min(100, this.hunger + 40);
          this.warmth = min(100, this.warmth + 30);
          this.addPopup('+28 HP COOKED!', this.player.x, 0, this.player.z, '#52b788');
          if (sfx && this.settings.sfx) sfx.talk();
          this.save();
        }
      }
    },

    attack() {
      if (this.paused) return;
      if (this.activeLevel >= 2) { toggleWatchView(this); return; }

      if (this.mode === 'land') {
        this.player.swing = 0.3;
        if (sfx && this.settings.sfx) sfx.hit();
        const fxX = this.player.x + (this.player.facingLeft ? -14 : 14);
        this.spawnFX('slash', fxX, this.player.z, 0, 0, 0.22);

        for (let i = this.enemies.length - 1; i >= 0; i--) {
          const e = this.enemies[i];
          const d = hypot(e.x - this.player.x, e.z - this.player.z);
          if (d < 36) {
            e.hp -= this.swordDmg;
            e.flashT = 0.2;
            const pushX = e.x + ((e.x - this.player.x) / (d || 1)) * 12;
            const pushZ = e.z + ((e.z - this.player.z) / (d || 1)) * 12;
            if (isLand(pushX, pushZ, this.worldSeed)) { e.x = pushX; e.z = pushZ; }
            this.addPopup(`-${this.swordDmg}`, e.x, 0, e.z, '#ff4d6d');
            if (e.hp <= 0) {
              this.enemies.splice(i, 1);
              this.res.gold += 10;
              this.addPopup('+10 GOLD', e.x, 0, e.z, '#f4b942');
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
          this.cannonballs.push({
            x: this.ship.x + rx * side * 14,
            z: this.ship.z + rz * side * 14,
            vx: rx * side * 240,
            vz: rz * side * 240,
            fromPlayer: true,
            life: 1.6,
          });
        }
      }
    },

    toggleSail() {
      if (this.activeLevel >= 2) {
        toggleWatchView(this);
        this.notify(this.watch.isSideView ? 'Side Trench View (Underwater)' : 'Aerial Storm View');
        return;
      }
      if (!this.shipOwned) return;
      if (this.mode === 'land') this.boardShip();
      else if (this.stage === 11 && this.seals < 4) this.travelToIsland(SEAL_REGIONS[this.seals].regionIdx, 1);
      else this.travelToIsland((this.islandNum % 4) + 1, 0);
    },

    craft(id) {
      const r = RECIPES.find((x) => x.id === id);
      if (!r) return false;
      for (const [k, v] of Object.entries(r.cost)) if ((this.res[k] || 0) < v) return false;
      for (const [k, v] of Object.entries(r.cost)) this.res[k] -= v;
      if (id === 'tonic') { this.hp = min(100, this.hp + 45); this.warmth = min(100, this.warmth + 30); }
      else if (id === 'sword') this.swordDmg++;
      else if (id === 'hull') this.ship.hp = min(this.ship.maxHp, this.ship.hp + 40);
      else if (id === 'cannon') this.ship.dmg++;
      else this.buildStruct(id, this.player.x + (this.player.facingLeft ? -22 : 22), this.player.z);
      if (sfx && this.settings.sfx) sfx.quest();
      this.save();
      return true;
    },

    eat() {
      if (this.res.food <= 0) { this.notify('No Berries/Food! Pick berry bushes [E].'); return false; }
      this.res.food--;
      this.hunger = min(100, this.hunger + 35);
      this.hp = min(100, this.hp + 15);
      this.addPopup('+15 HP', this.player.x, 0, this.player.z, '#52b788');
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

    step(dt, keys, aimNormX = null, aimNormY = null, burnHeld = false) {
      if (this.settings.liveClock) this.hours = getRealHours();
      else {
        const p = this.hours;
        this.hours = (this.hours + dt * 0.25) % 24;
        if (this.hours < p) this.day++;
      }

      if (shoalWarnCd > 0) shoalWarnCd -= dt;
      for (let i = this.popups.length - 1; i >= 0; i--) {
        this.popups[i].life -= dt;
        this.popups[i].z -= dt * 16;
        if (this.popups[i].life <= 0) this.popups.splice(i, 1);
      }

      if (!this.started || this.paused) return;

      if (this.activeLevel >= 2) {
        this.watch.touchpadMode = !!this.settings.touchpadMode;
        stepWatch(dt, this, keys, aimNormX, aimNormY, burnHeld);
        return;
      }

      const seed = this.worldSeed || 1;
      if (random() < dt * 7) this.spawnParticle(118 + (random() - 0.5) * 24, -70 + (random() - 0.5) * 14, '#caf0f8', (random() - 0.5) * 10, -10, 0.65);
      if ((this.hours >= 18 || this.hours < 6) && random() < dt * 6) {
        this.spawnParticle((random() - 0.5) * 260, (random() - 0.5) * 260, '#d8f36b', (random() - 0.5) * 12, (random() - 0.5) * 12, 1.5);
      }
      for (const st of this.structs) {
        if ((st.kind === 'fire' || st.kind === 'brazier' || st.kind === 'beacon') && random() < dt * 8) {
          this.spawnParticle(st.x + (random() - 0.5) * 6, st.z - 6, st.kind === 'beacon' ? '#48cae4' : '#ff9f1c', (random() - 0.5) * 8, -18, 0.8);
        }
      }

      for (let i = this.particles.length - 1; i >= 0; i--) {
        const pt = this.particles[i];
        pt.life -= dt; pt.x += pt.vx * dt; pt.z += pt.vz * dt;
        if (pt.life <= 0) this.particles.splice(i, 1);
      }
      for (let i = this.fxList.length - 1; i >= 0; i--) {
        const f = this.fxList[i];
        f.life -= dt; f.x += f.vx * dt; f.z += f.vz * dt;
        if (f.life <= 0) this.fxList.splice(i, 1);
      }
      for (const nd of this.world.nodes) {
        if (!nd.alive) { nd.respawnT -= dt; if (nd.respawnT <= 0) { nd.alive = true; nd.hp = nd.maxHp; } }
      }

      const diffMult = this.settings.difficulty === 'story' ? 0.5 : this.settings.difficulty === 'hard' ? 1.45 : 1.0;
      this.hunger = max(0, this.hunger - dt * 0.14 * diffMult);
      const nearFire = this.structs.some((s) => (s.kind === 'fire' || s.kind === 'brazier' || s.kind === 'beacon' || s.kind === 'hut') && hypot(s.x - this.player.x, s.z - this.player.z) < 62);
      this.warmth = nearFire ? min(100, this.warmth + dt * 6) : max(10, this.warmth - dt * 0.35 * diffMult);
      if (nearFire && this.hp < 100 && this.hunger > 0) this.hp = min(100, this.hp + dt * 2.2);
      if (this.mode === 'land' && (this.hunger <= 0 || this.warmth <= 12)) {
        this.hp -= dt * 1.4 * diffMult;
        if (this.hp <= 0) {
          this.hp = 70; this.hunger = 75; this.warmth = 80; this.day++;
          this.player.x = 0; this.player.z = 56;
          this.notify('Exhausted — recovered at the Sanctuary Stone Ring!');
        }
      }

      const mr = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
      const mf = (keys.KeyS || keys.ArrowDown ? 1 : 0) - (keys.KeyW || keys.ArrowUp ? 1 : 0);
      if (this.player.swing > 0) this.player.swing = max(0, this.player.swing - dt);
      if (this.player.flashT > 0) this.player.flashT = max(0, this.player.flashT - dt);
      if (this.ship.cd > 0) this.ship.cd = max(0, this.ship.cd - dt);

      if (this.mode === 'land') {
        const mag = hypot(mr, mf);
        const sprinting = keys.ShiftLeft || keys.ShiftRight;
        const sp = sprinting ? 105 : 68;
        if (mag > 0.01) {
          const dx = mr / mag, dz = mf / mag;
          let nx = this.player.x + dx * sp * dt;
          let nz = this.player.z + dz * sp * dt;
          for (const st of this.structs) {
            if (st.radius > 0) {
              const dSt = hypot(nx - st.x, nz - st.z);
              if (dSt < st.radius && dSt > 0.01) {
                nx = st.x + ((nx - st.x) / dSt) * st.radius;
                nz = st.z + ((nz - st.z) / dSt) * st.radius;
              }
            }
          }
          if (isWalkable(nx, nz, seed)) { this.player.x = nx; this.player.z = nz; }
          else if (isWalkable(nx, this.player.z, seed)) this.player.x = nx;
          else if (isWalkable(this.player.x, nz, seed)) this.player.z = nz;

          if (dx < -0.1) this.player.facingLeft = true;
          else if (dx > 0.1) this.player.facingLeft = false;
          this.player.animT += dt * 9;
          if (sprinting && random() < dt * 10) this.spawnParticle(this.player.x, this.player.z, '#e3c888', (random() - 0.5) * 14, -4, 0.35);
        } else {
          this.player.animT += dt * 2.5;
        }

        // Companions AI
        this.companions.forEach((c, idx) => {
          let tx = this.player.x + cos(idx * 2.1) * 24, tz = this.player.z + sin(idx * 2.1) * 24;
          if (this.enemies.length) { tx = this.enemies[0].x; tz = this.enemies[0].z; }
          const d = hypot(tx - c.x, tz - c.z);
          const atkRange = c.key === 'lyra' ? 84 : 28;
          if (c.swing > 0) c.swing = max(0, c.swing - dt);
          if (d > (this.enemies.length ? atkRange * 0.85 : 18)) {
            const vx = ((tx - c.x) / d) * 48 * dt, vz = ((tz - c.z) / d) * 48 * dt;
            c.x += vx; c.z += vz;
            c.facingLeft = vx < 0;
            c.animT += dt * 8;
          } else c.animT += dt * 2.5;

          if (this.enemies.length && d <= atkRange) {
            c.cd -= dt;
            if (c.cd <= 0) {
              c.cd = 1.1; c.swing = 0.25;
              const tgt = this.enemies[0];
              if (c.key === 'lyra') this.spawnFX('arrow', c.x, c.z, (tgt.x - c.x) * 4, (tgt.z - c.z) * 4, 0.25);
              tgt.hp--; tgt.flashT = 0.2;
              if (tgt.hp <= 0) {
                this.enemies.shift(); this.res.gold += 10;
                this.addPopup('+10 GOLD', tgt.x, 0, tgt.z, '#f4b942');
              }
            }
          }
        });

        // Enemies AI
        for (const e of this.enemies) {
          if (e.flashT > 0) e.flashT = max(0, e.flashT - dt);
          const d = hypot(this.player.x - e.x, this.player.z - e.z);
          if (d > 16) {
            e.x += ((this.player.x - e.x) / d) * 34 * dt;
            e.z += ((this.player.z - e.z) / d) * 34 * dt;
            e.animT += dt * 8;
          } else {
            e.cd -= dt;
            if (e.cd <= 0) {
              e.cd = 1.4;
              const hurt = max(1, Math.round(e.dmg * diffMult));
              this.hp -= hurt;
              this.player.flashT = 0.2;
              this.addPopup(`-${hurt}`, this.player.x, 0, this.player.z, '#ff4d6d');
              if (sfx && this.settings.sfx) sfx.hit();
              if (this.hp <= 0) {
                this.hp = 70; this.day++;
                this.player.x = 0; this.player.z = 56;
                this.notify('Fainted in combat — recovered at the Sanctuary Stone Ring!');
              }
            }
          }
        }

        if (this.stage === 3 && this.enemies.length === 0) {
          this.stage = 4;
          if (sfx && this.settings.sfx) sfx.quest();
          this.showCutscene('DAWN AFTER THE STORM', STORY_ART.ruins,
            'Sunlight breaks over the Sanctuary. Footprints cross the east meadow toward the Waterfall Lagoon.');
        }
        if (this.stage === 9 && this.enemies.length === 0) {
          this.stage = 10;
          if (sfx && this.settings.sfx) sfx.quest();
          this.showCutscene('CAPTAIN VANE DEFEATED', STORY_ART.cove,
            'Captain Vane falls! His black galleon, The Black Gull, is now anchored off the Pier—plus you find charts pointing north to Level II: The Drowned Watch!');
        }
      } else {
        // Sea Mode Sailing (yaw=0 points Up/-Z cleanly; +yaw rotates clockwise)
        this.ship.yaw += mr * 1.8 * dt;
        const speed = (45 + max(0, -mf) * 85);
        const nx = this.ship.x + sin(this.ship.yaw) * speed * dt;
        const nz = this.ship.z - cos(this.ship.yaw) * speed * dt;

        if (isOceanSafe(nx, nz, seed, 22)) { this.ship.x = nx; this.ship.z = nz; }
        else if (isOceanSafe(nx, this.ship.z, seed, 22)) this.ship.x = nx;
        else if (isOceanSafe(this.ship.x, nz, seed, 22)) this.ship.z = nz;
        else {
          const r = hypot(this.ship.x, this.ship.z) || 1;
          this.ship.x += (this.ship.x / r) * 32 * dt;
          this.ship.z += (this.ship.z / r) * 32 * dt;
          if (shoalWarnCd <= 0) { shoalWarnCd = 2.8; this.notify('Shallow reef! Steer away from shore or press [R] to land.'); }
        }
        const seaR = hypot(this.ship.x, this.ship.z);
        if (seaR > 540) { this.ship.x *= 540 / seaR; this.ship.z *= 540 / seaR; }

        for (const es of this.enemyShips) {
          const dx = this.ship.x - es.x, dz = this.ship.z - es.z, d = hypot(dx, dz) || 1;
          es.yaw = atan2(dx, -dz) + (d < 120 ? 1.25 : 0);
          const ecx = es.x + sin(es.yaw) * 65 * dt, ecz = es.z - cos(es.yaw) * 65 * dt;
          if (isOceanSafe(ecx, ecz, seed, 22)) { es.x = ecx; es.z = ecz; }
          else {
            const tangYaw = atan2(-es.z, es.x);
            es.x += (es.x / (hypot(es.x, es.z) || 1)) * 20 * dt + sin(tangYaw) * 55 * dt;
            es.z += (es.z / (hypot(es.x, es.z) || 1)) * 20 * dt - cos(tangYaw) * 55 * dt;
          }
          es.cd -= dt;
          if (es.cd <= 0 && d < 240) {
            es.cd = 2.5;
            this.cannonballs.push({ x: es.x, z: es.z, vx: (dx / d) * 180, vz: (dz / d) * 180, fromPlayer: false, life: 1.8 });
          }
        }
      }

      for (let i = this.cannonballs.length - 1; i >= 0; i--) {
        const b = this.cannonballs[i];
        b.life -= dt; b.x += b.vx * dt; b.z += b.vz * dt;
        if (b.life <= 0) { this.cannonballs.splice(i, 1); continue; }
        if (b.fromPlayer) {
          for (let j = this.enemyShips.length - 1; j >= 0; j--) {
            const es = this.enemyShips[j];
            if (hypot(es.x - b.x, es.z - b.z) < 28) {
              es.hp -= this.ship.dmg; this.cannonballs.splice(i, 1);
              if (es.hp <= 0) {
                this.enemyShips.splice(j, 1);
                this.res.gold += 35; this.res.wood += 6;
                this.addPopup('+35 GOLD', es.x, 0, es.z, '#f4b942');
                if (sfx && this.settings.sfx) sfx.quest();
                this.notify('Sunk pirate vessel! (+35 Gold, +6 Wood) Press [R] to land!');
                this.save();
              }
              break;
            }
          }
        } else if (hypot(this.ship.x - b.x, this.ship.z - b.z) < 26) {
          this.ship.hp -= Math.round(8 * diffMult);
          this.cannonballs.splice(i, 1);
          if (sfx && this.settings.sfx) sfx.hit();
          if (this.ship.hp <= 0) { this.ship.hp = 60; this.notify('Emergency Hull Patch restored 60% Hull.'); }
        }
      }
    },
  };

  return g;
}
