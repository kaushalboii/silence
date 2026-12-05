// ============================================================================
// MAP 2: LAST LIGHT — Storm Lighthouse Defense, Searchlight Burn & Kraken Boss
// Faithful 16-Bit Pixel Art adaptation of last-light-copy mechanics
// ============================================================================
import { drawLighthouseCrag, drawMonster, drawKraken } from './px_art.js';
import { STORY_ART } from './story.js';
import { sfx } from './audio.js';

const { sin, cos, atan2, hypot, max, min, floor, random, PI } = Math;

export function createLastLightState() {
  return {
    night: 1,
    waveTimer: 26,
    spawnCd: 1.6,
    barrelCd: 7.0,
    panesLeft: 5,
    oil: 100,
    beamAng: -0.35,
    flareT: 0,
    flareCd: 0,
    isAbyssView: false,
    bossWave: false,
    victory: false,
    shakeT: 0,
    lightningAlpha: 0,
    creatures: [
      { kind: 'moth', x: 375, y: 78, burnPct: 0.35, hp: 1.0, maxHp: 1.0, spd: 28, t: 0.5 },
      { kind: 'angler', x: 92, y: 195, burnPct: 0, hp: 1.8, maxHp: 1.8, spd: 20, t: 1.8 },
    ],
    barrels: [
      { x: 145, y: 105, burn: 0, t: 0.4 },
    ],
    embers: [],
    tentacles: [
      { id: 0, x: 95,  y: 120, hp: 90, maxHp: 90, burnPct: 0, severed: false },
      { id: 1, x: 385, y: 120, hp: 90, maxHp: 90, burnPct: 0, severed: false },
      { id: 2, x: 125, y: 210, hp: 90, maxHp: 90, burnPct: 0, severed: false },
      { id: 3, x: 355, y: 210, hp: 90, maxHp: 90, burnPct: 0, severed: false },
    ],
    kraken: { active: false, x: 240, y: 66, hp: 420, maxHp: 420, burnPct: 0, slamCd: 6.0 },
  };
}

function inBeamCone(lx, ly, beamAng, flareT, tx, ty) {
  const dx = tx - lx, dy = ty - ly;
  const dist = hypot(dx, dy);
  const maxReach = flareT > 0 ? 340 : 255;
  if (dist > maxReach) return false;
  let diff = atan2(dy, dx) - beamAng;
  while (diff > PI) diff -= PI * 2;
  while (diff < -PI) diff += PI * 2;
  const halfAng = flareT > 0 ? 0.36 : 0.25;
  return Math.abs(diff) <= halfAng;
}

export function triggerFlare(g) {
  const ll = g.lastLight;
  if (ll.flareCd > 0 || ll.oil < 18) {
    if (ll.oil < 18) g.notify('Low Lamp Oil! Collect floating Flotsam Barrels [E] or Beam them.');
    return;
  }
  ll.oil = max(0, ll.oil - 18);
  ll.flareT = 0.75;
  ll.flareCd = 1.4;
  ll.shakeT = 0.22;
  if (sfx && g.settings.sfx) sfx.flare();
}

export function collectNearestBarrel(g) {
  const ll = g.lastLight;
  if (ll.barrels.length > 0) {
    const b = ll.barrels.shift();
    ll.oil = min(100, ll.oil + 38);
    if (ll.panesLeft < 5 && random() < 0.45) ll.panesLeft++;
    g.res.gold += 10;
    g.addPopup('+38 OIL', b.x - 240, 0, b.y - 135, '#ffd43b');
    if (sfx && g.settings.sfx) sfx.quest();
    return true;
  }
  return false;
}

export function stepLastLight(dt, g, keys, aimX, aimY) {
  const ll = g.lastLight;
  const lx = 240, ly = 97;

  // Aim beam toward mouse cursor or WASD/Arrows
  const kx = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
  const ky = (keys.KeyS || keys.ArrowDown ? 1 : 0) - (keys.KeyW || keys.ArrowUp ? 1 : 0);
  if (kx !== 0 || ky !== 0) {
    ll.beamAng += (kx * 2.4 + ky * 1.4) * dt;
  } else if (aimX !== null && aimY !== null) {
    ll.beamAng = atan2(aimY - ly, aimX - lx);
  }

  if (ll.flareT > 0) ll.flareT = max(0, ll.flareT - dt);
  if (ll.flareCd > 0) ll.flareCd = max(0, ll.flareCd - dt);
  if (ll.shakeT > 0) ll.shakeT = max(0, ll.shakeT - dt);
  if (ll.lightningAlpha > 0) ll.lightningAlpha = max(0, ll.lightningAlpha - dt * 1.8);

  if (ll.victory) return;

  // Lamp oil recovery (gentle passive refill + barrels)
  if (ll.flareT <= 0) ll.oil = min(100, ll.oil + dt * 5.2);

  // Random lightning flicker during storm
  if (!ll.bossWave && random() < dt * 0.14) {
    ll.lightningAlpha = 0.55;
    if (sfx && g.settings.sfx) sfx.thunder();
  }

  // Wave Progression -> Waves 1..3 -> Kraken Finale
  if (!ll.bossWave) {
    ll.waveTimer -= dt;
    if (ll.waveTimer <= 0) {
      if (ll.night < 3) {
        ll.night++;
        ll.waveTimer = 28;
        ll.panesLeft = min(5, ll.panesLeft + 1);
        g.notify(`LAST LIGHT // NIGHT WAVE ${ll.night} BEGINS! Deeper abyssals surface!`);
        if (sfx && g.settings.sfx) sfx.warn();
      } else {
        ll.bossWave = true;
        ll.kraken.active = true;
        ll.lightningAlpha = 0.85;
        if (sfx && g.settings.sfx) sfx.thunder();
        g.showCutscene('MAP 2 FINALE // THE KRAKEN RISES!', STORY_ART.lastlight,
          'Thunder splits the midnight sky! Four colossal tentacles and the Kraken rise around the Lighthouse Crag. Sweep the beam & fire [Space] Solar Flares to sever every tentacle!');
        return;
      }
    }
  }

  // Spawn Abyssal Creatures around screen perimeter
  ll.spawnCd -= dt;
  const maxMob = ll.bossWave ? 4 : 5 + ll.night * 2;
  if (ll.spawnCd <= 0 && ll.creatures.length < maxMob) {
    ll.spawnCd = ll.bossWave ? 3.2 : max(1.0, 2.3 - ll.night * 0.35);
    const side = floor(random() * 4);
    const sx = side === 0 ? -15 : side === 1 ? 495 : random() * 480;
    const sy = side === 2 ? -12 : side === 3 ? 282 : random() * 270;
    const pool = ll.night === 1 ? ['moth', 'eel'] : ll.night === 2 ? ['moth', 'eel', 'angler'] : ['moth', 'eel', 'angler', 'ray', 'maw'];
    const kind = pool[floor(random() * pool.length)];
    const hp = kind === 'maw' ? 2.2 : kind === 'angler' ? 1.8 : 1.0;
    ll.creatures.push({
      kind, x: sx, y: sy, burnPct: 0, hp, maxHp: hp,
      spd: (kind === 'moth' ? 32 : kind === 'eel' ? 28 : 22) + ll.night * 2.5,
      t: random() * 10,
    });
  }

  // Spawn floating Flotsam Oil Barrels
  ll.barrelCd -= dt;
  if (ll.barrelCd <= 0 && ll.barrels.length < 2) {
    ll.barrelCd = 9.5;
    const a = random() * PI * 2;
    ll.barrels.push({ x: 240 + cos(a) * (105 + random() * 75), y: 148 + sin(a) * (65 + random() * 42), burn: 0, t: random() * 6 });
  }

  // Burn Barrels with Beam
  for (let i = ll.barrels.length - 1; i >= 0; i--) {
    const b = ll.barrels[i];
    b.t += dt;
    if (inBeamCone(lx, ly, ll.beamAng, ll.flareT, b.x, b.y)) {
      b.burn += dt * (ll.flareT > 0 ? 2.5 : 1.1);
      if (b.burn >= 1) {
        ll.barrels.splice(i, 1);
        ll.oil = min(100, ll.oil + 38);
        g.res.gold += 10;
        g.addPopup('+38 OIL!', b.x - 240, 0, b.y - 135, '#ffd43b');
        if (sfx && g.settings.sfx) sfx.quest();
      }
    }
  }

  // Move & Burn Creatures
  const burnRate = (ll.flareT > 0 ? 2.4 : 0.95) * (1 + g.ship.dmg * 0.15);
  for (let i = ll.creatures.length - 1; i >= 0; i--) {
    const c = ll.creatures[i];
    c.t += dt;
    const dx = 240 - c.x, dy = 148 - c.y;
    const d = hypot(dx, dy) || 1;
    c.x += (dx / d) * c.spd * dt;
    c.y += (dy / d) * c.spd * dt;

    if (inBeamCone(lx, ly, ll.beamAng, ll.flareT, c.x, c.y) && ll.oil > 1) {
      c.burnPct += (burnRate / c.maxHp) * dt;
      if (random() < dt * 12) ll.embers.push({ x: c.x, y: c.y - 6, vx: (random() - 0.5) * 24, vy: -18 - random() * 14, life: 0.55, col: '#ff922b' });
      if (c.burnPct >= 1) {
        g.res.gold += 15;
        g.addPopup('+15G', c.x - 240, 0, c.y - 135, '#ff922b');
        if (sfx && g.settings.sfx) sfx.burn();
        ll.creatures.splice(i, 1);
        continue;
      }
    } else {
      c.burnPct = max(0, c.burnPct - dt * 0.25);
    }

    // Check crag impact -> shatter glass pane!
    if (d < 34) {
      ll.creatures.splice(i, 1);
      ll.panesLeft = max(0, ll.panesLeft - 1);
      ll.shakeT = 0.35;
      if (sfx && g.settings.sfx) sfx.crack();
      g.notify(`GLASS PANE SHATTERED! (${ll.panesLeft}/5 remaining)`);
      if (ll.panesLeft <= 0) {
        // Restore night attempt cleanly with penalty instead of hard lock
        ll.panesLeft = 5;
        ll.oil = 100;
        ll.creatures = [];
        ll.bossWave = false;
        ll.waveTimer = 24;
        g.notify('The Light went dark—rekindled the Lighthouse for another stand!');
      }
    }
  }

  // Kraken Tentacles & Head Boss Mechanics
  if (ll.bossWave && ll.kraken.active) {
    const dps = (ll.flareT > 0 ? 78 : 26) * (1 + g.ship.dmg * 0.2);
    for (const tn of ll.tentacles) {
      if (tn.severed) continue;
      if (inBeamCone(lx, ly, ll.beamAng, ll.flareT, tn.x, tn.y - 20)) {
        tn.burnPct = min(1, tn.burnPct + dt * 2.5);
        tn.hp -= dps * dt;
        if (random() < dt * 15) ll.embers.push({ x: tn.x, y: tn.y - 34, vx: (random() - 0.5) * 30, vy: -22, life: 0.6, col: '#f06595' });
        if (tn.hp <= 0) {
          tn.severed = true;
          ll.kraken.hp = max(0, ll.kraken.hp - 65);
          ll.shakeT = 0.35;
          g.addPopup('-65 KRAKEN!', tn.x - 240, 0, tn.y - 165, '#f4b942');
          if (sfx && g.settings.sfx) sfx.thunder();
        }
      } else {
        tn.burnPct = max(0, tn.burnPct - dt * 2);
      }
    }

    // Burning Kraken Head directly
    if (inBeamCone(lx, ly, ll.beamAng, ll.flareT, ll.kraken.x, ll.kraken.y - 10)) {
      ll.kraken.burnPct = min(1, ll.kraken.burnPct + dt * 2.5);
      ll.kraken.hp -= (ll.flareT > 0 ? 64 : 24) * dt;
      if (random() < dt * 15) ll.embers.push({ x: ll.kraken.x + (random() - 0.5) * 20, y: ll.kraken.y - 20, vx: (random() - 0.5) * 30, vy: -24, life: 0.6, col: '#ffb703' });
    } else {
      ll.kraken.burnPct = max(0, ll.kraken.burnPct - dt * 2);
    }

    // Periodic tentacle slam every 8s if tentacles remain
    ll.kraken.slamCd -= dt;
    if (ll.kraken.slamCd <= 0) {
      ll.kraken.slamCd = 8.5;
      if (ll.tentacles.some((t) => !t.severed)) {
        ll.panesLeft = max(1, ll.panesLeft - 1);
        ll.shakeT = 0.4;
        if (sfx && g.settings.sfx) sfx.crack();
        g.notify('Kraken Tentacle Slam! Sever tentacles quickly with Solar Flare [Space]!');
      }
    }

    if (ll.kraken.hp <= 0) {
      ll.victory = true;
      ll.kraken.active = false;
      ll.creatures = [];
      g.res.gold += 150;
      g.stage = max(g.stage, 13);
      if (sfx && g.settings.sfx) sfx.quest();
      g.showCutscene('VICTORY // THE DAWN OF LAST LIGHT', STORY_ART.lastlight,
        'The Kraken plunges beneath the calming abyss! First light breaks golden across the storm-cleared sea. You have conquered BOTH TIDEBOUND and LAST LIGHT (+150 Gold)! Continue exploring anytime via [M] World Map.');
    }
  }

  for (let i = ll.embers.length - 1; i >= 0; i--) {
    const e = ll.embers[i];
    e.life -= dt; e.x += e.vx * dt; e.y += e.vy * dt;
    if (e.life <= 0) ll.embers.splice(i, 1);
  }
}

export function renderLastLight(ctx, W, H, g, t) {
  const ll = g.lastLight;
  const sx = ll.shakeT > 0 ? Math.round((random() - 0.5) * 6) : 0;
  const sy = ll.shakeT > 0 ? Math.round((random() - 0.5) * 6) : 0;
  ctx.save();
  ctx.translate(sx, sy);

  // Sky / Abyss Ocean Backdrop
  if (ll.victory) {
    const grad = ctx.createLinearGradient(0, 0, 0, H);
    grad.addColorStop(0, '#3a86b8');
    grad.addColorStop(0.38, '#f4a261');
    grad.addColorStop(0.45, '#135d73');
    grad.addColorStop(1, '#092e3d');
    ctx.fillStyle = grad;
  } else if (ll.isAbyssView) {
    const grad = ctx.createLinearGradient(0, 0, 0, H);
    grad.addColorStop(0, '#072a36');
    grad.addColorStop(0.5, '#093845');
    grad.addColorStop(1, '#041a24');
    ctx.fillStyle = grad;
  } else {
    const grad = ctx.createLinearGradient(0, 0, 0, H);
    grad.addColorStop(0, '#060c18');
    grad.addColorStop(0.32, '#0d1b2e');
    grad.addColorStop(0.36, '#091f30');
    grad.addColorStop(1, '#05121d');
    ctx.fillStyle = grad;
  }
  ctx.fillRect(0, 0, W, H);

  // Storm Moon in upper sky (or Golden Sun on Victory!)
  ctx.fillStyle = ll.victory ? '#ffd166' : '#cfe2f7';
  ctx.fillRect(82, 22, 16, 16);
  ctx.fillStyle = ll.victory ? '#fff3bf' : '#eef7ff';
  ctx.fillRect(85, 25, 10, 10);

  // Churning pixel storm waves across ocean surface
  const wShift = floor(t * 20);
  ctx.fillStyle = ll.isAbyssView ? 'rgba(72,202,228,0.16)' : 'rgba(140,190,220,0.16)';
  for (let row = 0; row < 10; row++) {
    const wy = 98 + row * 17;
    for (let col = 0; col < 10; col++) {
      const wx = (col * 54 + wShift + row * 19) % (W + 40) - 20;
      ctx.fillRect(wx, wy, 14, 1);
    }
  }

  // Draw Floating Flotsam Oil Barrels
  for (const b of ll.barrels) {
    const by = Math.round(b.y + sin(b.t * 3) * 2);
    ctx.fillStyle = '#120d1d'; ctx.fillRect(b.x - 6, by - 5, 12, 10);
    ctx.fillStyle = '#7f4f24'; ctx.fillRect(b.x - 5, by - 4, 10, 8);
    ctx.fillStyle = '#f4b942'; ctx.fillRect(b.x - 5, by - 1, 10, 2);
    ctx.fillStyle = '#fff3bf'; ctx.fillRect(b.x - 2, by - 3, 2, 2);
  }

  // Draw Kraken Boss (Tentacles + Kraken Head)
  if (ll.bossWave) drawKraken(ctx, ll.kraken, ll.tentacles, t);

  // Draw Lighthouse Crag, Keeper's Cottage, Jetty & Searchlight Beam Cone
  drawLighthouseCrag(ctx, 240, 148, t, ll.panesLeft, ll.oil, ll.beamAng, ll.flareT, ll.isAbyssView);

  // Draw Abyssal Creatures
  for (const c of ll.creatures) {
    drawMonster(ctx, c.x, c.y, c.kind, c.t, c.hp, c.maxHp, c.burnPct, false);
  }

  // Draw Rising Burn Embers
  for (const e of ll.embers) {
    ctx.fillStyle = e.col;
    ctx.fillRect(Math.round(e.x), Math.round(e.y), 2, 2);
  }

  // Slanted Pixel Rain Streaks during Storm (surface mode before victory)
  if (!ll.victory && !ll.isAbyssView) {
    ctx.fillStyle = 'rgba(180,220,255,0.22)';
    for (let r = 0; r < 34; r++) {
      const rx = (r * 47 + floor(t * 95)) % W;
      const ry = (r * 31 + floor(t * 260)) % H;
      ctx.fillRect(rx, ry, 1, 5);
    }
  }

  // Lightning Flash Overlay
  if (ll.lightningAlpha > 0) {
    ctx.fillStyle = `rgba(215, 238, 255, ${ll.lightningAlpha.toFixed(2)})`;
    ctx.fillRect(0, 0, W, H);
  }

  ctx.restore();
}
