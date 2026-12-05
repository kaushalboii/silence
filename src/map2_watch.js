// ============================================================================
// MAP 2 // THE DROWNED WATCH — Full Mechanics (Watch 1..3 + Leviathan Boss)
// Shared 3D Simulation supporting BOTH 2D Pixel View & 3D WebGL View
// ============================================================================
import { STORY_ART } from './story.js';
import { GAME_CONFIG } from './levels.config.js';
import { sfx } from './audio.js';

const { sin, cos, atan2, hypot, max, min, abs, floor, random, PI } = Math;

const BC = GAME_CONFIG.beacon;
export const LAMP_POS = { x: 0, y: BC.lampHeight, z: 0 };
export const MAX_OIL = BC.maxOil;
export const KRAKEN_MAX_HP = BC.krakenMaxHp;

export const TENTACLE_SPOTS = [
  { id: 0, x: -15.2, z: -5.8, side: -1 },
  { id: 1, x:  15.2, z: -5.8, side:  1 },
  { id: 2, x:  -9.6, z:  4.6, side: -1 },
  { id: 3, x:   9.6, z:  4.6, side:  1 },
];

export function createWatchState(startNight = 1) {
  const isBossStart = startNight === 3;
  const dw = {
    night: startNight,
    nightTime: 0,
    nightDur: startNight === 1 ? 82 : 90,
    panesLeft: 5,
    oil: 100,
    sputtering: false,
    isBurning: false,
    touchpadMode: false,
    rangeLv: 0,
    widthLv: 0,
    powerLv: 0,
    aimDir: { x: 0.88, y: -0.24, z: 0.41 },
    beamReach: 19,
    beamHalfAngle: (10 * PI) / 180,
    flareBoost: 0,
    flicker: 1,
    isSideView: false,
    sideT: 0,
    swingFrom: 0,
    swingTo: 0,
    swingElapsed: 0,
    isSwinging: false,
    dawnStarted: false,
    dawnT: 0,
    dawnCardActive: false,
    dawnCardTimer: 0,
    victory: false,
    gameOver: false,
    victoryT: 0,
    thingsBurned: 0,
    nightBurned: 0,
    nightUpgrades: 0,
    spawnCd: 0.9,
    flotsamCd: 6.5,
    lightningAlpha: 0,
    lightningCd: 5.5,
    shakeT: 0,
    shakeAmp: 0,
    crackFlash: 0,
    dangerClose: 0,
    bannerText: isBossStart ? 'WATCH III · LEVIATHAN OF THE SEAL' : 'WATCH I · VANE\'S TRENCH WAKES',
    bannerTimer: 4.0,
    severedCount: 0,
    krakenHp: KRAKEN_MAX_HP,
    finalPhase: false,
    headExposed: false,
    headX: 0,
    headY: -12,
    headZ: -17.5,
    headSlamCd: 11.0,
    headExposeT: 0,
    tentacles: TENTACLE_SPOTS.map((sp) => ({
      id: sp.id,
      x: sp.x,
      z: sp.z,
      side: sp.side,
      active: isBossStart,
      hp: 155,
      maxHp: 155,
      severed: false,
      slamCd: 7 + sp.id * 2.1,
      windup: 0,
      phase: sp.id * 1.4,
      burnHit: 0,
    })),
    creatures: [],
    flotsams: [],
    sparks: [],
    edgeWarnings: [],
  };

  if (!isBossStart) {
    // Immediate engaging opening encounters across Surface & Aerial lanes
    dw.creatures.push(
      { kind: 'drifter', x: 18.5, y: 0, z: 4.5, hp: 1.35, maxHp: 1.35, spd: 2.05, burn: 0, t: 0.4, yaw: -2.9 },
      { kind: 'drifter', x: -19.5, y: 0, z: -2.0, hp: 1.35, maxHp: 1.35, spd: 1.95, burn: 0, t: 1.6, yaw: 0.2 },
      { kind: 'moth', x: 14.0, y: 12.8, z: -1.5, hp: 1.0, maxHp: 1.0, spd: 2.35, burn: 0, t: 0.9, yaw: -2.5 },
    );
    dw.flotsams.push(
      { kind: 'cask', x: -10.5, y: 0, z: 3.2, hp: 1.1, maxHp: 1.1, age: 0, sinkT: 0, t: 0.2 },
      { kind: 'crate', x: 11.2, y: 0, z: -3.5, hp: 1.3, maxHp: 1.3, age: 0, sinkT: 0, t: 1.1 },
    );
  } else {
    dw.headY = -1.2;
  }

  return dw;
}

export function toggleWatchView(g) {
  const dw = g.watch;
  if (dw.gameOver || dw.victory || dw.dawnStarted) return;
  dw.isSideView = !dw.isSideView;
  dw.swingFrom = dw.sideT;
  dw.swingTo = dw.isSideView ? 1 : 0;
  dw.swingElapsed = 0;
  dw.isSwinging = true;
  if (sfx && g.settings.sfx) sfx.whoosh();
}

export function dismissDawnCard(g) {
  const dw = g.watch;
  if (!dw.dawnCardActive) return;
  dw.dawnCardActive = false;
  dw.dawnStarted = false;
  dw.dawnT = 0;
  dw.creatures = [];
  dw.flotsams = [];
  if (dw.night === 1) {
    dw.night = 2;
    dw.nightTime = 0;
    dw.nightDur = 90;
    dw.nightBurned = 0;
    dw.nightUpgrades = 0;
    dw.bannerText = 'WATCH II · THE ABYSSAL SURGE';
    dw.bannerTimer = 4.0;
    dw.spawnCd = 1.2;
  } else {
    g.activeLevel = 3;
    dw.night = 3;
    dw.nightTime = 0;
    dw.nightBurned = 0;
    dw.nightUpgrades = 0;
    dw.severedCount = 0;
    dw.krakenHp = KRAKEN_MAX_HP;
    dw.finalPhase = false;
    dw.headExposed = false;
    dw.headY = -10;
    dw.tentacles.forEach((t, i) => {
      t.active = true;
      t.severed = false;
      t.hp = t.maxHp;
      t.slamCd = 7.5 + i * 2.1;
      t.windup = 0;
    });
    dw.bannerText = 'LEVEL III · LEVIATHAN OF THE SEAL';
    dw.bannerTimer = 4.2;
    dw.lightningAlpha = 0.85;
    if (sfx && g.settings.sfx) sfx.thunder();
  }
}

export function collectNearestFlotsam(g) {
  const dw = g.watch;
  if (dw.flotsams.length === 0) return false;
  const f = dw.flotsams.shift();
  applyFlotsamReward(g, f);
  return true;
}

function applyFlotsamReward(g, f) {
  const dw = g.watch;
  dw.thingsBurned++;
  let msg = '+OIL!';
  let col = '#f2b33d';
  if (f.kind === 'cask') {
    dw.oil = min(MAX_OIL, dw.oil + 50);
    dw.sputtering = false;
  } else if (f.kind === 'crate') {
    if (dw.rangeLv < 4) { dw.rangeLv++; dw.nightUpgrades++; msg = '+RANGE!'; col = '#7ce0d6'; }
    else { dw.oil = min(MAX_OIL, dw.oil + 25); msg = '+25 OIL'; }
  } else if (f.kind === 'raft') {
    if (dw.widthLv < 4) { dw.widthLv++; dw.nightUpgrades++; msg = '+WIDTH!'; col = '#ffd43b'; }
    else { dw.oil = min(MAX_OIL, dw.oil + 25); msg = '+25 OIL'; }
  } else if (f.kind === 'chest') {
    if (dw.powerLv < 4) { dw.powerLv++; dw.nightUpgrades++; msg = '+POWER!'; col = '#ff8787'; }
    else { g.res.gold += 25; msg = '+25 GOLD'; }
  }
  g.res.gold += 8;
  g.addPopup(msg, f.x, f.y, f.z, col);
  if (sfx && g.settings.sfx) sfx.quest();
}

export function getWatchParams(dw, g) {
  const reach = (dw.isSideView ? BC.baseReachSide : BC.baseReachAbove)
    + dw.rangeLv * (dw.isSideView ? BC.reachPerUpgradeSide : BC.reachPerUpgradeAbove)
    + (g?.ship?.dmg || 1) * 1.1;
  const widthDeg = (dw.touchpadMode ? BC.touchpadWidthDeg : BC.baseWidthDeg) + dw.widthLv * BC.widthPerUpgradeDeg;
  const burnDps = (dw.touchpadMode ? BC.touchpadBurnDps : BC.baseBurnDps) + dw.powerLv * BC.dpsPerUpgrade + ((g?.ship?.dmg || 1) - 1) * 0.25;
  const oilDrain = dw.touchpadMode ? BC.touchpadOilDrainPerSec : BC.oilDrainPerSec;
  return { reach, widthDeg, halfRad: (widthDeg * PI) / 360, burnDps, oilDrain };
}

function pointInCone(tx, ty, tz, dw) {
  const vx = tx - LAMP_POS.x;
  const vy = ty - LAMP_POS.y;
  const vz = tz - LAMP_POS.z;
  const dist = hypot(vx, vy, vz);
  if (dist > dw.beamReach + 1.4 || dist < 0.1) return false;
  const nx = vx / dist, ny = vy / dist, nz = vz / dist;
  const dot = nx * dw.aimDir.x + ny * dw.aimDir.y + nz * dw.aimDir.z;
  const cosMax = cos(dw.beamHalfAngle + 0.08);
  return dot >= cosMax;
}

function crackPane(g, big = false) {
  const dw = g.watch;
  if (dw.gameOver || dw.dawnStarted || dw.victory) return;
  dw.panesLeft = max(0, dw.panesLeft - 1);
  dw.crackFlash = 0.85;
  dw.shakeT = big ? 0.55 : 0.3;
  dw.shakeAmp = big ? 1.2 : 0.55;
  if (sfx && g.settings.sfx) sfx.crack();
  g.notify(`LANTERN PANE CRACKED! (${dw.panesLeft}/5 remaining)`);
  if (dw.panesLeft <= 0) {
    dw.gameOver = true;
    dw.isBurning = false;
  }
}

export function stepWatch(dt, g, keys, aimNormX, aimNormY, burnHeld) {
  const dw = g.watch;
  if (dw.bannerTimer > 0) dw.bannerTimer = max(0, dw.bannerTimer - dt);
  if (dw.crackFlash > 0) dw.crackFlash = max(0, dw.crackFlash - dt * 2.4);
  if (dw.shakeT > 0) dw.shakeT = max(0, dw.shakeT - dt);
  if (dw.lightningAlpha > 0) dw.lightningAlpha = max(0, dw.lightningAlpha - dt * 2.1);

  if (dw.gameOver) return;

  // Victory transition after Leviathan defeat
  if (dw.victory) {
    dw.victoryT += dt;
    dw.dawnT = min(1, dw.dawnT + dt * 0.25);
    dw.isBurning = false;
    return;
  }

  // Smooth camera swing [Space]
  if (dw.isSwinging) {
    dw.swingElapsed += dt;
    const raw = min(1, dw.swingElapsed / 0.6);
    const eased = raw * raw * (3 - 2 * raw);
    dw.sideT = dw.swingFrom + (dw.swingTo - dw.swingFrom) * eased;
    if (raw >= 1) { dw.sideT = dw.swingTo; dw.isSwinging = false; }
  }

  // Dawn card pause between Watch 1->2->3
  if (dw.dawnStarted) {
    dw.dawnT = min(1, dw.dawnT + dt * 0.42);
    for (const c of dw.creatures) c.y -= 3.2 * dt;
    dw.creatures = dw.creatures.filter((c) => c.y > -18);
    if (dw.dawnT >= 1 && !dw.dawnCardActive) {
      dw.dawnCardActive = true;
      dw.dawnCardTimer = 3.8;
    }
    if (dw.dawnCardActive) {
      dw.dawnCardTimer -= dt;
      if (dw.dawnCardTimer <= 0) dismissDawnCard(g);
    }
    return;
  }

  // Beam aim calculation (Mouse normalized -1..1 OR WASD fallback)
  const kx = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
  const ky = (keys.KeyS || keys.ArrowDown ? 1 : 0) - (keys.KeyW || keys.ArrowUp ? 1 : 0);
  if (kx !== 0 || ky !== 0) {
    if (dw.sideT > 0.5) {
      const ang = atan2(dw.aimDir.y, dw.aimDir.x) - ky * 1.9 * dt;
      const sx = kx !== 0 ? (kx > 0 ? 0.92 : -0.92) : dw.aimDir.x;
      const len = hypot(sx, sin(ang), 0.02) || 1;
      dw.aimDir = { x: sx / len, y: sin(ang) / len, z: 0.02 };
    } else {
      const curYaw = atan2(dw.aimDir.z, dw.aimDir.x) + (kx * 2.2 + ky * 1.1) * dt;
      const dx = cos(curYaw) * 16, dz = sin(curYaw) * 16;
      const l = hypot(dx, -LAMP_POS.y, dz) || 1;
      dw.aimDir = { x: dx / l, y: -LAMP_POS.y / l, z: dz / l };
    }
  } else if (aimNormX !== null && aimNormY !== null) {
    if (dw.sideT > 0.5) {
      const worldX = aimNormX * 26;
      const worldY = clamp(-aimNormY * 14 + 2.5, -13, 18);
      const dx = worldX - LAMP_POS.x, dy = worldY - LAMP_POS.y, dz = 0;
      const l = hypot(dx, dy, dz) || 1;
      dw.aimDir = { x: dx / l, y: dy / l, z: 0 };
    } else {
      const worldX = aimNormX * 23;
      const worldZ = aimNormY * 16;
      const dx = worldX - LAMP_POS.x, dy = -LAMP_POS.y, dz = worldZ - LAMP_POS.z;
      const l = hypot(dx, dy, dz) || 1;
      dw.aimDir = { x: dx / l, y: dy / l, z: dz / l };
    }
  }

  const p = getWatchParams(dw, g);
  dw.beamReach = p.reach;
  dw.beamHalfAngle = p.halfRad;

  // Oil & burn state (exact sputter mechanic from beam_controller.gd)
  const wantBurn = burnHeld && !dw.isSwinging;
  const wasBurn = dw.isBurning;
  if (dw.sputtering) {
    dw.isBurning = false;
    dw.oil = min(MAX_OIL, dw.oil + 7 * dt);
    if (dw.oil >= 25) dw.sputtering = false;
  } else if (wantBurn && dw.oil > 0) {
    dw.isBurning = true;
    if (!wasBurn) {
      dw.flareBoost = 0.25;
      if (sfx && g.settings.sfx) sfx.flare();
    }
    dw.oil -= p.oilDrain * dt;
    if (dw.oil <= 0) {
      dw.oil = 0;
      dw.sputtering = true;
      dw.isBurning = false;
    }
  } else {
    dw.isBurning = false;
    dw.oil = min(MAX_OIL, dw.oil + 7 * dt);
  }
  if (dw.flareBoost > 0) dw.flareBoost = max(0, dw.flareBoost - dt);
  dw.flicker = dw.sputtering ? (sin(dw.nightTime * 34) > 0 ? 0.72 : 0.18) : 1.0;

  // Storm lightning pulses
  dw.lightningCd -= dt;
  if (dw.lightningCd <= 0 && dw.night < 3) {
    dw.lightningCd = 5.5 + random() * 6;
    dw.lightningAlpha = 0.55;
    if (sfx && g.settings.sfx) sfx.thunder();
  }

  // Watch timer
  dw.nightTime += dt;
  if (dw.night < 3 && dw.nightTime >= dw.nightDur) {
    dw.dawnStarted = true;
    dw.dawnT = 0;
    if (sfx && g.settings.sfx) sfx.quest();
    return;
  }

  // Spawn enemies
  dw.spawnCd -= dt;
  const maxMobs = dw.night === 3 ? 4 : 8 + dw.night * 4;
  if (dw.spawnCd <= 0 && dw.creatures.length < maxMobs) {
    dw.spawnCd = dw.night === 3 ? 6.5 : max(1.0, (dw.touchpadMode ? 2.8 : 2.15) - dw.night * 0.35);
    const side = random() < 0.5 ? -1 : 1;
    const pool = dw.night === 1
      ? ['drifter', 'skitter', 'ray', 'eel', 'moth']
      : dw.night === 2
      ? ['drifter', 'skitter', 'mossback', 'ray', 'eel', 'ember_moth']
      : ['drifter', 'eel', 'moth'];
    const kind = pool[floor(random() * pool.length)];
    const spdScale = dw.touchpadMode ? 0.8 : 1.0;
    let x = side * 22, y = 0, z = (random() - 0.5) * 10, hp = 1.35, spd = 1.9;
    if (kind === 'skitter') { hp = 0.85; spd = 2.9; }
    else if (kind === 'mossback') { hp = 3.2; spd = 1.2; }
    else if (kind === 'ray') { hp = 1.65; spd = 2.25; }
    else if (kind === 'eel') {
      y = -3.2 - random() * 6.5;
      z = (random() - 0.5) * 5;
      hp = 1.45;
      spd = 2.1;
    } else if (kind === 'moth' || kind === 'ember_moth') {
      y = 12 + random() * 6;
      z = (random() - 0.5) * 4;
      hp = kind === 'ember_moth' ? 1.2 : 0.95;
      spd = kind === 'ember_moth' ? 2.75 : 2.25;
    }
    dw.creatures.push({ kind, x, y, z, hp, maxHp: hp, spd: spd * spdScale, burn: 0, t: random() * 10, yaw: side > 0 ? PI : 0 });
  }

  // Spawn flotsam crates/casks
  dw.flotsamCd -= dt;
  if (dw.flotsamCd <= 0 && dw.flotsams.length < 3) {
    dw.flotsamCd = 9.5;
    const side = random() < 0.5 ? -1 : 1;
    const kinds = ['cask', 'cask', 'crate', 'raft', 'chest'];
    const kind = kinds[floor(random() * kinds.length)];
    dw.flotsams.push({ kind, x: side * (8.5 + random() * 7), y: 0, z: (random() - 0.5) * 7, hp: 1.2, maxHp: 1.2, age: 0, sinkT: 0, t: 0 });
  }

  // Update Flotsam
  for (let i = dw.flotsams.length - 1; i >= 0; i--) {
    const f = dw.flotsams[i];
    f.t += dt;
    f.age += dt;
    if (f.age > 15) f.y -= 1.8 * dt;
    if (f.y < -12) { dw.flotsams.splice(i, 1); continue; }
    if (dw.isBurning && pointInCone(f.x, f.y, f.z, dw)) {
      f.hp -= p.burnDps * dt;
      if (random() < dt * 10) dw.sparks.push({ x: f.x, y: f.y + 0.5, z: f.z, vx: (random() - 0.5) * 3, vy: 2.5, life: 0.45, col: '#f2b33d' });
      if (f.hp <= 0) {
        dw.flotsams.splice(i, 1);
        applyFlotsamReward(g, f);
      }
    }
  }

  // Update Creatures & Edge Warnings
  let minD = 99;
  const edge = { left: 0, right: 0, top: 0, bottom: 0 };
  for (let i = dw.creatures.length - 1; i >= 0; i--) {
    const c = dw.creatures[i];
    c.t += dt;
    const tx = 0;
    const ty = (c.kind === 'moth' || c.kind === 'ember_moth') ? LAMP_POS.y : c.kind === 'eel' ? -3.0 : 0;
    const tz = 0;
    const dx = tx - c.x, dy = ty - c.y, dz = tz - c.z;
    const dist = hypot(dx, dy, dz) || 1;
    c.x += (dx / dist) * c.spd * dt;
    c.y += (dy / dist) * c.spd * dt;
    c.z += (dz / dist) * c.spd * dt;
    c.yaw = atan2(dx, dz);

    const surfaceDist = hypot(c.x, c.z);
    if (surfaceDist < minD) minD = surfaceDist;

    // Off-screen or other-view amber edge warnings (matching Last Light's edge glow)
    const wStr = clamp(1 - dist / 22, 0.2, 1);
    if (c.kind === 'eel' && dw.sideT < 0.35) edge.bottom = max(edge.bottom, wStr);
    else if ((c.kind === 'moth' || c.kind === 'ember_moth') && dw.sideT < 0.25 && c.y > 8) edge.top = max(edge.top, wStr);
    else if (c.x < -14) edge.left = max(edge.left, wStr);
    else if (c.x > 14) edge.right = max(edge.right, wStr);

    if (dw.isBurning && pointInCone(c.x, c.y, c.z, dw)) {
      c.burn = min(1, c.burn + dt * 2.5);
      c.hp -= p.burnDps * dt;
      if (random() < dt * 14) dw.sparks.push({ x: c.x, y: c.y + 0.4, z: c.z, vx: (random() - 0.5) * 4, vy: 2.2 + random() * 2, life: 0.45, col: '#ff922b' });
      if (c.hp <= 0) {
        dw.creatures.splice(i, 1);
        dw.thingsBurned++;
        dw.nightBurned++;
        g.res.gold += 10;
        g.addPopup('+10G', c.x, c.y, c.z, '#ff922b');
        if (sfx && g.settings.sfx) sfx.burn();
        continue;
      }
    } else {
      c.burn = max(0, c.burn - dt * 0.6);
    }

    const hitDist = (c.kind === 'moth' || c.kind === 'ember_moth') ? 1.8 : 4.2;
    if (dist < hitDist) {
      dw.creatures.splice(i, 1);
      crackPane(g, false);
    }
  }
  dw.dangerClose = clamp(1 - (minD - 4.2) / 9, 0, 1);
  dw.edgeWarnings = edge;

  // Watch III Boss: Reliquary Leviathan (4 Tentacles + Crown Head)
  if (dw.night === 3) {
    if (!dw.finalPhase) {
      for (const t of dw.tentacles) {
        if (!t.active || t.severed) continue;
        t.phase += dt * 1.9;
        t.slamCd -= dt;
        t.windup = t.slamCd < 2.2 ? (2.2 - t.slamCd) / 2.2 : 0;
        if (t.slamCd <= 0) {
          t.slamCd = 11.5;
          t.windup = 0;
          crackPane(g, true);
        }
        const hitY = 3.2;
        if (dw.isBurning && pointInCone(t.x, hitY, t.z, dw)) {
          t.burnHit = 1;
          t.hp -= p.burnDps * 28 * dt;
          if (random() < dt * 16) dw.sparks.push({ x: t.x, y: hitY, z: t.z, vx: (random() - 0.5) * 5, vy: 3, life: 0.5, col: '#e64980' });
          if (t.hp <= 0) {
            t.severed = true;
            dw.severedCount++;
            dw.krakenHp = max(260, KRAKEN_MAX_HP - dw.severedCount * 185);
            dw.thingsBurned++;
            dw.shakeT = 0.35; dw.shakeAmp = 0.7;
            g.addPopup('TENTACLE SEVERED!', t.x, 2.5, t.z, '#f2b33d');
            if (sfx && g.settings.sfx) sfx.thunder();
            if (dw.severedCount >= 4) {
              dw.finalPhase = true;
              dw.headExposed = true;
              dw.headY = 2.6;
              dw.headSlamCd = 12.0;
              g.notify('ALL TENTACLES SEVERED! Sear the Leviathan Crown!');
            }
          }
        } else {
          t.burnHit = max(0, t.burnHit - dt * 3);
        }
      }
    } else {
      // Final phase: Kraken Head rises and circles
      dw.headExposeT += dt;
      dw.headX = sin(dw.headExposeT * 0.75) * 9.5;
      dw.headY = 2.8 + sin(dw.headExposeT * 2.1) * 0.4;
      dw.headZ = -14.5;
      dw.headSlamCd -= dt;
      if (dw.headSlamCd <= 0) {
        dw.headSlamCd = 12.0;
        crackPane(g, true);
      }
      if (dw.isBurning && pointInCone(dw.headX, dw.headY, dw.headZ, dw)) {
        dw.krakenHp -= p.burnDps * 42 * dt;
        if (random() < dt * 20) dw.sparks.push({ x: dw.headX, y: dw.headY + 1.2, z: dw.headZ, vx: (random() - 0.5) * 6, vy: 4, life: 0.55, col: '#ff6b9e' });
        if (dw.krakenHp <= 0) {
          dw.krakenHp = 0;
          dw.victory = true;
          dw.isBurning = false;
          dw.thingsBurned += 3;
          if (sfx && g.settings.sfx) sfx.quest();
          g.notify('THE BEACON HELD — DAWN BREAKS OVER THE RELIQUARY!');
        }
      }
    }
  }

  for (let i = dw.sparks.length - 1; i >= 0; i--) {
    const sp = dw.sparks[i];
    sp.x += sp.vx * dt; sp.y += sp.vy * dt;
    sp.life -= dt;
    if (sp.life <= 0) dw.sparks.splice(i, 1);
  }
}

function clamp(v, a, b) { return v < a ? a : v > b ? b : v; }

// ============================================================================
// Crisp 2D Pixel Art Projection of the SAME 3D Drowned Watch Simulation (Ctrl+2)
// ============================================================================
export function renderWatch2D(ctx, W, H, g, t) {
  const dw = g.watch;
  const cx = Math.floor(W / 2);
  const sideMode = dw.sideT >= 0.45;
  const dawn = dw.dawnT;

  // Sky / Abyss background
  const skyTop = dawn > 0.3 ? '#3b2434' : '#060c18';
  const skyLow = dawn > 0.3 ? '#a65e4e' : '#0c1c30';
  ctx.fillStyle = skyTop;
  ctx.fillRect(0, 0, W, H);
  ctx.fillStyle = skyLow;
  ctx.fillRect(0, Math.floor(H * 0.25), W, Math.floor(H * 0.25));

  if (sideMode) {
    const seaY = Math.floor(H * 0.5);
    // Upper stormy sky + Lower bioluminescent Abyss trench
    ctx.fillStyle = dawn > 0.3 ? '#124656' : '#041c2c';
    ctx.fillRect(0, seaY, W, H - seaY);
    // Underwater kelp blades & light shafts
    for (let k = 0; k < 14; k++) {
      const kx = ((k * 37 + 14) % W);
      const sway = Math.round(sin(t * 1.4 + k) * 3);
      ctx.fillStyle = '#073545';
      ctx.fillRect(kx + sway, seaY + 26, 4, H - seaY - 20);
      ctx.fillStyle = '#125c6b';
      ctx.fillRect(kx + sway + 1, seaY + 34, 2, H - seaY - 30);
    }
    ctx.fillStyle = '#38bdf8';
    ctx.fillRect(0, seaY, W, 2);

    // Crag pillar + underwater rock
    ctx.fillStyle = '#14232d';
    ctx.fillRect(cx - 24, seaY, 48, H - seaY);
    ctx.fillStyle = '#1c3844';
    ctx.fillRect(cx - 20, seaY + 12, 6, 8);
    ctx.fillRect(cx + 12, seaY + 36, 6, 8);
    drawLighthouseCrag(ctx, cx, seaY, dw.panesLeft, t);

    const lampX = cx, lampY = seaY - 52;
    drawBeam2D(ctx, lampX, lampY, atan2(-dw.aimDir.y, dw.aimDir.x), dw.isBurning ? 260 : 190, dw.beamHalfAngle, dw.isBurning, dw.flicker);

    for (const f of dw.flotsams) drawFlotsam2D(ctx, cx + Math.round(f.x * 10), seaY - Math.round(f.y * 8), f);
    for (const c of dw.creatures) {
      const sx = cx + Math.round(c.x * 10);
      const sy = seaY - Math.round(c.y * 8);
      drawCreature2D(ctx, sx, sy, c, t);
    }
    if (dw.night === 3) drawBoss2D(ctx, cx, seaY, dw, t, true);
  } else {
    // Aerial 55deg storm ocean view
    ctx.fillStyle = dawn > 0.35 ? '#103546' : '#061524';
    ctx.fillRect(0, 0, W, H);
    for (let y = 16; y < H; y += 22) {
      for (let x = ((y * 7) % 32); x < W; x += 48) {
        ctx.fillStyle = '#164259';
        ctx.fillRect(x + Math.round(sin(t * 1.4 + y) * 3), y, 16, 2);
      }
    }
    const seaY = Math.floor(H * 0.54);
    drawLighthouseCrag(ctx, cx, seaY, dw.panesLeft, t);
    const lampX = cx, lampY = seaY - 52;
    drawBeam2D(ctx, lampX, lampY, atan2(dw.aimDir.z * 0.85, dw.aimDir.x), dw.isBurning ? 245 : 185, dw.beamHalfAngle, dw.isBurning, dw.flicker);

    for (const f of dw.flotsams) drawFlotsam2D(ctx, cx + Math.round(f.x * 10), seaY + Math.round(f.z * 9), f);
    for (const c of dw.creatures) {
      const sx = cx + Math.round(c.x * 10);
      const sy = seaY + Math.round(c.z * 9) - Math.round(c.y * 4);
      drawCreature2D(ctx, sx, sy, c, t);
    }
    if (dw.night === 3) drawBoss2D(ctx, cx, seaY, dw, t, false);
  }

  for (const sp of dw.sparks) {
    ctx.fillStyle = sp.col;
    ctx.fillRect(cx + Math.round(sp.x * 10), Math.floor(H * 0.54) + Math.round(sp.z * 8) - Math.round(sp.y * 5), 2, 2);
  }

  // Slanted storm rain
  if (dawn < 0.7) {
    ctx.fillStyle = 'rgba(170,210,235,0.28)';
    for (let i = 0; i < 42; i++) {
      const rx = ((i * 59 + Math.floor(t * 170)) % (W + 40)) - 20;
      const ry = ((i * 41 + Math.floor(t * 250)) % (H + 20)) - 10;
      ctx.fillRect(rx, ry, 1, 7);
    }
  }
  if (dw.lightningAlpha > 0.02) {
    ctx.fillStyle = `rgba(215,235,255,${dw.lightningAlpha * 0.35})`;
    ctx.fillRect(0, 0, W, H);
  }
  if (dw.crackFlash > 0.02) {
    ctx.fillStyle = `rgba(255,248,232,${dw.crackFlash * 0.4})`;
    ctx.fillRect(0, 0, W, H);
  }
}

function drawBeam2D(ctx, lx, ly, ang, len, halfAng, isBurn, flicker) {
  ctx.save();
  ctx.globalCompositeOperation = 'lighter';
  const a = (isBurn ? 0.32 : 0.14) * flicker;
  ctx.fillStyle = isBurn ? `rgba(255,212,110,${a})` : `rgba(242,179,61,${a})`;
  ctx.beginPath();
  ctx.moveTo(lx, ly);
  ctx.lineTo(lx + cos(ang - halfAng) * len, ly + sin(ang - halfAng) * len);
  ctx.lineTo(lx + cos(ang + halfAng) * len, ly + sin(ang + halfAng) * len);
  ctx.closePath();
  ctx.fill();
  ctx.restore();
}

function drawFlotsam2D(ctx, x, y, f) {
  const cols = { cask: '#b86f28', crate: '#d4a359', raft: '#7f5539', chest: '#f2b33d' };
  ctx.fillStyle = '#070b12';
  ctx.fillRect(x - 6, y - 5, 12, 10);
  ctx.fillStyle = cols[f.kind] || '#b86f28';
  ctx.fillRect(x - 5, y - 4, 10, 8);
  ctx.fillStyle = '#fde68a';
  ctx.fillRect(x - 4, y - 2, 8, 2);
}

function drawCreature2D(ctx, sx, sy, c, t) {
  const kindMap = { drifter: 'eel', skitter: 'crab', mossback: 'maw', ray: 'ray', eel: 'eel', moth: 'moth', ember_moth: 'moth' };
  drawMonster(ctx, sx, sy, kindMap[c.kind] || 'angler', t + c.t, c.burn > 0.1);
}

function drawBoss2D(ctx, cx, seaY, dw, t, sideMode) {
  drawKraken(ctx, cx, seaY, dw.tentacles.map((tk) => ({
    x: cx + tk.x * 10,
    y: sideMode ? seaY + 12 : seaY + tk.z * 9,
    severed: tk.severed,
    burnPct: tk.burnHit,
  })), dw.finalPhase ? { active: true, x: cx + dw.headX * 10, y: sideMode ? seaY - dw.headY * 6 : seaY + dw.headZ * 7 } : { active: false }, t);
}
