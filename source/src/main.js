// ============================================================================
// SILENT WITNESS — Real 3D WebGPU World, Solid Physics, UV Torch & Forensic UI
// ============================================================================
const $ = (id) => document.getElementById(id);
const canvas = $('c'), body = document.body;
const aim = $('aim'), tip = $('tip'), banner = $('banner');
const clk = $('clk'), playBtn = $('play'), scrubber = $('scrubber'), pipsEl = $('pips');
const evbtn = $('evbtn'), drawer = $('drawer'), helpCard = $('helpCard');
const torchBtn = $('torchBtn'), crouchBtn = $('crouchBtn'), muteBtn = $('muteBtn'), spdBtn = $('spdBtn');
const deduce = $('deduce'), dchips = $('dchips'), dtime = $('dtime'), dtlbl = $('dtlbl'), dhyp = $('dhyp'), dmsg = $('dmsg');

let loaded = 0, dead = false;
const say = (m, to, ms) => {
  if (!dead) $('s').textContent = m;
  const a = $('b').animate({ transform: [`scaleX(${loaded})`, `scaleX(${to})`] }, { duration: ms, fill: 'forwards' });
  loaded = to;
  return new Promise((r) => { a.ready.then(() => setTimeout(r)); setTimeout(r, document.hidden ? 0 : 220); });
};
const fail = (m) => { throw new Error(m, { cause: 1 }); };

if (!navigator.gpu) fail('SILENT WITNESS requires WebGPU. Open in desktop Chrome or Edge.');
const adapter = await navigator.gpu.requestAdapter({ powerPreference: 'high-performance' });
if (!adapter) fail('No WebGPU adapter found on this device.');
const device = await adapter.requestDevice();
device.lost.then((l) => {
  if (l.reason === 'destroyed') return;
  dead = true; body.className = 'l e';
  $('s').textContent = 'WebGPU device lost. Reload the page.';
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

await say('Compiling WebGPU 3D atmosphere & UV shaders…', 0.38, 180);
const [mSky, mSolid, mHolo, mFx] = await Promise.all([
  mkMod(W_SKY, 'sky'), mkMod(W_SOLID, 'solid'), mkMod(W_HOLO, 'holo'), mkMod(W_FX, 'fx'),
]);

const U_FLOATS = 36; // 144 bytes (mat4 + 5 vec4)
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

// ---------------------------------------------------------------- Case State & Physics
let caseIdx = 0, curCase = CASES[0], colliders = [];
let vbRoom, ibRoom, nRoomIdx, vbGhost, ibGhost, nGhostIdx, vbCone, ibCone, nConeIdx;
const scanned = new Set();
const player = { x: 0, y: 0, vy: 0, z: 3.6, eyeH: 1.65, yaw: 0, pitch: -0.08, bob: 0, lastStep: 0, grounded: true };
let simT = 0, playing = true, speed = 1.0, lastSec = -1, wallT = 0, hoverIdx = -1, bannerTimer = 0;
let torchMode = 1; // 1=WARM, 2=UV, 0=OFF
let crouched = false, trauma = 0, fovBoost = 0, isMuted = false, selectedWitness = '';

const colCss = (rgb) => `rgb(${round(rgb[0] * 255)},${round(rgb[1] * 255)},${round(rgb[2] * 255)})`;
const { round } = Math;

function showBanner(msg, sec = 5.5) {
  banner.textContent = msg;
  banner.classList.add('on');
  bannerTimer = sec;
}

function fmtTS(t) {
  const s = clamp(t, 0, 30);
  const whole = floor(s), tenths = floor((s - whole) * 10);
  const sec = 30 + whole;
  return sec >= 60 ? `03:14:00.${tenths}` : `03:13:${String(sec).padStart(2, '0')}.${tenths}`;
}

function setTime(t, scrubSfx = false) {
  simT = clamp(t, 0, 30);
  scrubber.value = String(simT);
  clk.textContent = fmtTS(simT);
  const s = floor(simT);
  if (s !== lastSec) { lastSec = s; if (sfxNode) sfxNode.tick(scrubSfx); }
}

function refreshEvidenceUI() {
  evbtn.textContent = `EVIDENCE ${scanned.size}/${curCase.witnesses.length} [I]`;
  // Populate timeline event pips for scanned witnesses
  pipsEl.innerHTML = '';
  drawer.innerHTML = '';
  for (const w of curCase.witnesses) {
    const got = scanned.has(w.id);
    const css = colCss(SENSE_COL[w.sense]);
    if (got && w.pips) {
      for (const pt of w.pips) {
        const pip = document.createElement('div');
        pip.className = 'pip';
        pip.style.left = `${(pt / 30) * 100}%`;
        pip.style.background = css;
        pip.style.color = css;
        pip.title = `${w.name} @ ${fmtTS(pt).slice(0, 8)}`;
        pip.onclick = () => {
          initAudio(); playing = false; playBtn.textContent = 'PLAY [P]'; playBtn.classList.remove('on');
          setTime(pt, true);
          showBanner(`SNAP ${fmtTS(pt).slice(0, 8)} — ${w.name}`, 2.6);
        };
        pipsEl.appendChild(pip);
      }
    }
    const card = document.createElement('div');
    card.className = 'wcard';
    card.innerHTML = `
      <div class="whead"><span>${w.name}</span><span class="wtag" style="color:${got ? css : '#748aa1'}">${got ? w.sense : 'UNSCANNED'}</span></div>
      <div class="wnote">${got ? w.summary : 'Locate glowing beacon inside the room and press [E] to capture its 30s memory.'}</div>
      <div class="wacts">
        <button class="pill" data-look="${w.id}">LOOK AT</button>
        ${got && w.pips?.length ? w.pips.map((pt) => `<button class="pill" data-snap="${pt}">${fmtTS(pt).slice(3, 8)}</button>`).join('') : ''}
      </div>`;
    drawer.appendChild(card);
  }
  drawer.querySelectorAll('[data-look]').forEach((b) => {
    b.onclick = () => {
      const w = curCase.witnesses.find((x) => x.id === b.dataset.look);
      if (!w) return;
      const dx = w.pos[0] - player.x, dy = w.pos[1] - (player.y + player.eyeH), dz = w.pos[2] - player.z;
      player.yaw = atan2(dx, -dz);
      player.pitch = clamp(atan2(dy, hypot(dx, dz)), -1.1, 1.1);
      trauma = 0.12;
    };
  });
  drawer.querySelectorAll('[data-snap]').forEach((b) => {
    b.onclick = () => {
      initAudio(); playing = false; playBtn.textContent = 'PLAY [P]'; playBtn.classList.remove('on');
      setTime(Number(b.dataset.snap), true);
    };
  });
}

function loadCase(idx) {
  caseIdx = idx;
  curCase = CASES[idx];
  scanned.clear();
  selectedWitness = '';
  document.querySelectorAll('[data-case]').forEach((b) => b.classList.toggle('on', Number(b.dataset.case) === idx));
  if (vbRoom) { vbRoom.destroy(); ibRoom.destroy(); vbGhost.destroy(); ibGhost.destroy(); vbCone.destroy(); ibCone.destroy(); }
  const meshes = buildCaseMeshes(curCase);
  colliders = meshes.colliders;
  vbRoom = mkBuf(meshes.room.vb, BU.VERTEX); ibRoom = mkBuf(meshes.room.ib, BU.INDEX); nRoomIdx = meshes.room.ib.length;
  vbGhost = mkBuf(meshes.ghost.vb, BU.VERTEX); ibGhost = mkBuf(meshes.ghost.ib, BU.INDEX); nGhostIdx = meshes.ghost.ib.length;
  vbCone = mkBuf(meshes.cone.vb, BU.VERTEX); ibCone = mkBuf(meshes.cone.ib, BU.INDEX); nConeIdx = meshes.cone.ib.length;
  const sp = curCase.room.spawn;
  player.x = sp[0]; player.y = 0; player.vy = 0; player.z = sp[2];
  player.yaw = curCase.room.yaw; player.pitch = -0.08;
  playing = true; lastSec = -1;
  playBtn.textContent = 'PAUSE [P]'; playBtn.classList.add('on');
  setTime(0);
  refreshEvidenceUI();
  refreshDeduceModal();
  showBanner(`${curCase.title}\n${curCase.brief}`, 7.0);
}

await say('Constructing solid 3D crime scenes…', 0.80, 180);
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

// ---------------------------------------------------------------- Input & Tactile Controls
const keys = Object.create(null);
let dragging = false, lx = 0, ly = 0;

function cycleTorch() {
  initAudio();
  torchMode = (torchMode + 1) % 3;
  if (sfxNode) sfxNode.torch();
  torchBtn.textContent = torchMode === 1 ? 'TORCH: WARM [V]' : torchMode === 2 ? 'TORCH: UV [V]' : 'TORCH: OFF [V]';
  torchBtn.className = 'pill ' + (torchMode === 1 ? 'warm' : torchMode === 2 ? 'uv' : '');
}
function toggleCrouch() {
  crouched = !crouched;
  crouchBtn.textContent = crouched ? 'CROUCH [C]' : 'STAND [C]';
  crouchBtn.classList.toggle('on', crouched);
}
function toggleMute() {
  initAudio(); muteAudio(); isMuted = !isMuted;
  muteBtn.textContent = isMuted ? 'AUDIO: MUTE [M]' : 'AUDIO: ON [M]';
  muteBtn.classList.toggle('on', !isMuted);
}
function togglePlay() {
  initAudio();
  playing = !playing;
  playBtn.textContent = playing ? 'PAUSE [P]' : 'PLAY [P]';
  playBtn.classList.toggle('on', playing);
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
  $('dtitle').textContent = `DEDUCTION // ${curCase.title}`;
  dchips.innerHTML = '';
  const list = curCase.witnesses.filter((w) => scanned.has(w.id));
  if (!list.length) {
    dchips.innerHTML = '<span style="font-size:12px;color:#8aa4bf">Scan at least 1 Witness Object in the 3D room [E] first.</span>';
    selectedWitness = '';
  } else {
    if (!list.some((w) => w.id === selectedWitness)) selectedWitness = list[0].id;
    for (const w of list) {
      const btn = document.createElement('button');
      btn.className = 'pill' + (selectedWitness === w.id ? ' on' : '');
      btn.textContent = `${w.name} (${w.sense})`;
      btn.onclick = () => { selectedWitness = w.id; refreshDeduceModal(); };
      dchips.appendChild(btn);
    }
  }
  dtime.value = String(Math.round(simT));
  dtlbl.textContent = fmtTS(Number(dtime.value)).slice(0, 8);
  dhyp.innerHTML = '';
  curCase.solution.hypotheses.forEach((txt, i) => {
    const lb = document.createElement('label');
    lb.innerHTML = `<input type="radio" name="hyp" value="${i}" ${i === 0 ? 'checked' : ''}><span>${txt}</span>`;
    dhyp.appendChild(lb);
  });
  dmsg.textContent = ''; dmsg.className = '';
}

function scanHovered() {
  if (hoverIdx < 0) return;
  const w = curCase.witnesses[hoverIdx];
  initAudio();
  trauma = 0.35; fovBoost = 3.2;
  if (!scanned.has(w.id)) {
    scanned.add(w.id);
    selectedWitness = w.id;
    if (sfxNode) sfxNode.scan(w.sense);
    refreshEvidenceUI();
    showBanner(`CAPTURED [${w.sense}]: ${w.name}\n${w.summary}`, 5.2);
  } else {
    if (sfxNode) sfxNode.pulse(w.sense);
    showBanner(`${w.name}: ${w.summary}`, 4.0);
  }
}

// Wire every button cleanly
document.querySelectorAll('[data-case]').forEach((b) => {
  b.onclick = () => { initAudio(); loadCase(Number(b.dataset.case)); };
});
evbtn.onclick = () => { drawer.classList.toggle('on'); evbtn.classList.toggle('on', drawer.classList.contains('on')); };
torchBtn.onclick = cycleTorch;
crouchBtn.onclick = toggleCrouch;
muteBtn.onclick = toggleMute;
$('helpBtn').onclick = () => { helpCard.classList.toggle('on'); $('helpBtn').classList.toggle('on', helpCard.classList.contains('on')); };
playBtn.onclick = togglePlay;
$('back1').onclick = () => { initAudio(); playing = false; playBtn.textContent = 'PLAY [P]'; playBtn.classList.remove('on'); setTime(simT - 1, true); };
$('fwd1').onclick = () => { initAudio(); playing = false; playBtn.textContent = 'PLAY [P]'; playBtn.classList.remove('on'); setTime(simT + 1, true); };
spdBtn.onclick = () => {
  speed = speed === 1 ? 2 : speed === 2 ? 0.5 : 1;
  spdBtn.textContent = speed.toFixed(1) + 'x';
};
scrubber.oninput = () => {
  initAudio(); playing = false; playBtn.textContent = 'PLAY [P]'; playBtn.classList.remove('on');
  setTime(Number(scrubber.value), true);
};
$('accuse').onclick = () => toggleDeduce(true);
$('dclose').onclick = () => toggleDeduce(false);
$('dsnap').onclick = () => { dtime.value = String(Math.round(simT)); dtlbl.textContent = fmtTS(Number(dtime.value)).slice(0, 8); };
dtime.oninput = () => { dtlbl.textContent = fmtTS(Number(dtime.value)).slice(0, 8); };
$('dsubmit').onclick = () => {
  initAudio();
  if (!selectedWitness) { dmsg.textContent = 'Scan witness objects in the room first [E].'; return; }
  const tVal = Number(dtime.value);
  const hEl = document.querySelector('input[name="hyp"]:checked');
  const hIdx = hEl ? Number(hEl.value) : -1;
  const sol = curCase.solution;
  if (selectedWitness !== sol.witnessId) {
    if (sfxNode) sfxNode.wrong();
    trauma = 0.25;
    dmsg.textContent = 'That witness recorded physical truth. Inspect the timeline pips & UV floor marks for the contradiction.';
    return;
  }
  if (abs(tVal - sol.time) > sol.timeTol) {
    if (sfxNode) sfxNode.wrong();
    dmsg.textContent = 'Right witness! Scrub closer to the exact second reality diverges.';
    return;
  }
  if (hIdx !== sol.hypIdx) {
    if (sfxNode) sfxNode.wrong();
    dmsg.textContent = 'Witness & timestamp match — re-check which reconstruction fits all physical traces.';
    return;
  }
  if (sfxNode) sfxNode.solved();
  trauma = 0.45; fovBoost = 4.5;
  dmsg.className = 'ok';
  dmsg.textContent = 'CASE CRACKED! Truth locked onto the forensic record.';
  setTimeout(() => {
    toggleDeduce(false);
    if (caseIdx + 1 < CASES.length) loadCase(caseIdx + 1);
    else { showBanner('ALL 3 CASES SOLVED — FORENSIC ARCHIVE COMPLETE.', 12); loadCase(0); }
  }, 1350);
};

addEventListener('keydown', (e) => {
  if (e.code === 'Tab') { e.preventDefault(); toggleDeduce(); return; }
  if (e.code === 'Escape' && deduce.classList.contains('on')) { toggleDeduce(false); return; }
  if (deduce.classList.contains('on')) return;
  keys[e.code] = true;
  if (e.code === 'KeyE' || e.code === 'KeyF') scanHovered();
  if (e.code === 'KeyP') togglePlay();
  if (e.code === 'Space') { e.preventDefault(); if (player.grounded) { player.vy = 5.0; player.grounded = false; initAudio(); } }
  if (e.code === 'KeyC') toggleCrouch();
  if (e.code === 'KeyV') cycleTorch();
  if (e.code === 'KeyI') { drawer.classList.toggle('on'); evbtn.classList.toggle('on', drawer.classList.contains('on')); }
  if (e.code === 'KeyH') { helpCard.classList.toggle('on'); $('helpBtn').classList.toggle('on', helpCard.classList.contains('on')); }
  if (e.code === 'KeyM') toggleMute();
});
addEventListener('keyup', (e) => { keys[e.code] = false; });

canvas.addEventListener('mousedown', (e) => {
  initAudio();
  if (deduce.classList.contains('on')) return;
  if (document.pointerLockElement === canvas) {
    if (hoverIdx >= 0) scanHovered();
  } else {
    dragging = true; lx = e.clientX; ly = e.clientY;
    canvas.requestPointerLock?.();
  }
});
addEventListener('mouseup', () => { dragging = false; });
addEventListener('mousemove', (e) => {
  if (deduce.classList.contains('on')) return;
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
await say('Entering the frozen room…', 1.0, 140);
body.className = 'g';
muteBtn.classList.add('on');

let lastNow = performance.now();
function frame(now) {
  requestAnimationFrame(frame);
  const dt = min((now - lastNow) / 1000, 0.08);
  lastNow = now;
  wallT += dt;
  trauma = max(0, trauma - dt * 1.4);
  fovBoost = max(0, fovBoost - dt * 12.0);

  if (bannerTimer > 0) {
    bannerTimer -= dt;
    if (bannerTimer <= 0) banner.classList.remove('on');
  }

  // Real 3D Movement + Jump + Crouch + Solid AABB Furniture Collision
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
      playing = false; playBtn.textContent = 'PLAY [P]'; playBtn.classList.remove('on');
      setTime(simT + scrub * 6.5 * dt, true);
    }
  }

  if (playing) {
    let nt = simT + dt * speed;
    if (nt > 30) nt = 0;
    setTime(nt, false);
  }

  const shake = trauma * trauma * 0.04;
  const syaw = player.yaw + sin(wallT * 43) * shake;
  const spitch = clamp(player.pitch + cos(wallT * 37) * shake, -1.25, 1.25);
  const eye = [player.x, player.y + player.eyeH + (player.grounded ? sin(player.bob) * 0.025 : 0), player.z];
  const cam = makeCamMatrices(eye, syaw, spitch, 60 + fovBoost, W / H, 0.08);

  // Witness reticle raycast
  hoverIdx = -1;
  let bestDist = 7.5;
  curCase.witnesses.forEach((wObj, idx) => {
    const ocx = wObj.pos[0] - eye[0], ocy = wObj.pos[1] - eye[1], ocz = wObj.pos[2] - eye[2];
    const proj = ocx * cam.fwd[0] + ocy * cam.fwd[1] + ocz * cam.fwd[2];
    if (proj <= 0.1 || proj > bestDist) return;
    const d2 = (ocx * ocx + ocy * ocy + ocz * ocz) - proj * proj;
    const r = wObj.radius * 1.15;
    if (d2 <= r * r) { bestDist = proj; hoverIdx = idx; }
  });

  aim.classList.toggle('hot', hoverIdx >= 0);
  if (hoverIdx >= 0) {
    const wObj = curCase.witnesses[hoverIdx];
    tip.textContent = scanned.has(wObj.id)
      ? `${wObj.name} [${wObj.sense}] — ${wObj.summary}`
      : `[E / Click] SCAN WITNESS: ${wObj.name} (${wObj.sense})`;
    tip.classList.add('on');
  } else {
    tip.classList.remove('on');
  }

  // Update Uniforms (36 floats)
  UB.set(cam.vp, 0);
  UB[16] = eye[0]; UB[17] = eye[1]; UB[18] = eye[2]; UB[19] = wallT;
  UB[20] = cam.fwd[0]; UB[21] = cam.fwd[1]; UB[22] = cam.fwd[2]; UB[23] = torchMode;
  UB[24] = 0; UB[25] = curCase.room.h - 0.35; UB[26] = -2.2; UB[27] = 14.0;
  UB[28] = -0.6; UB[29] = 1.65; UB[30] = -0.4; UB[31] = 6.5;
  UB[32] = simT; UB[33] = hoverIdx >= 0 ? hoverIdx + 1 : 0; UB[34] = curCase.id; UB[35] = trauma;
  Q.writeBuffer(ubo, 0, UB);

  const fxData = evaluateFX(curCase, simT, scanned, hoverIdx, wallT);
  const nG = min(fxData.nGhost, MAX_HOLO), nC = min(fxData.nCone, MAX_HOLO), nF = min(fxData.nFx, MAX_FX);
  if (nG) Q.writeBuffer(ibGhostInst, 0, fxData.holoGhost.subarray(0, nG * 12));
  if (nC) Q.writeBuffer(ibConeInst, 0, fxData.holoCone.subarray(0, nC * 12));
  if (nF) Q.writeBuffer(ibFxInst, 0, fxData.fx.subarray(0, nF * 8));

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
  if (nF) {
    rp.setPipeline(pFx);
    rp.setVertexBuffer(0, ibFxInst);
    rp.draw(4, nF);
  }
  rp.end();
  Q.submit([enc.finish()]);
}
requestAnimationFrame(frame);
