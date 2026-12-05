// ============================================================================
// UNIFIED CAMPAIGN CONFIG & GODOT <-> WEB ENGINE BRIDGE
// Central tunable constants matching both Tidebound (Level 1) & Last Light (.godot)
// ============================================================================
export const GAME_CONFIG = {
  title: 'TIDEBOUND: THE DROWNED WATCH',
  shortcuts: {
    view2D: '2', // Ctrl+2 (Win/Linux) | Cmd+2 (Mac)
    view3D: '3', // Ctrl+3 (Win/Linux) | Cmd+3 (Mac)
  },
  // Exact parameters mirrored from last-light-copy/scripts/beam_controller.gd & main.gd
  beacon: {
    lampHeight: 6.6,
    islandRadius: 4.4,
    baseReachAbove: 19.0,
    baseReachSide: 30.0,
    reachPerUpgradeAbove: 3.0,
    reachPerUpgradeSide: 4.0,
    baseWidthDeg: 20.0,
    touchpadWidthDeg: 28.0,
    widthPerUpgradeDeg: 2.5,
    baseBurnDps: 1.35,
    touchpadBurnDps: 1.85,
    dpsPerUpgrade: 0.35,
    maxOil: 100.0,
    oilDrainPerSec: 14.0,
    touchpadOilDrainPerSec: 10.0,
    oilRefillPerSec: 7.0,
    sputterRecoverOil: 25.0,
    panesCount: 5,
    swingDuration: 0.6,
    krakenMaxHp: 1000.0,
  },
  // Unified HUD button labels per level (keeping bottom-center bar 100% consistent)
  commonActions: {
    1: { e: 'Act',     spc: 'Attack',  c: 'Craft',  esc: 'Menu' },
    2: { e: 'Salvage', spc: 'Abyss',   c: 'Levels', esc: 'Menu' },
    3: { e: 'Salvage', spc: 'Abyss',   c: 'Levels', esc: 'Menu' },
  },
};
