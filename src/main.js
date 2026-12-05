// ============================================================================
// TIDEBOUND: THE DROWNED WATCH — Dual 2D Pixel + 3D WebGL Loop & HUD
// ============================================================================
import { eval24hEnv, fmtClock } from './env24h.js';
import { createGame, RECIPES } from './game.js';
import { getActiveQuest, SEAL_REGIONS, STORY_ART, STORY_CHAPTERS } from './story.js';
import { getPortraitUrl, drawHuman } from './px_art.js';
import { renderMap1 } from './map1_island.js';
import { renderWatch2D, dismissDawnCard } from './map2_watch.js';
import { createView3D } from './view3d.js';
import { initAudio, toggleMute } from './audio.js';

const $ = (id) => document.getElementById(id);
const canvas = $('c');
const ctx = canvas.getContext('2d');
ctx.imageSmoothingEnabled = false;
const canvas3d = $('c3d');

const isMac = /Mac|iPhone|iPad|iPod/i.test(navigator.userAgentData?.platform || navigator.platform || navigator.userAgent || '');
const MOD_LBL = isMac ? '⌘' : 'Ctrl';
$('kbd2D').textContent = `${MOD_LBL}+2`;
$('kbd3D').textContent = `${MOD_LBL}+3`;

const tCtx = $('titleSprites').getContext('2d');
tCtx.imageSmoothingEnabled = false;
function drawTitleBadge(now) {
  tCtx.fillStyle = '#091422'; tCtx.fillRect(0, 0, 96, 64);
  tCtx.fillStyle = '#152940'; tCtx.fillRect(0, 48, 96, 16);
  const anim = now * 0.004;
  drawHuman(tCtx, 28, 46, 'rowan', anim, false, 0, false);
  drawHuman(tCtx, 66, 46, 'lyra', anim + 1.5, true, 0, false);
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
  showDialogue(key, name, role, text, choices) {
    ovCard.innerHTML = `
      <div class="cardBody">
        <div class="dlgHead">
          <img src="${getPortraitUrl(key)}" alt="${name}">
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
        <p>All four Tide-Seals pulse around the Silent Reliquary. Choose the fate of the seas:</p>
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

const g = createGame(ui);
let W = 480, H = 270;
let view3d = null;

function ensureView3D() {
  if (!view3d) view3d = createView3D(canvas3d);
  return view3d;
}

function setViewMode(mode, silent = false) {
  if (mode === '3d') {
    const v3 = ensureView3D();
    if (!v3) mode = '2d';
  }
  g.settings.viewMode = mode;
  g.saveSettings();
  document.body.classList.toggle('v3d', mode === '3d');
  $('btnView2D').classList.toggle('on', mode === '2d');
  $('btnView3D').classList.toggle('on', mode === '3d');
  if (mode === '3d' && view3d) view3d.resize();
  if (!silent) ui.toast(mode === '3d' ? `3D Stylized View Active (${MOD_LBL}+2 for 2D Pixel)` : `2D Pixel Art View Active (${MOD_LBL}+3 for 3D View)`);
}

function resizeAll() {
  W = g.settings.pixelWidth || 480;
  H = Math.max(200, Math.round(W * (innerHeight / Math.max(1, innerWidth))));
  canvas.width = W;
  canvas.height = H;
  ctx.imageSmoothingEnabled = false;
  if (view3d) view3d.resize();
}

resizeAll();
g.initWorld(1, 0);
setViewMode(g.settings.viewMode === '2d' ? '2d' : '3d', true);

if (g.hasSave()) $('contBtn').style.display = 'inline-flex';

const qs = new URLSearchParams(location.search);
if (qs.has('hour')) { g.settings.liveClock = false; g.hours = Number(qs.get('hour')) || 12; }
if (qs.get('view') === '2d' || qs.get('view') === '3d') setViewMode(qs.get('view'), true);
if (qs.get('play') === '1') {
  g.started = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  if (qs.get('map') === '2') {
    g.activeMap = 2;
    g.watch.touchpadMode = !!g.settings.touchpadMode;
    if (qs.get('boss') === '1') g.watch.night = 3;
  }
}

const env0 = eval24hEnv(g.hours);
$('tMeta').textContent = `Local Device Time: ${fmtClock(g.hours)} (${env0.phase}) · Toggle 2D (${MOD_LBL}+2) & 3D (${MOD_LBL}+3) anytime.`;

const bootAudio = () => initAudio(!g.settings.sfx);

$('tMouseBtn').onclick = () => {
  g.settings.touchpadMode = false; g.saveSettings();
  $('tMouseBtn').classList.add('on'); $('tPadBtn').classList.remove('on');
};
$('tPadBtn').onclick = () => {
  g.settings.touchpadMode = true; g.saveSettings();
  $('tPadBtn').classList.add('on'); $('tMouseBtn').classList.remove('on');
};
if (g.settings.touchpadMode) $('tPadBtn').click();

$('btnView2D').onclick = () => { bootAudio(); setViewMode('2d'); };
$('btnView3D').onclick = () => { bootAudio(); setViewMode('3d'); };

$('contBtn').onclick = () => {
  bootAudio();
  if (g.load()) {
    g.started = true;
    document.body.classList.add('play');
    $('title').classList.add('off');
    ui.toast(`Loaded ${g.activeMap === 2 ? 'Map 2: The Drowned Watch' : `Day ${g.day} · ${g.world.reg.name}`}`);
  }
};

$('startBtn').onclick = () => {
  bootAudio();
  g.resetSave();
  g.started = true; g.activeMap = 1;
  document.body.classList.add('play');
  $('title').classList.add('off');
  ui.showCutscene('PROLOGUE // THE ASTROLABE WRECK', STORY_ART.prologue,
    'Rowan: "Where... am I?" Your research vessel shattered in an unnatural squall. Gather driftwood & berries [E] by the beach and kindle a campfire at the Stone Ring.');
};

$('map2Btn').onclick = () => {
  bootAudio();
  endModalShown = false; dawnCardModalShown = false;
  g.started = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  g.enterMap2(1);
};

$('skipBossBtn').onclick = () => {
  bootAudio();
  endModalShown = false; dawnCardModalShown = false;
  g.started = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  g.enterMap2(3);
};

// Unified Menu Modal
function openCampMenu(activeTab = 'journal') {
  g.paused = true;
  clearKeys();
  const tabs = [
    ['craft', 'Craft & Bag'],
    ['journal', 'Story Journal'],
    ['map', 'World Maps'],
    ['settings', 'View & Settings'],
  ];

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
      <div class="setRow"><span><strong>Active Crew:</strong> ${crew}</span><span><strong>Active World:</strong> Map ${g.activeMap}</span></div>
      <div class="choices">
        ${STORY_CHAPTERS.map((ch) => {
          const unlocked = g.stage >= ch.minStage || (ch.minStage === 13 && g.activeMap === 2);
          return `<div class="icard" style="opacity:${unlocked ? 1 : 0.48}">
            <div style="display:flex;justify-content:space-between"><strong style="color:#f2b33d">${ch.act} · ${ch.title}</strong><span style="color:${unlocked ? '#52b788' : '#9fb4ca'}">${unlocked ? 'UNLOCKED' : 'LOCKED'}</span></div>
            <span style="color:#e4dac2;line-height:1.45">${unlocked ? ch.summary : 'Progress further in Tidebound or sail to The Drowned Watch.'}</span>
          </div>`;
        }).join('')}
      </div>`;
  } else if (activeTab === 'map') {
    bodyHtml = `
      <div class="setRow">
        <div>
          <strong style="color:#f2b33d">MAP 1 // TIDEBOUND SANCTUARY &amp; SEAS</strong><br>
          <span style="color:#9fb4ca">Explore Oakhaven, rescue castaways &amp; collect the 4 Tide-Seals (${g.seals}/4)</span>
        </div>
        <button class="btn ${g.activeMap === 1 ? 'on' : 'prim'}" id="goMap1">${g.activeMap === 1 ? 'CURRENT MAP' : 'SAIL TO MAP 1'}</button>
      </div>
      <div class="setRow">
        <div>
          <strong style="color:#48cae4">MAP 2 // THE DROWNED WATCH (SUNFIRE BEACON)</strong><br>
          <span style="color:#9fb4ca">Hold Left Mouse to burn abyssal terrors, guard 5 Lantern Panes &amp; banish the Leviathan!</span>
        </div>
        <div style="display:flex;gap:6px;flex-wrap:wrap">
          <button class="btn ${g.activeMap === 2 ? 'on' : 'teal'}" id="goMap2">${g.activeMap === 2 ? 'RESTART WATCH I' : 'SAIL TO MAP 2'}</button>
          <button class="btn" id="goBoss">Watch III: Leviathan</button>
        </div>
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
        <span><strong>Render View Mode</strong> (${MOD_LBL}+2 · ${MOD_LBL}+3)</span>
        <div style="display:flex;gap:6px">
          <button class="btn ${s.viewMode === '2d' ? 'on' : ''}" id="mView2D">2D Pixel (${MOD_LBL}+2)</button>
          <button class="btn ${s.viewMode === '3d' ? 'on' : ''}" id="mView3D">3D View (${MOD_LBL}+3)</button>
        </div>
      </div>
      <div class="setRow">
        <span><strong>Aim Assist (Map 2)</strong></span>
        <div style="display:flex;gap:6px">
          <button class="btn ${!s.touchpadMode ? 'on' : ''}" id="mAimMouse">Mouse Precision</button>
          <button class="btn ${s.touchpadMode ? 'on' : ''}" id="mAimPad">Trackpad Assist (Wide)</button>
        </div>
      </div>
      <div class="setRow">
        <span><strong>2D Pixel Grid Resolution</strong></span>
        <div style="display:flex;gap:6px">
          ${[[360, '360p'], [480, '480p'], [640, '640p']].map(([w, lbl]) =>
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
        <h2>TIDEBOUND: THE DROWNED WATCH // MENU</h2>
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
  } else if (activeTab === 'map') {
    $('goMap1').onclick = () => { overlay.classList.remove('on'); g.paused = false; if (g.activeMap !== 1) g.enterMap1(); };
    $('goMap2').onclick = () => { overlay.classList.remove('on'); g.paused = false; endModalShown = false; dawnCardModalShown = false; g.enterMap2(1); };
    $('goBoss').onclick = () => { overlay.classList.remove('on'); g.paused = false; endModalShown = false; dawnCardModalShown = false; g.enterMap2(3); };
  } else if (activeTab === 'settings') {
    $('mView2D').onclick = () => { setViewMode('2d'); openCampMenu('settings'); };
    $('mView3D').onclick = () => { setViewMode('3d'); openCampMenu('settings'); };
    $('mAimMouse').onclick = () => { g.settings.touchpadMode = false; g.saveSettings(); openCampMenu('settings'); };
    $('mAimPad').onclick = () => { g.settings.touchpadMode = true; g.saveSettings(); openCampMenu('settings'); };
    ovCard.querySelectorAll('[data-px]').forEach((b) => {
      b.onclick = () => { g.settings.pixelWidth = Number(b.dataset.px); g.saveSettings(); resizeAll(); openCampMenu('settings'); };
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

// Unified Mouse / Keyboard Input
const keys = Object.create(null);
const clearKeys = () => { for (const k in keys) keys[k] = false; };
let aimNormX = 0.25, aimNormY = 0.05;
let mouseHeld = false;

addEventListener('mousemove', (e) => {
  aimNormX = ((e.clientX / Math.max(1, innerWidth)) * 2 - 1);
  aimNormY = ((e.clientY / Math.max(1, innerHeight)) * 2 - 1);
});
addEventListener('mousedown', (e) => {
  if (e.target?.closest?.('.hotbar, .viewBar, .quest, .mapBox, #overlay, #title')) return;
  bootAudio();
  if (e.button === 0) mouseHeld = true;
});
addEventListener('mouseup', (e) => { if (e.button === 0) mouseHeld = false; });
addEventListener('blur', () => { clearKeys(); mouseHeld = false; });

$('bInteract').onclick = () => { bootAudio(); g.interact(); };
$('bAttack').onclick = () => { bootAudio(); g.attack(); };
$('bCraft').onclick = () => { bootAudio(); openCampMenu('craft'); };
$('bSail').onclick = () => { bootAudio(); g.toggleSail(); };
$('bMenu').onclick = () => { bootAudio(); openCampMenu('journal'); };
$('questBox').onclick = () => { bootAudio(); openCampMenu('journal'); };
$('mapBox').onclick = () => { bootAudio(); openCampMenu('map'); };

addEventListener('keydown', (e) => {
  // Dual 2D / 3D Switcher: Ctrl+2 / Ctrl+3 (Win/Linux) OR Cmd+2 / Cmd+3 (Mac)
  if ((e.ctrlKey || e.metaKey) && !e.shiftKey && !e.altKey) {
    if (e.code === 'Digit2' || e.key === '2') {
      e.preventDefault();
      bootAudio();
      setViewMode('2d');
      return;
    }
    if (e.code === 'Digit3' || e.key === '3') {
      e.preventDefault();
      bootAudio();
      setViewMode('3d');
      return;
    }
  }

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
  if (e.code === 'Tab' && g.activeMap === 2) { e.preventDefault(); g.toggleSail(); }
  if (e.code === 'KeyC') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('craft');
  if (e.code === 'KeyJ') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('journal');
  if (e.code === 'KeyM') overlay.classList.contains('on') ? (overlay.classList.remove('on'), g.paused = false) : openCampMenu('map');
  if (e.code === 'KeyN') g.restWatch();
  if (e.code === 'KeyT') { g.settings.liveClock = !g.settings.liveClock; g.saveSettings(); ui.toast(g.settings.liveClock ? 'Live 24H Clock Enabled' : 'Fast Time Enabled'); }
  if (e.code === 'KeyR') g.toggleSail();
  if (e.code === 'KeyV') { bootAudio(); g.settings.sfx = !toggleMute(); g.saveSettings(); ui.toast(g.settings.sfx ? 'Audio ON' : 'Audio MUTED'); }
});
addEventListener('keyup', (e) => { keys[e.code] = false; });
addEventListener('resize', resizeAll);

const mmCtx = $('minimap').getContext('2d');
mmCtx.imageSmoothingEnabled = false;

function showWatchOutcomeModal(isWin, dw) {
  endModalShown = true;
  g.paused = true;
  ovCard.innerHTML = `
    <img class="cutArt" src="${isWin ? STORY_ART.heart : STORY_ART.beacon}" alt="Outcome">
    <div class="cardBody">
      <h2>${isWin ? 'THE SUNFIRE BEACON HELD — DAWN HAS COME' : 'THE SUNFIRE BEACON WENT OUT'}</h2>
      <p>${isWin
        ? `Dawn spills golden light across the shattered Reliquary! You banished ${dw.thingsBurned} abyssal horrors with ${dw.panesLeft}/5 Lantern Panes intact.`
        : `Darkness claimed all 5 Lantern Panes during Watch ${dw.night} (${dw.thingsBurned} horrors banished). Rekindle Kael's Beacon and hold the Watch!`}</p>
      <div style="display:flex;gap:10px;justify-content:flex-end;flex-wrap:wrap">
        <button class="btn" id="dwToMap1">Return to Sanctuary (Map 1)</button>
        <button class="btn prim" id="dwRetry">${isWin ? 'Play Watch Again' : 'Rekindle Watch I'}</button>
      </div>
    </div>`;
  overlay.classList.add('on');
  $('dwRetry').onclick = () => { overlay.classList.remove('on'); g.paused = false; endModalShown = false; g.enterMap2(1); };
  $('dwToMap1').onclick = () => { overlay.classList.remove('on'); g.paused = false; endModalShown = false; g.enterMap1(); };
}

function updateHUD(env, q) {
  document.body.classList.toggle('map2', g.activeMap === 2);

  $('qAct').textContent = q.act;
  $('qTitle').textContent = q.title;
  $('qHint').textContent = q.hint;
  $('qClock').textContent = g.activeMap === 2
    ? `WATCH ${g.watch.night} · STORM`
    : `DAY ${String(g.day).padStart(2, '0')} · ${fmtClock(g.hours)}`;

  if (g.activeMap === 2) {
    const dw = g.watch;
    $('qDist').textContent = dw.night === 3 ? `${Math.round(dw.krakenHp)} HP` : `${Math.max(0, Math.ceil(dw.nightDur - dw.nightTime))}s`;

    // Dawn progress & Logbook banner
    $('dwDawnFill').style.width = dw.night === 3 ? '100%' : `${Math.min(100, (dw.nightTime / dw.nightDur) * 100)}%`;
    const bEl = $('dwBanner');
    bEl.textContent = dw.bannerText;
    bEl.classList.toggle('on', dw.bannerTimer > 0);

    // 5 Panes + Engraved Upgrades + Brass Oil Reservoir
    paneEls.forEach((el, idx) => el.classList.toggle('cracked', idx >= dw.panesLeft));
    $('dwUpRow').innerHTML = `
      <span class="upBadge">RNG Lv.${dw.rangeLv}</span>
      <span class="upBadge">WDT Lv.${dw.widthLv}</span>
      <span class="upBadge">PWR Lv.${dw.powerLv}</span>`;
    $('dwOilFill').style.width = `${dw.oil}%`;
    $('dwOilTank').classList.toggle('sputter', dw.sputtering);

    // Boss Magenta Rope Bar
    const bossOn = dw.night === 3 && !dw.victory;
    $('dwBossBox').classList.toggle('on', bossOn);
    if (bossOn) {
      $('dwRopeFill').style.width = `${(dw.krakenHp / 1000) * 100}%`;
      const minCd = dw.finalPhase ? dw.headSlamCd : Math.min(...dw.tentacles.filter((t) => !t.severed).map((t) => t.slamCd), 11.5);
      $('dwSlamFill').style.width = `${Math.max(0, Math.min(100, (1 - minCd / 12) * 100))}%`;
    }

    $('dwDangerVignette').style.opacity = String(dw.dangerClose * 0.72);
    $('dwCrackFlash').style.opacity = String(dw.crackFlash);

    $('bInteract').innerHTML = '<kbd>E</kbd> Salvage';
    $('bAttack').innerHTML = dw.isSideView ? '<kbd>SPC</kbd> Surface' : '<kbd>SPC</kbd> Abyss';
    $('bSail').style.display = 'inline-flex';
    $('bSail').innerHTML = '<kbd>R</kbd> Burn Hold';
    $('mRegion').textContent = 'Watch';
    $('mSeals').textContent = dw.victory ? 'DAWN ★' : `W${dw.night}/3`;

    // Trigger Dawn Summary Toast or End Modals cleanly
    if (dw.dawnCardActive && !dawnCardModalShown) {
      dawnCardModalShown = true;
      ui.toast(`WATCH ${dw.night} SURVIVED · ${dw.nightBurned} Horrors Banished · ${dw.nightUpgrades} Upgrades!`);
    } else if (!dw.dawnCardActive) dawnCardModalShown = false;

    if ((dw.victory || dw.gameOver) && !endModalShown) {
      showWatchOutcomeModal(dw.victory, dw);
    }
  } else {
    const px = g.mode === 'sea' ? g.ship.x : g.player.x;
    const pz = g.mode === 'sea' ? g.ship.z : g.player.z;
    const dist = Math.round(Math.hypot(q.target.x - px, q.target.z - pz) * 0.14);
    $('qDist').textContent = `► ${dist} m`;

    $('sHpLbl').textContent = 'HP';
    $('sHunLbl').textContent = 'FOOD';
    $('sWrmLbl').textContent = g.mode === 'sea' ? 'HULL' : 'WARM';
    $('sHp').style.width = `${Math.max(0, Math.min(100, g.hp))}%`;
    $('sHun').style.width = `${Math.max(0, Math.min(100, g.hunger))}%`;
    $('sWrm').style.width = `${Math.max(0, Math.min(100, g.mode === 'sea' ? g.ship.hp : g.warmth))}%`;

    $('bInteract').innerHTML = '<kbd>E</kbd> Act';
    $('bAttack').innerHTML = g.mode === 'sea' ? '<kbd>SPC</kbd> Cannon' : '<kbd>SPC</kbd> Attack';
    $('bSail').style.display = g.shipOwned ? 'inline-flex' : 'none';
    $('bSail').innerHTML = g.mode === 'sea' ? '<kbd>R</kbd> Dock' : '<kbd>R</kbd> Sail';
    $('mRegion').textContent = g.world.reg.name.split(' ')[0];
    $('mSeals').textContent = `${g.seals}/4 ★`;
  }

  $('resRow').innerHTML = [
    ['WOOD', g.res.wood],
    ['STONE', g.res.stone],
    ['FOOD', g.res.food],
    ['GOLD', g.res.gold],
    ['CREW', g.companions.length + 1],
  ].map(([k, v]) => `<div class="rTile"><span>${k}</span><b>${v}</b></div>`).join('');

  const qPriorityLbl = (g.activeMap === 1 && q.interactLabel && Math.hypot(q.target.x - g.player.x, q.target.z - g.player.z) <= (q.interactRadius || 42))
    ? q.interactLabel
    : g.getContextPrompt();
  const pEl = $('prompt');
  if (qPriorityLbl) { pEl.textContent = qPriorityLbl; pEl.classList.add('on'); }
  else pEl.classList.remove('on');

  // Minimap
  mmCtx.fillStyle = '#092234';
  mmCtx.fillRect(0, 0, 70, 70);
  if (g.activeMap === 2) {
    mmCtx.fillStyle = '#2d4a3e'; mmCtx.fillRect(30, 30, 10, 10);
    mmCtx.fillStyle = '#f2b33d'; mmCtx.fillRect(34, 34, 2, 2);
    mmCtx.fillStyle = '#e63946';
    for (const c of g.watch.creatures) mmCtx.fillRect(Math.round(35 + c.x * 1.4), Math.round(35 + c.z * 1.6), 3, 3);
  } else {
    const mSc = g.mode === 'sea' ? 0.055 : 0.11;
    const toM = (x, z) => [Math.round(35 + x * mSc), Math.round(35 + z * mSc)];
    const rM = Math.round(240 * mSc);
    for (let y = -rM; y <= rM; y++) for (let x = -rM; x <= rM; x++) {
      if (x * x + y * y <= rM * rM) {
        mmCtx.fillStyle = x * x + y * y > (rM - 3) * (rM - 3) ? '#e3c888' : '#32703a';
        mmCtx.fillRect(35 + x, 35 + y, 1, 1);
      }
    }
    const [txM, tzM] = toM(0, -135); mmCtx.fillStyle = '#a4ad9f'; mmCtx.fillRect(txM - 2, tzM - 2, 5, 4);
    const [lxM, lzM] = toM(118, -76); mmCtx.fillStyle = '#38bdf8'; mmCtx.fillRect(lxM - 2, lzM - 2, 4, 4);
    mmCtx.fillStyle = '#52b788';
    g.companions.forEach((c) => { const [mx, mz] = toM(c.x, c.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });
    mmCtx.fillStyle = '#e63946';
    g.enemies.forEach((e) => { const [mx, mz] = toM(e.x, e.z); mmCtx.fillRect(mx - 1, mz - 1, 3, 3); });
    g.enemyShips.forEach((es) => { const [mx, mz] = toM(es.x, es.z); mmCtx.fillRect(mx - 2, mz - 2, 4, 4); });
    const [ox, oz] = toM(q.target.x, q.target.z);
    mmCtx.fillStyle = '#f2b33d'; mmCtx.fillRect(ox - 2, oz - 2, 4, 4);
    const [pmx, pmz] = toM(g.mode === 'sea' ? g.ship.x : g.player.x, g.mode === 'sea' ? g.ship.z : g.player.z);
    mmCtx.fillStyle = '#ffffff'; mmCtx.fillRect(pmx - 1, pmz - 1, 3, 3);
  }

  // Popups
  const camX = g.activeMap === 2 ? 0 : (g.mode === 'sea' ? g.ship.x : g.player.x);
  const camZ = g.activeMap === 2 ? 0 : (g.mode === 'sea' ? g.ship.z : g.player.z);
  let pHtml = '';
  for (const p of g.popups) {
    const sx = (0.5 + (p.x - camX) / W) * innerWidth;
    const sy = (0.5 + (p.z - camZ) / H) * innerHeight;
    pHtml += `<span class="popTxt" style="left:${sx}px;top:${sy}px;color:${p.color};opacity:${Math.min(1, p.life * 2)}">${p.text}</span>`;
  }
  popLayer.innerHTML = pHtml;
}

let lastNow = performance.now();
function animate(now) {
  requestAnimationFrame(animate);
  const dt = Math.min((now - lastNow) / 1000, 0.08);
  lastNow = now;
  const t = now * 0.001;

  if (toastTmr > 0) { toastTmr -= dt; if (toastTmr <= 0) $('toast').classList.remove('on'); }

  const env = eval24hEnv(g.hours);
  const q = getActiveQuest(g);
  const is3D = g.settings.viewMode === '3d';

  if (!g.started) {
    drawTitleBadge(now);
    const prevX = g.player.x, prevZ = g.player.z;
    g.player.x = Math.sin(t * 0.22) * 85;
    g.player.z = Math.cos(t * 0.22) * 75 - 25;
    if (is3D && view3d) view3d.render(g, env, t);
    else renderMap1(ctx, W, H, g, env, q, t);
    g.player.x = prevX; g.player.z = prevZ;
    return;
  }

  const burnHeld = mouseHeld || !!keys.KeyB;
  g.step(dt, keys, aimNormX, aimNormY, burnHeld);

  if (is3D && view3d) view3d.render(g, env, t);
  else if (g.activeMap === 2) renderWatch2D(ctx, W, H, g, t);
  else renderMap1(ctx, W, H, g, env, q, t);

  updateHUD(env, q);
}
requestAnimationFrame(animate);
