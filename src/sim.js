// ============================================================================
// SILENCE // Exact 1:1 Simulation of last-light-copy
// Nights 0 (Tutorial) -> 1 -> 2 -> 3 (4-Tentacle & Head Kraken Boss)
// ============================================================================
const { sin, cos, atan2, hypot, max, min, abs, floor, PI } = Math;

export const CFG = {
  LAMP_Y: 6.6,
  ISLAND_RADIUS: 4.6,
  SWING_DURATION: 0.6,
  NIGHT_DURATION: 90.0,
  DAWN_DURATION: 5.0,
  DAWN_CARD_HOLD: 3.4,
  NIGHT_FALL_TRANSITION: 2.2,

  BASE_REACH_ABOVE: 18.0,
  BASE_REACH_SIDE: 30.0,
  BASE_WIDTH_DEG: 20.0,
  BASE_BURN_DPS: 1.3,
  MAX_OIL: 100.0,
  OIL_DRAIN_PER_SEC: 14.0,
  OIL_REFILL_PER_SEC: 7.0,
  SPUTTER_RECOVER_OIL: 25.0,
  RANGE_STEP: 4.0,
  WIDTH_STEP_DEG: 6.0,
  POWER_STEP: 0.55,
  MAX_UPGRADE_LV: 4,

  KRAKEN_MAX_HP: 1000.0,
  KRAKEN_FINAL_PHASE_HP: 260.0,
  WEAK_POINT_DAMAGE: 40.0,
  TENTACLE_SEVER_DAMAGE: 65.0,
  HEAD_BURN_DPS_MULT: 36.0,
  HEAD_ATTACK_INTERVAL: 12.0,
};

const TENTACLE_POS = [
  { x: -15.2, z: -5.8 },
  { x: 15.2, z: -5.8 },
  { x: -9.6, z: 4.6 },
  { x: 9.6, z: 4.6 },
];

export function createSilenceSim(sfx) {
  const s = {
    inMenu: true,
    night: 0, // 0 = Tutorial, 1, 2, 3 = Kraken
    nightTime: 0,
    nightDur: CFG.NIGHT_DURATION,
    nightFallT: 0,

    panesLeft: 5,
    thingsBurned: 0,
    nightBurned: 0,
    nightUpgrades: 0,
    gameOver: false,
    dawnStarted: false,
    dawnElapsed: 0,
    dawnT: 0,
    dawnCardActive: false,
    dawnCardElapsed: 0,
    victoryStarted: false,
    victoryElapsed: 0,

    // View swing (0 = 55deg above, 1 = 0deg underwater cutaway)
    isSideView: false,
    sideT: 0,
    swingFrom: 0,
    swingTo: 0,
    swingElapsed: 0,
    isSwinging: false,
    camLean: { x: 0, y: 0, z: 0 },

    // Lighthouse Sunfire Beam
    oil: CFG.MAX_OIL,
    sputtering: false,
    isBurning: false,
    rangeLv: 0,
    widthLv: 0,
    powerLv: 0,
    aimDir: { x: 0.85, y: -0.25, z: -0.2 },
    beamReach: CFG.BASE_REACH_ABOVE,
    beamHalfAngle: (CFG.BASE_WIDTH_DEG * 0.5) * PI / 180,
    flicker: 1.0,
    dangerClose: 0.0,

    // Storm FX & UI state
    bannerText: '',
    bannerAlpha: 0,
    bannerTimer: 0,
    lightningAlpha: 0,
    lightningNext: 12,
    crackFlash: 0,
    shakeT: 0,
    shakeDur: 0.28,
    shakeAmp: 0,
    edgeWarnings: { left: 0, right: 0, top: 0, bottom: 0 },
    popups: [],

    // Tutorial state
    tutStep: 0, // 1..8
    tutCaptionIcon: 'none', // 'none' | 'lmb' | 'space'
    tutCaptionText: '',

    // Entities
    creatures: [],
    flotsams: [],
    spawnTimer: 0.6,
    flotsamTimer: 12,
    surgeTimer: 55,

    // Kraken state (Night 3)
    krakenHp: CFG.KRAKEN_MAX_HP,
    severedCount: 0,
    finalPhase: false,
    headX: 0,
    headY: -12,
    headZ: -17.5,
    headSlamCd: CFG.HEAD_ATTACK_INTERVAL,
    tentacles: [],
  };

  function shake(amp, dur) {
    if (amp >= s.shakeAmp * (s.shakeT / max(0.01, s.shakeDur))) {
      s.shakeAmp = amp;
      s.shakeDur = dur;
      s.shakeT = dur;
    }
  }

  function addPopup(x, y, z, text, color = '#f2b33d') {
    s.popups.push({ x, y, z, text, color, life: 1.35, maxLife: 1.35 });
  }

  function spawnCreature(kind, x, y, z, options = {}) {
    const isAir = kind === 'moth' || kind === 'ember_moth';
    const isSub = kind === 'eel' || kind === 'gloom_eel' || kind === 'ray';
    const hpMap = {
      drifter: 1.05, moth: 0.9, ember_moth: 1.45,
      eel: 1.25, gloom_eel: 1.5, ray: 1.4,
      skitter: 0.55, mossback: 2.35, angler: 1.65,
    };
    const spdMap = {
      drifter: 1.35, moth: 1.9, ember_moth: 2.25,
      eel: 2.0, gloom_eel: 2.15, ray: 1.7,
      skitter: 2.55, mossback: 0.95, angler: 1.5,
    };
    s.creatures.push({
      id: Math.random().toString(36).slice(2),
      kind,
      x, y, z,
      vx: 0, vz: 0,
      hp: options.hp ?? (hpMap[kind] || 1.2),
      maxHp: options.hp ?? (hpMap[kind] || 1.2),
      speed: options.speed ?? (spdMap[kind] || 1.5),
      harmless: !!options.harmless,
      isAir,
      isSub,
      yaw: atan2(-x, -z),
      phase: Math.random() * 6.28,
      burn: 0,
      burningNow: false,
      dead: false,
    });
  }

  function spawnFlotsam(kind, x, z, floatDur = 24) {
    s.flotsams.push({
      id: Math.random().toString(36).slice(2),
      kind,
      x, y: 0, z,
      burn: 0,
      needBurn: kind === 'chest' ? 1.35 : 0.9,
      floatDur,
      age: 0,
      sinking: false,
      broken: false,
      t: Math.random() * 6.28,
    });
  }

  function initTentacles() {
    s.tentacles = TENTACLE_POS.map((p, i) => ({
      id: i,
      x: p.x,
      z: p.z,
      hp: 100,
      severed: false,
      active: true,
      slamCd: 7 + i * 2.4,
      slamTimer: 0,
      windup: 0,
      burnHit: 0,
      phase: i * 1.4,
    }));
  }

  function resetRunState(targetNight = 0) {
    s.inMenu = false;
    s.night = targetNight;
    s.nightTime = 0;
    s.nightDur = CFG.NIGHT_DURATION;
    s.nightFallT = 0;

    s.panesLeft = 5;
    s.thingsBurned = 0;
    s.nightBurned = 0;
    s.nightUpgrades = 0;
    s.gameOver = false;
    s.dawnStarted = false;
    s.dawnElapsed = 0;
    s.dawnT = 0;
    s.dawnCardActive = false;
    s.dawnCardElapsed = 0;
    s.victoryStarted = false;
    s.victoryElapsed = 0;

    s.isSideView = false;
    s.sideT = 0;
    s.swingFrom = 0;
    s.swingTo = 0;
    s.swingElapsed = 0;
    s.isSwinging = false;
    s.camLean = { x: 0, y: 0, z: 0 };

    s.oil = CFG.MAX_OIL;
    s.sputtering = false;
    s.isBurning = false;
    s.rangeLv = 0;
    s.widthLv = 0;
    s.powerLv = 0;
    s.dangerClose = 0;
    s.crackFlash = 0;
    s.shakeT = 0;
    s.popups.length = 0;
    s.creatures.length = 0;
    s.flotsams.length = 0;

    s.krakenHp = CFG.KRAKEN_MAX_HP;
    s.severedCount = 0;
    s.finalPhase = false;
    s.headY = -12;
    s.headSlamCd = CFG.HEAD_ATTACK_INTERVAL;
    s.tentacles.length = 0;

    if (targetNight === 0) {
      beginTutorialStep(1);
    } else if (targetNight === 1) {
      beginNight(1);
    } else if (targetNight === 2) {
      beginNight(2);
    } else {
      beginNight(3);
    }
  }

  function beginTutorialStep(step) {
    s.tutStep = step;
    s.creatures.length = 0;
    if (step === 1) {
      s.bannerText = 'THE KEEP';
      s.bannerTimer = 3.0;
      s.tutCaptionIcon = 'lmb';
      s.tutCaptionText = 'Hold Left Click and sweep the beam over the horror.';
      spawnCreature('drifter', 14.5, 0, 2.0, { speed: 0.72, harmless: true });
    } else if (step === 2) {
      s.tutCaptionIcon = 'lmb';
      s.tutCaptionText = 'Burn them before they crack the lantern panes.';
      spawnCreature('drifter', -14.5, 0, -2.5, { speed: 0.78, harmless: true });
      spawnCreature('drifter', 15.0, 0, 4.0, { speed: 0.78, harmless: true });
    } else if (step === 3) {
      s.tutCaptionIcon = 'space';
      s.tutCaptionText = 'to look below the waterline for diving threats.';
      spawnCreature('eel', -16.0, -5.2, 0.0, { speed: 0.88, harmless: true });
    } else if (step === 4) {
      s.tutCaptionIcon = 'lmb';
      s.tutCaptionText = 'Burn the Shadow Eel while underwater.';
      if (!s.creatures.length) spawnCreature('eel', -15.5, -5.2, 0.0, { speed: 0.85, harmless: true });
    } else if (step === 5) {
      s.tutCaptionIcon = 'none';
      s.tutCaptionText = 'Aim upward to incinerate flying moths in the storm.';
      spawnCreature('moth', 15.0, 14.5, 0.0, { speed: 1.45, harmless: true });
    } else if (step === 6) {
      s.tutCaptionIcon = 'space';
      s.tutCaptionText = 'to return above the waves for surface horrors.';
      spawnCreature('drifter', -15.0, 0, 1.5, { speed: 0.8, harmless: true });
    } else if (step === 7) {
      s.tutCaptionIcon = 'lmb';
      s.tutCaptionText = 'Break floating flotsam to salvage lamp upgrades & oil.';
      spawnFlotsam('crate', 10.2, 2.0, 30);
    } else if (step === 8) {
      s.tutCaptionIcon = 'none';
      s.tutCaptionText = 'Survive until dawn.';
      if (s.isSideView) toggleView();
      beginDawn();
    }
  }

  function beginNight(n) {
    s.night = n;
    s.nightTime = 0;
    s.nightBurned = 0;
    s.nightUpgrades = 0;
    s.dawnStarted = false;
    s.dawnElapsed = 0;
    s.dawnT = 0;
    s.dawnCardActive = false;
    s.nightFallT = 1.0;
    s.spawnTimer = 0.9;
    s.flotsamTimer = 11.0;
    s.surgeTimer = 50.0;
    s.creatures.length = 0;
    s.flotsams.length = 0;

    if (n === 1) {
      s.bannerText = 'NIGHT I';
      s.bannerTimer = 4.2;
      s.tutCaptionText = '';
      if (sfx?.nightStart) sfx.nightStart();
    } else if (n === 2) {
      s.bannerText = 'NIGHT II · THE STORM DEEPENS';
      s.bannerTimer = 4.5;
      if (sfx?.nightStart) sfx.nightStart();
    } else {
      s.bannerText = 'NIGHT III · THE KRAKEN';
      s.bannerTimer = 5.2;
      s.krakenHp = CFG.KRAKEN_MAX_HP;
      s.severedCount = 0;
      s.finalPhase = false;
      s.headY = -12;
      initTentacles();
      if (sfx?.roar) sfx.roar();
    }
  }

  function skipTutorialToNight1() {
    if (s.night !== 0 || s.inMenu) return;
    s.tutStep = 0;
    s.tutCaptionText = '';
    beginNight(1);
  }

  function enterMenu() {
    s.inMenu = true;
    s.creatures.length = 0;
    s.flotsams.length = 0;
    s.tentacles.length = 0;
    s.isSideView = false;
    s.sideT = 0;
    s.isBurning = false;
  }

  function toggleView() {
    if (s.inMenu || s.gameOver || s.dawnStarted || s.victoryStarted) return;
    s.isSideView = !s.isSideView;
    s.swingFrom = s.sideT;
    s.swingTo = s.isSideView ? 1 : 0;
    s.swingElapsed = 0;
    s.isSwinging = true;
    if (sfx?.whoosh) sfx.whoosh();
  }

  function beginDawn() {
    s.dawnStarted = true;
    s.dawnElapsed = 0;
    s.dawnCardActive = false;
    s.dawnCardElapsed = 0;
    s.isBurning = false;
    if (s.isSideView) {
      s.isSideView = false;
      s.swingFrom = s.sideT;
      s.swingTo = 0;
      s.swingElapsed = 0;
      s.isSwinging = true;
    }
    if (sfx?.dawn) sfx.dawn();
  }

  function advanceFromDawnCard() {
    if (!s.dawnCardActive) return;
    s.dawnCardActive = false;
    s.dawnStarted = false;
    if (s.night === 0) beginNight(1);
    else if (s.night === 1) beginNight(2);
    else beginNight(3);
  }

  function damagePane(bigShake = false) {
    if (s.night === 0 || s.gameOver || s.dawnStarted || s.victoryStarted) return;
    s.panesLeft = max(0, s.panesLeft - 1);
    s.crackFlash = 0.85;
    shake(bigShake ? 1.25 : 0.55, bigShake ? 0.55 : 0.28);
    if (sfx?.crack) sfx.crack();
    if (s.panesLeft <= 0) {
      s.gameOver = true;
      s.isBurning = false;
    }
  }

  function awardFlotsam(f) {
    f.broken = true;
    let msg = '+OIL!';
    let col = '#f2b33d';
    if (f.kind === 'barrel' || f.kind === 'cask') {
      s.oil = min(CFG.MAX_OIL, s.oil + 46);
      s.sputtering = false;
    } else if (f.kind === 'crate') {
      if (s.rangeLv < CFG.MAX_UPGRADE_LV) { s.rangeLv++; s.nightUpgrades++; msg = '+RANGE!'; col = '#4f8c84'; }
      else msg = 'RANGE MAX';
    } else if (f.kind === 'raft') {
      if (s.widthLv < CFG.MAX_UPGRADE_LV) { s.widthLv++; s.nightUpgrades++; msg = '+WIDTH!'; col = '#48cae4'; }
      else msg = 'WIDTH MAX';
    } else if (f.kind === 'chest') {
      if (s.powerLv < CFG.MAX_UPGRADE_LV) { s.powerLv++; s.nightUpgrades++; msg = '+POWER!'; col = '#f2b33d'; }
      else msg = 'POWER MAX';
    }
    addPopup(f.x, f.y + 1.0, f.z, msg, col);
    if (sfx?.pickup) sfx.pickup();
  }

  function pickSpawn() {
    const r = Math.random();
    let kind = 'drifter';
    if (s.night === 1) {
      if (s.nightTime < 8) kind = 'drifter';
      else if (r < 0.34) kind = 'drifter';
      else if (r < 0.52) kind = 'skitter';
      else if (r < 0.68) kind = 'ray';
      else if (r < 0.84) kind = 'eel';
      else kind = r < 0.92 ? 'moth' : 'ember_moth';
    } else {
      if (r < 0.22) kind = 'drifter';
      else if (r < 0.38) kind = 'mossback';
      else if (r < 0.54) kind = 'skitter';
      else if (r < 0.68) kind = 'ray';
      else if (r < 0.84) kind = r < 0.76 ? 'eel' : 'angler';
      else kind = 'ember_moth';
    }
    const side = Math.random() < 0.5 ? 1 : -1;
    const ang = (side > 0 ? 0 : PI) + (Math.random() - 0.5) * 0.68;
    const dist = 26 + Math.random() * 8;
    const x = cos(ang) * dist;
    const z = sin(ang) * dist * 0.55;
    const y = (kind === 'moth' || kind === 'ember_moth') ? (12 + Math.random() * 6)
      : (kind === 'eel' || kind === 'gloom_eel' || kind === 'ray' || kind === 'angler') ? (-4.5 - Math.random() * 8.5)
      : 0;
    spawnCreature(kind, x, y, z);
  }

  function step(dt, aimNormX, aimNormY, burnHeld) {
    const safeDt = min(0.05, max(0.001, dt));

    if (s.inMenu) {
      const a = performance.now() * 0.00045;
      s.aimDir = { x: cos(a), y: -0.22, z: sin(a) };
      s.isBurning = false;
      return;
    }

    if (s.bannerTimer > 0) {
      s.bannerTimer = max(0, s.bannerTimer - safeDt);
      s.bannerAlpha = min(1, s.bannerTimer * 1.4);
    } else {
      s.bannerAlpha = max(0, s.bannerAlpha - safeDt * 1.6);
    }

    if (s.crackFlash > 0) s.crackFlash = max(0, s.crackFlash - safeDt * 2.4);
    if (s.shakeT > 0) s.shakeT = max(0, s.shakeT - safeDt);

    s.lightningNext -= safeDt;
    if (s.lightningNext <= 0) {
      s.lightningNext = 10 + Math.random() * 14;
      s.lightningAlpha = 0.85;
      if (sfx?.thunder) sfx.thunder();
    }
    if (s.lightningAlpha > 0) s.lightningAlpha = max(0, s.lightningAlpha - safeDt * 2.8);

    // Popups lifetime
    for (let i = s.popups.length - 1; i >= 0; i--) {
      s.popups[i].life -= safeDt;
      s.popups[i].y += safeDt * 1.25;
      if (s.popups[i].life <= 0) s.popups.splice(i, 1);
    }

    // View swing interpolation
    if (s.isSwinging) {
      s.swingElapsed += safeDt;
      const u = min(1, s.swingElapsed / CFG.SWING_DURATION);
      const ease = u * u * (3 - 2 * u);
      s.sideT = s.swingFrom + (s.swingTo - s.swingFrom) * ease;
      if (u >= 1) {
        s.sideT = s.swingTo;
        s.isSwinging = false;
      }
    }

    if (s.gameOver) return;

    if (s.victoryStarted) {
      s.victoryElapsed += safeDt;
      s.dawnT = min(1, s.dawnT + safeDt * 0.25);
      return;
    }

    if (s.dawnStarted) {
      if (!s.dawnCardActive) {
        s.dawnElapsed += safeDt;
        s.dawnT = min(1, s.dawnElapsed / CFG.DAWN_DURATION);
        // Sink remaining enemies
        for (const c of s.creatures) c.y -= 3.2 * safeDt;
        s.creatures = s.creatures.filter((c) => c.y > -22);
        if (s.dawnT >= 1) {
          if (s.night === 0) {
            s.dawnStarted = false;
            beginNight(1);
          } else {
            s.dawnCardActive = true;
            s.dawnCardElapsed = 0;
          }
        }
      } else {
        s.dawnCardElapsed += safeDt;
        if (s.dawnCardElapsed >= CFG.DAWN_CARD_HOLD) advanceFromDawnCard();
      }
      return;
    }

    if (s.nightFallT > 0) {
      s.nightFallT = max(0, s.nightFallT - safeDt / CFG.NIGHT_FALL_TRANSITION);
      s.dawnT = s.nightFallT;
    }

    // Aim vector computed cleanly from normalized cursor position (-1..1)
    if (!s.isSideView) {
      const tx = aimNormX * 22.0;
      const tz = aimNormY * 14.0 - 1.5;
      const ty = aimNormY < -0.58 ? 8.5 + (-0.58 - aimNormY) * 16.0 : 0.2;
      const dx = tx, dy = ty - CFG.LAMP_Y, dz = tz;
      const len = hypot(dx, dy, dz) || 1;
      s.aimDir = { x: dx / len, y: dy / len, z: dz / len };
    } else {
      const tx = aimNormX * 26.0;
      const ty = -aimNormY * 14.0;
      const dx = tx, dy = ty - CFG.LAMP_Y;
      const len = hypot(dx, dy) || 1;
      s.aimDir = { x: dx / len, y: dy / len, z: 0 };
    }

    // Smooth camera lean toward aim
    const leanTargetX = s.aimDir.x * (s.isSideView ? 1.2 : 1.6);
    const leanTargetY = s.isSideView ? s.aimDir.y * 1.2 : 0;
    const leanTargetZ = s.isSideView ? 0 : s.aimDir.z * 1.6;
    const la = 1 - Math.exp(-safeDt * 5.5);
    s.camLean.x += (leanTargetX - s.camLean.x) * la;
    s.camLean.y += (leanTargetY - s.camLean.y) * la;
    s.camLean.z += (leanTargetZ - s.camLean.z) * la;

    // Oil & burn mechanics
    s.beamReach = (s.isSideView ? CFG.BASE_REACH_SIDE : CFG.BASE_REACH_ABOVE) + s.rangeLv * CFG.RANGE_STEP;
    s.beamHalfAngle = ((CFG.BASE_WIDTH_DEG + s.widthLv * CFG.WIDTH_STEP_DEG) * 0.5) * PI / 180;
    const burnDps = CFG.BASE_BURN_DPS * (1 + s.powerLv * CFG.POWER_STEP);

    if (burnHeld && !s.sputtering && !s.isSwinging) {
      s.isBurning = true;
      s.oil = max(0, s.oil - CFG.OIL_DRAIN_PER_SEC * safeDt);
      if (s.oil <= 0) s.sputtering = true;
    } else {
      s.isBurning = false;
      s.oil = min(CFG.MAX_OIL, s.oil + CFG.OIL_REFILL_PER_SEC * safeDt);
      if (s.sputtering && s.oil >= CFG.SPUTTER_RECOVER_OIL) s.sputtering = false;
    }
    s.flicker = s.sputtering ? 0.45 + 0.45 * abs(sin(performance.now() * 0.025))
      : 0.92 + 0.08 * sin(performance.now() * 0.011);

    // Night progression & spawns
    if (s.night === 1 || s.night === 2) {
      s.nightTime = min(s.nightDur, s.nightTime + safeDt);
      if (s.nightTime >= s.nightDur) {
        beginDawn();
        return;
      }
      s.spawnTimer -= safeDt;
      if (s.spawnTimer <= 0 && s.creatures.length < 36) {
        pickSpawn();
        s.spawnTimer = (s.night === 1 ? 2.6 : 2.1) * (0.75 + Math.random() * 0.55);
      }
      s.flotsamTimer -= safeDt;
      if (s.flotsamTimer <= 0 && s.flotsams.length < 2) {
        const kinds = ['barrel', 'crate', 'raft', 'chest'];
        const fk = kinds[floor(Math.random() * kinds.length)];
        const side = Math.random() < 0.5 ? 1 : -1;
        spawnFlotsam(fk, side * (8 + Math.random() * 7), (Math.random() - 0.5) * 9);
        s.flotsamTimer = 11 + Math.random() * 6;
      }
    } else if (s.night === 3) {
      s.nightTime += safeDt;
      s.flotsamTimer -= safeDt;
      if (s.flotsamTimer <= 0 && s.flotsams.length < 2) {
        const side = Math.random() < 0.5 ? 1 : -1;
        spawnFlotsam(Math.random() < 0.55 ? 'barrel' : 'crate', side * (8 + Math.random() * 6), (Math.random() - 0.5) * 7);
        s.flotsamTimer = 14 + Math.random() * 6;
      }
    }

    // Check cone intersection helper
    function inBeamCone(px, py, pz, radius) {
      if (!s.isBurning) return false;
      const vx = px, vy = py - CFG.LAMP_Y, vz = pz;
      const d = hypot(vx, vy, vz);
      if (d < 0.5 || d > s.beamReach + radius) return false;
      const dot = (vx * s.aimDir.x + vy * s.aimDir.y + vz * s.aimDir.z) / d;
      const ang = Math.acos(max(-1, min(1, dot)));
      const coneAng = s.beamHalfAngle + Math.atan2(radius, max(1.0, d));
      return ang <= coneAng;
    }

    // Update creatures
    let danger = 0;
    const ew = { left: 0, right: 0, top: 0, bottom: 0 };

    for (let i = s.creatures.length - 1; i >= 0; i--) {
      const c = s.creatures[i];
      c.phase += safeDt * 3.2;

      const burnableHere = s.isSideView ? (c.isSub || c.isAir) : (!c.isSub || c.isAir);
      const hit = burnableHere && inBeamCone(c.x, c.y, c.z, c.kind === 'mossback' ? 1.5 : 1.05);
      c.burningNow = hit;
      if (hit) {
        c.burn = min(1, c.burn + safeDt * 4.0);
        c.hp -= burnDps * safeDt;
        if (c.hp <= 0) {
          c.dead = true;
          s.thingsBurned++;
          s.nightBurned++;
          addPopup(c.x, c.y + 0.8, c.z, '+BANISHED', '#ffd166');
          shake(0.14, 0.14);
          if (sfx?.burn) sfx.burn();
          s.creatures.splice(i, 1);
          continue;
        }
      } else {
        c.burn = max(0, c.burn - safeDt * 2.5);
      }

      // Move toward lighthouse / lamp
      const ty = c.isAir ? CFG.LAMP_Y : (c.isSub ? (hypot(c.x, c.z) < 7 ? 0.0 : c.y) : 0);
      const dx = -c.x, dy = ty - c.y, dz = -c.z;
      const dist = hypot(dx, dy, dz) || 1;
      c.x += (dx / dist) * c.speed * safeDt;
      c.y += (dy / dist) * c.speed * safeDt;
      c.z += (dz / dist) * c.speed * safeDt;
      c.yaw = atan2(-c.x, -c.z);

      const hDist = hypot(c.x, c.z);
      if (hDist < 12) danger = max(danger, 1 - (hDist - 3.6) / 8.4);
      if (hDist < 18) {
        if (c.x < -2.5) ew.left = max(ew.left, 1 - hDist / 18);
        if (c.x > 2.5) ew.right = max(ew.right, 1 - hDist / 18);
        if (c.y < -1.5 && !s.isSideView) ew.bottom = max(ew.bottom, 1 - hDist / 18);
        if (c.y > 7 && s.isSideView) ew.top = max(ew.top, 1 - hDist / 18);
      }

      if (hDist < 2.2) {
        if (!c.harmless) damagePane(false);
        s.creatures.splice(i, 1);
      }
    }

    // Update flotsams
    for (let i = s.flotsams.length - 1; i >= 0; i--) {
      const f = s.flotsams[i];
      f.age += safeDt;
      if (f.age >= f.floatDur) f.sinking = true;
      if (f.sinking) f.y -= 1.8 * safeDt;
      if (f.y < -18) { s.flotsams.splice(i, 1); continue; }

      const canHitF = f.sinking ? s.isSideView : !s.isSideView;
      if (canHitF && inBeamCone(f.x, f.y, f.z, 1.15)) {
        f.burn += safeDt;
        if (f.burn >= f.needBurn) {
          awardFlotsam(f);
          s.flotsams.splice(i, 1);
        }
      }
    }

    // Tutorial Progression Checks
    if (s.night === 0) {
      if (s.tutStep === 1 && s.creatures.length === 0) beginTutorialStep(2);
      else if (s.tutStep === 2 && s.creatures.length === 0) beginTutorialStep(3);
      else if (s.tutStep === 3 && s.isSideView) beginTutorialStep(4);
      else if (s.tutStep === 4 && s.creatures.length === 0) beginTutorialStep(5);
      else if (s.tutStep === 5 && s.creatures.length === 0) beginTutorialStep(6);
      else if (s.tutStep === 6 && !s.isSideView && s.creatures.length === 0) beginTutorialStep(7);
      else if (s.tutStep === 7 && s.flotsams.length === 0) beginTutorialStep(8);
    }

    // Night 3 Kraken Mechanics
    if (s.night === 3) {
      for (const tk of s.tentacles) {
        if (tk.severed) continue;
        tk.phase += safeDt * 2.1;
        tk.burnHit = max(0, tk.burnHit - safeDt * 3.0);
        const hitBoil = !s.isSideView && inBeamCone(tk.x, 2.8, tk.z, 1.8);
        if (hitBoil) {
          tk.burnHit = 1.0;
          tk.hp -= burnDps * 28.0 * safeDt;
          s.krakenHp = max(0, s.krakenHp - burnDps * 24.0 * safeDt);
          if (tk.hp <= 0) {
            tk.severed = true;
            s.severedCount++;
            s.krakenHp = max(0, s.krakenHp - CFG.TENTACLE_SEVER_DAMAGE);
            addPopup(tk.x, 3.6, tk.z, 'TENTACLE SEVERED!', '#ff6b9d');
            shake(0.95, 0.45);
            if (sfx?.crack) sfx.crack();
          }
        }
        tk.slamCd -= safeDt;
        tk.windup = tk.slamCd < 2.2 ? min(1, (2.2 - tk.slamCd) / 2.2) : 0;
        if (tk.slamCd <= 0) {
          tk.slamCd = 11.5;
          damagePane(true);
        }
      }

      if (!s.finalPhase && (s.severedCount >= 4 || s.krakenHp <= CFG.KRAKEN_FINAL_PHASE_HP)) {
        s.finalPhase = true;
        s.bannerText = 'THE LEVIATHAN EXPOSED';
        s.bannerTimer = 4.0;
        if (sfx?.roar) sfx.roar();
      }
      if (s.finalPhase) {
        s.headY += (-0.8 - s.headY) * min(1, safeDt * 2.2);
        const hitHead = inBeamCone(s.headX, s.headY + 2.5, s.headZ, 3.2);
        if (hitHead) {
          s.krakenHp = max(0, s.krakenHp - burnDps * CFG.HEAD_BURN_DPS_MULT * safeDt);
        }
        s.headSlamCd -= safeDt;
        if (s.headSlamCd <= 0) {
          s.headSlamCd = CFG.HEAD_ATTACK_INTERVAL;
          damagePane(true);
        }
        if (s.krakenHp <= 0 && !s.victoryStarted) {
          s.victoryStarted = true;
          s.victoryElapsed = 0;
          s.isBurning = false;
          if (sfx?.dawn) sfx.dawn();
        }
      }
    }

    s.dangerClose += (danger - s.dangerClose) * min(1, safeDt * 6.0);
    s.edgeWarnings = ew;
  }

  return {
    s,
    resetRunState,
    skipTutorialToNight1,
    enterMenu,
    toggleView,
    advanceFromDawnCard,
    step,
  };
}
