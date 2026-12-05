// ============================================================================
// TIDEBOUND & LAST LIGHT — Crisp 100% 2D Pixel Art Loop, Dual-Map Switch & UI
// ============================================================================
import { eval24hEnv, fmtClock } from './env24h.js';
import { createGame, RECIPES } from './game.js';
import { getActiveQuest, SEAL_REGIONS, STORY_ART, STORY_CHAPTERS } from './story.js';
import { getPortraitUrl, drawHuman } from './px_art.js';
import { renderMap1 } from './map1_island.js';
import { renderLastLight } from './map2_lastlight.js';
import { initAudio, toggleMute } from './audio.js';

const $ = (id) => document.getElementById(id);
const canvas = $('c');
const ctx = canvas.getContext('2d');
ctx.imageSmoothingEnabled = false;

const tCtx = $('titleSprites').getContext('2d');
tCtx.imageSmoothingEnabled = false;
function drawTitleBadge(now) {
  tCtx.fillStyle = '#091422'; tCtx.fillRect(0, 0, 96, 64);
  tCtx.fillStyle = '#152940'; tCtx.fillRect(0, 48, 96, 16);
  const anim = now * 0.004;
  drawHuman(tCtx, 28, 46, 'rowan', anim, false, 0, false);
  drawHuman(tCtx, 66, 46, 'lyra', anim + 1.5, true, 0, false);
}

const overlay = $('overlay'), ovCard = $('ovCard'), popLayer = $('popLayer');
let toastTmr = 0;

const ui = {
  onAfterCutscene: null,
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
function resizePixelCanvas() {
  W = g.settings.pixelWidth || 480;
  H = Math.max(200, Math.round(W * (innerHeight / Math.max(1, innerWidth))));
  canvas.width = W;
  canvas.height = H;
  ctx.imageSmoothingEnabled = false;
}
resizePixelCanvas();
g.initWorld(1, 0);

if (g.hasSave()) $('contBtn').style.display = 'inline-flex';

const qs = new URLSearchParams(location.search);
if (qs.has('hour')) { g.settings.liveClock = false; g.hours = Number(qs.get('hour')) || 12; }
if (qs.get('play') === '1') {
  g.started = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  if (qs.get('map') === '2') { g.activeMap = 2; }
}

const env0 = eval24hEnv(g.hours);
$('tMeta').textContent = `Local Device Time: ${fmtClock(g.hours)} (${env0.phase}) · Map 1 Sanctuary + Map 2 Last Light Abyss.`;

const bootAudio = () => initAudio(!g.settings.sfx);

$('contBtn').onclick = () => {
  bootAudio();
  if (g.load()) {
    g.started = true;
    document.body.classList.add('play');
    $('title').classList.add('off');
    ui.toast(`Loaded ${g.activeMap === 2 ? 'Map 2: Last Light' : `Day ${g.day} · ${g.world.reg.name}`}`);
  }
};

$('startBtn').onclick = () => {
  bootAudio();
  g.resetSave();
  g.started = true; g.activeMap = 1;
  document.body.classList.add('play');
  $('title').classList.add('off');
  ui.showCutscene('PROLOGUE // THE ASTROLABE WRECK', STORY_ART.prologue,
    'Rowan: "Where... am I?" Your research ship shattered in an unnatural storm. Gather driftwood & berries [E] by the beach and kindle a campfire at the Stone Ring.');
};

$('map2Btn').onclick = () => {
  bootAudio();
  g.started = true;
  document.body.classList.add('play');
  $('title').classList.add('off');
  g.enterMap2();
};

// Unified Camp Menu (Craft & Bag | Story Journal | World Map | Settings)
function openCampMenu(activeTab = 'craft') {
  g.paused = true;
  clearKeys();
  const tabs = [
    ['craft', 'Craft & Bag'],
    ['journal', 'Story Journal'],
    ['map', 'World Maps'],
    ['settings', 'Settings'],
  ];

  let bodyHtml = '';
  if (activeTab === 'craft') {
    bodyHtml = `
      <div class="setRow">
        <span><strong>Camp Rations</strong> — Berries: <b style="color:#f4b942">${g.res.food}</b> · HP: <b>${Math.round(g.hp)}</b> · Sword: <b>${g.swordDmg}</b></span>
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
            <div style="display:flex;justify-content:space-between"><strong style="color:#f4b942">${ch.act} · ${ch.title}</strong><span style="color:${unlocked ? '#52b788' : '#9fb4ca'}">${unlocked ? 'UNLOCKED' : 'LOCKED'}</span></div>
            <span style="color:#dbe6f2;line-height:1.45">${unlocked ? ch.summary : 'Progress further in Tidebound or travel to Last Light.'}</span>
          </div>`;
        }).join('')}
      </div>`;
  } else if (activeTab === 'map') {
    bodyHtml = `
      <div class="setRow">
        <div>
          <strong style="color:#f4b942">MAP 1 // TIDEBOUND SANCTUARY &amp; SEAS</strong><br>
          <span style="color:#9fb4ca">Explore Oakhaven, rescue castaways &amp; collect the 4 Tide-Seals (${g.seals}/4)</span>
        </div>
        <button class="btn ${g.activeMap === 1 ? 'on' : 'prim'}" id="goMap1">${g.activeMap === 1 ? 'CURRENT MAP' : 'SAIL TO MAP 1'}</button>
      </div>
      <div class="setRow">
        <div>
          <strong style="color:#48cae4">MAP 2 // LAST LIGHT: STORM LIGHTHOUSE ABYSS</strong><br>
          <span style="color:#9fb4ca">Aim the Searchlight Beam, burn abyssal creatures, guard 5 glass panes &amp; slay the Kraken!</span>
        </div>
        <button class="btn ${g.activeMap === 2 ? 'on' : 'teal'}" id="goMap2">${g.activeMap === 2 ? 'CURRENT MAP' : 'SAIL TO MAP 2'}</button>
      </div>
      <div class="grid">
        ${SEAL_REGIONS.map((s, idx) => `
          <div class="icard">
            <strong>${s.region}</strong>
            <span style="color:#48cae4">${s.seal} · ${s.boss}</span>
            <span style="color:${idx < g.seals ? '#52b788' : '#f4b942'}">${idx < g.seals ? 'SEAL RECOVERED' : idx === g.seals ? 'ACTIVE TARGET' : 'LOCKED'}</span>
          </div>`).join('')}
      </div>`;
  } else {
    const s = g.settings;
    bodyHtml = `
      <div class="setRow">
        <span><strong>Pixel Density</strong> (Canvas Grid Width)</span>
        <div style="display:flex;gap:6px">
          ${[[360, '360p Chunky'], [480, '480p Classic'], [640, '640p HD']].map(([w, lbl]) =>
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
        <span><strong>Difficulty</strong></span>
        <div style="display:flex;gap:6px">
          ${[['story', 'Story'], ['normal', 'Normal'], ['hard', 'Pirate Legend']].map(([d, lbl]) =>
            `<button class="btn ${s.difficulty === d ? 'on' : ''}" data-diff="${d}">${lbl}</button>`
          ).join('')}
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
        <h2>TIDEBOUND &amp; LAST LIGHT // MENU</h2>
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
  } else if (activeTab === 'map') {
    $('goMap1').onclick = () => { overlay.classList.remove('on'); g.paused = false; if (g.activeMap !== 1) g.enterMap1(); };
    $('goMap2').onclick = () => { overlay.classList.remove('on'); g.paused = false; if (g.activeMap !== 2) g.enterMap2(); };
  } else if (activeTab === 'settings') {
    ovCard.querySelectorAll('[data-px]').forEach((b) => {
      b.onclick = () => { g.settings.pixelWidth = Number(b.dataset.px); g.saveSettings(); resizePixelCanvas(); openCampMenu('settings'); };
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
let aimX = null, aimY = null;

canvas.addEventListener('mousemove', (e) => {
  const rect = canvas.getBoundingClientRect();
  aimX = ((e.clientX - rect.left) / rect.width) * W;
  aimY = ((e.clientY - rect.top) / rect.height) * H;
});
canvas.addEventListener('mousedown', (e) => {
  bootAudio();
  if (g.started && !g.paused && g.activeMap === 2 && e.button === 0) g.attack();
});
addEventListener('blur', clearKeys);

$('bInteract').onclick = () => { bootAudio(); g.interact(); };
$('bAttack').onclick = () => { bootAudio(); g.attack(); };
$('bCraft').onclick = () => { bootAudio(); openCampMenu('craft'); };
$('bSail').onclick = () => { bootAudio(); g.toggleSail(); };
$('bMenu').onclick = () => { bootAudio(); openCampMenu('journal'); };
$('questBox').onclick = () => { bootAudio(); openCampMenu('journal'); };
$('mapBox').onclick = () => { bootAudio(); openCampMenu('map'); };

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
addEventListener('resize', resizePixelCanvas);

const mmCtx = $('minimap').getContext('2d');
mmCtx.imageSmoothingEnabled = false;

function updateHUD(env, q) {
  $('qAct').textContent = q.act;
  $('qTitle').textContent = q.title;
  $('qHint').textContent = q.hint;
  $('qClock').textContent = g.activeMap === 2
    ? `NIGHT ${g.lastLight.night} · STORM`
    : `DAY ${String(g.day).padStart(2, '0')} · ${fmtClock(g.hours)}`;

  if (g.activeMap === 2) {
    const ll = g.lastLight;
    $('qDist').textContent = ll.bossWave ? `${Math.round(ll.kraken.hp)} HP` : `${Math.ceil(ll.waveTimer)}s`;
    $('sHpLbl').textContent = 'PANE';
    $('sHunLbl').textContent = 'OIL';
    $('sWrmLbl').textContent = 'CREW';
    $('sHp').style.width = `${(ll.panesLeft / 5) * 100}%`;
    $('sHun').style.width = `${ll.oil}%`;
    $('sWrm').style.width = `100%`;

    $('compStrip').innerHTML = `<span style="color:#fde68a;font-size:10.5px">PANES ${'■'.repeat(ll.panesLeft)}${'□'.repeat(5 - ll.panesLeft)}</span>`;
    $('bInteract').innerHTML = '<kbd>E</kbd> Barrel';
    $('bAttack').innerHTML = '<kbd>SPC</kbd> Flare';
    $('bSail').style.display = 'inline-flex';
    $('bSail').innerHTML = ll.isAbyssView ? '<kbd>TAB</kbd> Surface' : '<kbd>TAB</kbd> Abyss';
    $('mRegion').textContent = 'Last Light';
    $('mSeals').textContent = ll.victory ? 'DAWN ★' : `W${ll.night}/3`;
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

    // Compass bearing strip toward Quest Star
    const ang = Math.atan2(q.target.x - px, -(q.target.z - pz));
    const tPct = Math.max(8, Math.min(92, 50 + (ang / Math.PI) * 42));
    $('compStrip').innerHTML = `
      <span class="cmk" style="left:12%">W</span>
      <span class="cmk card" style="left:50%">N</span>
      <span class="cmk" style="left:88%">E</span>
      <span id="compStar" style="left:${tPct}%">★</span>`;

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

  const ctxLbl = g.getContextPrompt() || (q.interactLabel && g.activeMap === 1 && Math.hypot(q.target.x - g.player.x, q.target.z - g.player.z) <= (q.interactRadius || 42) ? q.interactLabel : null);
  const qPriorityLbl = (g.activeMap === 1 && q.interactLabel && Math.hypot(q.target.x - g.player.x, q.target.z - g.player.z) <= (q.interactRadius || 42))
    ? q.interactLabel
    : g.getContextPrompt();
  const pEl = $('prompt');
  if (qPriorityLbl) { pEl.textContent = qPriorityLbl; pEl.classList.add('on'); }
  else pEl.classList.remove('on');

  // Crisp 68x68 Minimap
  mmCtx.fillStyle = '#092234';
  mmCtx.fillRect(0, 0, 68, 68);
  if (g.activeMap === 2) {
    mmCtx.fillStyle = '#2d4a3e'; mmCtx.fillRect(29, 29, 10, 10);
    mmCtx.fillStyle = '#f4b942'; mmCtx.fillRect(33, 33, 2, 2);
    mmCtx.fillStyle = '#e63946';
    for (const c of g.lastLight.creatures) mmCtx.fillRect(Math.round((c.x / 480) * 68), Math.round((c.y / 270) * 68), 3, 3);
  } else {
    const mSc = g.mode === 'sea' ? 0.055 : 0.11;
    const toM = (x, z) => [Math.round(34 + x * mSc), Math.round(34 + z * mSc)];
    const rM = Math.round(240 * mSc);
    for (let y = -rM; y <= rM; y++) for (let x = -rM; x <= rM; x++) {
      if (x * x + y * y <= rM * rM) {
        mmCtx.fillStyle = x * x + y * y > (rM - 3) * (rM - 3) ? '#e3c888' : '#32703a';
        mmCtx.fillRect(34 + x, 34 + y, 1, 1);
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
    mmCtx.fillStyle = '#f4b942'; mmCtx.fillRect(ox - 2, oz - 2, 4, 4);
    const [pmx, pmz] = toM(g.mode === 'sea' ? g.ship.x : g.player.x, g.mode === 'sea' ? g.ship.z : g.player.z);
    mmCtx.fillStyle = '#ffffff'; mmCtx.fillRect(pmx - 1, pmz - 1, 3, 3);
  }

  // Screen-projected floating damage & loot popups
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

  if (!g.started) {
    drawTitleBadge(now);
    // Gentle scenic camera drift around Oakhaven Island on Title Screen
    const prevX = g.player.x, prevZ = g.player.z;
    g.player.x = Math.sin(t * 0.22) * 85;
    g.player.z = Math.cos(t * 0.22) * 75 - 25;
    renderMap1(ctx, W, H, g, env, q, t);
    g.player.x = prevX; g.player.z = prevZ;
    return;
  }

  g.step(dt, keys, aimX, aimY);

  if (g.activeMap === 2) renderLastLight(ctx, W, H, g, t);
  else renderMap1(ctx, W, H, g, env, q, t);

  updateHUD(env, q);
}
requestAnimationFrame(animate);
