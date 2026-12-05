// ============================================================================
// Builds real 3D architectural room + colliders + witness objects + holographic FX
// ============================================================================
function buildCaseMeshes(c) {
  const m = new MeshBuilder();
  const colliders = [];
  const { w, d, h } = c.room;
  const hw = w * 0.5, hd = d * 0.5;

  // Floor & ceiling with recessed dark rafters
  m.box(0, -0.05, 0, w, 0.1, d, 0, 0);
  m.box(0, h + 0.05, 0, w, 0.1, d, 1, 0);
  for (let bx = -hw + 1.5; bx < hw; bx += 3.0) m.box(bx, h - 0.09, 0, 0.22, 0.18, d, 2, 0);

  // Outer walls: North wall has a REAL open window cutout looking out at the stormy moonlit night sky!
  m.box(0, h * 0.5, hd + 0.1, w + 0.4, h, 0.2, 1, 0); // South wall
  m.box(-hw - 0.1, h * 0.5, 0, 0.2, h, d, 1, 0);      // West wall
  m.box(hw + 0.1, h * 0.5, 0, 0.2, h, d, 1, 0);       // East wall
  // North wall left/right/bottom/top around central window (x in [-1.8, 1.8], y in [1.1, 3.2])
  const winW = 3.6, sideW = (w - winW) * 0.5;
  m.box(-hw + sideW * 0.5, h * 0.5, -hd - 0.1, sideW, h, 0.2, 1, 0);
  m.box(hw - sideW * 0.5, h * 0.5, -hd - 0.1, sideW, h, 0.2, 1, 0);
  m.box(0, 0.55, -hd - 0.1, winW, 1.1, 0.2, 1, 0);
  m.box(0, (3.2 + h) * 0.5, -hd - 0.1, winW, h - 3.2, 0.2, 1, 0);
  // Window mullions & sill
  m.box(0, 1.12, -hd, winW + 0.2, 0.08, 0.34, 2, 0);
  m.box(0, 2.15, -hd - 0.1, 0.08, 2.1, 0.1, 5, 0);
  m.box(-0.9, 2.15, -hd - 0.1, 0.05, 2.1, 0.08, 5, 0);
  m.box(0.9, 2.15, -hd - 0.1, 0.05, 2.1, 0.08, 5, 0);
  m.box(0, 2.15, -hd - 0.1, winW, 0.06, 0.08, 5, 0);

  // Molded baseboards around room perimeter
  m.box(0, 0.08, hd - 0.02, w, 0.16, 0.05, 2, 0);
  m.box(-hw + 0.02, 0.08, 0, 0.05, 0.16, d, 2, 0);
  m.box(hw - 0.02, 0.08, 0, 0.05, 0.16, d, 2, 0);

  // Room props + AABB colliders for solid real-world movement
  for (const p of c.props) {
    const [px, py, pz] = p.pos, [sx, sy, sz] = p.size;
    if (p.kind !== 'rug' && p.kind !== 'rafter') {
      colliders.push([px - sx * 0.5, px + sx * 0.5, pz - sz * 0.5, pz + sz * 0.5]);
    }
    if (p.kind === 'desk') {
      m.box(px, sy - 0.04, pz, sx, 0.08, sz, p.mat, 0);
      m.box(px - sx * 0.42, sy * 0.5, pz, 0.14, sy, sz * 0.85, p.mat, 0);
      m.box(px + sx * 0.42, sy * 0.5, pz, 0.14, sy, sz * 0.85, p.mat, 0);
      // Ledger & books on desk
      m.box(px - 0.15, sy + 0.02, pz + 0.12, 0.42, 0.04, 0.30, 7, 0, 0.18);
      m.box(px + 0.65, sy + 0.04, pz - 0.20, 0.28, 0.08, 0.22, 7, 0, -0.2);
      // Wooden chair tucked on North side
      m.box(px, 0.46, pz - 0.72, 0.48, 0.06, 0.48, p.mat, 0);
      m.box(px, 0.78, pz - 0.94, 0.48, 0.64, 0.06, p.mat, 0);
    } else if (p.kind === 'shelf') {
      m.box(px, py + sy * 0.5, pz, sx, sy, sz, p.mat, 0);
      for (let syy = 0.55; syy < sy - 0.2; syy += 0.58) {
        m.box(px - sx * 0.25, syy, pz, sx * 0.55, 0.36, sz * 0.88, 7, 0);
      }
    } else if (p.kind === 'hearth') {
      m.box(px, py + sy * 0.5, pz, sx, sy, sz, p.mat, 0);
      m.box(px + sx * 0.35, 0.55, pz, sx * 0.45, 0.75, sz * 0.55, 8, 0);
    } else if (p.kind === 'ladder') {
      m.box(px - 0.22, sy * 0.5, pz, 0.06, sy, 0.06, 5, 0);
      m.box(px + 0.22, sy * 0.5, pz, 0.06, sy, 0.06, 5, 0);
      for (let ry = 0.4; ry < sy; ry += 0.45) m.box(px, ry, pz, 0.44, 0.04, 0.04, 5, 0);
    } else if (p.kind === 'basin') {
      m.cyl(px, 0.22, pz, sx * 0.5, sx * 0.54, 0.44, 20, 1, 0);
      m.cyl(px, 0.40, pz, sx * 0.42, sx * 0.42, 0.04, 20, 6, 0);
    } else if (p.kind === 'vault') {
      m.box(px, py + sy * 0.5, pz, sx, sy, sz, 1, 0);
      m.cyl(px, 1.55, pz + sz * 0.52, 0.92, 0.92, 0.14, 24, 5, 0);
    } else {
      m.box(px, py + sy * 0.5, pz, sx, sy, sz, p.mat, 0);
    }
  }

  // Witness Objects (tagged with witnessIdx = idx + 1)
  c.witnesses.forEach((wObj, idx) => {
    const wid = idx + 1;
    const [x, y, z] = wObj.pos;
    if (wObj.sense === 'VISUAL') {
      if (wObj.id === 'fountain') {
        m.cyl(x, 0.46, z, 0.45, 0.45, 0.08, 18, 6, wid);
      } else {
        m.box(x, y, z, 0.12, 1.95, 1.05, 5, wid, (wObj.yaw || 0) - 1.57);
        m.box(x + sin(wObj.yaw || 0) * 0.06, y, z - cos(wObj.yaw || 0) * 0.06, 0.04, 1.75, 0.85, 6, wid, (wObj.yaw || 0) - 1.57);
      }
    } else if (wObj.sense === 'THERMAL') {
      m.cyl(x, y - 0.09, z, 0.22, 0.20, 0.03, 16, 6, wid);
      m.cyl(x, y, z, 0.12, 0.16, 0.16, 14, 5, wid);
    } else if (wObj.sense === 'SOUND') {
      m.box(x, y * 0.72, z, 0.58, 2.05, 0.45, 2, wid);
      m.box(x, y * 0.52, z + 0.23, 0.32, 0.72, 0.04, 6, wid);
      m.cyl(x, y + 0.28, z + 0.24, 0.22, 0.22, 0.06, 18, 5, wid);
    } else if (wObj.sense === 'LOCK') {
      m.box(x, y, z, 0.78, 0.94, 0.20, 5, wid);
      m.cyl(x, y, z + 0.14, 0.16, 0.16, 0.08, 16, 6, wid);
      m.box(x, y, z + 0.19, 0.30, 0.04, 0.04, 5, wid);
      m.box(x, y, z + 0.19, 0.04, 0.30, 0.04, 5, wid);
    } else if (wObj.sense === 'SHADOW') {
      m.cyl(x, y - 0.12, z, 0.12, 0.08, 0.18, 14, 5, wid);
      m.cyl(x, y + 0.06, z, 0.26, 0.14, 0.20, 16, 8, wid);
    } else if (wObj.sense === 'STEP') {
      m.box(x, 0.025, z, 1.5, 0.03, 1.5, 5, wid);
    }
  });

  const gBuilder = new MeshBuilder();
  gBuilder.ghost(8, 0);
  const cBuilder = new MeshBuilder();
  cBuilder.cone(0, 0, 0, 0, 1.0, 0.48, 8, 0);

  return {
    room: m.pack(),
    ghost: gBuilder.pack(),
    cone: cBuilder.pack(),
    colliders,
  };
}

function evaluateFX(c, t, scannedSet, hoverIdx, wallTime) {
  const holoGhost = [];
  const holoCone = [];
  const fx = [];

  c.witnesses.forEach((wObj, idx) => {
    const col = SENSE_COL[wObj.sense];
    const isScanned = scannedSet.has(wObj.id);
    const isHover = idx === hoverIdx;
    const [wx, wy, wz] = wObj.pos;

    const beaconPulse = 0.34 + 0.08 * sin(wallTime * 3.0 + idx);
    fx.push(
      wx, max(0.05, wy - 0.15), wz, isHover ? 0.64 : (isScanned ? 0.44 : beaconPulse),
      isScanned ? col[0] : 0.4, isScanned ? col[1] : 0.82, isScanned ? col[2] : 0.96, 1.0
    );
    if (!isScanned) {
      fx.push(wx, wy + 0.35 + 0.08 * sin(wallTime * 2.5 + idx), wz, 0.16, col[0], col[1], col[2], 0.0);
    }

    if (!isScanned) return;
    const ev = wObj.events(t);

    if (ev.cone) {
      const yaw = wObj.yaw || 0;
      const anom = ev.blankAnomaly ? 1 : 0;
      const cCol = anom ? [1.0, 0.22, 0.35] : col;
      holoCone.push(wx, wy, wz, 5.2, cCol[0], cCol[1], cCol[2], anom ? 0.50 : 0.24, yaw, 0, 0, 0);
    }
    if (ev.ghostPos) {
      const [gx, gy, gz] = ev.ghostPos;
      const strideBob = ev.moving ? abs(sin(t * 7.5)) * 0.06 : 0;
      holoGhost.push(gx, gy + strideBob, gz, 1.0, col[0], col[1], col[2], 0.82, sin(t * 2.0) * 0.2, 0, 0, 0);
      if (ev.drag) {
        holoGhost.push(gx + 0.45, gy, gz + 0.25, 0.72, 1.0, 0.35, 0.25, 0.62, 1.2, 0, 0, 0);
      }
    }
    if (ev.ring && ev.ring > 0.01) {
      const rad = 0.4 + ev.ring * 1.3;
      fx.push(wx, max(0.06, wy - 0.1), wz, rad, col[0], col[1], col[2], 1.0);
      fx.push(wx, wy, wz, rad * 0.65, col[0], col[1], col[2], 1.0);
    }
    if (ev.heat && ev.heat > 0.02) {
      for (let k = 0; k < 3; k++) {
        const lift = ((wallTime * 0.9 + k * 0.33) % 1.0) * 0.7;
        fx.push(wx + sin(wallTime * 3 + k) * 0.08, wy + 0.12 + lift, wz, 0.22 * ev.heat, 1.0, 0.45, 0.14, 0.0);
      }
    }
    if (ev.eclipse && ev.eclipse > 0.1) fx.push(wx, wy + 0.35, wz, 0.55, 0.75, 0.35, 1.0, 0.0);
    if (ev.pulse && ev.pulse > 0.1) fx.push(wx, wy, wz, 0.6 + 0.2 * sin(wallTime * 10), 1.0, 0.24, 0.38, 1.0);
    if (wObj.steps) {
      for (const [st, sx, sz] of wObj.steps) {
        if (t >= st && t - st < 4.5) {
          const fade = 1 - (t - st) / 4.5;
          fx.push(sx, 0.04, sz, 0.24 * fade + 0.08, col[0], col[1], col[2], 1.0);
        }
      }
    }
  });

  // Outdoor rain streaks visible outside the North window (-hd - 1.5 .. -hd - 4.0)
  const wzBase = -c.room.d * 0.5 - 1.8;
  for (let i = 0; i < 28; i++) {
    const rx = ((i * 1.37) % 4.6) - 2.3;
    const rz = wzBase - (i % 4) * 0.65;
    const ry = 3.6 - ((wallTime * 5.2 + i * 0.43) % 3.4);
    fx.push(rx, ry, rz, 0.16, 0.45, 0.72, 0.92, 2.0);
  }
  // Indoor dust motes
  for (let i = 0; i < 22; i++) {
    const px = sin(i * 7.3 + wallTime * 0.14) * (c.room.w * 0.42);
    const pz = cos(i * 4.9 + wallTime * 0.11) * (c.room.d * 0.40);
    const py = 0.5 + ((i * 0.37 + wallTime * 0.05) % 3.2);
    fx.push(px, py, pz, 0.05, 0.55, 0.78, 0.95, 0.0);
  }

  return {
    holoGhost: new Float32Array(holoGhost), nGhost: holoGhost.length / 12,
    holoCone: new Float32Array(holoCone), nCone: holoCone.length / 12,
    fx: new Float32Array(fx), nFx: fx.length / 8,
  };
}
