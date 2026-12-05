// ============================================================================
// Game State, Survival, Companion AI, Combat, Naval Battles & Save/Load
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { buildIslandScene, buildGalleonMesh, islandHeight } from './world.js';
import { createCharacter3D } from './characters3d.js';
import { getActiveQuest, SEAL_REGIONS, ENDINGS, STORY_ART } from './story.js';
import { getRealHours } from './env24h.js';
import { sfx } from './audio.js';

const { sin, cos, atan2, hypot, max, min, floor, random } = Math;

export const RECIPES = [
  { id: 'hut',    name: 'Timber Hut',     cost: { wood: 5, stone: 2 }, desc: 'Shelter that boosts camp warmth & morale.' },
  { id: 'tower',  name: 'Watchtower',     cost: { wood: 6, stone: 3 }, desc: 'Reveals distant ships & guards the cove.' },
  { id: 'tonic',  name: 'Maren Tonic',    cost: { food: 2 },           desc: 'Restores +45 HP & +30 Warmth immediately.' },
  { id: 'sword',  name: 'Tempered Blade', cost: { wood: 3, stone: 4 }, desc: '+1 Melee Sword Damage.' },
  { id: 'hull',   name: 'Repair Galleon', cost: { wood: 5, gold: 15 }, desc: 'Restores +40 Ship Hull.' },
  { id: 'cannon', name: 'Heavy Cannons',  cost: { wood: 6, gold: 30 }, desc: '+1 Naval Broadside Damage.' },
];

export function createGame(scene, ui) {
  const g = {
    started: false,
    paused: false,
    liveClock: true,
    hours: getRealHours(),
    day: 1,
    stage: 0,
    seals: 0,
    islandNum: 1,
    regionIdx: 0,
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
    shipOwned: false,
    ship: { x: 16, z: 22, yaw: 0.7, hp: 100, maxHp: 100, dmg: 1, cd: 0, mesh: null },
    player: { x: -2, y: 0, z: 14, yaw: 0, swing: 0, animTimer: 0, entity: null },
    world: null,
    fireLight: new THREE.PointLight(0xff8c3b, 0, 18, 1.5),
    dynGroup: new THREE.Group(),
    camYaw: -0.08,
    camPit: 0.30,
    camDist: 12.5,
    introT: 0,
    introDone: false,

    initWorld(seed = 1, regionIdx = 0) {
      if (this.world) this.world.dispose();
      this.dynGroup.clear();
      this.world = buildIslandScene(scene, seed, regionIdx);
      scene.add(this.dynGroup);
      scene.add(this.fireLight);

      if (!this.player.entity) {
        this.player.entity = createCharacter3D('rowan');
      }
      this.dynGroup.add(this.player.entity.group);
      this.player.y = max(0.1, islandHeight(this.player.x, this.player.z, seed));
      this.player.entity.group.position.set(this.player.x, this.player.y, this.player.z);

      // Re-attach ship if owned
      if (this.shipOwned) {
        if (!this.ship.mesh) this.ship.mesh = buildGalleonMesh(false);
        this.dynGroup.add(this.ship.mesh);
        this.ship.mesh.position.set(this.ship.x, -0.2, this.ship.z);
      }
      // Re-attach companions
      this.companions.forEach((c, i) => {
        c.x = this.player.x + (i + 1) * 1.6;
        c.z = this.player.z + 1.2;
        c.y = max(0.1, islandHeight(c.x, c.z, seed));
        this.dynGroup.add(c.entity.group);
      });
    },

    notify(msg) { ui.toast(msg); },
    showCutscene(title, art, text) { this.paused = true; ui.showCutscene(title, art, text); },
    openDialogue(atlasKey, name, role, text, choices) {
      this.paused = true;
      ui.showDialogue(atlasKey, name, role, text, choices);
    },
    openEndingChoice() {
      this.paused = true;
      ui.showEndings(ENDINGS, (end) => {
        this.stage = 13;
        this.showCutscene(end.title, end.art, end.text + ' — Act VIII: The Infinite Archipelago is now open for endless sailing and discovery!');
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

    buildStruct(kind, x, z) {
      const y = max(0.1, islandHeight(x, z, this.islandNum));
      const grp = new THREE.Group();
      grp.position.set(x, y, z);
      const wood = new THREE.MeshStandardMaterial({ color: 0x5c3c24, roughness: 0.9 });
      const stone = new THREE.MeshStandardMaterial({ color: 0x6c757d, roughness: 0.9 });
      if (kind === 'fire' || kind === 'brazier' || kind === 'beacon') {
        const sc = kind === 'beacon' ? 1.8 : kind === 'brazier' ? 1.35 : 1.0;
        const flame = new THREE.Mesh(
          new THREE.ConeGeometry(0.45 * sc, 1.1 * sc, 7),
          new THREE.MeshBasicMaterial({ color: kind === 'beacon' ? 0x48cae4 : 0xff9f1c })
        );
        flame.position.y = 0.6 * sc;
        grp.add(flame);
        this.fireLight.position.set(x, y + 1.5, z);
        this.fireLight.intensity = 4.5;
      } else if (kind === 'hut') {
        const base = new THREE.Mesh(new THREE.BoxGeometry(3.2, 2.0, 2.8), wood); base.position.y = 1.0; base.castShadow = true; grp.add(base);
        const roof = new THREE.Mesh(new THREE.ConeGeometry(2.6, 1.5, 4), new THREE.MeshStandardMaterial({ color: 0xa47148 }));
        roof.position.y = 2.75; roof.rotation.y = PI / 4; roof.castShadow = true; grp.add(roof);
      } else if (kind === 'tower') {
        const post = new THREE.Mesh(new THREE.CylinderGeometry(0.45, 0.65, 5.2, 6), wood); post.position.y = 2.6; post.castShadow = true; grp.add(post);
        const top = new THREE.Mesh(new THREE.BoxGeometry(1.8, 1.0, 1.8), stone); top.position.y = 5.4; grp.add(top);
      }
      this.dynGroup.add(grp);
      this.structs.push({ kind, x, y, z, grp });
    },

    recruitCompanion(atlasKey, name, pos) {
      if (this.companions.some((c) => c.key === atlasKey)) return;
      const ent = createCharacter3D(atlasKey);
      const y = max(0.1, islandHeight(pos.x, pos.z, this.islandNum));
      ent.group.position.set(pos.x, y, pos.z);
      this.dynGroup.add(ent.group);
      this.companions.push({ key: atlasKey, name, x: pos.x, y, z: pos.z, yaw: 0, entity: ent, animT: 0, cd: 0 });
    },

    spawnEnemy(atlasKey, x, z, hp, dmg) {
      const ent = createCharacter3D(atlasKey);
      const y = max(0.1, islandHeight(x, z, this.islandNum));
      ent.group.position.set(x, y, z);
      this.dynGroup.add(ent.group);
      this.enemies.push({ key: atlasKey, x, y, z, yaw: 0, hp, maxHp: hp, dmg, entity: ent, animT: 0, cd: 1.0 });
    },

    spawnNightMonsters() {
      this.spawnEnemy('crab', 4.5, 11, 2, 5);
      this.spawnEnemy('lurker', -5.5, 9, 2, 6);
    },

    spawnCaptainVaneRaid() {
      if (!this.ship.mesh) {
        this.ship.mesh = buildGalleonMesh(true);
        this.dynGroup.add(this.ship.mesh);
      }
      this.ship.mesh.position.set(17, -0.2, 22);
      this.ship.mesh.rotation.y = 0.7;
      this.spawnEnemy('pirate', 10, 14, 3, 7);
      this.spawnEnemy('pirate', 13, 12, 3, 7);
      this.spawnEnemy('vane', 2, -6, 7, 10);
    },

    boardShip() {
      this.shipOwned = true;
      this.mode = 'sea';
      if (this.ship.mesh) this.dynGroup.remove(this.ship.mesh);
      this.ship.mesh = buildGalleonMesh(false); // Re-painted as Rowan's Black Gull!
      this.dynGroup.add(this.ship.mesh);
      this.ship.x = 0; this.ship.z = 36; this.ship.yaw = 0;
      this.spawnRivalShip();
    },

    spawnRivalShip() {
      const a = random() * PI * 2;
      const sx = this.ship.x + cos(a) * 42, sz = this.ship.z + sin(a) * 42;
      const mesh = buildGalleonMesh(true);
      mesh.position.set(sx, -0.2, sz);
      this.dynGroup.add(mesh);
      this.enemyShips.push({ x: sx, z: sz, yaw: a + PI, hp: 4 + this.seals, cd: 2.2, mesh });
    },

    travelToIsland(regionIdx, sealBoss = 1) {
      this.islandNum++;
      this.regionIdx = regionIdx;
      this.mode = 'land';
      this.enemies = [];
      this.enemyShips = [];
      this.structs = [];
      this.player.x = 0; this.player.z = 13;
      this.initWorld(this.islandNum * 17 + 3, regionIdx);
      this.buildStruct('fire', 0, 7);
      if (sealBoss && this.stage === 11 && this.seals < 4) {
        const reg = SEAL_REGIONS[this.seals];
        this.spawnEnemy('pirate', -3, -6, 3, 8);
        this.spawnEnemy('pirate', 3, -6, 3, 8);
        this.spawnEnemy('vane', 0, -10, 6 + this.seals * 2, 10);
        this.notify(`Landed at ${reg.region}! Defeat ${reg.boss} and claim the ${reg.seal}.`);
      }
    },

    interact() {
      if (this.paused) return;
      const q = getActiveQuest(this);
      if (q && q.onInteract && q.interactLabel) {
        const d = hypot(q.target.x - this.player.x, q.target.z - this.player.z);
        if (d <= (q.interactRadius || 3.8)) {
          q.onInteract();
          return;
        }
      }
      // Gather nearest resource node
      if (this.mode === 'land') {
        this.player.swing = 1.0;
        let best = null, bd = 3.4;
        for (const nd of this.world.nodes) {
          if (!nd.alive) continue;
          const d = hypot(nd.x - this.player.x, nd.z - this.player.z);
          if (d < bd) { bd = d; best = nd; }
        }
        if (!best) return;
        best.hp--;
        if (sfx) sfx.chop();
        if (best.hp <= 0) {
          best.alive = false;
          this.world.root.remove(best.group);
          if (best.kind === 'tree' || best.kind === 'wood') this.res.wood += 2;
          else if (best.kind === 'stone') this.res.stone += 2;
          else if (best.kind === 'berry') this.res.food += 2;
          if (this.stage === 0 && this.res.wood >= 3 && this.res.food >= 2) {
            this.stage = 1;
            if (sfx) sfx.quest();
            this.notify('Supplies gathered! Follow the Golden Beacon to the Ancient Stone Ring.');
          }
        }
      }
    },

    attack() {
      if (this.paused) return;
      if (this.mode === 'land') {
        this.player.swing = 1.0;
        if (sfx) sfx.hit();
        for (let i = this.enemies.length - 1; i >= 0; i--) {
          const e = this.enemies[i];
          if (hypot(e.x - this.player.x, e.z - this.player.z) < 3.4) {
            e.hp -= this.swordDmg;
            if (e.hp <= 0) {
              this.dynGroup.remove(e.entity.group);
              this.enemies.splice(i, 1);
              this.res.gold += 10;
              this.notify(`Defeated ${e.key.toUpperCase()}! (+10 Gold)`);
            }
          }
        }
      } else if (this.ship.cd <= 0) {
        this.ship.cd = 0.6;
        if (sfx) sfx.cannon();
        const rx = cos(this.ship.yaw), rz = sin(this.ship.yaw);
        for (const side of [-1, 1]) {
          const ball = new THREE.Mesh(new THREE.SphereGeometry(0.32, 8, 8), new THREE.MeshBasicMaterial({ color: 0xffb703 }));
          ball.position.set(this.ship.x + rx * side * 1.5, 1.5, this.ship.z + rz * side * 1.5);
          this.dynGroup.add(ball);
          this.cannonballs.push({ mesh: ball, vx: rx * side * 26, vy: 2.0, vz: rz * side * 26, fromPlayer: true, life: 2.0 });
        }
      }
    },

    toggleSail() {
      if (!this.shipOwned) return;
      if (this.mode === 'land') {
        this.boardShip();
      } else {
        if (this.stage === 11 && this.seals < 4) {
          this.travelToIsland(SEAL_REGIONS[this.seals].regionIdx, 1);
        } else {
          this.travelToIsland((this.islandNum % 4) + 1, 0);
        }
      }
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
      else this.buildStruct(id, this.player.x + sin(this.player.yaw) * 2.5, this.player.z - cos(this.player.yaw) * 2.5);
      if (sfx) sfx.quest();
      return true;
    },

    eat() {
      if (this.res.food <= 0) return;
      this.res.food--;
      this.hunger = min(100, this.hunger + 35);
      this.hp = min(100, this.hp + 15);
      if (sfx) sfx.talk();
    },

    restWatch() {
      this.liveClock = false;
      const prev = this.hours;
      this.hours = (this.hours + 4) % 24;
      if (this.hours < prev) this.day++;
      this.warmth = min(100, this.warmth + 25);
      this.notify(`Rested 4 hours · Day ${this.day}`);
    },

    step(dt, keys, camYaw) {
      if (this.liveClock) this.hours = getRealHours();
      else {
        const p = this.hours;
        this.hours = (this.hours + dt * 0.25) % 24;
        if (this.hours < p) this.day++;
      }

      if (!this.started || this.paused) return;

      // Survival tick
      this.hunger = max(0, this.hunger - dt * 0.16);
      const nearFire = this.structs.some((s) => (s.kind === 'fire' || s.kind === 'brazier' || s.kind === 'beacon') && hypot(s.x - this.player.x, s.z - this.player.z) < 7);
      this.warmth = nearFire ? min(100, this.warmth + dt * 6) : max(10, this.warmth - dt * 0.4);

      const mf = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0);
      const mr = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
      if (this.player.swing > 0) this.player.swing = max(0, this.player.swing - dt * 3.5);
      if (this.ship.cd > 0) this.ship.cd = max(0, this.ship.cd - dt);

      if (this.mode === 'land') {
        let dx = -sin(camYaw) * mf + cos(camYaw) * mr;
        let dz = -cos(camYaw) * mf - sin(camYaw) * mr;
        const mag = hypot(dx, dz);
        const sp = (keys.ShiftLeft || keys.ShiftRight) ? 10.5 : 6.8;
        if (mag > 0.01) {
          dx /= mag; dz /= mag;
          const nx = max(-27, min(27, this.player.x + dx * sp * dt));
          const nz = max(-27, min(27, this.player.z + dz * sp * dt));
          if (islandHeight(nx, nz, this.islandNum) > -0.3) { this.player.x = nx; this.player.z = nz; }
          this.player.yaw = atan2(dx, -dz);
          this.player.animT += dt * 9;
        } else {
          this.player.animT += dt * 3;
        }
        this.player.y = max(0, islandHeight(this.player.x, this.player.z, this.islandNum));
        this.player.entity.group.position.set(this.player.x, this.player.y, this.player.z);
        this.player.entity.group.rotation.y = -this.player.yaw;
        const pRow = this.player.swing > 0 ? 3 : mag > 0.01 ? 1 : 0;
        this.player.entity.setState(pRow, this.player.animT);

        // Companion AI
        this.companions.forEach((c, idx) => {
          let tx = this.player.x + cos(idx * 2.1) * 2.6, tz = this.player.z + sin(idx * 2.1) * 2.6;
          if (this.enemies.length) { tx = this.enemies[0].x; tz = this.enemies[0].z; }
          const d = hypot(tx - c.x, tz - c.z);
          if (d > 1.8) {
            c.x += ((tx - c.x) / d) * 4.5 * dt;
            c.z += ((tz - c.z) / d) * 4.5 * dt;
            c.yaw = atan2(tx - c.x, -(tz - c.z));
            c.animT += dt * 8;
          } else c.animT += dt * 3;
          if (this.enemies.length && d < 3.0) {
            c.cd -= dt;
            if (c.cd <= 0) {
              c.cd = 1.1;
              this.enemies[0].hp--;
              if (this.enemies[0].hp <= 0) {
                this.dynGroup.remove(this.enemies[0].entity.group);
                this.enemies.shift();
                this.res.gold += 10;
              }
            }
          }
          c.y = max(0, islandHeight(c.x, c.z, this.islandNum));
          c.entity.group.position.set(c.x, c.y, c.z);
          c.entity.group.rotation.y = -c.yaw;
          c.entity.setState(this.enemies.length && d < 3.0 ? 3 : d > 1.8 ? 1 : 0, c.animT);
        });

        // Enemies AI
        for (const e of this.enemies) {
          const d = hypot(this.player.x - e.x, this.player.z - e.z);
          if (d > 1.8) {
            e.x += ((this.player.x - e.x) / d) * 3.4 * dt;
            e.z += ((this.player.z - e.z) / d) * 3.4 * dt;
            e.yaw = atan2(this.player.x - e.x, -(this.player.z - e.z));
            e.animT += dt * 8;
          } else {
            e.cd -= dt;
            if (e.cd <= 0) { e.cd = 1.4; this.hp = max(5, this.hp - e.dmg); if (sfx) sfx.hit(); }
          }
          e.y = max(0, islandHeight(e.x, e.z, this.islandNum));
          e.entity.group.position.set(e.x, e.y, e.z);
          e.entity.group.rotation.y = -e.yaw;
          e.entity.setState(d <= 1.8 ? 3 : 1, e.animT);
        }

        // Stage completion triggers for combat stages 3 and 9
        if (this.stage === 3 && this.enemies.length === 0) {
          this.stage = 4;
          if (sfx) sfx.quest();
          this.showCutscene('DAWN AFTER THE STORM', STORY_ART.ruins,
            'Sunlight breaks over the sanctuary. Near the waterfall lagoon, fresh footprints cross the wet sand. Someone else survived.');
        }
        if (this.stage === 9 && this.enemies.length === 0) {
          this.stage = 10;
          if (sfx) sfx.quest();
          this.showCutscene('CAPTAIN VANE DEFEATED', STORY_ART.cove,
            'Captain Vane drops his cutlass: "You think those Tide-Seals are treasure? They\'re the only things keeping the deep asleep!" His black galleon, The Black Gull, is yours. Head to the Pier to hoist your flag!');
        }
      } else {
        // Sailing mode
        this.ship.yaw -= mr * 1.4 * dt;
        const speed = (0.35 + max(0, mf) * 0.9) * 14;
        this.ship.x -= sin(this.ship.yaw) * speed * dt;
        this.ship.z -= cos(this.ship.yaw) * speed * dt;
        if (this.ship.mesh) {
          this.ship.mesh.position.set(this.ship.x, -0.2 + sin(performance.now() * 0.002) * 0.15, this.ship.z);
          this.ship.mesh.rotation.y = this.ship.yaw;
        }
        for (const es of this.enemyShips) {
          const dx = this.ship.x - es.x, dz = this.ship.z - es.z, d = hypot(dx, dz) || 1;
          es.yaw = atan2(-dx, -dz) + (d < 18 ? 1.3 : 0);
          es.x -= sin(es.yaw) * 7.5 * dt; es.z -= cos(es.yaw) * 7.5 * dt;
          es.mesh.position.set(es.x, -0.2 + sin(performance.now() * 0.002 + es.x) * 0.15, es.z);
          es.mesh.rotation.y = es.yaw;
          es.cd -= dt;
          if (es.cd <= 0 && d < 36) {
            es.cd = 2.6;
            const ball = new THREE.Mesh(new THREE.SphereGeometry(0.32, 8, 8), new THREE.MeshBasicMaterial({ color: 0xff4d6d }));
            ball.position.set(es.x, 1.5, es.z);
            this.dynGroup.add(ball);
            this.cannonballs.push({ mesh: ball, vx: (dx / d) * 20, vy: 1.5, vz: (dz / d) * 20, fromPlayer: false, life: 2.2 });
          }
        }
      }

      // Cannonballs
      for (let i = this.cannonballs.length - 1; i >= 0; i--) {
        const b = this.cannonballs[i];
        b.life -= dt; b.vy -= 4.5 * dt;
        b.mesh.position.x += b.vx * dt; b.mesh.position.y += b.vy * dt; b.mesh.position.z += b.vz * dt;
        if (b.life <= 0 || b.mesh.position.y < -0.5) {
          this.dynGroup.remove(b.mesh); this.cannonballs.splice(i, 1); continue;
        }
        if (b.fromPlayer) {
          for (let j = this.enemyShips.length - 1; j >= 0; j--) {
            const es = this.enemyShips[j];
            if (hypot(es.x - b.mesh.position.x, es.z - b.mesh.position.z) < 4.5) {
              es.hp -= this.ship.dmg;
              this.dynGroup.remove(b.mesh); this.cannonballs.splice(i, 1);
              if (es.hp <= 0) {
                this.dynGroup.remove(es.mesh); this.enemyShips.splice(j, 1);
                this.res.gold += 35; this.res.wood += 6;
                if (sfx) sfx.quest();
                this.notify('Sunk enemy pirate vessel! (+35 Gold, +6 Wood) Press [R] to land!');
              }
              break;
            }
          }
        } else if (hypot(this.ship.x - b.mesh.position.x, this.ship.z - b.mesh.position.z) < 4.0) {
          this.ship.hp = max(15, this.ship.hp - 8);
          this.dynGroup.remove(b.mesh); this.cannonballs.splice(i, 1);
          if (sfx) sfx.hit();
        }
      }
    },
  };

  return g;
}
