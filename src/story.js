// ============================================================================
// TIDEBOUND: THE DROWNED WATCH — Story Chapters, Tide-Seals & Map 2 Lore
// ============================================================================
export const STORY_ART = {
  prologue:  './assets/story/prologue-wreck.png',
  shore:     './assets/story/first-shore.png',
  ruins:     './assets/story/waterfall-ruins.png',
  lyra:      './assets/story/sanctuary-arrival.png',
  pirates:   './assets/story/black-sails.png',
  cove:      './assets/story/pirate-cove.png',
  treasure:  './assets/story/wreck-treasure.png',
  reliquary: './assets/story/silent-reliquary.png',
  heart:     './assets/story/heart-of-tide.png',
  drowned:   './assets/story/drowned-expanse.png',
  beacon:    './assets/story/last-light.png',
};

export const STORY_CHAPTERS = [
  { minStage: 0,  act: 'PROLOGUE',  title: 'The Astrolabe Wreck',         summary: 'Your research vessel shattered in an unnatural squall. Only your spinning compass survived—pointing toward an ancient Sanctuary across the emerald island.' },
  { minStage: 1,  act: 'ACT I',     title: 'Hold Back the Dark',          summary: 'Kindle fire at the Ancient Stone Ring and light the Cliffside Signal Brazier before Shadow Crabs and Reef Lurkers emerge after dusk.' },
  { minStage: 4,  act: 'ACT II',    title: 'A Second Voice',              summary: 'Fresh footprints lead to the East Waterfall Lagoon. Navigator Lyra survived the sister wreck and translates the Tidekeeper runes.' },
  { minStage: 6,  act: 'ACT III',   title: 'The Castaway Sanctuary',      summary: 'Repair the Harbor Pier to unite Kael (Shipwright), Maren (Botanist), and Toma (Lookout), recover Astrolabe gear, and fire the Great Harbor Beacon.' },
  { minStage: 9,  act: 'ACT IV',    title: 'Captain Vane’s Raid',         summary: 'Captain Vane’s black galleon enters the cove. Defeat his raiders with your crew and seize The Black Gull!' },
  { minStage: 11, act: 'ACT V–VI',  title: 'The Four Tide-Seals',         summary: 'Sail The Black Gull across Ashen Crown, Greenveil, Shiverreach, and Drowned Expanse to reclaim the four shattered seals.' },
  { minStage: 12, act: 'ACT VII',   title: 'The Silent Reliquary',        summary: 'Unlock the Heart of the Tide at Oakhaven’s Sanctuary and chart the northern passage to the Sunfire Lighthouse Crag.' },
  { minStage: 13, act: 'MAP 2',     title: 'The Drowned Watch',           summary: 'Hold the Sunfire Beacon through three stormy watches! Sweep the beam to banish Reef Drifters, Abyssal Eels underwater [Space], and the Reliquary Leviathan.' },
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
    title: 'ENDING I // RESTORE THE TIDE & GUARD THE SUNFIRE BEACON',
    art: STORY_ART.beacon,
    text: 'Rowan seats the four Tide-Seals inside the Silent Reliquary. Calm waters reveal Kael’s distant flare across the northern shoal—Map 2: The Drowned Watch!',
  },
  {
    id: 'rule',
    title: 'ENDING II // COMMAND THE SEAS & FACE THE LEVIATHAN',
    art: STORY_ART.heart,
    text: 'Rowan binds the Heart of the Tide to The Black Gull—then steers straight into the northern tempest to challenge the Reliquary Leviathan itself!',
  },
];

export function getActiveQuest(g) {
  if (g.activeMap === 2) {
    const dw = g.watch;
    if (dw.victory) {
      return {
        act: 'MAP 2 · SUNFIRE DAWN',
        title: 'The Reliquary Dawn Breaks!',
        hint: 'You banished the Leviathan and held Kael’s Beacon! Return to Map 1 [M] or restart the Watch.',
        target: { x: 0, z: 0 },
      };
    }
    if (dw.night === 3) {
      return {
        act: 'MAP 2 · WATCH III // LEVIATHAN OF THE SEAL',
        title: dw.finalPhase
          ? `Sear the Leviathan Crown (${Math.max(0, Math.round(dw.krakenHp))} HP)`
          : `Sever the 4 Tentacles (${4 - dw.severedCount} left)`,
        hint: 'Hold Left Mouse to ignite Sunfire Burn! Press [Space] to swing down for underwater attacks & Eels.',
        target: { x: 0, z: -12 },
      };
    }
    return {
      act: `MAP 2 · WATCH ${dw.night} OF 3`,
      title: `Guard the Sunfire Panes (${dw.panesLeft}/5 Intact)`,
      hint: 'Hold Left Mouse to burn threats & salvaged crates! Press [Space] to dive into the Underwater Trench View.',
      target: dw.creatures[0] ? { x: dw.creatures[0].x, z: dw.creatures[0].z } : { x: 0, z: 0 },
    };
  }

  const s = g.stage;
  if (s === 0) return {
    act: 'PROLOGUE', title: 'Find Supplies on the Beach',
    hint: `Gather Wood (${g.res.wood}/3) & Berries (${g.res.food}/2) using [E]`,
    target: g.nearestNodePos(['wood', 'tree', 'berry']) || g.world.ringPos,
  };
  if (s === 1) return {
    act: 'ACT I · THE LONE SHORE', title: 'Hold Back the Dark',
    hint: 'Go to the Ancient Stone Ring and press [E] to kindle a Campfire',
    target: g.world.ringPos,
    interactLabel: '[E] Build Campfire (3 Wood)',
    interactRadius: 36,
    onInteract: () => {
      if (g.res.wood < 3) { g.notify('Need 3 Wood! Chop trees or gather driftwood first [E].'); return; }
      g.res.wood -= 3;
      g.buildStruct('fire', g.world.ringPos.x, g.world.ringPos.z);
      g.stage = 2;
      g.showCutscene('ACT I // CAMPFIRE KINDLED', STORY_ART.shore,
        'Warm flames push back the gathering dusk. Across the northern clearing, carved stone stairs lead to a forgotten sanctuary. Climb up and light the Signal Brazier.');
    },
  };
  if (s === 2) return {
    act: 'ACT I · A SIGNAL IN THE RUINS', title: 'Light the Sanctuary Brazier',
    hint: 'Walk up the carved Sanctuary steps and press [E] to ignite the Brazier',
    target: g.world.templePos,
    interactLabel: '[E] Light Signal Brazier',
    interactRadius: 42,
    onInteract: () => {
      g.buildStruct('brazier', g.world.templePos.x, g.world.templePos.z);
      g.stage = 3;
      if (g.hours < 19.5 && g.hours > 5.5) { g.settings.liveClock = false; g.hours = 20.8; }
      g.spawnNightMonsters();
      g.notify('Night falls! Shadow Crabs & Reef Lurkers emerge — fight with [Space]!');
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
    interactLabel: '[E] Speak to Lyra by Waterfall',
    interactRadius: 40,
    onInteract: () => {
      g.openDialogue('lyra', 'Lyra', 'Navigator · Sister Ship Survivor',
        '"Hold right there! My chart from The Astrolabe’s sister vessel brought me here before the storm hit. Those Tidekeeper ruins are glowing—what are you doing on this island?"',
        [
          { label: '"I\'m Rowan, cartographer of The Astrolabe. Let\'s survive together."', fn: () => { g.recruitCompanion('lyra', 'Lyra', g.world.lagoonPos); g.stage = 5; g.notify('Lyra joined your crew! Walk to the Temple Sanctuary.'); } },
          { label: '"That glow matches my missing map. Help me translate those runes."', fn: () => { g.recruitCompanion('lyra', 'Lyra', g.world.lagoonPos); g.stage = 5; g.notify('Lyra joined your crew! Head to the Temple Sanctuary.'); } },
        ]
      );
    },
  };
  if (s === 5) return {
    act: 'ACT II · THE FORGOTTEN LANGUAGE', title: 'Translate the Temple Inscription',
    hint: 'Go to the Temple Sanctuary with Lyra and press [E] to read the runes',
    target: g.world.templePos,
    interactLabel: '[E] Let Lyra Translate Carvings',
    interactRadius: 42,
    onInteract: () => {
      g.stage = 6;
      g.showCutscene('ACT II // THE TIDEKEEPER INSCRIPTION', STORY_ART.ruins,
        'Lyra traces the glowing cyan glyphs: "Four Seals shattered by greed. Beyond this cove waits the Sunfire Beacon of The Drowned Watch." Repair the Harbor Pier so passing castaways can reach us.');
    },
  };
  if (s === 6) {
    const needStone = g.res.stone < 2, needWood = g.res.wood < 4;
    return {
      act: 'ACT III · THE CASTAWAY SANCTUARY', title: 'Repair the Harbor Pier',
      hint: needStone
        ? `Follow Golden Star to mine Stone (${g.res.stone}/2) [E] (Wood ${g.res.wood}/4)`
        : needWood
        ? `Follow Golden Star to gather Wood (${g.res.wood}/4) [E] (Stone ${g.res.stone}/2)`
        : 'Materials ready! Walk to the SE Harbor Pier and press [E]',
      target: needStone
        ? (g.nearestNodePos(['stone']) || g.world.pierPos)
        : needWood
        ? (g.nearestNodePos(['wood', 'tree']) || g.world.pierPos)
        : g.world.pierPos,
      interactLabel: (needStone || needWood) ? null : '[E] Repair Harbor Pier (4 Wood, 2 Stone)',
      interactRadius: 46,
      onInteract: () => {
        if (g.res.wood < 4 || g.res.stone < 2) { g.notify('Need 4 Wood and 2 Stone to repair the Pier!'); return; }
        g.res.wood -= 4; g.res.stone -= 2;
        g.buildStruct('hut', -42, 48);
        g.buildStruct('tower', 52, 62);
        g.recruitCompanion('kael', 'Kael', { x: -34, z: 54 });
        g.recruitCompanion('maren', 'Maren', { x: 24, z: 50 });
        g.recruitCompanion('toma', 'Toma', { x: 48, z: 68 });
        g.stage = 7;
        g.showCutscene('ACT III // THE SANCTUARY GROWS', STORY_ART.lyra,
          'Your repaired pier draws Kael (Shipwright), Maren (Botanist), and Toma (Lookout) ashore! Now salvage the bronze beacon lens from The Astrolabe shipwreck on the SW beach.');
      },
    };
  }
  if (s === 7) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Recover Shipwreck Gear',
    hint: 'Visit the shattered wreck of The Astrolabe on the SW beach and press [E]',
    target: g.world.wreckPos,
    interactLabel: '[E] Salvage Lens from The Astrolabe',
    interactRadius: 44,
    onInteract: () => {
      g.res.wood += 4; g.res.gold += 15;
      g.stage = 8;
      g.notify('Recovered Astrolabe Lens (+4 Wood, +15 Gold)! Ignite the Beacon at the Pier [E].');
    },
  };
  if (s === 8) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Ignite the Great Harbor Beacon',
    hint: 'Return to the Harbor Pier and press [E] to fire the Great Beacon',
    target: g.world.pierPos,
    interactLabel: '[E] Ignite Great Harbor Beacon',
    interactRadius: 46,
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
    interactRadius: 48,
    onInteract: () => {
      g.openDialogue('lyra', 'Lyra & The Crew', 'Ready Aboard The Black Gull',
        '"Vane is defeated and The Black Gull is ours! Will we sail as the Golden Skull Brotherhood, or hunt down the four shattered Tide-Seals and confront the Abyss beyond?"',
        [
          { label: 'Sail for the Four Tide-Seals & Sunfire Watch (Story)', fn: () => { g.pathChoice = 'hero'; g.stage = 11; g.notify('The Black Gull awaits! Press [R] by the Pier to set sail.'); } },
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
    hint: 'Return to Oakhaven’s Sanctuary and press [E] to seal the Reliquary',
    target: g.world.templePos,
    interactLabel: '[E] Unlock Heart of the Tide',
    interactRadius: 46,
    onInteract: () => g.openEndingChoice(),
  };
  return {
    act: 'ACT VIII · INFINITE ARCHIPELAGO', title: 'Command the Seas or Sail to Map 2',
    hint: 'Explore new islands [R] or open World Maps [M] to defend The Drowned Watch!',
    target: g.enemyShips[0] || g.world.pierPos,
  };
}
