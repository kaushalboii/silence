// ============================================================================
// SILENT WITNESS — WebGPU render loop, first-person scanner, timeline & deduction
// ============================================================================
const $ = (id) => document.getElementById(id);
const canvas = $('c'), body = document.body;
const aim = $('aim'), hud = $('hud'), tip = $('tip'), banner = $('banner');
const clk = $('clk'), playBtn = $('play'), scrubber = $('scrubber');
const deduce = $('deduce'), dobj = $('dobj'), dtime = $('dtime'), dtlbl = $('dtlbl'), dhyp = $('dhyp'), dmsg = $('dmsg');

let loaded = 0, dead = false;
const say = (m, to, ms) => {
  if (!dead) $('s').textContent = m;
  const a = $('b').animate({ transform: [`scaleX(${loaded})`, `scaleX(${to})`] }, { duration: ms, fill: 'forwards' });
  loaded = to;
  return new Promise((r) => { a.ready.then(() => setTimeout(r)); setTimeout(r, document.hidden ? 0 : 280); });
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

await say('Compiling WebGPU forensic shaders…', 0.35, 200);
const [mSolid, mHolo, mFx] = await Promise.all([
  mkMod(W_SOLID, 'solid'),
  mkMod(W_HOLO, 'holo'),
  mkMod(W_FX, 'fx'),
]);

const U_FLOATS = 32; // 128 bytes
const UB = new Float32Array(U_FLOATS);
const ubo = device.createBuffer({ size: U_FLOATS * 4, usage: BU.UNIFORM | BU.COPY_DST });
const bgl = device.createBindGroupLayout({ entries: [{ binding: 0, visibility: SS.VERTEX | SS.FRAGMENT, buffer: {} }] });
const bg = device.createBindGroup({ layout: bgl, entries: [{ binding: 0, resource: { buffer: ubo } }] });
const pl = device.createPipelineLayout({ bindGroupLayouts: [bgl] });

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
  arrayStride: 48,
  stepMode: 'instance',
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
  arrayStride: 32,
  stepMode: 'instance',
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

// ---------------------------------------------------------------- Case State & Buffers
let caseIdx = 0;
let curCase = CASES[0];
let vbRoom, ibRoom, nRoomIdx, vbGhost, ibGhost, nGhostIdx, vbCone, ibCone, nConeIdx;
const scanned = new Set();
const player = { x: 0, y: 1.65, z: 3.6, yaw: 0, pitch: -0.08, bob: 0 };
let simT = 0, playing = true, lastSec = -1, wallT = 0, hoverIdx = -1, showHud = true, bannerTimer = 0;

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

function loadCase(idx) {
  caseIdx = idx;
  curCase = CASES[idx];
  scanned.clear();
  if (vbRoom) { vbRoom.destroy(); ibRoom.destroy(); vbGhost.destroy(); ibGhost.destroy(); vbCone.destroy(); ibCone.destroy(); }
  const meshes = buildCaseMeshes(curCase);
  vbRoom = mkBuf(meshes.room.vb, BU.VERTEX); ibRoom = mkBuf(meshes.room.ib, BU.INDEX); nRoomIdx = meshes.room.ib.length;
  vbGhost = mkBuf(meshes.ghost.vb, BU.VERTEX); ibGhost = mkBuf(meshes.ghost.ib, BU.INDEX); nGhostIdx = meshes.ghost.ib.length;
  vbCone = mkBuf(meshes.cone.vb, BU.VERTEX); ibCone = mkBuf(meshes.cone.ib, BU.INDEX); nConeIdx = meshes.cone.ib.length;
  const sp = curCase.room.spawn;
  player.x = sp[0]; player.y = sp[1]; player.z = sp[2];
  player.yaw = curCase.room.yaw; player.pitch = -0.10;
  simT = 0; playing = true; lastSec = -1;
  playBtn.textContent = 'PAUSE';
  scrubber.value = '0';
  clk.textContent = fmtTS(0);
  showBanner(`${curCase.title}\n${curCase.brief}`, 7.5);
  refreshDeduceModal();
}

await say('Reconstructing 03:13:30 echo chamber…', 0.78, 220);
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

// ---------------------------------------------------------------- Input & Deduction UI
const keys = Object.create(null);
let dragging = false, lx = 0, ly = 0;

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
  const prevVal = dobj.value;
  dobj.innerHTML = '';
  const list = curCase.witnesses.filter((w) => scanned.has(w.id));
  if (!list.length) {
    const o = document.createElement('option');
    o.value = ''; o.textContent = '— Scan at least 1 witness object first [E] —';
    dobj.appendChild(o);
  } else {
    for (const w of list) {
      const o = document.createElement('option');
      o.value = w.id; o.textContent = `${w.name} (${w.sense})`;
      dobj.appendChild(o);
    }
    if (list.some((w) => w.id === prevVal)) dobj.value = prevVal;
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
  if (!scanned.has(w.id)) {
    scanned.add(w.id);
    if (sfxNode) sfxNode.scan(w.sense);
    showBanner(`UNLOCKED [${w.sense}]: ${w.name}\n${w.summary}`, 5.0);
  } else {
    if (sfxNode) sfxNode.pulse(w.sense);
    showBanner(`${w.name}: ${w.summary}`, 4.0);
  }
}

addEventListener('keydown', (e) => {
  if (e.code === 'Tab') { e.preventDefault(); toggleDeduce(); return; }
  if (e.code === 'Escape' && deduce.classList.contains('on')) { toggleDeduce(false); return; }
  if (deduce.classList.contains('on')) return;
  keys[e.code] = true;
  if (e.code === 'KeyE' || e.code === 'KeyF') scanHovered();
  if (e.code === 'Space') { e.preventDefault(); playing = !playing; playBtn.textContent = playing ? 'PAUSE' : 'PLAY'; initAudio(); }
  if (e.code === 'KeyH') { showHud = !showHud; hud.classList.toggle('on', showHud); }
  if (e.code === 'KeyM') { initAudio(); muteAudio(); }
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

playBtn.onclick = () => { initAudio(); playing = !playing; playBtn.textContent = playing ? 'PAUSE' : 'PLAY'; };
scrubber.oninput = () => {
  initAudio();
  playing = false; playBtn.textContent = 'PLAY';
  simT = Number(scrubber.value);
  clk.textContent = fmtTS(simT);
  const s = floor(simT);
  if (s !== lastSec) { lastSec = s; if (sfxNode) sfxNode.tick(true); }
};
$('accuse').onclick = () => toggleDeduce(true);
$('dclose').onclick = () => toggleDeduce(false);
dtime.oninput = () => { dtlbl.textContent = fmtTS(Number(dtime.value)).slice(0, 8); };
$('dsubmit').onclick = () => {
  initAudio();
  const wid = dobj.value;
  if (!wid) { dmsg.textContent = 'Scan witness objects in the room first [E].'; return; }
  const tVal = Number(dtime.value);
  const hEl = document.querySelector('input[name="hyp"]:checked');
  const hIdx = hEl ? Number(hEl.value) : -1;
  const sol = curCase.solution;
  if (wid !== sol.witnessId) {
    if (sfxNode) sfxNode.wrong();
    dmsg.textContent = 'That witness recorded physical truth. Look for the object whose memory contradicts the others.';
    return;
  }
  if (abs(tVal - sol.time) > sol.timeTol) {
    if (sfxNode) sfxNode.wrong();
    dmsg.textContent = 'Right witness! Scrub the timeline closer to the exact second the contradiction happens.';
    return;
  }
  if (hIdx !== sol.hypIdx) {
    if (sfxNode) sfxNode.wrong();
    dmsg.textContent = 'Witness & timestamp match — re-check which reconstruction fits all physical traces.';
    return;
  }
  if (sfxNode) sfxNode.solved();
  dmsg.className = 'ok';
  dmsg.textContent = 'CASE CRACKED! Truth locked onto the forensic record.';
  setTimeout(() => {
    toggleDeduce(false);
    if (caseIdx + 1 < CASES.length) {
      loadCase(caseIdx + 1);
    } else {
      showBanner('ALL 3 CASES SOLVED — YOU ARE THE SILENT WITNESS.\nPress Tab anytime to replay or inspect.', 14);
      loadCase(0);
    }
  }, 1450);
};

// ---------------------------------------------------------------- Main Loop
await say('Entering the frozen room…', 1.0, 160);
body.className = 'g';

let lastNow = performance.now();
function frame(now) {
  requestAnimationFrame(frame);
  const dt = min((now - lastNow) / 1000, 0.08);
  lastNow = now;
  wallT += dt;

  if (bannerTimer > 0) {
    bannerTimer -= dt;
    if (bannerTimer <= 0) banner.classList.remove('on');
  }

  // Movement
  if (!deduce.classList.contains('on')) {
    const mf = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0);
    const mr = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
    const sp = (keys.ShiftLeft || keys.ShiftRight) ? 5.2 : 3.0;
    let dx = sin(player.yaw) * mf + cos(player.yaw) * mr;
    let dz = -cos(player.yaw) * mf + sin(player.yaw) * mr;
    const mag = hypot(dx, dz);
    if (mag > 0.01) {
      dx /= mag; dz /= mag;
      const hw = curCase.room.w * 0.5 - 0.55, hd = curCase.room.d * 0.5 - 0.55;
      player.x = clamp(player.x + dx * sp * dt, -hw, hw);
      player.z = clamp(player.z + dz * sp * dt, -hd, hd);
      player.bob += dt * sp * 2.4;
    }
    const scrub = (keys.BracketRight ? 1 : 0) - (keys.BracketLeft ? 1 : 0);
    if (scrub !== 0) {
      playing = false; playBtn.textContent = 'PLAY';
      simT = clamp(simT + scrub * 6.5 * dt, 0, 30);
      scrubber.value = String(simT);
      clk.textContent = fmtTS(simT);
      const s = floor(simT);
      if (s !== lastSec) { lastSec = s; if (sfxNode) sfxNode.tick(true); }
    }
  }

  if (playing) {
    simT += dt;
    if (simT > 30) simT = 0;
    scrubber.value = String(simT);
    clk.textContent = fmtTS(simT);
    const s = floor(simT);
    if (s !== lastSec) { lastSec = s; if (sfxNode) sfxNode.tick(false); }
  }

  const eye = [player.x, player.y + sin(player.bob) * 0.025, player.z];
  const cam = makeCamMatrices(eye, player.yaw, player.pitch, 58, W / H, 0.08);

  // Raycast center gaze against witness spheres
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
      : `[E] SCAN WITNESS: ${wObj.name} (${wObj.sense})`;
    tip.classList.add('on');
  } else {
    tip.classList.remove('on');
  }

  hud.textContent =
    `${curCase.title}\n` +
    `WITNESSES SCANNED: ${scanned.size} / ${curCase.witnesses.length}\n` +
    `WASD Move  |  Click Look  |  E Scan  |  Space Play/Pause\n` +
    `[ / ] Scrub Time  |  Tab Accuse  |  M Mute  |  H Hide HUD`;

  // Update Uniforms & Dynamic FX Instances
  UB.set(cam.vp, 0);
  UB[16] = eye[0]; UB[17] = eye[1]; UB[18] = eye[2]; UB[19] = wallT;
  UB[20] = 0; UB[21] = curCase.room.h - 0.35; UB[22] = -2.2; UB[23] = 14.0;
  UB[24] = -0.6; UB[25] = 1.65; UB[26] = -0.4; UB[27] = 6.5;
  UB[28] = simT; UB[29] = hoverIdx >= 0 ? hoverIdx + 1 : 0; UB[30] = 0; UB[31] = W / H;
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
      clearValue: [0.012, 0.018, 0.030, 1],
    }],
    depthStencilAttachment: { view: vDepth, depthLoadOp: 'clear', depthStoreOp: 'discard', depthClearValue: 0 },
  });

  rp.setBindGroup(0, bg);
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
