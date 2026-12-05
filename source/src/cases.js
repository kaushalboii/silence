// ============================================================================
// 3 Handcrafted 3D Forensic Mysteries (03:13:30 -> 03:14:00, t = 0..30s)
// ============================================================================
// Sense types: VISUAL | STEP | THERMAL | SOUND | SHADOW | LOCK
const SENSE_COL = {
  VISUAL:  [0.32, 0.92, 1.00],
  STEP:    [1.00, 0.78, 0.25],
  THERMAL: [1.00, 0.42, 0.16],
  SOUND:   [0.45, 0.85, 1.00],
  SHADOW:  [0.72, 0.48, 1.00],
  LOCK:    [1.00, 0.28, 0.42],
};

function lerpPath(pts, t) {
  if (t <= pts[0][0]) return [pts[0][1], pts[0][2], false];
  const last = pts[pts.length - 1];
  if (t >= last[0]) return [last[1], last[2], false];
  for (let i = 0; i < pts.length - 1; i++) {
    const a = pts[i], b = pts[i + 1];
    if (t >= a[0] && t <= b[0]) {
      const k = (t - a[0]) / max(0.001, b[0] - a[0]);
      return [mix(a[1], b[1], k), mix(a[2], b[2], k), true];
    }
  }
  return [last[1], last[2], false];
}

const CASES = [
  {
    id: 1,
    title: 'CASE 01 // THE STUDY AT 03:14',
    brief: 'The Curator vanished from his locked study. Inspect every witness object and scrub 03:13:30–03:14:00 to catch the impossible alibi.',
    room: { w: 12, d: 10, h: 4.2, spawn: [0, 1.65, 3.6], yaw: 0 },
    props: [
      { kind: 'desk', pos: [0, 0, -0.4], size: [2.4, 0.78, 1.1], mat: 2 },
      { kind: 'rug', pos: [0, 0.015, -0.2], size: [5.4, 0.03, 4.2], mat: 3 },
      { kind: 'pillar', pos: [-5.6, 0, -4.6], size: [0.6, 4.2, 0.6], mat: 1 },
      { kind: 'pillar', pos: [5.6, 0, -4.6], size: [0.6, 4.2, 0.6], mat: 1 },
      { kind: 'shelf', pos: [4.9, 0, -1.2], size: [0.8, 2.7, 3.6], mat: 2 },
      { kind: 'cabinet', pos: [-5.1, 0, -1.6], size: [0.7, 2.3, 2.2], mat: 2 },
    ],
    witnesses: [
      {
        id: 'teacup', name: 'Porcelain Teacup', sense: 'THERMAL',
        pos: [0.45, 0.86, -0.35], radius: 0.65, pips: [4, 18],
        summary: 'Warm hands gripped the cup 03:13:33–36, then violent spill at 03:13:48.',
        events: (t) => ({
          heat: (t >= 3 && t <= 19) ? exp(-max(0, t - 18) * 0.4) : 0,
          pulse: abs(t - 18) < 0.7 ? 1 : 0,
          ring: t >= 18 && t < 21 ? (t - 18) * 0.8 : 0,
        }),
      },
      {
        id: 'clock', name: 'Grandfather Clock', sense: 'SOUND',
        pos: [2.6, 1.35, -4.45], radius: 1.0, pips: [14, 18],
        summary: 'Heard latch click at 03:13:44 and heavy struggle thud at 03:13:48.',
        events: (t) => ({
          ring: t >= 14 && t < 17 ? (t - 14) * 2.2 : (t >= 18 && t < 22 ? (t - 18) * 2.6 : 0),
        }),
      },
      {
        id: 'safe', name: 'Wall Safe', sense: 'LOCK',
        pos: [-1.8, 1.45, -4.75], radius: 0.9, pips: [11, 16],
        summary: 'Dial unlocked cleanly at 03:13:41; forced slammed shut at 03:13:46.',
        events: (t) => ({
          pulse: (abs(t - 11) < 0.8 || abs(t - 16) < 0.8) ? 1 : 0,
          ring: t >= 11 && t < 13 ? (t - 11) * 1.4 : (t >= 16 && t < 18 ? (t - 16) * 1.6 : 0),
        }),
      },
      {
        id: 'lamp', name: 'Brass Desk Lamp', sense: 'SHADOW',
        pos: [-0.65, 0.92, -0.55], radius: 0.75, pips: [13, 20],
        summary: 'Beam eclipsed on West side at 03:13:43 and again heavily at 03:13:50.',
        events: (t) => ({
          eclipse: (abs(t - 13) < 1.1 || abs(t - 20) < 1.5) ? 1 : 0,
          beamDir: -1.3,
        }),
      },
      {
        id: 'floor', name: 'West Oak Floorboards', sense: 'STEP',
        pos: [-2.8, 0.08, 0.4], radius: 1.15, pips: [8, 19, 21, 25],
        summary: 'Single walk to Safe (36–42s), then HEAVY DRAG straight past Mirror (49–55s).',
        steps: [
          [6, 0.0, 0.7], [8, -1.1, -1.6], [10, -1.8, -3.5], [13, -1.8, -3.5], [16, -0.4, -0.8],
          [19, -0.4, -0.4], [21, -2.5, -0.1], [23, -3.6, 0.2], [25, -4.4, -1.2],
        ],
        events: (t) => {
          const [x, z, moving] = lerpPath([[6,0,.7],[10,-1.8,-3.5],[16,-.4,-.8],[19,-.4,-.4],[21,-2.5,-.1],[25,-4.4,-1.2]], t);
          return { ghostPos: (t >= 6 && t <= 26) ? [x, 0, z] : null, drag: t >= 19 && t <= 25, moving };
        },
      },
      {
        id: 'mirror', name: 'Tall Silver Mirror', sense: 'VISUAL',
        pos: [-4.55, 1.35, 0.2], yaw: 1.57, radius: 1.05, pips: [18, 21],
        summary: 'Shows Curator at Desk (32–47s), shock at 48s — then BLANK EMPTY ROOM 49–60s!',
        events: (t) => ({
          cone: true,
          // Contradiction: Mirror shows empty after t=18.5 even though Floorboards drag straight in front of it at t=21!
          ghostPos: t <= 18.2 ? [-0.3, 0, -0.2] : null,
          blankAnomaly: t > 18.5 && t <= 25,
        }),
      },
    ],
    solution: {
      witnessId: 'mirror',
      time: 21,
      timeTol: 3,
      hypIdx: 1,
      hypotheses: [
        'The Curator unlocked the Wall Safe at 03:13:41 and climbed out the North chimney.',
        'At 03:13:50–51, a painted false screen covered the Silver Mirror while the intruder dragged the Curator past it into the West cabinet.',
        'The Porcelain Teacup never cooled down, proving the entire study memory is from yesterday.',
      ],
    },
  },
  {
    id: 2,
    title: 'CASE 02 // THE GLASS CONSERVATORY',
    brief: 'The Cipher Key vanished off the central marble plinth—yet zero footprints crossed the marble tile floor. Find how the thief lied.',
    room: { w: 13, d: 11, h: 5.0, spawn: [0, 1.65, 4.2], yaw: 0 },
    props: [
      { kind: 'plinth', pos: [0, 0, 0], size: [1.0, 1.15, 1.0], mat: 1 },
      { kind: 'rug', pos: [2.8, 0.015, 0], size: [4.2, 0.03, 6.2], mat: 4 },
      { kind: 'ladder', pos: [-4.9, 0, -0.2], size: [0.55, 4.6, 0.45], mat: 2 },
      { kind: 'rafter', pos: [0, 4.35, -0.1], size: [10.4, 0.25, 0.35], mat: 2 },
      { kind: 'basin', pos: [-1.4, 0, 2.3], size: [1.9, 0.42, 1.9], mat: 4 },
      { kind: 'pillar', pos: [5.9, 0, 0], size: [0.7, 5.0, 2.0], mat: 1 },
    ],
    witnesses: [
      {
        id: 'plinth', name: 'Cipher Plinth', sense: 'THERMAL',
        pos: [0, 1.25, 0], radius: 0.9, pips: [16],
        summary: 'Warm gloved contact lifted the Cipher Key at 03:13:46.',
        events: (t) => ({ heat: abs(t - 16) < 2.2 ? 1 : 0, ring: t >= 16 && t < 18.5 ? (t - 16) * 1.4 : 0 }),
      },
      {
        id: 'easttile', name: 'East Marble Tiles', sense: 'STEP',
        pos: [3.2, 0.08, 0.2], radius: 1.1, pips: [],
        summary: 'ZERO pressure detected across the entire 30-second window.',
        events: () => ({ ghostPos: null }),
      },
      {
        id: 'westpath', name: 'West Gravel & Ladder', sense: 'STEP',
        pos: [-4.2, 0.08, 0.4], radius: 1.1, pips: [5, 9, 22, 26],
        summary: 'Light boots approach West Ladder (34–39s), climb UP, and descend at 52–57s.',
        events: (t) => {
          let gp = null;
          if (t >= 4 && t <= 9) gp = lerpPath([[4, -5.0, 2.5], [9, -4.9, -0.2]], t);
          if (t >= 22 && t <= 27) gp = lerpPath([[22, -4.9, -0.2], [27, -5.0, 2.5]], t);
          return { ghostPos: gp ? [gp[0], 0, gp[1]] : null };
        },
      },
      {
        id: 'skylight', name: 'Skylight Prism', sense: 'SHADOW',
        pos: [0, 2.6, -0.1], radius: 1.25, pips: [11, 15, 19],
        summary: 'Overhead silhouette swung along ceiling rafters West -> Plinth (40–45s) & back (48–51s).',
        events: (t) => {
          let gp = null;
          if (t >= 10 && t <= 16) gp = lerpPath([[10, -4.6, -0.1], [16, 0, 0]], t);
          else if (t > 16 && t <= 21) gp = lerpPath([[16, 0, 0], [21, -4.6, -0.1]], t);
          return { ghostPos: gp ? [gp[0], 3.15, gp[1]] : null, eclipse: gp ? 1 : 0 };
        },
      },
      {
        id: 'belljar', name: 'Shattered Bell Jar', sense: 'SOUND',
        pos: [0.55, 1.15, -0.45], radius: 0.8, pips: [15],
        summary: 'Metallic grapple hook clinked ABOVE the plinth at 03:13:45.',
        events: (t) => ({ ring: t >= 15 && t < 18 ? (t - 15) * 1.9 : 0 }),
      },
      {
        id: 'fountain', name: 'Reflection Basin', sense: 'VISUAL',
        pos: [-1.4, 0.55, 2.3], yaw: 0.45, radius: 1.0, pips: [16],
        summary: 'Water reflected a figure suspended UPSIDE-DOWN directly over the Plinth at 03:13:46.',
        events: (t) => ({ cone: true, ghostPos: abs(t - 16) < 2.2 ? [0, 2.8, 0] : null }),
      },
      {
        id: 'eastdoor', name: 'East Corridor Lock', sense: 'LOCK',
        pos: [5.5, 1.45, 0], radius: 1.0, pips: [16],
        summary: 'Claims East Door opened & an intruder walked in at 03:13:46 (frames the East Guard)!',
        events: (t) => ({ pulse: abs(t - 16) < 1.2 ? 1 : 0, ring: t >= 16 && t < 19 ? (t - 16) * 2.2 : 0 }),
      },
    ],
    solution: {
      witnessId: 'eastdoor',
      time: 16,
      timeTol: 3,
      hypIdx: 0,
      hypotheses: [
        'The thief climbed the West Ladder and swung along the ceiling rafters to steal the Key, while remotely spoofing the East Door Lock at 03:13:46.',
        'The East Guard walked across the East Marble Tiles silently using zero-gravity boots.',
        'The Cipher Key dissolved inside the Reflection Basin at 03:13:40.',
      ],
    },
  },
  {
    id: 3,
    title: 'CASE 03 // THE SILENT VAULT',
    brief: 'Every lock log looks airtight—yet the physical footprints happen AFTER the Vault opens. Find what bent time itself.',
    room: { w: 12, d: 12, h: 4.5, spawn: [0, 1.65, 4.3], yaw: 0 },
    props: [
      { kind: 'vault', pos: [0, 0, -5.2], size: [2.8, 3.2, 0.9], mat: 1 },
      { kind: 'hearth', pos: [-5.1, 0, 0], size: [1.1, 2.4, 2.8], mat: 2 },
      { kind: 'desk', pos: [3.2, 0, -1.8], size: [1.6, 0.8, 1.0], mat: 2 },
      { kind: 'pillar', pos: [-3.4, 0, -2.5], size: [0.65, 4.5, 0.65], mat: 1 },
      { kind: 'pillar', pos: [3.4, 0, 2.2], size: [0.65, 4.5, 0.65], mat: 1 },
    ],
    witnesses: [
      {
        id: 'chrono', name: 'Master Chronometer', sense: 'SOUND',
        pos: [3.2, 1.15, -1.8], radius: 0.9, pips: [12],
        summary: 'Ticks steadily until 03:13:42 — then a rapid gear-ratchet rewinds 4 seconds backward!',
        events: (t) => ({ ring: t >= 11.5 && t < 15 ? (t - 11.5) * 2.4 : 0, pulse: abs(t - 12) < 1.2 ? 1 : 0 }),
      },
      {
        id: 'vaultdoor', name: 'Vault Seal Log', sense: 'LOCK',
        pos: [0, 1.6, -4.65], radius: 1.15, pips: [14],
        summary: 'Syncs to Chronometer: logs Vault UNLOCKED at 03:13:44 (4s BEFORE footsteps reach it!).',
        events: (t) => ({ pulse: abs(t - 14) < 1.0 ? 1 : 0, ring: t >= 14 && t < 17 ? (t - 14) * 2.1 : 0 }),
      },
      {
        id: 'hearth', name: 'Ember Hearth', sense: 'THERMAL',
        pos: [-4.4, 0.85, 0], radius: 1.0, pips: [7],
        summary: 'True physical burn spike as figure warms hands at 03:13:37 before crossing room.',
        events: (t) => ({ heat: abs(t - 7) < 2.2 ? 1 : 0 }),
      },
      {
        id: 'vaultfloor', name: 'Vault Approach Tiles', sense: 'STEP',
        pos: [0, 0.08, -2.2], radius: 1.2, pips: [9, 13, 18],
        summary: 'True physical footsteps reach the Vault Door ONLY at 03:13:48!',
        events: (t) => {
          const gp = (t >= 8 && t <= 22) ? lerpPath([[8, -4.0, 0], [12, 2.8, -1.5], [18, 0, -4.2], [22, 0, -4.2]], t) : null;
          return { ghostPos: gp ? [gp[0], 0, gp[1]] : null };
        },
      },
      {
        id: 'cornermirror', name: 'Brass Security Mirror', sense: 'VISUAL',
        pos: [-3.1, 1.5, -2.5], yaw: 2.35, radius: 1.0, pips: [12, 18],
        summary: 'Saw suspect tampering with Chronometer at 03:13:42, then reaching Vault at 03:13:48.',
        events: (t) => {
          const gp = (t >= 9 && t <= 19) ? lerpPath([[9, -3.0, -0.2], [12, 3.0, -1.7], [18, 0, -4.2]], t) : null;
          return { cone: true, ghostPos: gp ? [gp[0], 0, gp[1]] : null };
        },
      },
      {
        id: 'lamp2', name: 'Vault Sconce', sense: 'SHADOW',
        pos: [2.8, 2.0, -4.5], radius: 0.9, pips: [18],
        summary: 'Shadow fell across Vault threshold at true time 03:13:48.',
        events: (t) => ({ eclipse: abs(t - 18) < 1.3 ? 1 : 0 }),
      },
    ],
    solution: {
      witnessId: 'chrono',
      time: 12,
      timeTol: 3,
      hypIdx: 2,
      hypotheses: [
        'A second invisible accomplice waited inside the Vault since 03:13:00.',
        'The Brass Security Mirror delayed light reflection by 4 seconds.',
        'At 03:13:42, the culprit wound the Master Chronometer back 4 seconds so the Vault Seal Log recorded 03:13:44 instead of the true 03:13:48 opening.',
      ],
    },
  },
];
