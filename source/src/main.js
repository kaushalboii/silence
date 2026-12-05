// ============================================================================
// ASHORE: BLACK TIDE — Main Loop, 24h Live Sync, Splat Assembly & UI Wiring
// ============================================================================
const $ = (id) => document.getElementById(id);
const canvas = $('c');
const renderer = createSplatRenderer(canvas);
const g = createGame();

// Restore saved voyage if present
const SAVE_KEY = 'ashore_blacktide_v1';
function saveVoyage() {
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify({
      day: g.day, islandNum: g.islandNum, biomeIdx: g.biomeIdx, chapterIdx: g.chapterIdx,
      girlJoined: g.girlJoined, crewCount: g.crewCount, piratesDefeated: g.piratesDefeated,
      shipsSunk: g.shipsSunk, hp: g.hp, food: g.food, warm: g.warm, swordLvl: g.swordLvl,
      res: g.res, structs: g.structs, npcs: g.npcs, ship: g.ship, logs: g.logs,
    }));
  } catch {}
}
function loadVoyage() {
  try {
    const raw = localStorage.getItem(SAVE_KEY);
    if (!raw) return false;
    const s = JSON.parse(raw);
    Object.assign(g, {
      day: s.day || 1, islandNum: s.islandNum || 1, biomeIdx: s.biomeIdx || 0,
      chapterIdx: s.chapterIdx || 0, girlJoined: !!s.girlJoined, crewCount: s.crewCount || 1,
      piratesDefeated: s.piratesDefeated || 0, shipsSunk: s.shipsSunk || 0,
      hp: s.hp ?? 100, food: s.food ?? 90, warm: s.warm ?? 95, swordLvl: s.swordLvl || 1,
      res: s.res || g.res, structs: s.structs || [], npcs: s.npcs || [],
      ship: s.ship || g.ship, logs: s.logs || g.logs,
    });
    g.player.isPirateCaptain = g.chapterIdx >= 4;
    g.terrain = buildIslandTerrain(g.islandNum * 13 + 7, g.biomeIdx);
    return true;
  } catch { return false; }
}

const hasSave = (() => { try { return !!localStorage.getItem(SAVE_KEY); } catch { return false; } })();
if (hasSave) $('contBtn').style.display = 'inline-block';

const fmt24 = (hr) => {
  const m = floor(((hr % 24 + 24) % 24) * 60);
  return `${String(floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
};

const qs = new URLSearchParams(location.search);
if (qs.has('hour')) { g.liveClock = false; g.hours = Number(qs.get('hour')) || 12; }
if (qs.get('play') === '1') { g.started = true; document.body.classList.add('playing'); $('title').classList.add('off'); }
if (qs.get('pirates') === '1') {
  g.spawnCastaway('girl', 'Lyra', 3, 4);
  g.spawnCastaway('crew', 'Kael', -3.5, 3);
  g.structs.push({ kind: 'fire', x: 0, y: max(0.4, islandY(0, 2, 1, 0)), z: 2 }, { kind: 'hut', x: -5, y: max(0.4, islandY(-5, 1, 1, 0)), z: 1 });
  g.captureShip();
  g.ship.x = 12; g.ship.z = -18;
  g.enemyShips.push({ x: -16, z: -21, yaw: 0.9, hp: 6, maxHp: 6, isEnemy: true, anchored: false, cd: 2 });
}
const envNow = get24hEnv(g.hours);
$('tClockInfo').textContent = `Local Device Time: ${fmt24(g.hours)} (${envNow.phase}) · Syncs sky, sun, moon & night raids live.`;

$('startBtn').onclick = () => { initAudio(); g.started = true; document.body.classList.add('playing'); $('title').classList.add('off'); };
$('contBtn').onclick = () => { initAudio(); loadVoyage(); g.started = true; document.body.classList.add('playing'); $('title').classList.add('off'); };
$('resetBtn').onclick = () => {
  initAudio();
  try { localStorage.removeItem(SAVE_KEY); } catch {}
  location.reload();
};

// Camera & Input
const keys = Object.create(null);
const CAMS = [
  { name: 'DIORAMA', dist: 22, pit: 0.48 },
  { name: 'FOLLOW',  dist: 13, pit: 0.34 },
  { name: 'DECK',    dist: 30, pit: 0.38 },
];
let camYaw = 0.55, camPit = 0.48, camDist = 22, drag = false, lx = 0, ly = 0;

function cycleCam() {
  g.camIdx = (g.camIdx + 1) % CAMS.length;
  camDist = CAMS[g.camIdx].dist; camPit = CAMS[g.camIdx].pit;
  $('camLbl').textContent = CAMS[g.camIdx].name.slice(0, 4);
}

canvas.addEventListener('mousedown', (e) => { initAudio(); drag = true; lx = e.clientX; ly = e.clientY; });
addEventListener('mouseup', () => { drag = false; });
addEventListener('mousemove', (e) => {
  if (!drag) return;
  camYaw += (e.clientX - lx) * 0.007;
  camPit = clamp(camPit + (e.clientY - ly) * 0.005, 0.14, 1.15);
  lx = e.clientX; ly = e.clientY;
});
canvas.addEventListener('wheel', (e) => { camDist = clamp(camDist + e.deltaY * 0.015, 8, 46); }, { passive: true });

// Modal UI (Build / Ship / Crew & Story Log)
const modal = $('modal'), mTitle = $('mTitle'), mBody = $('mBody');
function openCraftModal() {
  mTitle.textContent = `BUILD, WEAPONS & SHIP (ISLAND #${g.islandNum})`;
  mBody.innerHTML = '';
  for (const r of RECIPES) {
    const ok = g.canCraft(r);
    const costStr = Object.entries(r.cost).map(([k, v]) => `${v} ${k}`).join(' · ');
    const card = document.createElement('div');
    card.className = 'card';
    card.innerHTML = `<strong>${r.name}</strong><small>${r.desc}</small><small style="color:#f4b942">Cost: ${costStr}</small><button ${ok ? '' : 'disabled'} data-cid="${r.id}">${ok ? 'BUILD / CRAFT' : 'NEED RESOURCES'}</button>`;
    mBody.appendChild(card);
  }
  mBody.querySelectorAll('[data-cid]').forEach((b) => {
    b.onclick = () => { if (g.craft(b.dataset.cid)) openCraftModal(); };
  });
  modal.classList.add('on');
}
function openLogModal() {
  mTitle.textContent = `VOYAGE LOGBOOK · DAY ${g.day} · CREW ${g.crewCount}`;
  mBody.innerHTML = g.logs.map((l) => `<div class="card"><small style="color:#eef3f7">${l}</small></div>`).join('');
  modal.classList.add('on');
}
$('mClose').onclick = () => modal.classList.remove('on');

// HUD Buttons
$('timeBtn').onclick = () => {
  g.liveClock = !g.liveClock;
  $('timeBtn').textContent = g.liveClock ? '● LIVE [T]' : '⏩ FAST [T]';
  $('timeBtn').classList.toggle('on', !g.liveClock);
};
$('skipBtn').onclick = () => {
  g.liveClock = false;
  $('timeBtn').textContent = '⏩ FAST [T]';
  $('timeBtn').classList.add('on');
  const prev = g.hours;
  g.hours = (g.hours + 4) % 24;
  if (g.hours < prev) g.day++;
};
$('camBtn').onclick = cycleCam;
$('pxBtn').onclick = () => {
  const nxt = renderer.pxScale === 3 ? 4 : renderer.pxScale === 4 ? 2 : 3;
  renderer.setPxScale(nxt);
  $('pxLbl').textContent = `${nxt}PX`;
};
$('craftBtn').onclick = openCraftModal;
$('logBtn').onclick = openLogModal;
$('muteBtn').onclick = () => { const m = toggleMute(); $('sfxLbl').textContent = m ? 'MUTE' : 'SFX'; };
$('actGather').onclick = () => { initAudio(); g.gather(); };
$('actFight').onclick = () => { initAudio(); g.strike(); };
$('actEat').onclick = () => { initAudio(); g.eat(); };
$('actSail').onclick = () => { initAudio(); g.toggleSail(); };

addEventListener('keydown', (e) => {
  if (e.code === 'Escape') { modal.classList.remove('on'); return; }
  if (!g.started) { if (e.code === 'Enter') $('startBtn').click(); return; }
  keys[e.code] = true;
  if (e.code === 'KeyE') g.gather();
  if (e.code === 'Space') { e.preventDefault(); g.strike(); }
  if (e.code === 'KeyF') g.eat();
  if (e.code === 'KeyR') g.toggleSail();
  if (e.code === 'KeyT') $('timeBtn').click();
  if (e.code === 'KeyN') $('skipBtn').click();
  if (e.code === 'KeyC') cycleCam();
  if (e.code === 'KeyP') $('pxBtn').click();
  if (e.code === 'KeyB') modal.classList.contains('on') ? modal.classList.remove('on') : openCraftModal();
  if (e.code === 'KeyJ') modal.classList.contains('on') ? modal.classList.remove('on') : openLogModal();
  if (e.code === 'KeyM') $('muteBtn').click();
});
addEventListener('keyup', (e) => { keys[e.code] = false; });
addEventListener('resize', renderer.resize);

// Pre-allocated Master Splat Buffer
const frameSplats = new Float32Array(18000 * 11);
let wallT = 0, lastNow = performance.now(), saveTmr = 0, lastStoryKey = '';

function updateHUD(env) {
  $('clk').textContent = fmt24(g.hours);
  $('phase').textContent = `DAY ${g.day} · ISL #${g.islandNum} · ${env.phase}`;
  $('bHp').style.width = `${g.hp}%`;
  $('bFood').style.width = `${g.food}%`;
  $('bWarm').style.width = `${g.warm}%`;
  $('bShip').style.width = `${g.ship.owned ? g.ship.hp : 0}%`;
  $('resBar').innerHTML = `<span>WOOD <b>${g.res.wood}</b></span><span>STONE <b>${g.res.stone}</b></span><span>FOOD <b>${g.res.food}</b></span><span>GOLD <b>${g.res.gold}</b></span><span>CREW <b>${g.crewCount}</b></span><span>SUNK <b>${g.shipsSunk}</b></span>`;
  $('actSail').style.display = g.ship.owned ? 'inline-flex' : 'none';
  $('actSail').innerHTML = `<kbd>R</kbd> ${g.mode === 'land' ? 'SAIL SHIP' : (hypot(g.ship.x, g.ship.z) < 30 ? 'ANCHOR' : 'NEXT ISL')}`;

  const ch = CHAPTERS[g.chapterIdx];
  const ev = g.activeEvent;
  const key = `${g.chapterIdx}|${ev ? ev.title : ''}|${g.islandNum}|${g.mode}`;
  if (key !== lastStoryKey) {
    lastStoryKey = key;
    const chBox = $('storyChoices');
    chBox.innerHTML = '';
    if (ch) {
      $('chTitle').textContent = ch.title;
      $('storyTxt').textContent = ch.text;
      if (ch.choices) {
        ch.choices.forEach((c) => {
          const btn = document.createElement('button');
          btn.className = 'chip on';
          btn.textContent = c.label;
          btn.onclick = () => { initAudio(); c.fn(g); lastStoryKey = ''; };
          chBox.appendChild(btn);
        });
      }
    } else if (ev) {
      $('chTitle').textContent = `ENDLESS VOYAGE // ${ev.title}`;
      $('storyTxt').textContent = ev.text;
      ev.choices.forEach((c) => {
        const btn = document.createElement('button');
        btn.className = 'chip on';
        btn.textContent = c.label;
        btn.onclick = () => { initAudio(); c.fn(g); g.activeEvent = null; lastStoryKey = ''; };
        chBox.appendChild(btn);
      });
    } else {
      $('chTitle').textContent = `ISLAND #${g.islandNum} // ${BIOMES[g.biomeIdx].name.toUpperCase()}`;
      $('storyTxt').textContent = g.mode === 'land'
        ? 'Survive the tide, gather resources, or board your Pirate Galleon [R] to raid rival ships and reach new islands.'
        : 'Sailing open waters! Fire broadsides [Space] at rival pirates or steer onward [R] to discover an uncharted island.';
    }
  }
}

function frame(now) {
  requestAnimationFrame(frame);
  const dt = min((now - lastNow) / 1000, 0.08);
  lastNow = now;
  wallT += dt;

  const env = get24hEnv(g.hours);
  const mf = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0);
  const mr = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
  g.step(dt, { mf, mr, camYaw }, env);

  if (g.started) {
    saveTmr += dt;
    if (saveTmr > 4) { saveTmr = 0; saveVoyage(); }
    updateHUD(env);
  }

  // Camera target: Player on land or Pirate Ship at sea (or slow drift on Title screen)
  const focus = !g.started
    ? [0, 1.5, 0]
    : g.mode === 'sea'
      ? [g.ship.x, 1.4, g.ship.z]
      : [g.player.x, g.player.y + 1.0, g.player.z];
  const yaw = !g.started ? wallT * 0.16 : camYaw;
  const eye = [
    focus[0] + sin(yaw) * cos(camPit) * camDist,
    focus[1] + sin(camPit) * camDist,
    focus[2] + cos(yaw) * cos(camPit) * camDist,
  ];
  const cam = makeLookPersp(eye, focus, 42, canvas.width / canvas.height, 2.0, 95);

  // Assemble splats: Static Island + Animated Ocean + Nodes + Structs + Humans + Ships
  let n = 0;
  if (g.mode === 'land' || hypot(g.ship.x, g.ship.z) < 55) {
    frameSplats.set(g.terrain.staticBuf.subarray(0, g.terrain.nStatic * 11), 0);
    n = g.terrain.nStatic;
    for (const nd of g.terrain.nodes) n = emitNodeSplats(frameSplats, n, nd, g.terrain.biome, wallT);
    for (const st of g.structs) n = emitStructSplats(frameSplats, n, st, wallT);
  }

  // Animated Pixel-Art Ocean Surfels around focus
  const wc = env.waterCol;
  const ox0 = floor(focus[0] / 1.8) * 1.8, oz0 = floor(focus[2] / 1.8) * 1.8;
  for (let x = -36; x <= 36; x += 1.8) {
    for (let z = -36; z <= 36; z += 1.8) {
      const wx = ox0 + x, wz = oz0 + z;
      if (hypot(wx, wz) < 15.2) continue;
      const wy = -0.32 + sin(wx * 0.28 + wallT * 1.8) * 0.16 + cos(wz * 0.24 - wallT * 1.4) * 0.14;
      const foam = wy > -0.09 ? 0.34 : 0.0;
      n = pushSplat(frameSplats, n, wx, wy, wz, 1.52, 0, 1, 0, foam * 0.3, min(1, wc[0] + foam), min(1, wc[1] + foam), min(1, wc[2] + foam));
    }
  }

  // Characters & Ships
  if (g.mode === 'land') {
    n = emitHumanSplats(frameSplats, n, g.player, wallT);
    for (const npc of g.npcs) n = emitHumanSplats(frameSplats, n, npc, wallT);
    for (const en of g.enemies) n = emitHumanSplats(frameSplats, n, en, wallT);
  }
  if (g.ship.owned) n = emitShipSplats(frameSplats, n, g.ship, wallT);
  for (const es of g.enemyShips) n = emitShipSplats(frameSplats, n, es, wallT);
  for (const b of g.balls) n = pushSplat(frameSplats, n, b.x, b.y, b.z, 0.32, 0, 0, 0, 1.0, 1.0, 0.72, 0.24);

  // Campfire dynamic point light
  const fireSt = g.structs.find((s) => s.kind === 'pyre') || g.structs.find((s) => s.kind === 'fire');
  const fireVec = fireSt ? [fireSt.x, fireSt.y + 0.9, fireSt.z, (env.isNight ? 3.2 : 1.1) + sin(wallT * 11) * 0.3] : [0, 0, 0, 0];

  renderer.render(frameSplats, n, cam, eye, env, fireVec, wallT);
}
requestAnimationFrame(frame);
