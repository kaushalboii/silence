// ============================================================================
// SILENT WITNESS — Live-3D Title, Solid Physics, UV Torch & Custom Chrono UI
// ============================================================================
const $ = (id) => document.getElementById(id);
const { round } = Math;
const canvas = $('c'), body = document.body;
const startBtn = $('startBtn'), bootMsg = $('bootMsg');
const ret = $('ret'), tag = $('tag'), tagS = $('tagS'), tagN = $('tagN'), tagD = $('tagD'), toast = $('toast');
const clk = $('clk'), playBtn = $('play'), ruler = $('ruler'), rfill = $('rfill'), needle = $('needle'), pipsEl = $('pips');
const druler = $('druler'), drfill = $('drfill'), dneedle = $('dneedle');
const evbtn = $('evbtn'), ledsEl = $('leds'), evtxt = $('evtxt'), dossier = $('dossier'), helpEl = $('help');
const torchBtn = $('torchBtn'), torchLbl = $('torchLbl'), crouchBtn = $('crouchBtn'), muteBtn = $('muteBtn'), spdBtn = $('spdBtn');
const deduce = $('deduce'), dchips = $('dchips'), dtlbl = $('dtlbl'), dhyp = $('dhyp'), dmsg = $('dmsg');

const fail = (m) => { throw new Error(m, { cause: 1 }); };
if (!navigator.gpu) fail('SILENT WITNESS requires WebGPU. Open in desktop Chrome or Edge.');
const adapter = await navigator.gpu.requestAdapter({ powerPreference: 'high-performance' });
if (!adapter) fail('No WebGPU adapter found on this device.');
const device = await adapter.requestDevice();
device.lost.then((l) => {
  if (l.reason === 'destroyed') return;
  body.className = 'boot err';
  bootMsg.textContent = 'WebGPU device lost. Reload the page.';
});

const ctx = canvas.getContext('webgpu');
const FMT = navigator.gpu.getPreferredCanvasFormat();
const Q = device.queue, TU = GPUTextureUsage, BU = GPUBufferUsage, SS = GPUShaderStage;
const AA = 4, DEPTH = 'depth32float';

async function mkMod(code, label) {
  const m = device.createShaderModule({ code, label });
  const ci = await m.getCompilationInfo();
  for (const msg of ci.messages) {
    if (msg.type === 'error') console.error(`[${label}] ${msg.lineNum}:${msg.linePos} ${msg.message}`);
  }
  return m;
}
const mkBuf = (data, usage) => {
  const b = device.createBuffer({ size: max(4, (data.byteLength + 3) & ~3), usage: usage | BU.COPY_DST });
  if (data.byteLength) Q.writeBuffer(b, 0, data.buffer || data, data.byteOffset || 0, data.byteLength);
  return b;
};

const [mSky, mSolid, mHolo, mFx] = await Promise.all([
  mkMod(W_SKY, 'sky'), mkMod(W_SOLID, 'solid'), mkMod(W_HOLO, 'holo'), mkMod(W_FX, 'fx'),
]);

const U_FLOATS = 36;
const UB = new Float32Array(U_FLOATS);
const ubo = device.createBuffer({ size: U_FLOATS * 4, usage: BU.UNIFORM | BU.COPY_DST });
const bgl = device.createBindGroupLayout({ entries: [{ binding: 0, visibility: SS.VERTEX | SS.FRAGMENT, buffer: {} }] });
const bg = device.createBindGroup({ layout: bgl, entries: [{ binding: 0, resource: { buffer: ubo } }] });
const pl = device.createPipelineLayout({ bindGroupLayouts: [bgl] });

const pSky = device.createRenderPipeline({
  layout: pl,
  vertex: { module: mSky, entryPoint: 'vs' },
  fragment: { module: mSky, entryPoint: 'fs', targets: [{ format: FMT }] },
  depthStencil: { format: DEPTH, depthWriteEnabled: false, depthCompare: 'greater-equal' },
  multisample: { count: AA },
});

const vbMeshLayout = {
  arrayStride: 32,
  attributes: [
    { shaderLocation: 0, offset: 0, format: 'float32x3' },
    { shaderLocation: 1, offset: 12, format: 'float32x3' },
    { shaderLocation: 2, offset: 24, format: 'float32x2' },
  ],
};
const pSolid = device.createRenderPipeline({
  layout: pl,
  vertex: { module: mSolid, entryPoint: 'vs', buffers: [vbMeshLayout] },
  fragment: { module: mSolid, entryPoint: 'fs', targets: [{ format: FMT }] },
  primitive: { topology: 'triangle-list', cullMode: 'back' },
  depthStencil: { format: DEPTH, depthWriteEnabled: true, depthCompare: 'greater' },
  multisample: { count: AA },
});

const ADD = { color: { srcFactor: 'one', dstFactor: 'one' }, alpha: { srcFactor: 'one', dstFactor: 'one' } };
const ibHoloLayout = {
  arrayStride: 48, stepMode: 'instance',
  attributes: [
    { shaderLocation: 3, offset: 0, format: 'float32x4' },
    { shaderLocation: 4, offset: 16, format: 'float32x4' },
    { shaderLocation: 5, offset: 32, format: 'float32x4' },
  ],
};
const pHolo = device.createRenderPipeline({
  layout: pl,
  vertex: { module: mHolo, entryPoint: 'vs', buffers: [vbMeshLayout, ibHoloLayout] },
  fragment: { module: mHolo, entryPoint: 'fs', targets: [{ format: FMT, blend: ADD }] },
  primitive: { topology: 'triangle-list', cullMode: 'none' },
  depthStencil: { format: DEPTH, depthWriteEnabled: false, depthCompare: 'greater' },
  multisample: { count: AA },
});

const ibFxLayout = {
  arrayStride: 32, stepMode: 'instance',
  attributes: [
    { shaderLocation: 0, offset: 0, format: 'float32x4' },
    { shaderLocation: 1, offset: 16, format: 'float32x4' },
  ],
};
const pFx = device.createRenderPipeline({
  layout: pl,
  vertex: { module: mFx, entryPoint: 'vs', buffers: [ibFxLayout] },
  fragment: { module: mFx, entryPoint: 'fs', targets: [{ format: FMT, blend: ADD }] },
  primitive: { topology: 'triangle-strip', cullMode: 'none' },
  depthStencil: { format: DEPTH, depthWriteEnabled: false, depthCompare: 'greater' },
  multisample: { count: AA },
});

const MAX_HOLO = 128, MAX_FX = 256;
const ibGhostInst = device.createBuffer({ size: MAX_HOLO * 48, usage: BU.VERTEX | BU.COPY_DST });
const ibConeInst = device.createBuffer({ size: MAX_HOLO * 48, usage: BU.VERTEX | BU.COPY_DST });
const ibFxInst = device.createBuffer({ size: MAX_FX * 32, usage: BU.VERTEX | BU.COPY_DST });

// ---------------------------------------------------------------- Case & Game State
let started = false, caseIdx = 0, curCase = CASES[0], colliders = [];
let vbRoom, ibRoom, nRoomIdx, vbGhost, ibGhost, nGhostIdx, vbCone, ibCone, nConeIdx;
const scanned = new Set();
const player = { x: 0, y: 0, vy: 0, z: 3.6, eyeH: 1.65, yaw: 0, pitch: -0.08, bob: 0, grounded: true };
let simT = 0, playing = true, speed = 1.0, lastSec = -1, wallT = 0, hoverIdx = -1, toastTimer = 0;
let torchMode = 1, crouched = false, trauma = 0, fovBoost = 0, isMuted = false;
let selectedWitness = '', dTimeVal = 15, selectedHyp = 0;
let scanShock = null; // { x, y, z, age, col }

const colCss = (rgb) => `rgb(${round(rgb[0] * 255)},${round(rgb[1] * 255)},${round(rgb[2] * 255)})`;

function showToast(msg, sec = 4.8) {
  toast.textContent = msg;
  toast.classList.add('on');
  toastTimer = sec;
}

function fmtTS(t) {
  const s = clamp(t, 0, 30);
  const whole = floor(s), tenths = floor((s - whole) * 10);
  const sec = 30 + whole;
  return sec >= 60 ? `03:14:00.${tenths}` : `03:13:${String(sec).padStart(2, '0')}.${tenths}`;
}

function setTime(t, scrubSfx = false) {
  simT = clamp(t, 0, 30);
  const pct = (simT / 30) * 100;
  rfill.style.width = `${pct}%`;
  needle.style.left = `${pct}%`;
  clk.textContent = fmtTS(simT);
  const s = floor(simT);
  if (s !== lastSec) { lastSec = s; if (started && sfxNode) sfxNode.tick(scrubSfx); }
}

function setDeduceTime(t) {
  dTimeVal = round(clamp(t, 0, 30));
  const pct = (dTimeVal / 30) * 100;
  drfill.style.width = `${pct}%`;
  dneedle.style.left = `${pct}%`;
  dtlbl.textContent = fmtTS(dTimeVal).slice(0, 8);
}

function refreshEvidenceUI() {
  const total = curCase.witnesses.length;
  evtxt.textContent = `${scanned.size}/${total} ECHOES [I]`;
  ledsEl.innerHTML = '';
  pipsEl.innerHTML = '';
  dossier.innerHTML = `<div class="dos-h"><span>CASE DOSSIER // ${scanned.size} OF ${total}</span><button class="cbtn" id="dosClose">CLOSE [I]</button></div>`;

  for (const w of curCase.witnesses) {
    const got = scanned.has(w.id);
    const css = colCss(SENSE_COL[w.sense]);
    const led = document.createElement('span');
    led.className = 'led' + (got ? ' on' : '');
    if (got) { led.style.background = css; led.style.color = css; }
    ledsEl.appendChild(led);

    if (got && w.pips) {
      for (const pt of w.pips) {
        const pip = document.createElement('div');
        pip.className = 'pip';
        pip.style.left = `${(pt / 30) * 100}%`;
        pip.style.background = css; pip.style.color = css;
        pip.title = `${w.name} @ ${fmtTS(pt).slice(0, 8)}`;
        pip.onclick = (e) => {
          e.stopPropagation();
          initAudio(); playing = false; playBtn.textContent = 'PLAY'; playBtn.classList.remove('on');
          setTime(pt, true);
          showToast(`CHRONO SNAP ${fmtTS(pt).slice(0, 8)}\n${w.name}`, 2.4);
        };
        pipsEl.appendChild(pip);
      }
    }

    const card = document.createElement('div');
    card.className = 'wcard' + (got ? ' got' : '');
    card.innerHTML = `
      <div class="whead"><span>${w.name}</span><span style="color:${got ? css : '#627991'};font-size:10px">${got ? w.sense : 'UNSCANNED'}</span></div>
      <div class="wnote">${got ? w.summary : 'Locate glowing anchor in room and press [E] to extract memory.'}</div>
      <div class="wacts">
        <button class="cbtn" data-look="${w.id}">AIM CAMERA</button>
        ${got && w.pips?.length ? w.pips.map((pt) => `<button class="cbtn" data-snap="${pt}">${fmtTS(pt).slice(3, 8)}</button>`).join('') : ''}
      </div>`;
    dossier.appendChild(card);
  }
  $('dosClose').onclick = () => dossier.classList.remove('on');
  dossier.querySelectorAll('[data-look]').forEach((b) => {
    b.onclick = () => {
      const w = curCase.witnesses.find((x) => x.id === b.dataset.look);
      if (!w) return;
      const dx = w.pos[0] - player.x, dy = w.pos[1] - (player.y + player.eyeH), dz = w.pos[2] - player.z;
      player.yaw = atan2(dx, -dz);
      player.pitch = clamp(atan2(dy, hypot(dx, dz)), -1.1, 1.1);
      trauma = 0.12;
    };
  });
  dossier.querySelectorAll('[data-snap]').forEach((b) => {
    b.onclick = () => {
      initAudio(); playing = false; playBtn.textContent = 'PLAY'; playBtn.classList.remove('on');
      setTime(Number(b.dataset.snap), true);
    };
  });
}

function loadCase(idx) {
  caseIdx = idx;
  curCase = CASES[idx];
  scanned.clear();
  selectedWitness = '';
  document.querySelectorAll('.t-case').forEach((b) => b.classList.toggle('on', Number(b.dataset.case) === idx));
  if (vbRoom) { vbRoom.destroy(); ibRoom.destroy(); vbGhost.destroy(); ibGhost.destroy(); vbCone.destroy(); ibCone.destroy(); }
  const meshes = buildCaseMeshes(curCase);
  colliders = meshes.colliders;
  vbRoom = mkBuf(meshes.room.vb, BU.VERTEX); ibRoom = mkBuf(meshes.room.ib, BU.INDEX); nRoomIdx = meshes.room.ib.length;
  vbGhost = mkBuf(meshes.ghost.vb, BU.VERTEX); ibGhost = mkBuf(meshes.ghost.ib, BU.INDEX); nGhostIdx = meshes.ghost.ib.length;
  vbCone = mkBuf(meshes.cone.vb, BU.VERTEX); ibCone = mkBuf(meshes.cone.ib, BU.INDEX); nConeIdx = meshes.cone.ib.length;

  const sp = curCase.room.spawn;
  player.x = sp[0]; player.y = 0; player.vy = 0; player.z = sp[2];
  player.yaw = curCase.room.yaw; player.pitch = -0.06;
  $('hudCase').textContent = `CASE 0${curCase.id} // 03:14`;
  $('hudTitle').textContent = curCase.title.split('//')[1].trim();
  playing = true; lastSec = -1;
  playBtn.textContent = 'PAUSE'; playBtn.classList.add('on');
  setTime(0);
  refreshEvidenceUI();
  refreshDeduceModal();
  if (started) showToast(`${curCase.title}\n${curCase.brief}`, 6.5);
}

loadCase(0);

// ---------------------------------------------------------------- Render Targets & Resize
let W = 1, H = 1, tMsaa, vMsaa, tDepth, vDepth;
function resize() {
  const dpr = min(devicePixelRatio || 1, 2);
  W = max(64, Math.round(innerWidth * dpr));
  H = max(64, Math.round(innerHeight * dpr));
  canvas.width = W; canvas.height = H;
  ctx.configure({ device, format: FMT, alphaMode: 'opaque' });
  if (tMsaa) { tMsaa.destroy(); tDepth.destroy(); }
  tMsaa = device.createTexture({ size: [W, H, 1], format: FMT, usage: TU.RENDER_ATTACHMENT, sampleCount: AA });
  vMsaa = tMsaa.createView();
  tDepth = device.createTexture({ size: [W, H, 1], format: DEPTH, usage: TU.RENDER_ATTACHMENT, sampleCount: AA });
  vDepth = tDepth.createView();
}
resize();
addEventListener('resize', resize);

// ---------------------------------------------------------------- Custom Drag Rulers & UI Wiring
function bindRuler(el, onFrac) {
  let active = false;
  const pick = (e) => {
    const r = el.getBoundingClientRect();
    onFrac(clamp((e.clientX - r.left) / max(1, r.width), 0, 1));
  };
  el.addEventListener('mousedown', (e) => { active = true; pick(e); });
  addEventListener('mousemove', (e) => { if (active) pick(e); });
  addEventListener('mouseup', () => { active = false; });
}
bindRuler(ruler, (f) => {
  initAudio(); playing = false; playBtn.textContent = 'PLAY'; playBtn.classList.remove('on');
  setTime(f * 30, true);
});
bindRuler(druler, (f) => setDeduceTime(f * 30));

function cycleTorch() {
  initAudio();
  torchMode = (torchMode + 1) % 3;
  if (sfxNode) sfxNode.torch();
  torchLbl.textContent = torchMode === 1 ? 'WARM' : torchMode === 2 ? 'UV' : 'OFF';
  torchBtn.className = 'ico ' + (torchMode === 1 ? 'warm' : torchMode === 2 ? 'uv' : '');
}
function toggleCrouch() {
  crouched = !crouched;
  crouchBtn.classList.toggle('on', crouched);
}
function toggleMute() {
  initAudio(); muteAudio(); isMuted = !isMuted;
  muteBtn.classList.toggle('on', !isMuted);
}
function togglePlay() {
  initAudio();
  playing = !playing;
  playBtn.textContent = playing ? 'PAUSE' : 'PLAY';
  playBtn.classList.toggle('on', playing);
}

function enterGame() {
  initAudio();
  started = true;
  body.className = 'play';
  showToast(`${curCase.title}\n${curCase.brief}`, 6.5);
}

function toggleDeduce(open) {
  const on = open === undefined ? !deduce.classList.contains('on') : open;
  if (on) {
    if (document.pointerLockElement) document.exitPointerLock();
    refreshDeduceModal();
    deduce.classList.add('on');
  } else {
    deduce.classList.remove('on');
  }
}

function refreshDeduceModal() {
  $('dtitle').textContent = `FORENSIC DEDUCTION // CASE 0${curCase.id}`;
  dchips.innerHTML = '';
  const list = curCase.witnesses.filter((w) => scanned.has(w.id));
  if (!list.length) {
    dchips.innerHTML = '<span style="font-size:12px;color:#7c93ac">Scan at least 1 Witness Object in the 3D room [E] first.</span>';
    selectedWitness = '';
  } else {
    if (!list.some((w) => w.id === selectedWitness)) selectedWitness = list[0].id;
    for (const w of list) {
      const btn = document.createElement('button');
      btn.className = 'wopt' + (selectedWitness === w.id ? ' on' : '');
      btn.innerHTML = `${w.name}<small>${w.sense}</small>`;
      btn.onclick = () => { selectedWitness = w.id; refreshDeduceModal(); };
      dchips.appendChild(btn);
    }
  }
  setDeduceTime(simT);
  dhyp.innerHTML = '';
  selectedHyp = 0;
  curCase.solution.hypotheses.forEach((txt, i) => {
    const b = document.createElement('button');
    b.className = 'hopt' + (i === selectedHyp ? ' on' : '');
    b.textContent = txt;
    b.onclick = () => {
      selectedHyp = i;
      dhyp.querySelectorAll('.hopt').forEach((el, k) => el.classList.toggle('on', k === i));
    };
    dhyp.appendChild(b);
  });
  dmsg.textContent = ''; dmsg.className = '';
}

function scanHovered() {
  if (hoverIdx < 0) return;
  const w = curCase.witnesses[hoverIdx];
  initAudio();
  trauma = 0.34; fovBoost = 3.0;
  scanShock = { x: w.pos[0], y: max(0.08, w.pos[1] - 0.1), z: w.pos[2], age: 0, col: SENSE_COL[w.sense] };
  if (!scanned.has(w.id)) {
    scanned.add(w.id);
    selectedWitness = w.id;
    if (sfxNode) sfxNode.scan(w.sense);
    refreshEvidenceUI();
    showToast(`ECHO EXTRACTED [${w.sense}]: ${w.name}\n${w.summary}`, 5.2);
  } else {
    if (sfxNode) sfxNode.pulse(w.sense);
    showToast(`${w.name}: ${w.summary}`, 3.8);
  }
}

document.querySelectorAll('.t-case').forEach((b) => {
  b.onclick = () => loadCase(Number(b.dataset.case));
});
startBtn.disabled = false;
startBtn.textContent = 'Enter Crime Scene';
bootMsg.textContent = 'WebGPU ready · Headphones recommended · Chrome / Edge';
startBtn.onclick = enterGame;

evbtn.onclick = () => dossier.classList.toggle('on');
torchBtn.onclick = cycleTorch;
crouchBtn.onclick = toggleCrouch;
muteBtn.onclick = toggleMute;
$('helpBtn').onclick = () => helpEl.classList.toggle('on');
$('menuBtn').onclick = () => {
  if (document.pointerLockElement) document.exitPointerLock();
  started = false;
  body.className = '';
};
playBtn.onclick = togglePlay;
$('back1').onclick = () => { initAudio(); playing = false; playBtn.textContent = 'PLAY'; playBtn.classList.remove('on'); setTime(simT - 1, true); };
$('fwd1').onclick = () => { initAudio(); playing = false; playBtn.textContent = 'PLAY'; playBtn.classList.remove('on'); setTime(simT + 1, true); };
spdBtn.onclick = () => { speed = speed === 1 ? 2 : speed === 2 ? 0.5 : 1; spdBtn.textContent = speed.toFixed(1) + 'x'; };
$('accuse').onclick = () => toggleDeduce(true);
$('dclose').onclick = () => toggleDeduce(false);
$('dsnap').onclick = () => setDeduceTime(simT);
$('dsubmit').onclick = () => {
  initAudio();
  if (!selectedWitness) { dmsg.textContent = 'Scan witness objects in the 3D room first [E].'; return; }
  const sol = curCase.solution;
  if (selectedWitness !== sol.witnessId) {
    if (sfxNode) sfxNode.wrong();
    trauma = 0.25;
    dmsg.textContent = 'That witness recorded physical truth. Check UV floor clues & timeline pips for the lie.';
    return;
  }
  if (abs(dTimeVal - sol.time) > sol.timeTol) {
    if (sfxNode) sfxNode.wrong();
    dmsg.textContent = 'Right witness! Drag the timestamp needle closer to the contradiction.';
    return;
  }
  if (selectedHyp !== sol.hypIdx) {
    if (sfxNode) sfxNode.wrong();
    dmsg.textContent = 'Witness & timestamp match — re-check which reconstruction fits all physical traces.';
    return;
  }
  if (sfxNode) sfxNode.solved();
  trauma = 0.45; fovBoost = 4.5;
  dmsg.className = 'ok';
  dmsg.textContent = 'VERDICT LOCKED! Advancing forensic file…';
  setTimeout(() => {
    toggleDeduce(false);
    if (caseIdx + 1 < CASES.length) loadCase(caseIdx + 1);
    else { showToast('ALL 3 CASES SOLVED — ARCHIVE COMPLETE.', 10); loadCase(0); }
  }, 1300);
};

// ---------------------------------------------------------------- Keyboard & Look
const keys = Object.create(null);
let dragging = false, lx = 0, ly = 0;

addEventListener('keydown', (e) => {
  if (!started) { if (e.code === 'Enter') enterGame(); return; }
  if (e.code === 'Tab') { e.preventDefault(); toggleDeduce(); return; }
  if (e.code === 'Escape' && deduce.classList.contains('on')) { toggleDeduce(false); return; }
  if (deduce.classList.contains('on')) return;
  keys[e.code] = true;
  if (e.code === 'KeyE' || e.code === 'KeyF') scanHovered();
  if (e.code === 'KeyP') togglePlay();
  if (e.code === 'Space') { e.preventDefault(); if (player.grounded) { player.vy = 5.0; player.grounded = false; initAudio(); } }
  if (e.code === 'KeyC') toggleCrouch();
  if (e.code === 'KeyV') cycleTorch();
  if (e.code === 'KeyI') dossier.classList.toggle('on');
  if (e.code === 'KeyH') helpEl.classList.toggle('on');
  if (e.code === 'KeyM') toggleMute();
});
addEventListener('keyup', (e) => { keys[e.code] = false; });

canvas.addEventListener('mousedown', (e) => {
  if (!started || deduce.classList.contains('on')) return;
  initAudio();
  if (document.pointerLockElement === canvas) {
    if (hoverIdx >= 0) scanHovered();
  } else {
    dragging = true; lx = e.clientX; ly = e.clientY;
    canvas.requestPointerLock?.();
  }
});
addEventListener('mouseup', () => { dragging = false; });
addEventListener('mousemove', (e) => {
  if (!started || deduce.classList.contains('on')) return;
  if (document.pointerLockElement === canvas) {
    player.yaw += e.movementX * 0.0022;
    player.pitch = clamp(player.pitch - e.movementY * 0.0022, -1.25, 1.25);
  } else if (dragging) {
    player.yaw += (e.clientX - lx) * 0.004;
    player.pitch = clamp(player.pitch - (e.clientY - ly) * 0.004, -1.25, 1.25);
    lx = e.clientX; ly = e.clientY;
  }
});
document.addEventListener('pointerlockchange', () => {
  body.classList.toggle('lock', document.pointerLockElement === canvas);
});

// ---------------------------------------------------------------- Main 60fps Loop
body.className = ''; // Show live 3D room behind Title Screen immediately!

let lastNow = performance.now();
function frame(now) {
  requestAnimationFrame(frame);
  const dt = min((now - lastNow) / 1000, 0.08);
  lastNow = now;
  wallT += dt;
  trauma = max(0, trauma - dt * 1.4);
  fovBoost = max(0, fovBoost - dt * 12.0);
  if (scanShock) { scanShock.age += dt; if (scanShock.age > 1.2) scanShock = null; }

  if (toastTimer > 0) {
    toastTimer -= dt;
    if (toastTimer <= 0) toast.classList.remove('on');
  }

  let eye, syaw, spitch;
  if (!started) {
    // Cinematic slow orbit drift inside the real 3D room behind the Title Screen
    const ang = wallT * 0.14;
    eye = [sin(ang) * 2.8, 1.65 + sin(wallT * 0.5) * 0.08, 2.2 + cos(ang) * 1.4];
    syaw = atan2(-eye[0], -eye[2]);
    spitch = -0.06;
  } else {
    const targetEyeH = crouched ? 0.96 : 1.65;
    player.eyeH = mix(player.eyeH, targetEyeH, 1 - exp(-dt * 12));

    if (!deduce.classList.contains('on')) {
      const mf = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0);
      const mr = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
      const sp = crouched ? 1.8 : ((keys.ShiftLeft || keys.ShiftRight) ? 5.2 : 3.2);
      let dx = sin(player.yaw) * mf + cos(player.yaw) * mr;
      let dz = -cos(player.yaw) * mf + sin(player.yaw) * mr;
      const mag = hypot(dx, dz);
      if (mag > 0.01) {
        dx /= mag; dz /= mag;
        const hw = curCase.room.w * 0.5 - 0.48, hd = curCase.room.d * 0.5 - 0.48;
        const nx = clamp(player.x + dx * sp * dt, -hw, hw);
        const nz = clamp(player.z + dz * sp * dt, -hd, hd);
        const [rx, rz] = resolveXZ(nx, nz, 0.34, colliders);
        player.x = rx; player.z = rz;
        if (player.grounded) {
          const prevBob = sin(player.bob);
          player.bob += dt * sp * 2.5;
          if (prevBob >= 0 && sin(player.bob) < 0 && sfxNode) sfxNode.footstep();
        }
      }
      if (!player.grounded || player.y > 0) {
        player.vy -= 13.5 * dt;
        player.y += player.vy * dt;
        if (player.y <= 0) { player.y = 0; player.vy = 0; player.grounded = true; if (sfxNode) sfxNode.footstep(); }
      }
      const scrub = (keys.BracketRight ? 1 : 0) - (keys.BracketLeft ? 1 : 0);
      if (scrub !== 0) {
        playing = false; playBtn.textContent = 'PLAY'; playBtn.classList.remove('on');
        setTime(simT + scrub * 6.5 * dt, true);
      }
    }

    if (playing) {
      let nt = simT + dt * speed;
      if (nt > 30) nt = 0;
      setTime(nt, false);
    }

    const shake = trauma * trauma * 0.04;
    syaw = player.yaw + sin(wallT * 43) * shake;
    spitch = clamp(player.pitch + cos(wallT * 37) * shake, -1.25, 1.25);
    eye = [player.x, player.y + player.eyeH + (player.grounded ? sin(player.bob) * 0.025 : 0), player.z];
  }

  const cam = makeCamMatrices(eye, syaw, spitch, 60 + fovBoost, W / H, 0.08);

  hoverIdx = -1;
  if (started) {
    let bestDist = 7.5;
    curCase.witnesses.forEach((wObj, idx) => {
      const ocx = wObj.pos[0] - eye[0], ocy = wObj.pos[1] - eye[1], ocz = wObj.pos[2] - eye[2];
      const proj = ocx * cam.fwd[0] + ocy * cam.fwd[1] + ocz * cam.fwd[2];
      if (proj <= 0.1 || proj > bestDist) return;
      const d2 = (ocx * ocx + ocy * ocy + ocz * ocz) - proj * proj;
      const r = wObj.radius * 1.15;
      if (d2 <= r * r) { bestDist = proj; hoverIdx = idx; }
    });
  }

  ret.classList.toggle('hot', hoverIdx >= 0);
  if (hoverIdx >= 0) {
    const wObj = curCase.witnesses[hoverIdx];
    tagS.textContent = `${wObj.sense} ECHO`;
    tagS.style.color = colCss(SENSE_COL[wObj.sense]);
    tag.style.borderLeftColor = colCss(SENSE_COL[wObj.sense]);
    tagN.textContent = wObj.name;
    tagD.textContent = scanned.has(wObj.id) ? wObj.summary : 'Press [E] or Click to extract 30s memory';
    tag.classList.add('on');
  } else {
    tag.classList.remove('on');
  }

  UB.set(cam.vp, 0);
  UB[16] = eye[0]; UB[17] = eye[1]; UB[18] = eye[2]; UB[19] = wallT;
  UB[20] = cam.fwd[0]; UB[21] = cam.fwd[1]; UB[22] = cam.fwd[2]; UB[23] = started ? torchMode : 1;
  UB[24] = 0; UB[25] = curCase.room.h - 0.35; UB[26] = -2.2; UB[27] = 14.0;
  UB[28] = -0.6; UB[29] = 1.65; UB[30] = -0.4; UB[31] = 6.5;
  UB[32] = simT; UB[33] = hoverIdx >= 0 ? hoverIdx + 1 : 0; UB[34] = curCase.id; UB[35] = trauma;
  Q.writeBuffer(ubo, 0, UB);

  const fxData = evaluateFX(curCase, simT, scanned, hoverIdx, wallT);
  let fxArr = fxData.fx, nF = fxData.nFx;
  if (scanShock && nF < MAX_FX) {
    const extra = new Float32Array((nF + 1) * 8);
    extra.set(fxArr.subarray(0, nF * 8));
    extra.set([scanShock.x, scanShock.y, scanShock.z, 0.5 + scanShock.age * 7.5, scanShock.col[0], scanShock.col[1], scanShock.col[2], 1.0], nF * 8);
    fxArr = extra; nF++;
  }
  const nG = min(fxData.nGhost, MAX_HOLO), nC = min(fxData.nCone, MAX_HOLO), nFc = min(nF, MAX_FX);
  if (nG) Q.writeBuffer(ibGhostInst, 0, fxData.holoGhost.subarray(0, nG * 12));
  if (nC) Q.writeBuffer(ibConeInst, 0, fxData.holoCone.subarray(0, nC * 12));
  if (nFc) Q.writeBuffer(ibFxInst, 0, fxArr.subarray(0, nFc * 8));

  const enc = device.createCommandEncoder();
  const rp = enc.beginRenderPass({
    colorAttachments: [{
      view: vMsaa,
      resolveTarget: ctx.getCurrentTexture().createView(),
      loadOp: 'clear', storeOp: 'store',
      clearValue: [0.01, 0.015, 0.028, 1],
    }],
    depthStencilAttachment: { view: vDepth, depthLoadOp: 'clear', depthStoreOp: 'discard', depthClearValue: 0 },
  });

  rp.setBindGroup(0, bg);
  rp.setPipeline(pSky);
  rp.draw(3);

  rp.setPipeline(pSolid);
  rp.setVertexBuffer(0, vbRoom);
  rp.setIndexBuffer(ibRoom, 'uint32');
  rp.drawIndexed(nRoomIdx);

  if (nC) {
    rp.setPipeline(pHolo);
    rp.setVertexBuffer(0, vbCone);
    rp.setVertexBuffer(1, ibConeInst);
    rp.setIndexBuffer(ibCone, 'uint32');
    rp.drawIndexed(nConeIdx, nC);
  }
  if (nG) {
    rp.setPipeline(pHolo);
    rp.setVertexBuffer(0, vbGhost);
    rp.setVertexBuffer(1, ibGhostInst);
    rp.setIndexBuffer(ibGhost, 'uint32');
    rp.drawIndexed(nGhostIdx, nG);
  }
  if (nFc) {
    rp.setPipeline(pFx);
    rp.setVertexBuffer(0, ibFxInst);
    rp.draw(4, nFc);
  }
  rp.end();
  Q.submit([enc.finish()]);
}
requestAnimationFrame(frame);
