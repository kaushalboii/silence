// ============================================================================
// TIDEBOUND: The Silent Reliquary (16-Bit HD-2D Pixel Renderer & RPG HUD)
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { eval24hEnv, fmtClock } from './env24h.js';
import { createGame, RECIPES } from './game.js';
import { getActiveQuest, SEAL_REGIONS, STORY_ART } from './story.js';
import { getCharacterAtlas } from './sprites.js';
import { SHARED_U, createSkyDome } from './materials.js';
import { initAudio, toggleMute } from './audio.js';

const $ = (id) => document.getElementById(id);
const canvas = $('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.BasicShadowMap; // Crisp pixel-friendly shadows
renderer.toneMapping = THREE.NoToneMapping;

const camera = new THREE.PerspectiveCamera(52, innerWidth / innerHeight, 0.25, 260);
const PIX_W = 360;
function resizePixelBuffer() {
  const h = Math.max(240, Math.round(PIX_W * (innerHeight / Math.max(1, innerWidth))));
  renderer.setPixelRatio(1);
  renderer.setSize(PIX_W, h, false);
  camera.aspect = PIX_W / h;
  camera.updateProjectionMatrix();
}
resizePixelBuffer();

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
const skyDome = createSkyDome();
scene.add(skyDome);

// Draw animated crisp castaway sprites onto Title emblem canvas
const tCtx = $('titleSprites').getContext('2d');
tCtx.imageSmoothingEnabled = false;
const rowanSheet = getCharacterAtlas('rowan').canvas;
const lyraSheet = getCharacterAtlas('lyra').canvas;
function drawTitleBadge(now) {
  tCtx.fillStyle = '#091422';
  tCtx.fillRect(0, 0, 96, 64);
  tCtx.fillStyle = '#152940';
  tCtx.fillRect(0, 48, 96, 16);
  const f = Math.floor(now * 0.005) % 4;
  tCtx.drawImage(rowanSheet, f * 32, 0, 32, 32, 8, 12, 40, 40);
  tCtx.drawImage(lyraSheet, ((f + 2) % 4) * 32, 0, 32, 32, 48, 12, 40, 40);
}

// UI Controller Hooks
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
g.initWorld(1, 0);

if (g.hasSave()) $('contBtn').style.display = 'inline-flex';

const qs = new URLSearchParams(location.search);
if (qs.has('hour')) { g.liveClock = false; g.hours = Number(qs.get('hour')) || 12; }
if (qs.get('play') === '1') {
  g.started = true; g.introDone = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
}

const env0 = eval24hEnv(g.hours);
$('tMeta').textContent = `Local Device Time: ${fmtClock(g.hours)} (${env0.phase}) · Dynamic pixel sun, lantern glow & shadows sync live.`;

$('contBtn').onclick = () => {
  initAudio();
  if (g.load()) {
    g.started = true; g.introDone = true;
    document.body.classList.add('play');
    $('title').classList.add('off');
    ui.toast(`Loaded Day ${g.day} · ${g.world.reg.name}`);
  }
};

$('startBtn').onclick = () => {
  initAudio();
  g.resetSave();
  g.started = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  if (!qs.get('play')) {
    g.introT = 0; g.introDone = false;
    ui.toast('Prologue: Opening Sanctuary Pan…');
  }
};

function openCraft() {
  g.paused = true;
  ovCard.innerHTML = `
    <div class="cardBody">
      <div style="display:flex;justify-content:space-between;align-items:center">
        <h2>CRAFTING, SETTLEMENT &amp; SHIP</h2>
        <button class="btn" id="mClose">Close [Esc]</button>
      </div>
      <div class="grid" id="cGrid"></div>
    </div>`;
  const grid = $('cGrid');
  RECIPES.forEach((r) => {
    const ok = Object.entries(r.cost).every(([k, v]) => (g.res[k] || 0) >= v);
    const cost = Object.entries(r.cost).map(([k, v]) => `${v} ${k}`).join(' · ');
    const d = document.createElement('div');
    d.className = 'icard';
    d.innerHTML = `<strong>${r.name}</strong><span style="color:#9fb4ca">${r.desc}</span><span style="color:#f4b942">Cost: ${cost}</span><button class="btn ${ok ? 'prim' : ''}" ${ok ? '' : 'disabled'}>${ok ? 'Craft / Build' : 'Need Materials'}</button>`;
    d.querySelector('button').onclick = () => { if (g.craft(r.id)) openCraft(); };
    grid.appendChild(d);
  });
  $('mClose').onclick = () => { overlay.classList.remove('on'); g.paused = false; };
  overlay.classList.add('on');
}

function openWorldMap() {
  g.paused = true;
  ovCard.innerHTML = `
    <div class="cardBody">
      <div style="display:flex;justify-content:space-between;align-items:center">
        <h2>ARCHIPELAGO CHART // TIDE-SEALS (${g.seals}/4)</h2>
        <button class="btn" id="mClose">Close [Esc]</button>
      </div>
      <div class="grid">
        ${SEAL_REGIONS.map((s, idx) => `
          <div class="icard">
            <strong>${s.region}</strong>
            <span style="color:#48cae4">${s.seal} · ${s.boss}</span>
            <span style="color:${idx < g.seals ? '#52b788' : '#f4b942'}">${idx < g.seals ? 'SEAL RECOVERED' : idx === g.seals ? 'ACTIVE TARGET' : 'LOCKED'}</span>
          </div>`).join('')}
      </div>
      <p style="font-size:12px;color:#9fb4ca">Once you capture The Black Gull in Act IV, press [R] to sail between islands and explore infinite seeded shores.</p>
    </div>`;
  $('mClose').onclick = () => { overlay.classList.remove('on'); g.paused = false; };
  overlay.classList.add('on');
}

// Controls
const keys = Object.create(null);
let dragging = false, lx = 0, ly = 0;

canvas.addEventListener('mousedown', (e) => { initAudio(); dragging = true; lx = e.clientX; ly = e.clientY; });
addEventListener('mouseup', () => { dragging = false; });
addEventListener('mousemove', (e) => {
  if (!dragging) return;
  g.camYaw -= (e.clientX - lx) * 0.007;
  g.camPit = Math.max(0.14, Math.min(1.15, g.camPit + (e.clientY - ly) * 0.005));
  lx = e.clientX; ly = e.clientY;
});
canvas.addEventListener('wheel', (e) => { g.camDist = Math.max(7, Math.min(36, g.camDist + e.deltaY * 0.015)); }, { passive: true });

$('bInteract').onclick = () => { initAudio(); g.interact(); };
$('bAttack').onclick = () => { initAudio(); g.attack(); };
$('bEat').onclick = () => { initAudio(); g.eat(); };
$('bCraft').onclick = () => { initAudio(); openCraft(); };
$('bRest').onclick = () => { initAudio(); g.restWatch(); $('bTime').innerHTML = '<kbd>T</kbd> FAST'; };
$('bTime').onclick = () => { g.liveClock = !g.liveClock; $('bTime').innerHTML = g.liveClock ? '<kbd>T</kbd> 24H' : '<kbd>T</kbd> FAST'; };
$('bSail').onclick = () => { initAudio(); g.toggleSail(); };
$('bMap').onclick = () => { initAudio(); openWorldMap(); };
$('bSound').onclick = () => { const m = toggleMute(); $('bSound').innerHTML = m ? '<kbd>V</kbd> MUTE' : '<kbd>V</kbd> SFX'; };

addEventListener('keydown', (e) => {
  if (e.code === 'Escape' && overlay.classList.contains('on')) { overlay.classList.remove('on'); g.paused = false; return; }
  if (!g.started) { if (e.code === 'Enter') $('startBtn').click(); return; }
  keys[e.code] = true;
  if (e.code === 'KeyE') g.interact();
  if (e.code === 'Space') { e.preventDefault(); g.attack(); }
  if (e.code === 'KeyF') g.eat();
  if (e.code === 'KeyC') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCraft();
  if (e.code === 'KeyM') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openWorldMap();
  if (e.code === 'KeyN') $('bRest').click();
  if (e.code === 'KeyT') $('bTime').click();
  if (e.code === 'KeyR') g.toggleSail();
  if (e.code === 'KeyV') $('bSound').click();
});
addEventListener('keyup', (e) => { keys[e.code] = false; });
addEventListener('resize', resizePixelBuffer);

// Pixel Compass & Crisp 68x68 Minimap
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
  const dist = Math.round(hypot(q.target.x - px, q.target.z - pz));
  $('qDist').textContent = `► ${dist} m`;

  $('sHp').style.width = `${g.hp}%`;
  $('sHun').style.width = `${g.hunger}%`;
  $('sWrm').style.width = `${g.warmth}%`;
  $('resRow').innerHTML = [
    ['WOOD', g.res.wood],
    ['STONE', g.res.stone],
    ['FOOD', g.res.food],
    ['GOLD', g.res.gold],
    ['CREW', g.companions.length + 1],
  ].map(([k, v]) => `<div class="rTile"><span>${k}</span><b>${v}</b></div>`).join('');
  $('mRegion').textContent = g.world.reg.name.split(' ')[0];
  $('mSeals').textContent = `${g.seals}/4 ★`;
  $('bSail').style.display = g.shipOwned ? 'inline-flex' : 'none';

  const pEl = $('prompt');
  if (q.interactLabel && dist <= (q.interactRadius || 3.8)) {
    pEl.textContent = q.interactLabel;
    pEl.classList.add('on');
  } else {
    pEl.classList.remove('on');
  }

  // Compass strip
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

  // Pixelated 68x68 Minimap
  mmCtx.fillStyle = '#092234';
  mmCtx.fillRect(0, 0, 68, 68);
  const toM = (x, z) => [Math.round(34 + x), Math.round(34 + z)];
  // Sand rim & lush green island disc drawn in pixel blocks
  for (let y = -28; y <= 28; y++) {
    for (let x = -28; x <= 28; x++) {
      const r2 = x * x + y * y;
      if (r2 <= 26 * 26) {
        mmCtx.fillStyle = r2 > 22 * 22 ? '#d4b475' : '#2f6b3a';
        mmCtx.fillRect(34 + x, 34 + y, 1, 1);
      }
    }
  }
  mmCtx.fillStyle = '#9aa5a0'; mmCtx.fillRect(31, 14, 6, 5);
  const [lxM, lzM] = toM(8.5, -9);
  mmCtx.fillStyle = '#38bdf8'; mmCtx.fillRect(lxM - 2, lzM - 2, 5, 5);

  mmCtx.fillStyle = '#52b788';
  g.companions.forEach((c) => { const [mx, mz] = toM(c.x, c.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });
  mmCtx.fillStyle = '#e63946';
  g.enemies.forEach((e) => { const [mx, mz] = toM(e.x, e.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });

  const [ox, oz] = toM(q.target.x, q.target.z);
  mmCtx.fillStyle = '#f4b942';
  mmCtx.fillRect(ox - 2, oz - 2, 4, 1); mmCtx.fillRect(ox - 2, oz + 2, 4, 1);
  mmCtx.fillRect(ox - 2, oz - 2, 1, 4); mmCtx.fillRect(ox + 2, oz - 2, 1, 4);

  const [pmx, pmz] = toM(px, pz);
  mmCtx.fillStyle = '#ffffff'; mmCtx.fillRect(pmx - 1, pmz - 1, 3, 3);

  // Floating pixel damage / loot popups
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

function hypot(a, b) { return Math.hypot(a, b); }

// Render Loop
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
  g.world.relCrystal.position.y = 5.0 + Math.sin(now * 0.003) * 0.25;
  g.fireLight.intensity = g.structs.some((s) => s.kind === 'fire' || s.kind === 'brazier' || s.kind === 'beacon')
    ? (env.isNight ? 6.5 : 2.5) + Math.sin(now * 0.014) * 0.7
    : 0;

  g.step(dt, keys, g.camYaw);

  const q = getActiveQuest(g);
  g.world.beaconGroup.position.set(q.target.x, g.mode === 'land' ? Math.max(0, g.world.ringPos.y) : 0, q.target.z);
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

  renderer.render(scene, camera);
}
requestAnimationFrame(animate);
