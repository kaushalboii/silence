// ============================================================================
// Game Simulation: 24h Clock, Survival, Crafting, Crew AI, Pirate Combat & Sea
// ============================================================================
const RECIPES = [
  { id: 'fire',  name: 'Campfire',      cost: { wood: 3 },           desc: 'Warms survivors at night & cooks rations.' },
  { id: 'pyre',  name: 'Signal Pyre',   cost: { wood: 4, stone: 2 }, desc: 'Blazing smoke beacon visible across the sea.' },
  { id: 'hut',   name: 'Survivor Hut',  cost: { wood: 6, stone: 2 }, desc: 'Shelter for Rowan, Lyra & rescued castaways.' },
  { id: 'tower', name: 'Watchtower',    cost: { wood: 8, stone: 4 }, desc: 'Spotted from miles away—calls ships to shore.' },
  { id: 'blade', name: 'Iron Cutlass',  cost: { wood: 3, stone: 3 }, desc: 'Doubles melee strike damage vs pirates.' },
  { id: 'hull',  name: 'Repair Galleon',cost: { wood: 5, gold: 10 }, desc: 'Restores +40 Ship Hull integrity.' },
  { id: 'cann',  name: 'Heavy Cannons', cost: { wood: 6, gold: 25 }, desc: '+1 Broadside cannonball damage.' },
];

function createGame() {
  const nowHours = () => {
    const d = new Date();
    return d.getHours() + d.getMinutes() / 60 + d.getSeconds() / 3600;
  };

  const g = {
    started: false,
    liveClock: true,
    hours: nowHours(),
    day: 1,
    islandNum: 1,
    biomeIdx: 0,
    mode: 'land', // 'land' | 'sea'
    chapterIdx: 0,
    girlJoined: false,
    crewCount: 1,
    piratesDefeated: 0,
    shipsSunk: 0,
    hp: 100, food: 90, warm: 95,
    swordLvl: 1,
    res: { wood: 2, stone: 1, food: 3, gold: 0 },
    player: { x: 0, y: 0, z: 7, yaw: 0, walk: 0, swing: 0, role: 'man', isPirateCaptain: false },
    npcs: [],
    enemies: [],
    structs: [],
    ship: { owned: false, x: 0, z: -24.5, yaw: 1.4, hp: 100, maxHp: 100, dmg: 1, cd: 0 },
    enemyShips: [],
    balls: [],
    logs: ['Day 1: Rowan washed ashore alone on an uncharted island.'],
    activeEvent: null,
    terrain: buildIslandTerrain(1, 0),
    camIdx: 0,

    hasStruct(k) { return this.structs.some((s) => s.kind === k); },
    log(msg) { this.logs.unshift(msg); if (this.logs.length > 24) this.logs.pop(); },

    spawnCastaway(role, name, x, z) {
      const y = max(0, islandY(x, z, this.islandNum, this.biomeIdx));
      this.npcs.push({ role, name, x, y, z, yaw: 0, walk: 0, swing: 0, tx: x, tz: z, tmr: 1 });
      this.crewCount++;
    },

    spawnPirateRaid(n, withCaptain = false) {
      for (let i = 0; i < n; i++) {
        const a = -0.6 + i * 0.55;
        const x = sin(a) * 16, z = -16;
        this.enemies.push({
          role: (withCaptain && i === 0) ? 'captain' : 'pirate',
          name: (withCaptain && i === 0) ? 'Capt. Vane' : 'Pirate',
          x, y: 0.2, z, yaw: 0, walk: 0, swing: 0,
          hp: (withCaptain && i === 0) ? 7 : 3, cd: 1.0,
        });
      }
      if (!this.ship.owned) {
        this.enemyShips.push({ x: 0, z: -24.5, yaw: 1.4, hp: 99, maxHp: 99, isEnemy: true, anchored: true, cd: 2 });
      }
    },

    captureShip() {
      this.enemyShips = this.enemyShips.filter((s) => !s.anchored);
      this.ship.owned = true;
      this.ship.hp = 100;
      this.player.isPirateCaptain = true;
      this.res.gold += 35;
    },

    spawnEnemyShip() {
      const a = rnd() * TAU;
      this.enemyShips.push({
        x: this.ship.x + cos(a) * 34,
        z: this.ship.z + sin(a) * 34,
        yaw: a + PI, hp: 5 + floor(this.islandNum * 0.8), maxHp: 5 + floor(this.islandNum * 0.8),
        isEnemy: true, anchored: false, cd: 1.8,
      });
    },

    nextIsland() {
      this.islandNum++;
      this.biomeIdx = (this.islandNum - 1) % BIOMES.length;
      this.terrain = buildIslandTerrain(this.islandNum * 13 + 7, this.biomeIdx);
      this.structs = [{ kind: 'fire', x: 0, y: max(0.3, islandY(0, 2, this.islandNum, this.biomeIdx)), z: 2 }];
      this.enemies = [];
      this.enemyShips = [];
      this.mode = 'land';
      this.player.x = 0; this.player.z = 11;
      this.player.y = max(0, islandY(0, 11, this.islandNum, this.biomeIdx));
      this.ship.x = 0; this.ship.z = -24.5;
      this.npcs.forEach((n, i) => { n.x = (i - 1) * 2.2; n.z = 5; n.y = max(0, islandY(n.x, n.z, this.islandNum, this.biomeIdx)); });
      this.log(`Landed on Island #${this.islandNum} (${BIOMES[this.biomeIdx].name}).`);
    },

    canCraft(r) { return Object.entries(r.cost).every(([k, v]) => (this.res[k] || 0) >= v); },
    craft(id) {
      const r = RECIPES.find((x) => x.id === id);
      if (!r || !this.canCraft(r)) return false;
      for (const [k, v] of Object.entries(r.cost)) this.res[k] -= v;
      if (id === 'blade') this.swordLvl = 2;
      else if (id === 'hull') this.ship.hp = min(this.ship.maxHp, this.ship.hp + 40);
      else if (id === 'cann') this.ship.dmg++;
      else {
        const px = this.player.x + sin(this.player.yaw) * 2.2;
        const pz = this.player.z - cos(this.player.yaw) * 2.2;
        const py = max(0.15, islandY(px, pz, this.islandNum, this.biomeIdx));
        this.structs.push({ kind: id, x: px, y: py, z: pz });
      }
      if (sfx) sfx.chime();
      this.log(`Built ${r.name}.`);
      return true;
    },

    gather() {
      if (this.mode !== 'land') return;
      this.player.swing = 1.0;
      let best = null, bd = 3.4;
      for (const nd of this.terrain.nodes) {
        if (!nd.alive) continue;
        const d = hypot(nd.x - this.player.x, nd.z - this.player.z);
        if (d < bd) { bd = d; best = nd; }
      }
      if (!best) return;
      best.hp--;
      if (sfx) sfx.chop();
      if (best.hp <= 0) {
        best.alive = false;
        if (best.kind === 'tree') this.res.wood += 3;
        else if (best.kind === 'rock') this.res.stone += 2;
        else if (best.kind === 'bush') this.res.food += 2;
        else if (best.kind === 'crate') { this.res.wood += 2; this.res.gold += 10; this.res.food += 1; }
      }
    },

    strike() {
      if (this.mode === 'land') {
        this.player.swing = 1.0;
        if (sfx) sfx.hit();
        for (let i = this.enemies.length - 1; i >= 0; i--) {
          const e = this.enemies[i];
          if (hypot(e.x - this.player.x, e.z - this.player.z) < 3.1) {
            e.hp -= this.swordLvl;
            if (e.hp <= 0) {
              this.enemies.splice(i, 1);
              this.piratesDefeated++;
              this.res.gold += 8;
              this.log(`Defeated ${e.name}! (+8 Gold)`);
            }
          }
        }
      } else if (this.ship.cd <= 0) {
        this.ship.cd = 0.65;
        if (sfx) sfx.cannon();
        const rx = cos(this.ship.yaw), rz = sin(this.ship.yaw);
        for (const side of [-1, 1]) {
          this.balls.push({
            x: this.ship.x + rx * side * 1.4, y: 1.2, z: this.ship.z + rz * side * 1.4,
            vx: rx * side * 22, vy: 1.5, vz: rz * side * 22, fromPlayer: true, life: 2.2,
          });
        }
      }
    },

    eat() {
      if (this.res.food <= 0) return false;
      this.res.food--;
      this.food = min(100, this.food + 35);
      this.hp = min(100, this.hp + 20);
      if (sfx) sfx.chime();
      return true;
    },

    toggleSail() {
      if (!this.ship.owned) return;
      if (this.mode === 'land') {
        this.mode = 'sea';
        if (this.enemyShips.length === 0) this.spawnEnemyShip();
        this.activeEvent = SEA_STORIES[floor(rnd() * SEA_STORIES.length)];
      } else {
        if (hypot(this.ship.x, this.ship.z) < 30) {
          this.mode = 'land';
          this.player.x = 0; this.player.z = -12;
          this.player.y = max(0, islandY(0, -12, this.islandNum, this.biomeIdx));
        } else {
          this.nextIsland();
        }
      }
    },

    step(dt, input, env) {
      // 24h Clock progression
      if (this.liveClock) {
        this.hours = nowHours();
      } else {
        const prev = this.hours;
        this.hours = (this.hours + dt * 0.45) % 24;
        if (this.hours < prev) this.day++;
      }

      if (!this.started) return;

      // Survival decay
      this.food = max(0, this.food - dt * 0.25);
      const nearFire = this.structs.some((s) => (s.kind === 'fire' || s.kind === 'pyre') && hypot(s.x - this.player.x, s.z - this.player.z) < 6.5);
      if (env.isNight && !nearFire && this.mode === 'land') this.warm = max(0, this.warm - dt * 1.6);
      else this.warm = min(100, this.warm + dt * 3.5);
      if (this.food <= 0 || this.warm <= 0) this.hp = max(1, this.hp - dt * 1.2);

      // Player land / sea movement
      if (this.player.swing > 0) this.player.swing = max(0, this.player.swing - dt * 3.6);
      if (this.ship.cd > 0) this.ship.cd = max(0, this.ship.cd - dt);

      if (this.mode === 'land') {
        let dx = sin(input.camYaw) * input.mf + cos(input.camYaw) * input.mr;
        let dz = -cos(input.camYaw) * input.mf + sin(input.camYaw) * input.mr;
        const mag = hypot(dx, dz);
        if (mag > 0.01) {
          dx /= mag; dz /= mag;
          const nx = clamp(this.player.x + dx * 6.4 * dt, -20, 20);
          const nz = clamp(this.player.z + dz * 6.4 * dt, -20, 20);
          if (islandY(nx, nz, this.islandNum, this.biomeIdx) > -0.65) {
            this.player.x = nx; this.player.z = nz;
          }
          this.player.yaw = atan2(dx, -dz);
          this.player.walk += dt * 9.5;
        }
        this.player.y = max(-0.4, islandY(this.player.x, this.player.z, this.islandNum, this.biomeIdx));

        // Friendly NPC crew AI
        for (const n of this.npcs) {
          if (n.role === 'girl' && !this.girlJoined && hypot(n.x - this.player.x, n.z - this.player.z) < 2.8) {
            this.girlJoined = true;
            this.log('Lyra joined camp: "We build a signal pyre, then find a way off this rock."');
            if (sfx) sfx.chime();
          }
          n.tmr -= dt;
          if (n.tmr <= 0) {
            n.tmr = 2 + rnd() * 3;
            n.tx = clamp(this.player.x + rr(-5, 5), -14, 14);
            n.tz = clamp(this.player.z + rr(-5, 5), -14, 14);
          }
          let tx = n.tx, tz = n.tz;
          if (this.enemies.length) { tx = this.enemies[0].x; tz = this.enemies[0].z; }
          const d = hypot(tx - n.x, tz - n.z);
          if (d > 1.4) {
            n.x += ((tx - n.x) / d) * 3.2 * dt;
            n.z += ((tz - n.z) / d) * 3.2 * dt;
            n.yaw = atan2(tx - n.x, -(tz - n.z));
            n.walk += dt * 7;
          }
          if (this.enemies.length && d < 2.2) {
            n.swing = 0.8;
            if (rnd() < dt * 0.9) {
              this.enemies[0].hp--;
              if (this.enemies[0].hp <= 0) { this.enemies.shift(); this.piratesDefeated++; this.res.gold += 8; }
            }
          } else { n.swing = max(0, n.swing - dt * 3); }
          n.y = max(-0.2, islandY(n.x, n.z, this.islandNum, this.biomeIdx));
        }

        // Pirate enemy AI on land
        for (const e of this.enemies) {
          const d = hypot(this.player.x - e.x, this.player.z - e.z);
          if (d > 1.6) {
            e.x += ((this.player.x - e.x) / d) * 3.0 * dt;
            e.z += ((this.player.z - e.z) / d) * 3.0 * dt;
            e.yaw = atan2(this.player.x - e.x, -(this.player.z - e.z));
            e.walk += dt * 7;
          } else {
            e.cd -= dt;
            if (e.cd <= 0) { e.cd = 1.3; e.swing = 1.0; this.hp = max(1, this.hp - 6); if (sfx) sfx.hit(); }
          }
          e.swing = max(0, e.swing - dt * 3);
          e.y = max(-0.2, islandY(e.x, e.z, this.islandNum, this.biomeIdx));
        }

        // Night pirate skirmishes after Chapter 4
        if (env.isNight && this.chapterIdx >= 4 && this.enemies.length === 0 && rnd() < dt * 0.04) {
          this.spawnPirateRaid(2, false);
          this.log('Night raiders crept onto the beach!');
        }
      } else {
        // Sailing Pirate Ship mode!
        this.ship.yaw += input.mr * 1.45 * dt;
        const thrust = (0.35 + max(0, input.mf) * 0.95) * 11.0;
        this.ship.x += sin(this.ship.yaw) * thrust * dt;
        this.ship.z += -cos(this.ship.yaw) * thrust * dt;

        // Rival Pirate Ships AI
        for (let i = this.enemyShips.length - 1; i >= 0; i--) {
          const es = this.enemyShips[i];
          if (es.anchored) continue;
          const dx = this.ship.x - es.x, dz = this.ship.z - es.z;
          const d = hypot(dx, dz) || 1;
          const aim = atan2(dx, -dz);
          es.yaw = aim + (d < 16 ? 1.4 : 0);
          es.x += sin(es.yaw) * 6.5 * dt;
          es.z += -cos(es.yaw) * 6.5 * dt;
          es.cd -= dt;
          if (es.cd <= 0 && d < 28) {
            es.cd = 2.4;
            this.balls.push({ x: es.x, y: 1.2, z: es.z, vx: (dx / d) * 18, vy: 1.2, vz: (dz / d) * 18, fromPlayer: false, life: 2.2 });
          }
        }
      }

      // Cannonballs
      for (let i = this.balls.length - 1; i >= 0; i--) {
        const b = this.balls[i];
        b.life -= dt; b.vy -= 4.2 * dt;
        b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt;
        if (b.life <= 0 || b.y < -0.2) { this.balls.splice(i, 1); continue; }
        if (b.fromPlayer) {
          for (let j = this.enemyShips.length - 1; j >= 0; j--) {
            const es = this.enemyShips[j];
            if (!es.anchored && hypot(es.x - b.x, es.z - b.z) < 3.2) {
              es.hp -= this.ship.dmg;
              this.balls.splice(i, 1);
              if (es.hp <= 0) {
                this.enemyShips.splice(j, 1);
                this.shipsSunk++;
                this.res.gold += 30; this.res.wood += 8; this.res.food += 3;
                this.log('Sunk & plundered rival pirate ship! (+30 Gold, +8 Wood)');
                if (sfx) sfx.chime();
                this.activeEvent = SEA_STORIES[floor(rnd() * SEA_STORIES.length)];
              }
              break;
            }
          }
        } else if (hypot(this.ship.x - b.x, this.ship.z - b.z) < 2.8) {
          this.ship.hp = max(10, this.ship.hp - 8);
          this.balls.splice(i, 1);
          if (sfx) sfx.hit();
        }
      }

      // Chapter progression check
      const ch = CHAPTERS[this.chapterIdx];
      if (ch && ch.goal(this)) {
        ch.onComplete(this);
        this.chapterIdx++;
      }
    },
  };

  return g;
}
