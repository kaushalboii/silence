// ============================================================================
// TIDEBOUND: The Silent Reliquary (16-Bit HD-2D Pixel Engine & Tabbed RPG UI)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { eval24hEnv, fmtClock } from './env24h.js';
import { createGame, RECIPES } from './game.js';
import { getActiveQuest, SEAL_REGIONS, STORY_ART, STORY_CHAPTERS } from './story.js';
import { getCharacterAtlas } from './sprites.js';
import { SHARED_U, createSkyDome } from './materials.js';
import { surfaceHeight } from './world.js';
import { initAudio, toggleMute } from './audio.js';

const $ = (id) => document.getElementById(id);
const canvas = $('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.BasicShadowMap;
renderer.toneMapping = THREE.NoToneMapping;

const camera = new THREE.PerspectiveCamera(52, innerWidth / innerHeight, 0.25, 260);
const scene = new THREE.Scene();
scene.background = new THREE.Color(0x0b1420);
scene.fog = new THREE.FogExp2(0x8cc8ec, 0.011);

const sunLight = new THREE.DirectionalLight(0xfff5e0, 2.3);
sunLight.castShadow = true;
sunLight.shadow.mapSize.set(1024, 1024);
sunLight.shadow.camera.near = 2;
sunLight.shadow.camera.far = 110;
sunLight.shadow.camera.left = -35; sunLight.shadow.camera.right = 35;
sunLight.shadow.camera.top = 35; sunLight.shadow.camera.bottom = -35;
scene.add(sunLight);
const ambLight = new THREE.HemisphereLight(0x8ecae6, 0x263222, 0.9);
scene.add(ambLight);
const playerLight = new THREE.PointLight(0xffdfb0, 0, 16, 1.3);
scene.add(playerLight);
const skyDome = createSkyDome();
scene.add(skyDome);

const tCtx = $('titleSprites').getContext('2d');
tCtx.imageSmoothingEnabled = false;
const rowanSheet = getCharacterAtlas('rowan').canvas;
const lyraSheet = getCharacterAtlas('lyra').canvas;
function drawTitleBadge(now) {
  tCtx.fillStyle = '#091422'; tCtx.fillRect(0, 0, 96, 64);
  tCtx.fillStyle = '#152940'; tCtx.fillRect(0, 48, 96, 16);
  const f = Math.floor(now * 0.005) % 4;
  tCtx.drawImage(rowanSheet, f * 32, 0, 32, 32, 8, 12, 40, 40);
  tCtx.drawImage(lyraSheet, ((f + 2) % 4) * 32, 0, 32, 32, 48, 12, 40, 40);
}

const overlay = $('overlay'), ovCard = $('ovCard'), popLayer = $('popLayer');
let toastTmr = 0;

const ui = {
  toast(msg) {
    $('toast').textContent = msg;
    $('toast').classList.add('on');
    toastTmr = 4.2;
  },
  showCutscene(title, art, text) {
    ovCard.innerHTML = `
      <img class="cutArt" src="${art}" alt="${title}">
      <div class="cardBody">
        <h2>${title}</h2>
        <p>${text}</p>
        <div style="display:flex;justify-content:flex-end"><button class="btn prim" id="ovCont">Continue</button></div>
      </div>`;
    overlay.classList.add('on');
    $('ovCont').onclick = () => { overlay.classList.remove('on'); g.paused = false; };
  },
  showDialogue(atlasKey, name, role, text, choices) {
    const atlas = getCharacterAtlas(atlasKey);
    ovCard.innerHTML = `
      <div class="cardBody">
        <div class="dlgHead">
          <img src="${atlas.portrait}" alt="${name}">
          <div><h2>${name}</h2><div style="font-size:12px;color:#48cae4">${role}</div></div>
        </div>
        <p>${text}</p>
        <div class="choices" id="dlgChoices"></div>
      </div>`;
    const box = $('dlgChoices');
    choices.forEach((c) => {
      const b = document.createElement('button');
      b.className = 'btn';
      b.textContent = c.label;
      b.onclick = () => { overlay.classList.remove('on'); g.paused = false; c.fn(); };
      box.appendChild(b);
    });
    overlay.classList.add('on');
  },
  showEndings(endings, onPick) {
    ovCard.innerHTML = `
      <img class="cutArt" src="${STORY_ART.heart}" alt="Heart of the Tide">
      <div class="cardBody">
        <h2>ACT VII // THE HEART OF THE TIDE</h2>
        <p>All four Tide-Seals pulse around the Silent Reliquary. Choose the fate of the archipelago:</p>
        <div class="choices" id="endChoices"></div>
      </div>`;
    const box = $('endChoices');
    endings.forEach((e) => {
      const b = document.createElement('button');
      b.className = 'btn prim';
      b.textContent = e.title;
      b.onclick = () => { overlay.classList.remove('on'); onPick(e); };
      box.appendChild(b);
    });
    overlay.classList.add('on');
  },
};

const g = createGame(scene, ui);
function resizePixelBuffer() {
  const pw = g.settings.pixelWidth || 360;
  const h = Math.max(160, Math.round(pw * (innerHeight / Math.max(1, innerWidth))));
  renderer.setPixelRatio(1);
  renderer.setSize(pw, h, false);
  camera.aspect = pw / h;
  camera.updateProjectionMatrix();
}
resizePixelBuffer();
g.initWorld(1, 0);

if (g.hasSave()) $('contBtn').style.display = 'inline-flex';

// Story-shot & quick-preview params (?hour=...&play=1&shot=...)
const qs = new URLSearchParams(location.search);
let fixedCam = null;
if (qs.has('hour')) { g.settings.liveClock = false; g.hours = Number(qs.get('hour')) || 12; }
if (qs.get('play') === '1') {
  g.started = true; g.introDone = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
}

const shot = qs.get('shot');
if (shot) {
  g.started = true; g.introDone = true;
  g.settings.liveClock = false;
  $('title').style.display = 'none';
  $('hud').style.display = 'none';
  const stageShot = () => {
    if (shot === 'prologue-wreck') {
      g.hours = 6.4; g.camYaw = -0.32;
      g.player.x = -12.0; g.player.z = 16.8; g.player.yaw = -0.45;
      fixedCam = { pos: [-8.5, 4.6, 23.0], look: [-15.2, 1.8, 15.0] };
    } else if (shot === 'first-shore') {
      g.hours = 18.2; g.buildStruct('fire', 0, 7); g.camYaw = 0.15;
      g.player.x = -2.2; g.player.z = 8.4; g.player.yaw = 0.6;
      fixedCam = { pos: [-3.5, 3.4, 13.5], look: [0, 1.4, 6.2] };
    } else if (shot === 'waterfall-ruins') {
      g.hours = 10.6; g.camYaw = -0.25;
      g.recruitCompanion('lyra', 'Lyra', { x: 9.2, z: -8.6 });
      g.player.x = 6.5; g.player.z = -7.8;
      fixedCam = { pos: [4.2, 4.4, -1.5], look: [9.2, 3.6, -12.5] };
    } else if (shot === 'sanctuary-arrival') {
      g.hours = 11.4; g.camYaw = 0.08;
      g.buildStruct('fire', 0, 7); g.buildStruct('hut', -4.2, 5.5); g.buildStruct('tower', 5.8, 8.8);
      g.recruitCompanion('lyra', 'Lyra', { x: 1.6, z: 7.4 });
      g.recruitCompanion('kael', 'Kael', { x: -2.5, z: 8.6 });
      g.recruitCompanion('maren', 'Maren', { x: 3.5, z: 6.2 });
      g.player.x = -0.3; g.player.z = 9.0;
      fixedCam = { pos: [1.5, 5.2, 17.5], look: [0, 2.2, 3] };
    } else if (shot === 'black-sails') {
      g.hours = 17.4; g.camYaw = -0.3;
      g.recruitCompanion('lyra', 'Lyra', { x: 9.5, z: 16 });
      g.spawnCaptainVaneRaid();
      g.player.x = 7.0; g.player.z = 17;
      fixedCam = { pos: [1.5, 5.5, 22], look: [18, 2.5, 28] };
    } else if (shot === 'pirate-cove') {
      g.hours = 16.5; g.boardShip(); g.ship.x = 12; g.ship.z = 39; g.ship.yaw = -0.8;
      g.camYaw = -0.5;
      fixedCam = { pos: [-4, 6.2, 49], look: [12, 3.2, 35] };
    } else if (shot === 'wreck-treasure') {
      g.hours = 13.8; g.camYaw = 0.4;
      g.player.x = -12.2; g.player.z = 16.5;
      fixedCam = { pos: [-8.5, 4.2, 22.5], look: [-15.5, 1.5, 15.0] };
    } else if (shot === 'silent-reliquary') {
      g.hours = 21.6; g.camYaw = 0.0;
      g.buildStruct('brazier', 0, -14.5);
      g.player.x = 0; g.player.z = -9.5;
      fixedCam = { pos: [0, 5.2, -1.5], look: [0, 6.5, -16] };
    } else if (shot === 'heart-of-tide') {
      g.hours = 22.8; g.camYaw = 0.12;
      g.buildStruct('brazier', 0, -15.6);
      g.player.x = -1.4; g.player.z = -16.0;
      const py = g.world.templePos.y;
      fixedCam = { pos: [3.5, py + 3.2, -10.2], look: [0, py + 1.6, -16.8] };
    } else if (shot === 'drowned-expanse') {
      g.travelToIsland(4, 0);
      g.hours = 19.2; g.boardShip(); g.ship.x = 10; g.ship.z = 42; g.ship.yaw = -0.6;
      g.camYaw = -0.2;
      fixedCam = { pos: [-8, 6.8, 52], look: [6, 3.0, 22] };
    }
  };
  stageShot();
}

const env0 = eval24hEnv(g.hours);
$('tMeta').textContent = `Local Device Time: ${fmtClock(g.hours)} (${env0.phase}) · Dynamic sun, lagoon glow & shadows sync live.`;

$('contBtn').onclick = () => {
  bootAudio();
  if (g.load()) {
    g.started = true; g.introDone = true;
    document.body.classList.add('play');
    $('title').classList.add('off');
    ui.toast(`Loaded Day ${g.day} · ${g.world.reg.name}`);
  }
};

$('startBtn').onclick = () => {
  bootAudio();
  g.resetSave();
  g.started = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  if (!qs.get('play')) {
    g.introT = 0; g.introDone = false;
    ui.toast('Prologue: Opening Sanctuary Pan…');
  }
};

// ============================================================================
// Unified Tabbed Camp Menu (Craft & Eat | Story Journal | Tide-Seal Map | Settings)
// ============================================================================
function openCampMenu(activeTab = 'craft') {
  g.paused = true;
  clearKeys();
  const tabs = [
    ['craft', 'Craft & Bag'],
    ['journal', 'Story Journal'],
    ['map', 'Seal Map'],
    ['settings', 'Settings'],
  ];

  let bodyHtml = '';
  if (activeTab === 'craft') {
    bodyHtml = `
      <div class="setRow">
        <span><strong>Camp Rations</strong> — Berries: <b style="color:#f4b942">${g.res.food}</b> · HP: <b>${Math.round(g.hp)}</b> · Sword Dmg: <b>${g.swordDmg}</b></span>
        <button class="btn ${g.res.food > 0 ? 'prim' : ''}" id="eatBtn" ${g.res.food > 0 ? '' : 'disabled'}>Eat Berry (+15 HP) [F]</button>
      </div>
      <div class="grid" id="cGrid"></div>`;
  } else if (activeTab === 'journal') {
    const crew = ['Rowan (You)'].concat(g.companions.map((c) => c.name)).join(' · ');
    bodyHtml = `
      <div class="setRow"><span><strong>Active Crew:</strong> ${crew}</span><span><strong>Seals:</strong> ${g.seals}/4</span></div>
      <div class="choices">
        ${STORY_CHAPTERS.map((ch) => {
          const unlocked = g.stage >= ch.minStage;
          return `<div class="icard" style="opacity:${unlocked ? 1 : 0.45}">
            <div style="display:flex;justify-content:space-between"><strong style="color:#f4b942">${ch.act} · ${ch.title}</strong><span style="color:${unlocked ? '#52b788' : '#9fb4ca'}">${unlocked ? 'ACTIVE / UNLOCKED' : 'LOCKED'}</span></div>
            <span style="color:#dbe6f2;line-height:1.45">${unlocked ? ch.summary : 'Continue the adventure to unlock this chapter.'}</span>
          </div>`;
        }).join('')}
      </div>`;
  } else if (activeTab === 'map') {
    bodyHtml = `
      <div class="grid">
        ${SEAL_REGIONS.map((s, idx) => `
          <div class="icard">
            <strong>${s.region}</strong>
            <span style="color:#48cae4">${s.seal} · ${s.boss}</span>
            <span style="color:${idx < g.seals ? '#52b788' : '#f4b942'}">${idx < g.seals ? 'SEAL RECOVERED' : idx === g.seals ? 'ACTIVE TARGET' : 'LOCKED'}</span>
          </div>`).join('')}
      </div>
      <p style="font-size:12px;color:#9fb4ca">Once you defeat Captain Vane in Act IV and command The Black Gull, press [R] to sail between islands and explore infinite seeded shores.</p>`;
  } else {
    const s = g.settings;
    bodyHtml = `
      <div class="setRow">
        <span><strong>Pixel Art Density</strong> (Piskel Grid Width)</span>
        <div style="display:flex;gap:6px">
          ${[[320, '320p Chunky'], [400, '400p Defined'], [480, '480p Crisp']].map(([w, lbl]) =>
            `<button class="btn ${s.pixelWidth === w ? 'on' : ''}" data-px="${w}">${lbl}</button>`
          ).join('')}
        </div>
      </div>
      <div class="setRow">
        <span><strong>24H Clock & Time of Day</strong> (${fmtClock(g.hours)})</span>
        <div style="display:flex;gap:6px;flex-wrap:wrap">
          <button class="btn ${s.liveClock ? 'on' : ''}" id="setLive">Live 24H</button>
          <button class="btn" id="setRest">Rest +4H</button>
          <button class="btn" data-hr="10.5">Morning</button>
          <button class="btn" data-hr="17.6">Sunset</button>
          <button class="btn" data-hr="22.0">Night</button>
        </div>
      </div>
      <div class="setRow">
        <span><strong>Gameplay Difficulty</strong></span>
        <div style="display:flex;gap:6px">
          ${[['story', 'Story'], ['normal', 'Normal'], ['hard', 'Pirate Legend']].map(([d, lbl]) =>
            `<button class="btn ${s.difficulty === d ? 'on' : ''}" data-diff="${d}">${lbl}</button>`
          ).join('')}
        </div>
      </div>
      <div class="setRow">
        <span><strong>Sound Effects & Save Data</strong></span>
        <div style="display:flex;gap:6px">
          <button class="btn ${s.sfx ? 'on' : ''}" id="setSfx">${s.sfx ? 'SFX: ON' : 'SFX: MUTED'}</button>
          <button class="btn" id="setReset" style="border-color:#e63946;color:#ff8fa3">Reset Voyage</button>
        </div>
      </div>`;
  }

  ovCard.innerHTML = `
    <div class="cardBody">
      <div style="display:flex;justify-content:space-between;align-items:center">
        <h2>TIDEBOUND CAMP MENU</h2>
        <button class="btn" id="mClose">Resume [Esc]</button>
      </div>
      <div class="tabBar">
        ${tabs.map(([id, lbl]) => `<button class="btn ${activeTab === id ? 'prim' : ''}" data-tab="${id}">${lbl}</button>`).join('')}
      </div>
      ${bodyHtml}
    </div>`;

  ovCard.querySelectorAll('[data-tab]').forEach((b) => { b.onclick = () => openCampMenu(b.dataset.tab); });
  $('mClose').onclick = () => { overlay.classList.remove('on'); g.paused = false; };

  if (activeTab === 'craft') {
    $('eatBtn').onclick = () => { if (g.eat()) openCampMenu('craft'); };
    const grid = $('cGrid');
    RECIPES.forEach((r) => {
      const ok = Object.entries(r.cost).every(([k, v]) => (g.res[k] || 0) >= v);
      const cost = Object.entries(r.cost).map(([k, v]) => `${v} ${k}`).join(' · ');
      const d = document.createElement('div');
      d.className = 'icard';
      d.innerHTML = `<strong>${r.name}</strong><span style="color:#9fb4ca">${r.desc}</span><span style="color:#f4b942">Cost: ${cost}</span><button class="btn ${ok ? 'prim' : ''}" ${ok ? '' : 'disabled'}>${ok ? 'Craft / Build' : 'Need Materials'}</button>`;
      d.querySelector('button').onclick = () => { if (g.craft(r.id)) openCampMenu('craft'); };
      grid.appendChild(d);
    });
  } else if (activeTab === 'settings') {
    ovCard.querySelectorAll('[data-px]').forEach((b) => {
      b.onclick = () => { g.settings.pixelWidth = Number(b.dataset.px); g.saveSettings(); resizePixelBuffer(); openCampMenu('settings'); };
    });
    $('setLive').onclick = () => { g.settings.liveClock = !g.settings.liveClock; g.saveSettings(); openCampMenu('settings'); };
    $('setRest').onclick = () => { g.restWatch(); openCampMenu('settings'); };
    ovCard.querySelectorAll('[data-hr]').forEach((b) => {
      b.onclick = () => { g.settings.liveClock = false; g.hours = Number(b.dataset.hr); g.saveSettings(); openCampMenu('settings'); };
    });
    ovCard.querySelectorAll('[data-diff]').forEach((b) => {
      b.onclick = () => { g.settings.difficulty = b.dataset.diff; g.saveSettings(); openCampMenu('settings'); };
    });
    $('setSfx').onclick = () => { bootAudio(); g.settings.sfx = !toggleMute(); g.saveSettings(); openCampMenu('settings'); };
    $('setReset').onclick = () => { g.resetSave(); location.reload(); };
  }

  overlay.classList.add('on');
}

// Controls
const keys = Object.create(null);
const clearKeys = () => { for (const k in keys) keys[k] = false; };
let dragging = false, lx = 0, ly = 0;
const bootAudio = () => initAudio(!g.settings.sfx);

canvas.addEventListener('mousedown', (e) => { bootAudio(); dragging = true; lx = e.clientX; ly = e.clientY; });
addEventListener('mouseup', () => { dragging = false; });
addEventListener('blur', () => { dragging = false; clearKeys(); });
addEventListener('mousemove', (e) => {
  if (!dragging) return;
  const sens = g.settings.camSens || 1.0;
  g.camYaw -= (e.clientX - lx) * 0.007 * sens;
  g.camPit = Math.max(0.14, Math.min(1.15, g.camPit + (e.clientY - ly) * 0.005 * sens));
  lx = e.clientX; ly = e.clientY;
});
canvas.addEventListener('wheel', (e) => { g.camDist = Math.max(7, Math.min(36, g.camDist + e.deltaY * 0.015)); }, { passive: true });

$('bInteract').onclick = () => { bootAudio(); g.interact(); };
$('bAttack').onclick = () => { bootAudio(); g.attack(); };
$('bCraft').onclick = () => { bootAudio(); clearKeys(); openCampMenu('craft'); };
$('bSail').onclick = () => { bootAudio(); g.toggleSail(); };
$('bMenu').onclick = () => { bootAudio(); clearKeys(); openCampMenu('journal'); };
$('questBox').onclick = () => { bootAudio(); clearKeys(); openCampMenu('journal'); };
$('mapBox').onclick = () => { bootAudio(); clearKeys(); openCampMenu('map'); };

addEventListener('keydown', (e) => {
  if (e.code === 'Escape') {
    if (overlay.classList.contains('on')) { overlay.classList.remove('on'); g.paused = false; }
    else if (g.started) openCampMenu('settings');
    return;
  }
  if (!g.started) { if (e.code === 'Enter') $('startBtn').click(); return; }
  if (!g.paused) keys[e.code] = true;
  if (e.code === 'KeyE') g.interact();
  if (e.code === 'Space') { e.preventDefault(); g.attack(); }
  if (e.code === 'KeyF') g.eat();
  if (e.code === 'KeyC') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('craft');
  if (e.code === 'KeyJ') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('journal');
  if (e.code === 'KeyM') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('map');
  if (e.code === 'KeyN') g.restWatch();
  if (e.code === 'KeyT') { g.settings.liveClock = !g.settings.liveClock; g.saveSettings(); ui.toast(g.settings.liveClock ? 'Live 24H Clock Enabled' : 'Fast Time Enabled'); }
  if (e.code === 'KeyR') g.toggleSail();
  if (e.code === 'KeyV') { bootAudio(); g.settings.sfx = !toggleMute(); g.saveSettings(); ui.toast(g.settings.sfx ? 'Audio ON' : 'Audio MUTED'); }
});
addEventListener('keyup', (e) => { keys[e.code] = false; });
addEventListener('resize', resizePixelBuffer);

const mmCtx = $('minimap').getContext('2d');
mmCtx.imageSmoothingEnabled = false;
const COMP_DIRS = [['N', 0], ['NE', 0.785], ['E', 1.57], ['SE', 2.356], ['S', 3.1416], ['SW', -2.356], ['W', -1.57], ['NW', -0.785]];
const wrapA = (a) => ((a + Math.PI) % (Math.PI * 2) + Math.PI * 2) % (Math.PI * 2) - Math.PI;
const projV = new THREE.Vector3();

function updateHUD(env, q) {
  $('qAct').textContent = q.act;
  $('qTitle').textContent = q.title;
  $('qHint').textContent = q.hint;
  $('qClock').textContent = `DAY ${String(g.day).padStart(2, '0')} · ${fmtClock(g.hours)}`;
  const px = g.mode === 'sea' ? g.ship.x : g.player.x;
  const pz = g.mode === 'sea' ? g.ship.z : g.player.z;
  const dist = Math.round(Math.hypot(q.target.x - px, q.target.z - pz));
  $('qDist').textContent = `► ${dist} m`;

  $('sHp').style.width = `${Math.max(0, Math.min(100, g.hp))}%`;
  $('sHun').style.width = `${Math.max(0, Math.min(100, g.hunger))}%`;
  $('sWrm').style.width = `${Math.max(0, Math.min(100, g.mode === 'sea' ? g.ship.hp : g.warmth))}%`;
  $('sWrmTxt').textContent = g.mode === 'sea' ? 'HULL' : 'WARM';
  $('resRow').innerHTML = [
    ['WOOD', g.res.wood],
    ['STONE', g.res.stone],
    ['FOOD', g.res.food],
    ['GOLD', g.res.gold],
    ['CREW', g.companions.length + 1],
  ].map(([k, v]) => `<div class="rTile"><span>${k}</span><b>${v}</b></div>`).join('');
  $('mRegion').textContent = g.world.reg.name.split(' ')[0];
  $('mSeals').textContent = `${g.seals}/4 ★`;
  const bSail = $('bSail');
  bSail.style.display = g.shipOwned ? 'inline-flex' : 'none';
  bSail.innerHTML = g.mode === 'sea' ? '<kbd>R</kbd> Dock' : '<kbd>R</kbd> Sail';

  const pEl = $('prompt');
  const ctxLbl = (q.interactLabel && dist <= (q.interactRadius || 4.0)) ? q.interactLabel : g.getContextPrompt();
  if (ctxLbl) {
    pEl.textContent = ctxLbl;
    pEl.classList.add('on');
  } else {
    pEl.classList.remove('on');
  }

  const lookYaw = wrapA(g.camYaw);
  const strip = $('compStrip');
  let html = '';
  for (const [lbl, ang] of COMP_DIRS) {
    const diff = wrapA(ang - lookYaw);
    if (Math.abs(diff) < 1.35) {
      const pct = 50 + (diff / 1.35) * 48;
      html += `<span class="cmk ${lbl.length === 1 ? 'card' : ''}" style="left:${pct}%">${lbl}</span>`;
    }
  }
  const tAng = Math.atan2(q.target.x - px, -(q.target.z - pz));
  const tDiff = wrapA(tAng - lookYaw);
  const tPct = Math.max(4, Math.min(96, 50 + (tDiff / 1.35) * 48));
  html += `<span id="compStar" style="left:${tPct}%">★</span>`;
  strip.innerHTML = html;

  mmCtx.fillStyle = '#092234';
  mmCtx.fillRect(0, 0, 68, 68);
  const mSc = g.mode === 'sea' ? 0.42 : 1.0;
  const toM = (x, z) => [Math.round(34 + x * mSc), Math.round(34 + z * mSc)];
  const radM = Math.round(26 * mSc);
  const rimM = Math.round(22 * mSc);
  for (let y = -radM - 2; y <= radM + 2; y++) {
    for (let x = -radM - 2; x <= radM + 2; x++) {
      const r2 = x * x + y * y;
      if (r2 <= radM * radM) {
        mmCtx.fillStyle = r2 > rimM * rimM ? '#d4b475' : '#2f6b3a';
        mmCtx.fillRect(34 + x, 34 + y, 1, 1);
      }
    }
  }
  mmCtx.fillStyle = '#9aa5a0'; mmCtx.fillRect(Math.round(34 - 3 * mSc), Math.round(34 - 19 * mSc), Math.max(2, Math.round(6 * mSc)), Math.max(2, Math.round(5 * mSc)));
  const [lxM, lzM] = toM(8.5, -9);
  mmCtx.fillStyle = '#38bdf8'; mmCtx.fillRect(lxM - 1, lzM - 1, 3, 3);

  mmCtx.fillStyle = '#52b788';
  g.companions.forEach((c) => { const [mx, mz] = toM(c.x, c.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });
  mmCtx.fillStyle = '#e63946';
  g.enemies.forEach((e) => { const [mx, mz] = toM(e.x, e.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });
  g.enemyShips.forEach((es) => { const [mx, mz] = toM(es.x, es.z); mmCtx.fillRect(mx - 2, mz - 2, 4, 4); });
  if (g.shipOwned && g.mode === 'land') {
    const [sx, sz] = toM(g.ship.x, g.ship.z);
    mmCtx.fillStyle = '#d4a338'; mmCtx.fillRect(sx - 2, sz - 2, 4, 4);
  }

  const [ox, oz] = toM(q.target.x, q.target.z);
  mmCtx.fillStyle = '#f4b942';
  mmCtx.fillRect(ox - 2, oz - 2, 4, 1); mmCtx.fillRect(ox - 2, oz + 2, 4, 1);
  mmCtx.fillRect(ox - 2, oz - 2, 1, 4); mmCtx.fillRect(ox + 2, oz - 2, 1, 4);

  const [pmx, pmz] = toM(px, pz);
  mmCtx.fillStyle = '#ffffff'; mmCtx.fillRect(pmx - 1, pmz - 1, 3, 3);

  let pHtml = '';
  for (const p of g.popups) {
    projV.set(p.x, p.y, p.z).project(camera);
    if (projV.z < 1) {
      const sx = (projV.x * 0.5 + 0.5) * innerWidth;
      const sy = (-projV.y * 0.5 + 0.5) * innerHeight;
      pHtml += `<span class="popTxt" style="left:${sx}px;top:${sy}px;color:${p.color};opacity:${Math.min(1, p.life * 2)}">${p.text}</span>`;
    }
  }
  popLayer.innerHTML = pHtml;
}

let lastNow = performance.now();
function animate(now) {
  requestAnimationFrame(animate);
  const dt = Math.min((now - lastNow) / 1000, 0.08);
  lastNow = now;

  if (toastTmr > 0) { toastTmr -= dt; if (toastTmr <= 0) $('toast').classList.remove('on'); }
  if (!g.started) drawTitleBadge(now);

  const env = eval24hEnv(g.hours);
  SHARED_U.uTime.value = now * 0.001;
  SHARED_U.uSunDir.value.copy(env.sunDir);
  SHARED_U.uSkyTop.value.copy(env.skyColor);
  SHARED_U.uSkyHor.value.copy(env.fogColor);
  SHARED_U.uSunCol.value.copy(env.sunColor);
  SHARED_U.uIsNight.value = env.isNight ? 1 : 0;
  skyDome.position.copy(camera.position);

  scene.background.copy(env.skyColor);
  scene.fog.color.copy(env.fogColor);
  sunLight.color.copy(env.sunColor);
  sunLight.intensity = env.sunIntensity;
  sunLight.position.copy(env.sunDir).multiplyScalar(48);
  ambLight.color.copy(env.skyColor);
  ambLight.intensity = env.ambIntensity;

  g.world.water.position.y = Math.sin(now * 0.0015) * 0.08;
  g.world.relCrystal.rotation.y += dt * 1.4;
  g.world.relCrystal.position.y = 7.7 + Math.sin(now * 0.003) * 0.25;
  g.fireLight.intensity = g.structs.some((s) => s.kind === 'fire' || s.kind === 'brazier' || s.kind === 'beacon')
    ? (env.isNight ? 6.5 : 2.5) + Math.sin(now * 0.014) * 0.7
    : 0;
  playerLight.position.set(g.player.x, g.player.y + 2.4, g.player.z);
  playerLight.intensity = env.isNight && g.started ? 2.6 : 0;

  if (fixedCam) {
    g.step(0.016, Object.create(null), g.camYaw);
    g.world.beaconGroup.visible = false;
    camera.position.set(fixedCam.pos[0], fixedCam.pos[1], fixedCam.pos[2]);
    camera.lookAt(fixedCam.look[0], fixedCam.look[1], fixedCam.look[2]);
  } else {
    g.step(dt, keys, g.camYaw);
    const q = getActiveQuest(g);
    g.world.beaconGroup.visible = true;
    const by = g.mode === 'land' ? Math.max(0.1, typeof q.target.y === 'number' ? q.target.y : surfaceHeight(q.target.x, q.target.z, g.worldSeed || 1)) : 0.2;
    g.world.beaconGroup.position.set(q.target.x, by, q.target.z);
    g.world.beaconGroup.rotation.y += dt * 1.5;

    if (!g.started) {
      const a = now * 0.00018;
      camera.position.set(Math.sin(a) * 28, 12, Math.cos(a) * 28);
      camera.lookAt(0, 2.5, -4);
    } else if (!g.introDone) {
      g.introT += dt;
      const p = Math.min(1, g.introT / 5.0);
      const s = p * p * (3 - 2 * p);
      camera.position.set(
        14 * (1 - s) + (g.player.x + Math.sin(g.camYaw) * 14) * s,
        11 * (1 - s) + (g.player.y + 6.5) * s,
        -20 * (1 - s) + (g.player.z + Math.cos(g.camYaw) * 14) * s
      );
      camera.lookAt(g.player.x * s, 2.5 * (1 - s) + (g.player.y + 1.2) * s, -10 * (1 - s) + g.player.z * s);
      if (p >= 1) {
        g.introDone = true;
        ui.showCutscene('PROLOGUE // THE ASTROLABE WRECK', STORY_ART.prologue,
          'Rowan: "Where... am I?" A broken compass lies beside you—spinning before pointing straight toward the glowing ancient temple. Follow the Golden Beacon and gather supplies.');
      }
    } else {
      const fx = g.mode === 'sea' ? g.ship.x : g.player.x;
      const fy = g.mode === 'sea' ? 1.5 : g.player.y + 1.2;
      const fz = g.mode === 'sea' ? g.ship.z : g.player.z;
      const d = g.mode === 'sea' ? 24 : g.camDist;
      camera.position.set(
        fx + Math.sin(g.camYaw) * Math.cos(g.camPit) * d,
        fy + Math.sin(g.camPit) * d,
        fz + Math.cos(g.camYaw) * Math.cos(g.camPit) * d
      );
      camera.lookAt(fx, fy, fz);
      updateHUD(env, q);
    }
  }

  renderer.render(scene, camera);
}
requestAnimationFrame(animate);
