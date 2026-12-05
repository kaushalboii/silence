// ============================================================================
// Builds static room + witness meshes and dynamic holographic timeline state
// ============================================================================
function buildCaseMeshes(c) {
  const m = new MeshBuilder();
  const { w, d, h } = c.room;
  const hw = w * 0.5, hd = d * 0.5;

  // Floor & ceiling
  m.box(0, -0.05, 0, w, 0.1, d, 0, 0);
  m.box(0, h + 0.05, 0, w, 0.1, d, 1, 0);
  // 4 outer walls + architectural wainscoting
  m.box(0, h * 0.5, -hd - 0.1, w + 0.4, h, 0.2, 1, 0);
  m.box(0, h * 0.5, hd + 0.1, w + 0.4, h, 0.2, 1, 0);
  m.box(-hw - 0.1, h * 0.5, 0, 0.2, h, d, 1, 0);
  m.box(hw + 0.1, h * 0.5, 0, 0.2, h, d, 1, 0);
  // Moonlit high window frame on South/North wall for depth cue
  m.box(0, h * 0.72, -hd + 0.02, 3.2, 1.1, 0.06, 6, 0);

  // Room props
  for (const p of c.props) {
    const [px, py, pz] = p.pos, [sx, sy, sz] = p.size;
    if (p.kind === 'desk') {
      m.box(px, sy - 0.04, pz, sx, 0.08, sz, p.mat, 0);
      m.box(px - sx * 0.42, sy * 0.5, pz, 0.12, sy, sz * 0.85, p.mat, 0);
      m.box(px + sx * 0.42, sy * 0.5, pz, 0.12, sy, sz * 0.85, p.mat, 0);
    } else if (p.kind === 'ladder') {
      m.box(px - 0.22, sy * 0.5, pz, 0.06, sy, 0.06, 5, 0);
      m.box(px + 0.22, sy * 0.5, pz, 0.06, sy, 0.06, 5, 0);
      for (let ry = 0.4; ry < sy; ry += 0.45) m.box(px, ry, pz, 0.44, 0.04, 0.04, 5, 0);
    } else if (p.kind === 'basin') {
      m.cyl(px, 0.22, pz, sx * 0.5, sx * 0.54, 0.44, 20, 1, 0);
      m.cyl(px, 0.40, pz, sx * 0.42, sx * 0.42, 0.04, 20, 6, 0);
    } else {
      m.box(px, py + sy * 0.5, pz, sx, sy, sz, p.mat, 0);
    }
  }

  // Witness Objects (tagged with witnessIdx = idx + 1 for rim highlight)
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
      m.cyl(x, y, z, 0.14, 0.18, 0.22, 14, 5, wid);
    } else if (wObj.sense === 'SOUND') {
      m.box(x, y * 0.72, z, 0.55, 2.0, 0.45, 2, wid);
      m.cyl(x, y + 0.25, z + 0.24, 0.20, 0.20, 0.06, 16, 5, wid);
    } else if (wObj.sense === 'LOCK') {
      m.box(x, y, z, 0.75, 0.9, 0.2, 5, wid);
      m.cyl(x, y, z + 0.14, 0.14, 0.14, 0.08, 14, 6, wid);
    } else if (wObj.sense === 'SHADOW') {
      m.cyl(x, y, z, 0.16, 0.24, 0.36, 14, 5, wid);
    } else if (wObj.sense === 'STEP') {
      m.box(x, 0.025, z, 1.5, 0.03, 1.5, 5, wid);
    }
  });

  // Ghost Silhouette unit mesh & Sight-Cone unit mesh
  const gBuilder = new MeshBuilder();
  gBuilder.ghost(8, 0);
  const cBuilder = new MeshBuilder();
  cBuilder.cone(0, 0, 0, 0, 1.0, 0.48, 8, 0);

  return {
    room: m.pack(),
    ghost: gBuilder.pack(),
    cone: cBuilder.pack(),
  };
}

// Build dynamic instanced arrays for current timeline t and scanned witnesses
function evaluateFX(c, t, scannedSet, hoverIdx, wallTime) {
  const holoGhost = []; // 12 floats/inst: posScale(4), colAlpha(4), yawKind(4)
  const holoCone = [];
  const fx = [];        // 8 floats/inst: posRad(4), colMode(4)

  c.witnesses.forEach((wObj, idx) => {
    const col = SENSE_COL[wObj.sense];
    const isScanned = scannedSet.has(wObj.id);
    const isHover = idx === hoverIdx;
    const [wx, wy, wz] = wObj.pos;

    // Beacon ring on witness floor/base so player can locate all evidence in dark room
    const beaconPulse = 0.34 + 0.08 * sin(wallTime * 3.0 + idx);
    fx.push(
      wx, max(0.05, wy - 0.15), wz, isHover ? 0.62 : (isScanned ? 0.44 : beaconPulse),
      isScanned ? col[0] : 0.4, isScanned ? col[1] : 0.82, isScanned ? col[2] : 0.96, 1.0
    );
    // Subtle floating orb above unscanned witnesses
    if (!isScanned) {
      fx.push(wx, wy + 0.35 + 0.08 * sin(wallTime * 2.5 + idx), wz, 0.16, col[0], col[1], col[2], 0.0);
    }

    if (!isScanned) return;

    const ev = wObj.events(t);

    // 1. Sight-Cone for VISUAL witnesses
    if (ev.cone) {
      const yaw = wObj.yaw || 0;
      const anom = ev.blankAnomaly ? 1 : 0;
      const cCol = anom ? [1.0, 0.22, 0.35] : col;
      holoCone.push(
        wx, wy, wz, 5.2,
        cCol[0], cCol[1], cCol[2], anom ? 0.48 : 0.24,
        yaw, 0, 0, 0
      );
    }

    // 2. Ghost Silhouette
    if (ev.ghostPos) {
      const [gx, gy, gz] = ev.ghostPos;
      holoGhost.push(
        gx, gy, gz, 1.0,
        col[0], col[1], col[2], 0.78,
        0, 0, 0, 0
      );
      if (ev.drag) {
        // Second dragged silhouette trailing slightly
        holoGhost.push(
          gx + 0.45, gy, gz + 0.25, 0.72,
          1.0, 0.35, 0.25, 0.58,
          1.2, 0, 0, 0
        );
      }
    }

    // 3. Expanding Sound / Lock Rings
    if (ev.ring && ev.ring > 0.01) {
      const rad = 0.4 + ev.ring * 1.3;
      fx.push(wx, max(0.06, wy - 0.1), wz, rad, col[0], col[1], col[2], 1.0);
      fx.push(wx, wy, wz, rad * 0.65, col[0], col[1], col[2], 1.0);
    }

    // 4. Thermal Heat Plume Orbs
    if (ev.heat && ev.heat > 0.02) {
      for (let k = 0; k < 3; k++) {
        const lift = ((wallTime * 0.9 + k * 0.33) % 1.0) * 0.7;
        fx.push(wx + sin(wallTime * 3 + k) * 0.08, wy + 0.12 + lift, wz, 0.22 * ev.heat, 1.0, 0.45, 0.14, 0.0);
      }
    }

    // 5. Shadow Eclipse Warning Orb
    if (ev.eclipse && ev.eclipse > 0.1) {
      fx.push(wx, wy + 0.35, wz, 0.55, 0.75, 0.35, 1.0, 0.0);
    }

    // 6. Lock / Anomaly Pulse
    if (ev.pulse && ev.pulse > 0.1) {
      fx.push(wx, wy, wz, 0.6 + 0.2 * sin(wallTime * 10), 1.0, 0.24, 0.38, 1.0);
    }

    // 7. Static step markers for Case 01 floorboards
    if (wObj.steps) {
      for (const [st, sx, sz] of wObj.steps) {
        if (t >= st && t - st < 4.5) {
          const fade = 1 - (t - st) / 4.5;
          fx.push(sx, 0.04, sz, 0.24 * fade + 0.08, col[0], col[1], col[2], 1.0);
        }
      }
    }
  });

  // Ambient dust motes in the room
  for (let i = 0; i < 24; i++) {
    const px = sin(i * 7.3 + wallTime * 0.14) * 5.2;
    const pz = cos(i * 4.9 + wallTime * 0.11) * 4.4;
    const py = 0.5 + ((i * 0.37 + wallTime * 0.05) % 3.2);
    fx.push(px, py, pz, 0.055, 0.55, 0.78, 0.95, 0.0);
  }

  return {
    holoGhost: new Float32Array(holoGhost),
    nGhost: holoGhost.length / 12,
    holoCone: new Float32Array(holoCone),
    nCone: holoCone.length / 12,
    fx: new Float32Array(fx),
    nFx: fx.length / 8,
  };
}
