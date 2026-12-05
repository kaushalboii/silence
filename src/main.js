// ============================================================================
// TIDEBOUND: THE DROWNED WATCH — Dual 3D + 2D Bayer Pixel Art Renderer & HUD
// Level 1: Original 1b2c69c 3D Tidebound | Levels 2-3: Last Light 3D & Pixel
// ============================================================================
import * as THREE from '../lib/three.module.min.js';
import { eval24hEnv, fmtClock } from './env24h.js';
import { createGame, RECIPES } from './game.js';
import { getActiveQuest, LEVELS, SEAL_REGIONS, STORY_ART, STORY_CHAPTERS } from './story.js';
import { GAME_CONFIG } from './levels.config.js';
import { getCharacterAtlas } from './sprites.js';
import { SHARED_U, createSkyDome } from './materials.js';
import { surfaceHeight } from './world.js';
import { createWatchScene } from './watch3d.js';
import { initAudio, toggleMute } from './audio.js';

const $ = (id) => document.getElementById(id);
const canvas = $('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.BasicShadowMap;
renderer.toneMapping = THREE.NoToneMapping;

const camera = new THREE.PerspectiveCamera(52, innerWidth / Math.max(1, innerHeight), 0.25, 260);
const scene = new THREE.Scene();
const fogLevel1 = new THREE.FogExp2(0x8cc8ec, 0.011);
const fogLevel2 = new THREE.Fog(0x0a1320, 30, 110);
scene.background = new THREE.Color(0x0b1420);
scene.fog = fogLevel1;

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

const watch3d = createWatchScene(scene);

// Crisp 2D Pixel Art Post-Processing Pass (Renders live 3D into ordered-dithered 16-bit Pixel Art)
let rtLow = null;
const postMat = new THREE.ShaderMaterial({
  uniforms: {
    tDiffuse: { value: null },
    uTexSize: { value: new THREE.Vector2(360, 202) },
  },
  vertexShader: `varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }`,
  fragmentShader: `
    uniform sampler2D tDiffuse;
    uniform vec2 uTexSize;
    varying vec2 vUv;
    float bayer(vec2 p) {
      int x = int(mod(p.x, 4.0));
      int y = int(mod(p.y, 4.0));
      vec4 row = (y == 0) ? vec4(0.0, 8.0, 2.0, 10.0)
               : (y == 1) ? vec4(12.0, 4.0, 14.0, 6.0)
               : (y == 2) ? vec4(3.0, 11.0, 1.0, 9.0)
               :            vec4(15.0, 7.0, 13.0, 5.0);
      float v = (x == 0) ? row.x : (x == 1) ? row.y : (x == 2) ? row.z : row.w;
      return v / 16.0;
    }
    void main() {
      vec2 pix = floor(vUv * uTexSize);
      vec2 uv = (pix + 0.5) / uTexSize;
      vec3 col = texture2D(tDiffuse, uv).rgb;
      float d = (bayer(pix) - 0.5) * 0.055;
      col = floor(clamp(col + d, 0.0, 1.0) * 18.0 + 0.5) / 18.0;
      gl_FragColor = vec4(col, 1.0);
    }
  `,
  depthTest: false,
  depthWrite: false,
});
const postScene = new THREE.Scene();
const postCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
postScene.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), postMat));

// Mac vs Win/Linux shortcut keycaps
const isMac = /Mac|iPhone|iPad|iPod/i.test(navigator.userAgentData?.platform || navigator.platform || navigator.userAgent || '');
const MOD_LBL = isMac ? '⌘' : 'Ctrl';
$('kbd2D').textContent = `${MOD_LBL}+2`;
$('kbd3D').textContent = `${MOD_LBL}+3`;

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

// Build 5 Lantern Glass Pane icons inside #dwPanesRow
const panesRow = $('dwPanesRow');
const paneEls = [];
for (let i = 0; i < 5; i++) {
  const d = document.createElement('div');
  d.className = 'paneIcon';
  panesRow.appendChild(d);
  paneEls.push(d);
}

const overlay = $('overlay'), ovCard = $('ovCard'), popLayer = $('popLayer');
let toastTmr = 0;
let endModalShown = false;
let dawnCardModalShown = false;

const ui = {
  onAfterCutscene: null,
  toast(msg) {
    $('toast').textContent = msg;
    $('toast').classList.add('on');
    toastTmr = 4.0;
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
    $('ovCont').onclick = () => {
      overlay.classList.remove('on');
      g.paused = false;
      const fn = ui.onAfterCutscene;
      ui.onAfterCutscene = null;
      if (fn) fn();
    };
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
        <p>All four Tide-Seals pulse around the Silent Reliquary. Choose the fate of the archipelago before sailing north:</p>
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

function resizeViewport() {
  const is2D = g.settings.viewMode === '2d';
  const pw = g.settings.pixelWidth || 360;
  const ph = Math.max(160, Math.round(pw * (innerHeight / Math.max(1, innerWidth))));

  if (!rtLow || rtLow.width !== pw || rtLow.height !== ph) {
    if (rtLow) rtLow.dispose();
    rtLow = new THREE.WebGLRenderTarget(pw, ph, {
      minFilter: THREE.NearestFilter,
      magFilter: THREE.NearestFilter,
      depthBuffer: true,
    });
  }
  postMat.uniforms.uTexSize.value.set(pw, ph);

  renderer.setPixelRatio(is2D ? 1 : Math.min(devicePixelRatio || 1, 2));
  renderer.setSize(innerWidth, innerHeight, false);
  camera.aspect = innerWidth / Math.max(1, innerHeight);
  camera.updateProjectionMatrix();
}

function setViewMode(mode, silent = false) {
  g.settings.viewMode = mode === '2d' ? '2d' : '3d';
  g.saveSettings();
  document.body.classList.toggle('v2d', g.settings.viewMode === '2d');
  $('btnView2D').classList.toggle('on', g.settings.viewMode === '2d');
  $('btnView3D').classList.toggle('on', g.settings.viewMode === '3d');
  resizeViewport();
  if (!silent) {
    ui.toast(g.settings.viewMode === '2d'
      ? `2D Pixel View Active (${MOD_LBL}+3 for 3D)`
      : `3D View Active (${MOD_LBL}+2 for 2D Pixel)`);
  }
}

g.initWorld(1, 0);
setViewMode(g.settings.viewMode === '2d' ? '2d' : '3d', true);
if (g.hasSave()) $('contBtn').style.display = 'inline-flex';

const qs = new URLSearchParams(location.search);
if (qs.has('hour')) { g.settings.liveClock = false; g.hours = Number(qs.get('hour')) || 12; }
if (qs.get('view') === '2d' || qs.get('view') === '3d') setViewMode(qs.get('view'), true);
if (qs.get('play') === '1') {
  g.started = true; g.introDone = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  const ql = Number(qs.get('level') || 1);
  if (ql >= 2) {
    g.activeLevel = ql === 3 ? 3 : 2;
    g.watch.touchpadMode = !!g.settings.touchpadMode;
    if (ql === 3) { g.watch.night = 3; g.watch.bannerText = 'WATCH III · LEVIATHAN OF THE SEAL'; }
  }
}

const env0 = eval24hEnv(g.hours);
$('tMeta').textContent = `Local Time: ${fmtClock(g.hours)} (${env0.phase}) · ${MOD_LBL}+2 (2D Pixel) / ${MOD_LBL}+3 (3D View)`;

const bootAudio = () => initAudio(!g.settings.sfx);

$('btnView2D').onclick = () => { bootAudio(); setViewMode('2d'); };
$('btnView3D').onclick = () => { bootAudio(); setViewMode('3d'); };

$('contBtn').onclick = () => {
  bootAudio();
  if (g.load()) {
    g.started = true; g.introDone = true;
    document.body.classList.add('play');
    $('title').classList.add('off');
    const lvlInfo = LEVELS[g.activeLevel - 1] || LEVELS[0];
    ui.toast(`Loaded ${lvlInfo.tag}: ${lvlInfo.name}`);
  }
};

$('lvl1Btn').onclick = () => {
  bootAudio();
  g.resetSave();
  g.started = true; g.activeLevel = 1;
  document.body.classList.add('play');
  $('title').classList.add('off');
  g.introT = 0; g.introDone = false;
  ui.toast('Level I · Opening Sanctuary Pan…');
};

$('lvl2Btn').onclick = () => {
  bootAudio();
  endModalShown = false; dawnCardModalShown = false;
  g.started = true; g.introDone = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  g.enterLevel(2);
};

$('lvl3Btn').onclick = () => {
  bootAudio();
  endModalShown = false; dawnCardModalShown = false;
  g.started = true; g.introDone = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  g.enterLevel(3);
};

// Unified Campaign Menu
function openCampMenu(activeTab = 'levels') {
  g.paused = true;
  clearKeys();
  const tabs = g.activeLevel >= 2
    ? [['levels', 'Levels'], ['journal', 'Journal'], ['settings', 'Settings']]
    : [['craft', 'Craft & Bag'], ['journal', 'Journal'], ['levels', 'Levels & Seals'], ['settings', 'Settings']];
  if (g.activeLevel >= 2 && activeTab === 'craft') activeTab = 'levels';

  let bodyHtml = '';
  if (activeTab === 'craft') {
    bodyHtml = `
      <div class="setRow">
        <span><strong>Camp Rations</strong> — Berries: <b style="color:#f2b33d">${g.res.food}</b> · HP: <b>${Math.round(g.hp)}</b> · Sword: <b>${g.swordDmg}</b></span>
        <button class="btn ${g.res.food > 0 ? 'prim' : ''}" id="eatBtn" ${g.res.food > 0 ? '' : 'disabled'}>Eat Berry (+15 HP) [F]</button>
      </div>
      <div class="grid" id="cGrid"></div>`;
  } else if (activeTab === 'journal') {
    const crew = ['Rowan (You)'].concat(g.companions.map((c) => c.name)).join(' · ');
    bodyHtml = `
      <div class="setRow"><span><strong>Active Crew:</strong> ${crew}</span><span><strong>Current Level:</strong> Level ${g.activeLevel}</span></div>
      <div class="choices">
        ${STORY_CHAPTERS.map((ch) => {
          const unlocked = g.stage >= ch.minStage || (ch.minStage === 13 && g.activeLevel >= 2) || (ch.minStage === 14 && g.activeLevel === 3);
          return `<div class="icard" style="opacity:${unlocked ? 1 : 0.48}">
            <div style="display:flex;justify-content:space-between"><strong style="color:#f2b33d">${ch.act} · ${ch.title}</strong><span style="color:${unlocked ? '#52b788' : '#9fb4ca'}">${unlocked ? 'UNLOCKED' : 'LOCKED'}</span></div>
            <span style="color:#e4dac2;line-height:1.45">${unlocked ? ch.summary : 'Continue the campaign or pick this Level in Levels.'}</span>
          </div>`;
        }).join('')}
      </div>`;
  } else if (activeTab === 'levels') {
    bodyHtml = `
      <div class="choices">
        ${LEVELS.map((lv) => {
          const isCur = g.activeLevel === lv.id;
          return `
            <div class="setRow">
              <div style="max-width:440px">
                <strong style="color:${lv.id === 1 ? '#f2b33d' : lv.id === 2 ? '#48cae4' : '#ff6b9e'}">${lv.tag} // ${lv.name.toUpperCase()}</strong>
                <div style="font-size:11.5px;color:#b8c7d9;margin-top:2px">${lv.desc}</div>
              </div>
              <button class="btn ${isCur ? 'on' : lv.id === 1 ? 'prim' : 'teal'}" data-play-lvl="${lv.id}">${isCur ? `Restart ${lv.tag}` : `Play ${lv.tag}`}</button>
            </div>`;
        }).join('')}
      </div>
      <div class="grid">
        ${SEAL_REGIONS.map((s, idx) => `
          <div class="icard">
            <strong>${s.region}</strong>
            <span style="color:#48cae4">${s.seal} · ${s.boss}</span>
            <span style="color:${idx < g.seals ? '#52b788' : '#f2b33d'}">${idx < g.seals ? 'SEAL RECOVERED' : idx === g.seals ? 'ACTIVE TARGET' : 'LOCKED'}</span>
          </div>`).join('')}
      </div>`;
  } else {
    const s = g.settings;
    bodyHtml = `
      <div class="setRow">
        <span><strong>View Mode</strong> (${MOD_LBL}+2 · ${MOD_LBL}+3)</span>
        <div style="display:flex;gap:6px">
          <button class="btn ${s.viewMode === '2d' ? 'on' : ''}" id="mView2D">2D Pixel (${MOD_LBL}+2)</button>
          <button class="btn ${s.viewMode === '3d' ? 'on' : ''}" id="mView3D">3D View (${MOD_LBL}+3)</button>
        </div>
      </div>
      <div class="setRow">
        <span><strong>Beacon Aim Assist (Levels II–III)</strong></span>
        <div style="display:flex;gap:6px">
          <button class="btn ${!s.touchpadMode ? 'on' : ''}" id="mAimMouse">Mouse Precision</button>
          <button class="btn ${s.touchpadMode ? 'on' : ''}" id="mAimPad">Trackpad Assist (Wide)</button>
        </div>
      </div>
      <div class="setRow">
        <span><strong>2D Pixel Grid Resolution</strong></span>
        <div style="display:flex;gap:6px">
          ${[[280, '280p Retro'], [360, '360p Classic'], [480, '480p Crisp']].map(([w, lbl]) =>
            `<button class="btn ${s.pixelWidth === w ? 'on' : ''}" data-px="${w}">${lbl}</button>`
          ).join('')}
        </div>
      </div>
      <div class="setRow">
        <span><strong>24H Clock &amp; Lighting</strong> (${fmtClock(g.hours)})</span>
        <div style="display:flex;gap:6px;flex-wrap:wrap">
          <button class="btn ${s.liveClock ? 'on' : ''}" id="setLive">Live 24H</button>
          <button class="btn" id="setRest">Rest +4H</button>
          <button class="btn" data-hr="10.5">Morning</button>
          <button class="btn" data-hr="17.6">Sunset</button>
          <button class="btn" data-hr="22.0">Night</button>
        </div>
      </div>
      <div class="setRow">
        <span><strong>Audio &amp; Save Data</strong></span>
        <div style="display:flex;gap:6px">
          <button class="btn ${s.sfx ? 'on' : ''}" id="setSfx">${s.sfx ? 'SFX: ON' : 'SFX: MUTED'}</button>
          <button class="btn" id="setReset" style="border-color:#e63946;color:#ff8fa3">Reset Voyage</button>
        </div>
      </div>`;
  }

  ovCard.innerHTML = `
    <div class="cardBody">
      <div style="display:flex;justify-content:space-between;align-items:center">
        <h2>TIDEBOUND: THE DROWNED WATCH</h2>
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
      d.innerHTML = `<strong>${r.name}</strong><span style="color:#9fb4ca">${r.desc}</span><span style="color:#f2b33d">Cost: ${cost}</span><button class="btn ${ok ? 'prim' : ''}" ${ok ? '' : 'disabled'}>${ok ? 'Craft / Build' : 'Need Materials'}</button>`;
      d.querySelector('button').onclick = () => { if (g.craft(r.id)) openCampMenu('craft'); };
      grid.appendChild(d);
    });
  } else if (activeTab === 'levels') {
    ovCard.querySelectorAll('[data-play-lvl]').forEach((b) => {
      b.onclick = () => {
        overlay.classList.remove('on');
        g.paused = false;
        endModalShown = false;
        dawnCardModalShown = false;
        g.enterLevel(Number(b.dataset.playLvl));
      };
    });
  } else if (activeTab === 'settings') {
    $('mView2D').onclick = () => { setViewMode('2d'); openCampMenu('settings'); };
    $('mView3D').onclick = () => { setViewMode('3d'); openCampMenu('settings'); };
    $('mAimMouse').onclick = () => { g.settings.touchpadMode = false; g.saveSettings(); openCampMenu('settings'); };
    $('mAimPad').onclick = () => { g.settings.touchpadMode = true; g.saveSettings(); openCampMenu('settings'); };
    ovCard.querySelectorAll('[data-px]').forEach((b) => {
      b.onclick = () => { g.settings.pixelWidth = Number(b.dataset.px); g.saveSettings(); resizeViewport(); openCampMenu('settings'); };
    });
    $('setLive').onclick = () => { g.settings.liveClock = !g.settings.liveClock; g.saveSettings(); openCampMenu('settings'); };
    $('setRest').onclick = () => { g.restWatch(); openCampMenu('settings'); };
    ovCard.querySelectorAll('[data-hr]').forEach((b) => {
      b.onclick = () => { g.settings.liveClock = false; g.hours = Number(b.dataset.hr); g.saveSettings(); openCampMenu('settings'); };
    });
    $('setSfx').onclick = () => { bootAudio(); g.settings.sfx = !toggleMute(); g.saveSettings(); openCampMenu('settings'); };
    $('setReset').onclick = () => { g.resetSave(); location.reload(); };
  }

  overlay.classList.add('on');
}

// Unified Controls: Orbit Drag (Level 1) + Mouse Aim/Hold Burn (Levels 2-3)
const keys = Object.create(null);
const clearKeys = () => { for (const k in keys) keys[k] = false; };
let drag = false, lx = 0, ly = 0;
let aimNormX = 0.25, aimNormY = 0.05;
let mouseHeld = false;

addEventListener('mousedown', (e) => {
  if (e.target?.closest?.('.hotbar, .viewChip, .quest, .mapBox, #overlay, #title')) return;
  bootAudio();
  if (e.button === 0) {
    mouseHeld = true;
    drag = true;
    lx = e.clientX; ly = e.clientY;
  }
});
addEventListener('mouseup', (e) => { if (e.button === 0) { mouseHeld = false; drag = false; } });
addEventListener('mousemove', (e) => {
  aimNormX = ((e.clientX / Math.max(1, innerWidth)) * 2 - 1);
  aimNormY = ((e.clientY / Math.max(1, innerHeight)) * 2 - 1);
  if (drag && g.started && !g.paused && g.activeLevel === 1) {
    const s = g.settings.camSens || 1.0;
    g.camYaw -= (e.clientX - lx) * 0.005 * s;
    g.camPit = Math.max(0.14, Math.min(0.88, g.camPit + (e.clientY - ly) * 0.004 * s));
    lx = e.clientX; ly = e.clientY;
  }
});
addEventListener('wheel', (e) => {
  if (g.started && !g.paused && g.activeLevel === 1) g.camDist = Math.max(7.5, Math.min(24, g.camDist + e.deltaY * 0.01));
}, { passive: true });
addEventListener('blur', () => { clearKeys(); drag = false; mouseHeld = false; });

$('bInteract').onclick = () => { bootAudio(); g.interact(); };
$('bAttack').onclick = () => { bootAudio(); g.attack(); };
$('bCraft').onclick = () => { bootAudio(); openCampMenu(g.activeLevel >= 2 ? 'levels' : 'craft'); };
$('bSail').onclick = () => { bootAudio(); g.toggleSail(); };
$('bMenu').onclick = () => { bootAudio(); openCampMenu(g.activeLevel >= 2 ? 'levels' : 'journal'); };
$('questBox').onclick = () => { bootAudio(); openCampMenu('journal'); };
$('mapBox').onclick = () => { bootAudio(); openCampMenu('levels'); };

addEventListener('keydown', (e) => {
  if ((e.ctrlKey || e.metaKey) && !e.shiftKey && !e.altKey) {
    if (e.code === 'Digit2' || e.key === '2') { e.preventDefault(); bootAudio(); setViewMode('2d'); return; }
    if (e.code === 'Digit3' || e.key === '3') { e.preventDefault(); bootAudio(); setViewMode('3d'); return; }
  }
  if (e.code === 'Escape') {
    if (overlay.classList.contains('on')) { overlay.classList.remove('on'); g.paused = false; }
    else if (g.started) openCampMenu(g.activeLevel >= 2 ? 'levels' : 'settings');
    return;
  }
  if (!g.started) { if (e.code === 'Enter') $('lvl1Btn').click(); return; }
  if (!g.paused) keys[e.code] = true;
  if (e.code === 'KeyE') g.interact();
  if (e.code === 'Space') { e.preventDefault(); g.attack(); }
  if (e.code === 'KeyF') g.eat();
  if (e.code === 'Tab' && g.activeLevel >= 2) { e.preventDefault(); g.toggleSail(); }
  if (e.code === 'KeyC') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu(g.activeLevel >= 2 ? 'levels' : 'craft');
  if (e.code === 'KeyJ') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('journal');
  if (e.code === 'KeyM') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('levels');
  if (e.code === 'KeyN') g.restWatch();
  if (e.code === 'KeyT') { g.settings.liveClock = !g.settings.liveClock; g.saveSettings(); ui.toast(g.settings.liveClock ? 'Live 24H Clock Enabled' : 'Fast Time Enabled'); }
  if (e.code === 'KeyR') g.toggleSail();
  if (e.code === 'KeyV') { bootAudio(); g.settings.sfx = !toggleMute(); g.saveSettings(); ui.toast(g.settings.sfx ? 'Audio ON' : 'Audio MUTED'); }
});
addEventListener('keyup', (e) => { keys[e.code] = false; });
addEventListener('resize', resizeViewport);

const mmCtx = $('minimap').getContext('2d');
mmCtx.imageSmoothingEnabled = false;
const COMP_DIRS = [['N', 0], ['NE', 0.785], ['E', 1.57], ['SE', 2.356], ['S', 3.1416], ['SW', -2.356], ['W', -1.57], ['NW', -0.785]];
const wrapA = (a) => ((a + Math.PI) % (Math.PI * 2) + Math.PI * 2) % (Math.PI * 2) - Math.PI;
const projV = new THREE.Vector3();

function showWatchOutcomeModal(isWin, dw) {
  endModalShown = true;
  g.paused = true;
  ovCard.innerHTML = `
    <img class="cutArt" src="${isWin ? STORY_ART.heart : STORY_ART.beacon}" alt="Outcome">
    <div class="cardBody">
      <h2>${isWin ? 'THE SUNFIRE BEACON HELD — DAWN HAS COME' : 'THE SUNFIRE BEACON WENT OUT'}</h2>
      <p>${isWin
        ? `Dawn spills golden light across the shattered Reliquary! You banished ${dw.thingsBurned} abyssal horrors with ${dw.panesLeft}/5 Lantern Panes intact.`
        : `Darkness claimed all 5 Lantern Panes during ${g.activeLevel === 3 ? 'Level III: Leviathan Finale' : `Level II · Watch ${dw.night}`} (${dw.thingsBurned} horrors banished). Rekindle Kael's Beacon!`}</p>
      <div style="display:flex;gap:10px;justify-content:flex-end;flex-wrap:wrap">
        <button class="btn" id="dwToLvl1">Replay Level I</button>
        <button class="btn prim" id="dwRetry">${isWin ? 'Replay Level III' : `Retry Level ${g.activeLevel}`}</button>
      </div>
    </div>`;
  overlay.classList.add('on');
  $('dwRetry').onclick = () => { overlay.classList.remove('on'); g.paused = false; endModalShown = false; g.enterLevel(g.activeLevel); };
  $('dwToLvl1').onclick = () => { overlay.classList.remove('on'); g.paused = false; endModalShown = false; g.enterLevel(1); };
}

function updateHUD(env, q) {
  const isL2Plus = g.activeLevel >= 2;
  document.body.classList.toggle('lvl2plus', isL2Plus);
  document.body.classList.toggle('lvl1', !isL2Plus);

  // Common Objective Card (Top-Left across ALL Levels I, II & III)
  $('qAct').textContent = q.act;
  $('qTitle').textContent = q.title;
  $('qHint').textContent = q.hint;

  // Common 4-Button Bottom Bar across ALL Levels I, II & III
  const actCfg = GAME_CONFIG.commonActions[g.activeLevel] || GAME_CONFIG.commonActions[1];
  $('bInteract').innerHTML = `<kbd>E</kbd> ${actCfg.e}`;
  $('bAttack').innerHTML = isL2Plus
    ? `<kbd>SPC</kbd> ${g.watch.isSideView ? 'Surface' : 'Abyss'}`
    : `<kbd>SPC</kbd> ${g.mode === 'sea' ? 'Cannon' : actCfg.spc}`;
  $('bCraft').innerHTML = `<kbd>C</kbd> ${actCfg.c}`;
  $('bMenu').innerHTML = `<kbd>ESC</kbd> ${actCfg.esc}`;
  const bSail = $('bSail');
  bSail.style.display = (!isL2Plus && g.shipOwned) ? 'inline-flex' : 'none';
  if (!isL2Plus && g.shipOwned) bSail.innerHTML = g.mode === 'sea' ? '<kbd>R</kbd> Dock' : '<kbd>R</kbd> Sail';

  if (isL2Plus) {
    const dw = g.watch;
    $('qDist').textContent = dw.night === 3 ? `${Math.round(dw.krakenHp)} HP` : `${Math.max(0, Math.ceil(dw.nightDur - dw.nightTime))}s`;
    $('qClock').textContent = `LEVEL ${g.activeLevel} · STORM`;
    $('mRegion').textContent = g.activeLevel === 3 ? 'Leviathan' : 'Watch';
    $('mSeals').textContent = dw.victory ? 'DAWN ★' : `${dw.panesLeft}/5 ★`;

    // Minimap Radar (Crag + Storm Threats + Flotsam)
    mmCtx.fillStyle = '#071724';
    mmCtx.fillRect(0, 0, 70, 70);
    mmCtx.fillStyle = '#2d543e'; mmCtx.fillRect(30, 30, 10, 10);
    mmCtx.fillStyle = '#f2b33d'; mmCtx.fillRect(34, 34, 2, 2);
    mmCtx.fillStyle = '#48cae4';
    for (const f of dw.flotsams) mmCtx.fillRect(Math.round(35 + f.x * 1.4), Math.round(35 + f.z * 1.4), 3, 3);
    mmCtx.fillStyle = '#e63946';
    for (const c of dw.creatures) mmCtx.fillRect(Math.round(35 + c.x * 1.4), Math.round(35 + c.z * 1.4), 3, 3);

    $('dwDawnFill').style.width = dw.night === 3 ? '100%' : `${Math.min(100, (dw.nightTime / dw.nightDur) * 100)}%`;
    const bEl = $('dwBanner');
    bEl.textContent = dw.bannerText;
    bEl.classList.toggle('on', dw.bannerTimer > 0);

    paneEls.forEach((el, idx) => el.classList.toggle('cracked', idx >= dw.panesLeft));
    $('dwUpRow').innerHTML = `
      <span class="upBadge">RNG Lv.${dw.rangeLv}</span>
      <span class="upBadge">WDT Lv.${dw.widthLv}</span>
      <span class="upBadge">PWR Lv.${dw.powerLv}</span>`;
    $('dwOilFill').style.width = `${dw.oil}%`;
    $('dwOilTank').classList.toggle('sputter', dw.sputtering);

    const bossOn = dw.night === 3 && !dw.victory;
    $('dwBossBox').classList.toggle('on', bossOn);
    if (bossOn) {
      $('dwRopeFill').style.width = `${(dw.krakenHp / 1000) * 100}%`;
      const minCd = dw.finalPhase ? dw.headSlamCd : Math.min(...dw.tentacles.filter((t) => !t.severed).map((t) => t.slamCd), 11.5);
      $('dwSlamFill').style.width = `${Math.max(0, Math.min(100, (1 - minCd / 12) * 100))}%`;
    }

    $('dwDangerVignette').style.opacity = String(dw.dangerClose * 0.72);
    $('dwCrackFlash').style.opacity = String(dw.crackFlash);
    const ew = dw.edgeWarnings || {};
    $('dwEdgeL').style.opacity = String((ew.left || 0) * 0.85);
    $('dwEdgeR').style.opacity = String((ew.right || 0) * 0.85);
    $('dwEdgeT').style.opacity = String((ew.top || 0) * 0.85);
    $('dwEdgeB').style.opacity = String((ew.bottom || 0) * 0.9);

    const pEl = $('prompt');
    const cLbl = g.getContextPrompt();
    if (cLbl) { pEl.textContent = cLbl; pEl.classList.add('on'); } else pEl.classList.remove('on');

    if (dw.dawnCardActive && !dawnCardModalShown) {
      dawnCardModalShown = true;
      ui.toast(`WATCH ${dw.night} SURVIVED · ${dw.nightBurned} Horrors Banished · ${dw.nightUpgrades} Upgrades!`);
    } else if (!dw.dawnCardActive) dawnCardModalShown = false;

    if ((dw.victory || dw.gameOver) && !endModalShown) showWatchOutcomeModal(dw.victory, dw);
  } else {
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

    const pEl = $('prompt');
    const ctxLbl = (q.interactLabel && dist <= (q.interactRadius || 4.0)) ? q.interactLabel : g.getContextPrompt();
    if (ctxLbl) { pEl.textContent = ctxLbl; pEl.classList.add('on'); }
    else pEl.classList.remove('on');

    const lookYaw = wrapA(g.camYaw);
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
    $('compStrip').innerHTML = html;

    mmCtx.fillStyle = '#092234';
    mmCtx.fillRect(0, 0, 70, 70);
    const mSc = g.mode === 'sea' ? 0.42 : 1.0;
    const toM = (x, z) => [Math.round(35 + x * mSc), Math.round(35 + z * mSc)];
    const radM = Math.round(26 * mSc);
    const rimM = Math.round(22 * mSc);
    for (let y = -radM - 2; y <= radM + 2; y++) {
      for (let x = -radM - 2; x <= radM + 2; x++) {
        const r2 = x * x + y * y;
        if (r2 <= radM * radM) {
          mmCtx.fillStyle = r2 > rimM * rimM ? '#d4b475' : '#2f6b3a';
          mmCtx.fillRect(35 + x, 35 + y, 1, 1);
        }
      }
    }
    mmCtx.fillStyle = '#9aa5a0'; mmCtx.fillRect(Math.round(35 - 3 * mSc), Math.round(35 - 19 * mSc), Math.max(2, Math.round(6 * mSc)), Math.max(2, Math.round(5 * mSc)));
    const [lxM, lzM] = toM(8.5, -9);
    mmCtx.fillStyle = '#38bdf8'; mmCtx.fillRect(lxM - 1, lzM - 1, 3, 3);
    mmCtx.fillStyle = '#52b788';
    g.companions.forEach((c) => { const [mx, mz] = toM(c.x, c.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });
    mmCtx.fillStyle = '#e63946';
    g.enemies.forEach((e) => { const [mx, mz] = toM(e.x, e.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });
    g.enemyShips.forEach((es) => { const [mx, mz] = toM(es.x, es.z); mmCtx.fillRect(mx - 2, mz - 2, 4, 4); });
    const [ox, oz] = toM(q.target.x, q.target.z);
    mmCtx.fillStyle = '#f2b33d'; mmCtx.fillRect(ox - 2, oz - 2, 4, 4);
    const [pmx, pmz] = toM(px, pz);
    mmCtx.fillStyle = '#ffffff'; mmCtx.fillRect(pmx - 1, pmz - 1, 3, 3);
  }

  let popHtml = '';
  const iw = innerWidth, ih = innerHeight;
  for (const p of g.popups) {
    projV.set(p.x, p.y, p.z).project(camera);
    if (projV.z < 1) {
      const sx = (projV.x * 0.5 + 0.5) * iw;
      const sy = (-projV.y * 0.5 + 0.5) * ih;
      popHtml += `<span class="popTxt" style="left:${sx}px;top:${sy}px;color:${p.color};opacity:${Math.min(1, p.life * 2)}">${p.text}</span>`;
    }
  }
  popLayer.innerHTML = popHtml;
}

let lastNow = performance.now();
function animate(now) {
  requestAnimationFrame(animate);
  const dt = Math.min((now - lastNow) / 1000, 0.08);
  lastNow = now;
  const t = now * 0.001;

  if (toastTmr > 0) { toastTmr -= dt; if (toastTmr <= 0) $('toast').classList.remove('on'); }
  SHARED_U.uTime.value = t;
  if (!g.started) drawTitleBadge(now);

  const burnHeld = mouseHeld || !!keys.KeyB;
  g.step(dt, keys, g.camYaw, aimNormX, aimNormY, burnHeld);

  const isL2Plus = g.activeLevel >= 2;
  if (g.world) g.world.root.visible = !isL2Plus;
  g.dynGroup.visible = !isL2Plus;
  skyDome.visible = !isL2Plus;
  watch3d.group.visible = isL2Plus;

  const env = eval24hEnv(g.hours);
  const q = getActiveQuest(g);

  if (isL2Plus) {
    scene.fog = fogLevel2;
    playerLight.intensity = 0;
    g.fireLight.intensity = 0;
    watch3d.update(g, camera, sunLight, ambLight, t);
  } else {
    scene.fog = fogLevel1;
    SHARED_U.uSkyTop.value.copy(env.skyColor);
    SHARED_U.uSkyHor.value.copy(env.fogColor);
    SHARED_U.uSunDir.value.copy(env.sunDir);
    SHARED_U.uSunCol.value.copy(env.sunColor);
    SHARED_U.uIsNight.value = env.isNight ? 1.0 : 0.0;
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
      const pit = g.settings.viewMode === '2d' ? Math.max(g.camPit, 0.72) : g.camPit;
      camera.position.set(
        fx + Math.sin(g.camYaw) * Math.cos(pit) * d,
        fy + Math.sin(pit) * d,
        fz + Math.cos(g.camYaw) * Math.cos(pit) * d
      );
      camera.lookAt(fx, fy, fz);
    }
  }

  if (g.started) updateHUD(env, q);

  // Render live 3D natively (3D View) OR through low-res Bayer 16-bit Pixel Art pass (2D View)
  if (g.settings.viewMode === '2d' && rtLow) {
    renderer.setRenderTarget(rtLow);
    renderer.render(scene, camera);
    renderer.setRenderTarget(null);
    postMat.uniforms.tDiffuse.value = rtLow.texture;
    renderer.render(postScene, postCam);
  } else {
    renderer.setRenderTarget(null);
    renderer.render(scene, camera);
  }
}
requestAnimationFrame(animate);
