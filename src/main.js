// ============================================================================
// SILENCE // Main Entry Point
// ============================================================================
import * as THREE from 'three';
import { initAudio, sfx } from './audio.js';
import { createSilenceSim } from './sim.js';
import { createSilenceScene } from './scene3d.js';

const $ = (id) => document.getElementById(id);

const canvas = $('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
renderer.setSize(innerWidth, innerHeight, false);
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x060d18);
scene.fog = new THREE.Fog(0x060d18, 28, 110);

const camera = new THREE.PerspectiveCamera(44, innerWidth / Math.max(1, innerHeight), 0.25, 220);

const sunLight = new THREE.DirectionalLight(0x9ac0e5, 1.45);
sunLight.position.set(12, 26, 18);
scene.add(sunLight);

const ambLight = new THREE.AmbientLight(0x354d66, 1.35);
scene.add(ambLight);

const sim = createSilenceSim({
  burn:       () => sfx?.burn?.(),
  crack:      () => sfx?.crack?.(),
  thunder:    () => sfx?.thunder?.(),
  whoosh:     () => sfx?.whoosh?.(),
  pickup:     () => sfx?.pickup?.(),
  roar:       () => sfx?.roar?.(),
  dawn:       () => sfx?.dawn?.(),
  nightStart: () => sfx?.nightStart?.(),
});

const scene3d = createSilenceScene(scene);

// Build 5 lantern panes inside #panesRow
const panesRow = $('panesRow');
const paneEls = [];
for (let i = 0; i < 5; i++) {
  const d = document.createElement('div');
  d.className = 'paneIcon';
  panesRow.appendChild(d);
  paneEls.push(d);
}

// Menu controls
function startGame(night) {
  initAudio(false);
  $('title').classList.add('off');
  $('endOverlay').classList.remove('on');
  document.body.classList.add('play');
  sim.resetRunState(night);
}

$('playBtn').onclick = () => startGame(0);
$('skipTutLink').onclick = () => startGame(1);
$('skipKrakenLink').onclick = () => startGame(3);
$('skipTutBtn').onclick = () => { initAudio(false); sim.skipTutorialToNight1(); };

// End / Dawn overlay click
$('endOverlay').onclick = () => {
  const dw = sim.s;
  if (dw.dawnCardActive) {
    $('endOverlay').classList.remove('on');
    sim.advanceFromDawnCard();
  } else if (dw.victoryStarted) {
    $('endOverlay').classList.remove('on');
    document.body.classList.remove('play');
    $('title').classList.remove('off');
    sim.enterMenu();
  } else if (dw.gameOver) {
    $('endOverlay').classList.remove('on');
    sim.resetRunState(1);
  }
};

// Pointer & keyboard input
let aimNormX = 0.25, aimNormY = 0.05, mouseHeld = false;
addEventListener('mousemove', (e) => {
  aimNormX = (e.clientX / Math.max(1, innerWidth)) * 2 - 1;
  aimNormY = (e.clientY / Math.max(1, innerHeight)) * 2 - 1;
});
addEventListener('mousedown', (e) => {
  if (e.button === 0 && !e.target?.closest?.('#title, #endOverlay, #skipTutBtn')) {
    initAudio(false);
    mouseHeld = true;
  }
});
addEventListener('mouseup', (e) => { if (e.button === 0) mouseHeld = false; });
addEventListener('blur', () => { mouseHeld = false; });
addEventListener('keydown', (e) => {
  if (e.code === 'Space' && !e.repeat && !sim.s.inMenu) {
    e.preventDefault();
    initAudio(false);
    sim.toggleView();
  } else if (e.code === 'Escape' && !sim.s.inMenu) {
    $('endOverlay').classList.remove('on');
    document.body.classList.remove('play');
    $('title').classList.remove('off');
    sim.enterMenu();
  } else if (e.code === 'Enter' && sim.s.inMenu) {
    startGame(0);
  }
});

addEventListener('resize', () => {
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
  renderer.setSize(innerWidth, innerHeight, false);
  camera.aspect = innerWidth / Math.max(1, innerHeight);
  camera.updateProjectionMatrix();
});

// URL quick-start hooks (?night=1|2|3)
const qs = new URLSearchParams(location.search);
if (qs.has('night')) startGame(Number(qs.get('night')) || 0);

const projV = new THREE.Vector3();
function updateHUD() {
  const dw = sim.s;

  // Dawn bar
  if (dw.night === 0) $('dawnFill').style.width = `${minPct(dw.tutStep / 8)}%`;
  else if (dw.night < 3) $('dawnFill').style.width = `${minPct(dw.nightTime / dw.nightDur)}%`;
  else $('dawnFill').style.width = '100%';

  // Banner
  const bn = $('nightBanner');
  bn.textContent = dw.bannerText;
  bn.classList.toggle('on', dw.bannerAlpha > 0.02);
  bn.style.opacity = String(dw.bannerAlpha);

  $('skipTutBtn').style.display = (dw.night === 0 && !dw.dawnStarted && !dw.gameOver) ? 'block' : 'none';

  // Bottom-left Panes, Upgrades, Oil
  paneEls.forEach((el, i) => el.classList.toggle('cracked', i >= dw.panesLeft));
  $('upRow').innerHTML = `
    <span>RNG <b>Lv.${dw.rangeLv}</b></span>
    <span>WDT <b>Lv.${dw.widthLv}</b></span>
    <span>PWR <b>Lv.${dw.powerLv}</b></span>`;
  $('oilFill').style.width = `${dw.oil}%`;
  $('oilTank').classList.toggle('sputter', dw.sputtering);

  // Kraken HUD
  const bossOn = dw.night === 3 && !dw.victoryStarted && !dw.gameOver;
  $('krakenBox').classList.toggle('on', bossOn);
  if (bossOn) {
    $('kRopeFill').style.width = `${(dw.krakenHp / 1000) * 100}%`;
    const minCd = dw.finalPhase ? dw.headSlamCd : Math.min(...dw.tentacles.filter((t) => !t.severed).map((t) => t.slamCd), 11.5);
    $('kSlamFill').style.width = `${minPct(1 - minCd / 12)}%`;
  }

  // Tutorial caption
  const cap = $('captionBox');
  if (dw.night === 0 && dw.tutCaptionText && !dw.dawnStarted) {
    const iconHtml = dw.tutCaptionIcon === 'space' ? '<span class="keyBadge">SPACE</span>'
      : dw.tutCaptionIcon === 'lmb' ? '<span class="keyBadge">LEFT CLICK</span>' : '';
    cap.innerHTML = iconHtml + dw.tutCaptionText;
    cap.classList.toggle('sky', dw.isSideView);
    cap.classList.add('on');
  } else {
    cap.classList.remove('on');
  }

  // Vignettes & Edge warnings
  $('dangerVignette').style.opacity = String(dw.dangerClose * 0.72);
  $('crackFlash').style.opacity = String(dw.crackFlash);
  $('edgeL').style.opacity = String((dw.edgeWarnings.left || 0) * 0.85);
  $('edgeR').style.opacity = String((dw.edgeWarnings.right || 0) * 0.85);
  $('edgeT').style.opacity = String((dw.edgeWarnings.top || 0) * 0.85);
  $('edgeB').style.opacity = String((dw.edgeWarnings.bottom || 0) * 0.85);

  // World popups
  const popLayer = $('popLayer');
  if (dw.popups.length) {
    let html = '';
    for (const p of dw.popups) {
      projV.set(p.x, p.y, p.z).project(camera);
      if (projV.z < 1) {
        const sx = (projV.x * 0.5 + 0.5) * innerWidth;
        const sy = (-projV.y * 0.5 + 0.5) * innerHeight;
        html += `<div class="popTxt" style="left:${sx}px;top:${sy}px;color:${p.color};opacity:${Math.min(1, p.life)}">${p.text}</div>`;
      }
    }
    popLayer.innerHTML = html;
  } else if (popLayer.firstChild) {
    popLayer.innerHTML = '';
  }

  // Dawn / Outcome modal
  const eo = $('endOverlay');
  if (dw.dawnCardActive) {
    $('endArt').style.display = 'none';
    $('endTitle').textContent = `NIGHT ${dw.night} SURVIVED`;
    $('endSub').textContent = 'Dawn breaks over the reef.';
    $('endStats').textContent = `Horrors Banished: ${dw.nightBurned}   ·   Upgrades Found: ${dw.nightUpgrades}`;
    $('endPrompt').textContent = 'Click to continue';
    eo.classList.add('on');
  } else if (dw.victoryStarted && dw.victoryElapsed > 2.2) {
    $('endArt').style.display = 'block';
    $('endTitle').textContent = '';
    $('endSub').textContent = 'The light held. Dawn has come.';
    $('endStats').textContent = `Horrors Banished: ${dw.thingsBurned}`;
    $('endPrompt').textContent = 'Click to return to title';
    eo.classList.add('on');
  } else if (dw.gameOver) {
    $('endArt').style.display = 'none';
    $('endTitle').textContent = 'THE LIGHT WENT OUT';
    $('endSub').textContent = 'The sea claimed the tower.';
    $('endStats').textContent = `Night Reached: ${dw.night}   ·   Horrors Banished: ${dw.thingsBurned}`;
    $('endPrompt').textContent = 'Click to play again';
    eo.classList.add('on');
  }
}

function minPct(v) { return Math.max(0, Math.min(100, v * 100)); }

let prev = performance.now();
function loop(now) {
  requestAnimationFrame(loop);
  const dt = Math.min(0.05, (now - prev) / 1000);
  prev = now;

  sim.step(dt, aimNormX, aimNormY, mouseHeld);
  scene3d.update(sim.s, camera, sunLight, ambLight, now * 0.001);
  if (!sim.s.inMenu) updateHUD();
  renderer.render(scene, camera);
}
requestAnimationFrame(loop);
