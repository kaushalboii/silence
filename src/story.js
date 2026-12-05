// ============================================================================
// TIDEBOUND: THE SILENT RELIQUARY — Complete 8-Act Story, Journal & Endings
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
};

export const STORY_CHAPTERS = [
  { minStage: 0,  act: 'PROLOGUE', title: 'The Astrolabe Wreck',      summary: 'Your research vessel shattered in an unnatural squall. Only your spinning compass survived—pointing toward an ancient stone temple above the cliffs.' },
  { minStage: 1,  act: 'ACT I',    title: 'Hold Back the Dark',       summary: 'Kindle fire at the Ancient Stone Ring and ignite the Cliffside Signal Brazier before Shadow Crabs and Reef Lurkers emerge from the jungle.' },
  { minStage: 4,  act: 'ACT II',   title: 'A Second Voice',           summary: 'At dawn, fresh footprints lead to the East Waterfall Lagoon. Navigator Lyra survived the sister ship wreck and can read Tidekeeper runes.' },
  { minStage: 6,  act: 'ACT III',  title: 'The Castaway Sanctuary',   summary: 'Repair the Harbor Pier to gather Kael (Shipwright), Maren (Botanist), and Toma (Lookout), recover Astrolabe gear, and light the Great Harbor Beacon.' },
  { minStage: 9,  act: 'ACT IV',   title: 'False Rescue: Capt. Vane', summary: 'Instead of merchants, Captain Vane’s black-sailed galleon enters the cove. Defeat his raiders alongside your crew and claim The Black Gull.' },
  { minStage: 11, act: 'ACT V–VI', title: 'The Four Tide-Seals',      summary: 'Command The Black Gull across Ashen Crown, Greenveil, Shiverreach, and Drowned Expanse to reclaim the four shattered seals.' },
  { minStage: 12, act: 'ACT VII',  title: 'The Silent Reliquary',     summary: 'Beneath Oakhaven’s temple waits the Heart of the Tide. Restore the ancient balance, rule the currents, or shatter the Heart forever.' },
  { minStage: 13, act: 'ACT VIII', title: 'Infinite Archipelago',     summary: 'Beyond the final choice lies an uncharted endless sea of procedural islands, rival fleets, and hidden sanctuaries.' },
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
    title: 'ENDING I // RESTORE THE TIDE',
    art: STORY_ART.lyra,
    text: 'Rowan places all four Tide-Seals back into the Silent Reliquary. The Heart of the Tide stills, the cursed fog lifts across every reef, and your crew establishes a peaceful new sanctuary across the archipelago.',
  },
  {
    id: 'rule',
    title: 'ENDING II // RULE THE SEVEN SEAS',
    art: STORY_ART.heart,
    text: 'Rowan claims the Heart of the Tide for The Black Gull. Currents bend to your helm—making you the most feared pirate captain in history, though the deep murmurs beneath your keel.',
  },
  {
    id: 'silent',
    title: 'ENDING III // THE SILENT CHOICE',
    art: STORY_ART.drowned,
    text: 'Rowan shatters the Heart of the Tide itself. Its ancient power vanishes forever, parting the outer mist to reveal an uncharted passage beyond the known archipelago.',
  },
];

export function getActiveQuest(g) {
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
        'Lyra traces the cyan Tidekeeper glyphs: "Four Seals shattered by greed. The Silent Reliquary slumbers until the tides are mended." Merchant vessels avoid these reefs—repair the Harbor Pier so stranded sailors can find us.');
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
        g.buildStruct('hut', -3.5, 5.5);
        g.buildStruct('tower', 5.5, 9.0);
        g.recruitCompanion('kael', 'Kael', { x: -3, z: 6 });
        g.recruitCompanion('maren', 'Maren', { x: 2, z: 5 });
        g.recruitCompanion('toma', 'Toma', { x: 5.5, z: 9 });
        g.stage = 7;
        g.showCutscene('ACT III // THE SANCTUARY GROWS', STORY_ART.lyra,
          'Your repaired pier & rising smoke draw three survivors ashore: Kael the Shipwright, Maren the Botanist, and Toma the Lookout! Next, salvage Astrolabe copper coils from your shipwreck to power the Great Harbor Beacon.');
      },
    };
  }
  if (s === 7) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Recover Shipwreck Gear',
    hint: 'Visit the shattered wreck of The Astrolabe on the West shore and press [E]',
    target: g.world.wreckPos,
    interactLabel: '[E] Salvage Beacon Gear from The Astrolabe',
    interactRadius: 4.2,
    onInteract: () => {
      g.res.wood += 4; g.res.gold += 15;
      g.stage = 8;
      g.notify('Recovered Astrolabe Gear (+4 Wood, +15 Gold)! Ignite the Beacon at the Pier [E].');
    },
  };
  if (s === 8) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Ignite the Great Harbor Beacon',
    hint: 'Return to the Harbor Pier and press [E] to fire the Great Beacon',
    target: g.world.pierPos,
    interactLabel: '[E] Ignite Great Harbor Beacon',
    interactRadius: 4.2,
    onInteract: () => {
      g.buildStruct('beacon', g.world.pierPos.x, g.world.pierPos.z);
      g.stage = 9;
      g.spawnCaptainVaneRaid();
      g.showCutscene('ACT IV // BLACK SAILS ON THE HORIZON', STORY_ART.pirates,
        'Toma spots torn black canvas cutting through the mist—Captain Vane, scourge of the outer reefs! He answers your beacon not to rescue you, but to raid the sanctuary. Stand beside your crew and fight!');
    },
  };
  if (s === 9) return {
    act: 'ACT IV · FALSE RESCUE', title: 'Defeat Captain Vane & His Raiders',
    hint: `Fight the pirates with [Space] alongside your crew (${g.enemies.length} left)`,
    target: g.enemies[0] || g.world.pierPos,
  };
  if (s === 10) return {
    act: 'ACT V · HOIST YOUR OWN FLAG', title: 'Board The Black Gull',
    hint: 'Walk to the Pier and press [E] or [R] to take command of your captured Galleon',
    target: g.world.pierPos,
    interactLabel: '[E / R] Command The Black Gull',
    interactRadius: 4.5,
    onInteract: () => {
      g.openDialogue('rowan', 'Rowan', 'Captain of The Black Gull',
        'Vane clutched a glowing Tide-Seal shard with his last breath: "Fools... those seals weren\'t meant to lock away gold. They lock away the deep!" Our crew awaits your flag, Captain.',
        [
          { label: 'PATH A: Hoist the Golden Skull (Pirate Brotherhood & Fleet Raids)', fn: () => { g.pathChoice = 'pirate'; g.stage = 11; g.boardShip(); g.notify('Hoisted the Golden Skull! Hunt the 4 Pirate Lords across the sea!'); } },
          { label: 'PATH B: Sail for the Four Tide-Seals (Mend the Silent Reliquary)', fn: () => { g.pathChoice = 'reliquary'; g.stage = 11; g.boardShip(); g.notify('Set course for Ashen Crown to reclaim the Ember Seal!'); } },
        ]
      );
    },
  };
  if (s === 11 && g.seals < 4) {
    const reg = SEAL_REGIONS[g.seals];
    if (g.mode === 'sea') {
      return {
        act: `ACT VI · SEAL ${g.seals + 1} OF 4`,
        title: `Sail to ${reg.region} (${reg.seal})`,
        hint: g.enemyShips.length
          ? `Sink ${reg.boss}'s fleet with [Space] cannons, or press [R] to land at ${reg.region}`
          : `Steer [WASD] & press [R] to make landfall at ${reg.region}`,
        target: g.enemyShips[0] || { x: 0, z: 0 },
      };
    }
    return {
      act: `ACT VI · ${reg.region.toUpperCase()}`,
      title: `Defeat ${reg.boss} & Claim ${reg.seal}`,
      hint: g.enemies.length
        ? `Defeat ${reg.boss} (${g.enemies.length} foes left) using [Space]!`
        : `Go to the Sanctuary Altar and press [E] to claim the ${reg.seal}!`,
      target: g.enemies[0] || g.world.templePos,
      interactLabel: g.enemies.length ? null : `[E] Claim the ${reg.seal}`,
      interactRadius: 4.2,
      onInteract: () => {
        if (g.enemies.length) return;
        g.seals++;
        g.res.gold += 50;
        if (g.seals < 4) {
          const nxt = SEAL_REGIONS[g.seals];
          g.showCutscene(`${reg.seal.toUpperCase()} RECOVERED`, reg.art,
            `${reg.boss} falls! You secure the ${reg.seal}. Only ${4 - g.seals} Tide-Seal(s) remain. Board The Black Gull [R] and sail for ${nxt.region}!`);
          g.boardShip();
        } else {
          g.stage = 12;
          g.travelToIsland(0, 0);
          g.showCutscene('ACT VII // THE SILENT RELIQUARY', STORY_ART.reliquary,
            'All four Tide-Seals pulse in harmony. Returning to Oakhaven Sanctuary, ancient stone seals unbolt beneath the temple—revealing the Silent Reliquary itself.');
        }
      },
    };
  }
  if (s === 12) return {
    act: 'ACT VII · THE SILENT RELIQUARY', title: 'Approach the Heart of the Tide',
    hint: 'Climb to the Silent Reliquary Altar and press [E] to decide the fate of the seas',
    target: g.world.templePos,
    interactLabel: '[E] Touch the Heart of the Tide',
    interactRadius: 4.2,
    onInteract: () => g.openEndingChoice(),
  };
  return {
    act: `ACT VIII · ARCHIPELAGO ISLAND #${g.islandNum}`,
    title: g.mode === 'sea' ? 'Infinite Pirate Seas' : `Explore ${g.world.reg.name}`,
    hint: g.mode === 'sea'
      ? `Battle rival ships [Space] or press [R] to anchor at Island #${g.islandNum + 1}`
      : 'Build your sanctuary outpost [C] or press [R] to sail to an uncharted shore!',
    target: g.mode === 'sea' ? (g.enemyShips[0] || { x: 0, z: 0 }) : g.world.pierPos,
  };
}
