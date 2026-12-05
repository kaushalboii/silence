// ============================================================================
// TIDEBOUND: THE DROWNED WATCH — Levels I, II & III Story, Quests & Chapters
// ============================================================================
export const STORY_ART = {
  prologue: './assets/story/prologue-wreck.png',
  shore:    './assets/story/first-shore.png',
  ruins:    './assets/story/waterfall-ruins.png',
  lyra:     './assets/story/sanctuary-arrival.png',
  pirates:  './assets/story/black-sails.png',
  cove:     './assets/story/pirate-cove.png',
  treasure: './assets/story/wreck-treasure.png',
  reliquary:'./assets/story/silent-reliquary.png',
  heart:    './assets/story/heart-of-tide.png',
  drowned:  './assets/story/drowned-expanse.png',
  beacon:   './assets/story/last-light.png',
};

export const LEVELS = [
  {
    id: 1,
    tag: 'LEVEL I',
    name: 'Oakhaven Sanctuary',
    desc: 'Awaken ashore, kindle fire, recruit Lyra, Kael, Maren & Toma, capture The Black Gull, and recover all four Tide-Seals.',
  },
  {
    id: 2,
    tag: 'LEVEL II',
    name: 'The Drowned Watch',
    desc: 'Hold Kael’s Sunfire Lighthouse against storm horrors, salvage Flotsam upgrades, and dive underwater [Space] for Abyssal Eels.',
  },
  {
    id: 3,
    tag: 'LEVEL III',
    name: 'The Reliquary Leviathan',
    desc: 'Sever all four towering Tentacles gripping the reef and sear the Leviathan Crown to ignite Dawn over the Reliquary!',
  },
];

export const STORY_CHAPTERS = [
  { minStage: 0,  act: 'LEVEL I · PROLOGUE',  title: 'The Astrolabe Wreck',     summary: 'Your research vessel shattered in an unnatural squall. Only your spinning compass survived—pointing toward an ancient stone temple above the cliffs.' },
  { minStage: 1,  act: 'LEVEL I · ACT I',     title: 'Hold Back the Dark',      summary: 'Kindle fire at the Ancient Stone Ring and ignite the Cliffside Signal Brazier before Shadow Crabs and Reef Lurkers emerge from the jungle.' },
  { minStage: 4,  act: 'LEVEL I · ACT II',    title: 'A Second Voice',          summary: 'At dawn, fresh footprints lead to the East Waterfall Lagoon. Navigator Lyra survived the sister ship wreck and can read Tidekeeper runes.' },
  { minStage: 6,  act: 'LEVEL I · ACT III',   title: 'The Castaway Sanctuary',  summary: 'Repair the Harbor Pier to gather Kael (Shipwright), Maren (Botanist), and Toma (Lookout), recover Astrolabe gear, and light the Great Harbor Beacon.' },
  { minStage: 9,  act: 'LEVEL I · ACT IV',    title: 'Captain Vane’s Raid',     summary: 'Captain Vane’s black-sailed galleon enters the cove. Defeat his raiders alongside your crew and claim The Black Gull.' },
  { minStage: 11, act: 'LEVEL I · ACTS V–VII',title: 'The Four Tide-Seals',     summary: 'Sail The Black Gull across Ashen Crown, Greenveil, Shiverreach, and Drowned Expanse to unlock the Heart of the Tide.' },
  { minStage: 13, act: 'LEVEL II',            title: 'The Drowned Watch',       summary: 'Sail north to Kael’s storm lighthouse! Hold off Watch I & II, burn drifting flotsam for Range/Width/Power upgrades, and swing underwater with [Space].' },
  { minStage: 14, act: 'LEVEL III',           title: 'The Reliquary Leviathan', summary: 'Sever the 4 colossal Tentacles surrounding the reef and sear the Leviathan Crown to bring the Reliquary Dawn!' },
];

export const SEAL_REGIONS = [
  { regionIdx: 1, seal: 'Ember Seal',   region: 'Ashen Crown',     boss: 'Admiral Rourke',   art: STORY_ART.pirates },
  { regionIdx: 2, seal: 'Verdant Seal', region: 'Greenveil',       boss: 'Captain Seris',    art: STORY_ART.ruins },
  { regionIdx: 3, seal: 'Frost Seal',   region: 'Shiverreach',     boss: 'The Pale Corsair', art: STORY_ART.cove },
  { regionIdx: 4, seal: 'Abyssal Seal', region: 'Drowned Expanse', boss: 'Captain Morvane',  art: STORY_ART.drowned },
];

export const ENDINGS = [
  {
    id: 'restore',
    title: 'ENDING I // RESTORE THE TIDE & ENTER LEVEL II',
    art: STORY_ART.beacon,
    text: 'Rowan seats all four Tide-Seals into the Silent Reliquary. The storm clears to reveal Kael’s distant distress flare across the northern shoal—opening Level II: The Drowned Watch!',
  },
  {
    id: 'rule',
    title: 'ENDING II // COMMAND THE SEAS & SAIL NORTH',
    art: STORY_ART.heart,
    text: 'Rowan binds the Heart of the Tide to The Black Gull—then steers straight toward the northern tempest of Level II: The Drowned Watch!',
  },
];

export function getActiveQuest(g) {
  if (g.activeLevel >= 2) {
    const dw = g.watch;
    if (dw.victory) {
      return {
        act: 'LEVEL III · SUNFIRE DAWN',
        title: 'Dawn Over the Reliquary!',
        hint: 'The Reliquary Leviathan is vanquished! Press [ESC] to replay any Level.',
        target: { x: 0, y: 0, z: 0 },
      };
    }
    if (dw.night === 3 || g.activeLevel === 3) {
      return {
        act: 'LEVEL III · LEVIATHAN AWAKENS',
        title: dw.finalPhase ? `Sear the Leviathan Crown (${Math.max(0, Math.round(dw.krakenHp))} HP)` : `Sever the 4 Tentacles (${4 - dw.severedCount} left)`,
        hint: 'Hold Left Mouse to ignite Sunfire Burn! Press [Space] to swing underwater.',
        target: { x: 0, y: 0, z: -12 },
      };
    }
    return {
      act: `LEVEL II · WATCH ${dw.night} OF 2`,
      title: `Guard the Sunfire Panes (${dw.panesLeft}/5)`,
      hint: 'Hold Left Mouse to burn threats & flotsam! Press [Space] for Underwater View.',
      target: dw.creatures[0] || { x: 0, y: 0, z: 0 },
    };
  }

  const s = g.stage;
  if (s === 0) return {
    act: 'PROLOGUE', title: 'Find Supplies on the Beach',
    hint: `Gather Driftwood (${g.res.wood}/3) & Berries (${g.res.food}/2) using [E]`,
    target: g.nearestNodePos(['wood', 'tree', 'berry']) || g.world.ringPos,
  };
  if (s === 1) return {
    act: 'ACT I · THE LONE SHORE', title: 'Hold Back the Dark',
    hint: 'Go to the Ancient Stone Ring and press [E] to build a Campfire',
    target: g.world.ringPos,
    interactLabel: '[E] Build Campfire (3 Wood)',
    interactRadius: 3.6,
    onInteract: () => {
      if (g.res.wood < 3) { g.notify('Need 3 Wood! Gather driftwood or chop trees first [E].'); return; }
      g.res.wood -= 3;
      g.buildStruct('fire', g.world.ringPos.x, g.world.ringPos.z);
      g.stage = 2;
      g.showCutscene('ACT I // CAMPFIRE KINDLED', STORY_ART.shore,
        'Warm flames push back the gathering dusk. Across the cliffs, ancient carved stairs lead to a forgotten sanctuary. Climb up and light the Cliffside Signal Brazier.');
    },
  };
  if (s === 2) return {
    act: 'ACT I · A SIGNAL IN THE RUINS', title: 'Light the Cliffside Brazier',
    hint: 'Climb the Sanctuary stairs and press [E] to ignite the Brazier',
    target: g.world.templePos,
    interactLabel: '[E] Light Cliffside Signal Brazier',
    interactRadius: 4.0,
    onInteract: () => {
      g.buildStruct('brazier', g.world.templePos.x, g.world.templePos.z);
      g.stage = 3;
      if (g.hours < 19.5 && g.hours > 5.5) { g.settings.liveClock = false; g.hours = 20.8; }
      g.spawnNightMonsters();
      g.notify('Night falls! Shadow Crabs & Reef Lurkers emerge — defend yourself with [Space]!');
    },
  };
  if (s === 3) return {
    act: 'ACT I · SOMETHING IN THE DARKNESS', title: 'Survive the Night Creatures',
    hint: `Defeat the creatures hunting the camp with [Space] (${g.enemies.length} left)`,
    target: g.enemies[0] || g.world.ringPos,
  };
  if (s === 4) return {
    act: 'ACT II · A SECOND VOICE', title: 'Follow Footprints to Waterfall',
    hint: 'Walk to the East Waterfall Lagoon and press [E] to speak with Lyra',
    target: g.world.lagoonPos,
    interactLabel: '[E] Speak to Stranger by Waterfall',
    interactRadius: 3.8,
    onInteract: () => {
      g.openDialogue('lyra', 'Lyra', 'Navigator · Sister Ship Survivor',
        '"Hold right there! My chart from The Astrolabe’s sister vessel brought me to this reef, then the storm took everything. Who are you—and why is that temple glowing?"',
        [
          { label: '"I\'m Rowan, cartographer of The Astrolabe. Let\'s survive together."', fn: () => { g.recruitCompanion('lyra', 'Lyra', g.world.lagoonPos); g.stage = 5; g.notify('Lyra joined your crew! Lead her to the Temple Sanctuary.'); } },
          { label: '"That glow matches my missing map. Help me translate those carvings."', fn: () => { g.recruitCompanion('lyra', 'Lyra', g.world.lagoonPos); g.stage = 5; g.notify('Lyra joined your crew! Head to the Temple Sanctuary.'); } },
        ]
      );
    },
  };
  if (s === 5) return {
    act: 'ACT II · THE FORGOTTEN LANGUAGE', title: 'Translate the Temple Inscription',
    hint: 'Go to the Temple Sanctuary with Lyra and press [E] to read the carvings',
    target: g.world.templePos,
    interactLabel: '[E] Let Lyra Translate Carvings',
    interactRadius: 4.0,
    onInteract: () => {
      g.stage = 6;
      g.showCutscene('ACT II // THE TIDEKEEPER INSCRIPTION', STORY_ART.ruins,
        'Lyra traces the cyan Tidekeeper glyphs: "Four Seals shattered by greed. Beyond this cove waits Kael’s Sunfire Beacon." Repair the Harbor Pier so stranded castaways can find us.');
    },
  };
  if (s === 6) {
    const needStone = g.res.stone < 2, needWood = g.res.wood < 4;
    return {
      act: 'ACT III · THE CASTAWAY SANCTUARY', title: 'Repair the Harbor Pier',
      hint: needStone
        ? `Follow Golden Beacon to mine Stone (${g.res.stone}/2) [E] (Wood ${g.res.wood}/4)`
        : needWood
        ? `Follow Golden Beacon to gather Wood (${g.res.wood}/4) [E] (Stone ${g.res.stone}/2)`
        : 'All materials ready! Follow the Beacon to the Harbor Pier and press [E]',
      target: needStone
        ? (g.nearestNodePos(['stone']) || g.world.pierPos)
        : needWood
        ? (g.nearestNodePos(['wood', 'tree']) || g.world.pierPos)
        : g.world.pierPos,
      interactLabel: (needStone || needWood) ? null : '[E] Repair Harbor Pier (4 Wood, 2 Stone)',
      interactRadius: 4.5,
      onInteract: () => {
        if (g.res.wood < 4 || g.res.stone < 2) { g.notify('Need 4 Wood and 2 Stone to repair the Pier!'); return; }
        g.res.wood -= 4; g.res.stone -= 2;
        g.buildStruct('hut', -4.2, 5.5);
        g.buildStruct('tower', 5.8, 9.0);
        g.recruitCompanion('kael', 'Kael', { x: -3.5, z: 8 });
        g.recruitCompanion('maren', 'Maren', { x: 2.5, z: 6 });
        g.recruitCompanion('toma', 'Toma', { x: 5, z: 10 });
        g.stage = 7;
        g.showCutscene('ACT III // THE SANCTUARY GROWS', STORY_ART.lyra,
          'Your repaired pier draws Kael (Shipwright), Maren (Botanist), and Toma (Lookout) ashore! Now recover the bronze Astrolabe Beacon Gear from the SW shipwreck.');
      },
    };
  }
  if (s === 7) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Recover Shipwreck Gear',
    hint: 'Visit the shattered wreck of The Astrolabe on the SW shore and press [E]',
    target: g.world.wreckPos,
    interactLabel: '[E] Salvage Lens from The Astrolabe',
    interactRadius: 4.2,
    onInteract: () => {
      g.res.wood += 4; g.res.gold += 15;
      g.stage = 8;
      g.notify('Recovered Astrolabe Lens (+4 Wood, +15 Gold)! Ignite the Great Beacon at the Pier [E].');
    },
  };
  if (s === 8) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Ignite the Great Harbor Beacon',
    hint: 'Return to the Harbor Pier and press [E] to fire the Great Beacon',
    target: g.world.pierPos,
    interactLabel: '[E] Ignite Great Harbor Beacon',
    interactRadius: 4.4,
    onInteract: () => {
      g.buildStruct('beacon', g.world.pierPos.x, g.world.pierPos.z);
      g.stage = 9;
      g.spawnCaptainVaneRaid();
      g.showCutscene('ACT IV // BLACK SAILS ON THE HORIZON', STORY_ART.pirates,
        'Toma spots black canvas tearing through the dusk—Captain Vane! Defend the Sanctuary alongside Lyra, Kael, Maren, and Toma and seize his galleon!');
    },
  };
  if (s === 9) return {
    act: 'ACT IV · FALSE RESCUE', title: 'Defeat Captain Vane & His Raiders',
    hint: `Defeat Vane’s boarding crew (${g.enemies.length} left) with [Space]`,
    target: g.enemies[0] || g.world.pierPos,
  };
  if (s === 10) return {
    act: 'ACT V · HOIST YOUR OWN FLAG', title: 'Choose Your Voyage Path',
    hint: 'Speak with Lyra by the Pier [E] or press [R] to board The Black Gull!',
    target: g.world.pierPos,
    interactLabel: '[E] Address Crew & Choose Path',
    interactRadius: 4.6,
    onInteract: () => {
      g.openDialogue('lyra', 'Lyra & The Crew', 'Ready Aboard The Black Gull',
        '"Vane is defeated and The Black Gull is ours! Will we sail as the Golden Skull Brotherhood, or hunt down the four shattered Tide-Seals and confront the Abyss beyond?"',
        [
          { label: 'Sail for the Four Tide-Seals & Level II Watch (Story)', fn: () => { g.pathChoice = 'hero'; g.stage = 11; g.notify('The Black Gull awaits! Press [R] by the Pier to set sail.'); } },
          { label: 'Hoist the Golden Skull Banner (Pirate Legend)', fn: () => { g.pathChoice = 'pirate'; g.stage = 11; g.res.gold += 35; g.notify('Hoisted the Golden Skull (+35 Gold)! Press [R] to sail.'); } },
        ]
      );
    },
  };
  if (s === 11) {
    const nextSeal = SEAL_REGIONS[g.seals] || SEAL_REGIONS[3];
    if (g.mode === 'sea') return {
      act: `ACT VI · ${nextSeal.region.toUpperCase()}`, title: `Claim the ${nextSeal.seal}`,
      hint: `Sink ${nextSeal.boss} with [Space] cannons, then sail near the island & press [R] to land!`,
      target: g.enemyShips[0] || { x: 0, z: 0 },
    };
    return {
      act: `ACT VI · SEAL ${g.seals}/4`, title: `Hunt ${nextSeal.boss}`,
      hint: g.enemyShips.length > 0 ? 'Board The Black Gull [R] at shore to battle at sea!' : 'Press [R] by the shore to sail toward the next island!',
      target: g.world.pierPos,
    };
  }
  if (s === 12) return {
    act: 'ACT VII · THE SILENT RELIQUARY', title: 'Unlock the Heart of the Tide',
    hint: 'Return to Oakhaven’s Temple and press [E] to seal the Reliquary & unlock Level II',
    target: g.world.templePos,
    interactLabel: '[E] Unlock Heart of the Tide',
    interactRadius: 4.5,
    onInteract: () => g.openEndingChoice(),
  };
  return {
    act: 'ACT VIII · INFINITE ARCHIPELAGO', title: 'Command the Seas or Advance to Level II',
    hint: 'Explore procedural islands [R] or open Menu [ESC] to launch Level II: The Drowned Watch!',
    target: g.enemyShips[0] || g.world.pierPos,
  };
}
