// ============================================================================
// TIDEBOUND: THE SILENT RELIQUARY — Complete 8-Act Story, Quests & Endings
// ============================================================================
export const STORY_ART = {
  prologue: './assets/story/prologue-wreck.jpg',
  shore:    './assets/story/first-shore.jpg',
  ruins:    './assets/story/waterfall-ruins.jpg',
  lyra:     './assets/story/sanctuary-arrival.jpg',
  pirates:  './assets/story/black-sails.jpg',
  cove:     './assets/story/pirate-cove.jpg',
  treasure: './assets/story/wreck-treasure.jpg',
  reliquary:'./assets/story/silent-reliquary.jpg',
  heart:    './assets/story/heart-of-tide.jpg',
  drowned:  './assets/story/drowned-expanse.jpg',
};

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
    interactRadius: 3.4,
    onInteract: () => {
      if (g.res.wood < 3) { g.notify('Need 3 Wood! Gather driftwood or trees first [E].'); return; }
      g.res.wood -= 3;
      g.buildStruct('fire', g.world.ringPos.x, g.world.ringPos.z);
      g.stage = 2;
      g.showCutscene('ACT I // CAMPFIRE KINDLED', STORY_ART.shore,
        'Warm flames push back the dusk. Across the cliffs, mossy stairs lead up to an ancient stone sanctuary. Climb up and light the Signal Brazier.');
    },
  };
  if (s === 2) return {
    act: 'ACT I · A SIGNAL IN THE RUINS', title: 'Light the Cliffside Brazier',
    hint: 'Climb the Sanctuary stairs and press [E] to ignite the Brazier',
    target: g.world.templePos,
    interactLabel: '[E] Light Cliffside Signal Brazier',
    interactRadius: 3.8,
    onInteract: () => {
      g.buildStruct('brazier', g.world.templePos.x, g.world.templePos.z);
      g.stage = 3;
      if (g.hours < 19.5 && g.hours > 5.5) { g.liveClock = false; g.hours = 20.8; }
      g.spawnNightMonsters();
      g.notify('Night falls! Shadow Crabs & Reef Lurkers emerge — defend yourself with [Space]!');
    },
  };
  if (s === 3) return {
    act: 'ACT I · SOMETHING IN THE DARKNESS', title: 'Survive the Night Creatures',
    hint: `Defeat the creatures attacking camp with [Space] (${g.enemies.length} remaining)`,
    target: g.enemies[0] || g.world.ringPos,
  };
  if (s === 4) return {
    act: 'ACT II · A SECOND VOICE', title: 'Follow Footprints to Waterfall',
    hint: 'Walk to the East Waterfall Lagoon and press [E] to speak with Lyra',
    target: g.world.lagoonPos,
    interactLabel: '[E] Speak to Stranger by Waterfall',
    interactRadius: 3.6,
    onInteract: () => {
      g.openDialogue('lyra', 'Lyra', 'Navigator · Survivor',
        '"Wait—stay back! Who are you, and what happened to your ship?"',
        [
          { label: '"I\'m Rowan from The Astrolabe. We should help each other survive."', fn: () => { g.recruitCompanion('lyra', 'Lyra', g.world.lagoonPos); g.stage = 5; g.notify('Lyra joined your crew! Return to the Temple Sanctuary together.'); } },
          { label: '"I\'m no enemy. Let\'s inspect those glowing ruins together."', fn: () => { g.recruitCompanion('lyra', 'Lyra', g.world.lagoonPos); g.stage = 5; g.notify('Lyra joined your crew! Head to the Temple Sanctuary.'); } },
        ]
      );
    },
  };
  if (s === 5) return {
    act: 'ACT II · THE FORGOTTEN LANGUAGE', title: 'Translate the Temple Inscription',
    hint: 'Go to the Temple Sanctuary with Lyra and press [E] to read the carvings',
    target: g.world.templePos,
    interactLabel: '[E] Let Lyra Translate Carvings',
    interactRadius: 3.8,
    onInteract: () => {
      g.stage = 6;
      g.showCutscene('ACT II // THE TIDEKEEPER INSCRIPTION', STORY_ART.ruins,
        'Lyra traces the glowing glyphs: "The four Tide-Seals are broken. The sea remembers. The Silent Reliquary waits." Passing ships avoid this reef—we must repair the Harbor Pier and recruit survivors to light the Great Harbor Beacon.');
    },
  };
  if (s === 6) return {
    act: 'ACT III · THE CASTAWAY SANCTUARY', title: 'Repair the Harbor Pier',
    hint: `Gather Wood (${g.res.wood}/4) & Stone (${g.res.stone}/2), then press [E] at the Stone Pier`,
    target: g.world.pierPos,
    interactLabel: '[E] Repair Harbor Pier (4 Wood, 2 Stone)',
    interactRadius: 4.0,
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
        'Your smoke signal drew Kael (Shipwright), Maren (Botanist), and Toma (Lookout) to shore! Together you built Timber Huts and a Watchtower. Now recover the Shipwreck Gear from The Astrolabe to power the Great Harbor Beacon.');
    },
  };
  if (s === 7) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Recover Shipwreck Gear',
    hint: 'Visit the shattered wreck of The Astrolabe on the West shore and press [E]',
    target: g.world.wreckPos,
    interactLabel: '[E] Salvage Beacon Gear from The Astrolabe',
    interactRadius: 4.0,
    onInteract: () => {
      g.res.wood += 4; g.res.gold += 15;
      g.stage = 8;
      g.notify('Recovered Astrolabe Gear! Now ignite the Great Harbor Beacon at the Pier [E].');
    },
  };
  if (s === 8) return {
    act: 'ACT III · THE GREAT HARBOR BEACON', title: 'Ignite the Great Harbor Beacon',
    hint: 'Return to the Harbor Pier and press [E] to fire the Great Beacon',
    target: g.world.pierPos,
    interactLabel: '[E] Ignite Great Harbor Beacon',
    interactRadius: 4.0,
    onInteract: () => {
      g.buildStruct('beacon', g.world.pierPos.x, g.world.pierPos.z);
      g.stage = 9;
      g.spawnCaptainVaneRaid();
      g.showCutscene('ACT IV // BLACK SAILS ON THE HORIZON', STORY_ART.pirates,
        'Toma blows the warning horn! A massive black-sailed galleon enters the cove—Captain Vane, the Salt Baron! Fight alongside Lyra, Kael, Maren, and Toma to defeat Vane and seize his ship!');
    },
  };
  if (s === 9) return {
    act: 'ACT IV · FALSE RESCUE', title: 'Defeat Captain Vane & His Raiders',
    hint: `Fight the pirates with [Space] alongside your crew (${g.enemies.length} remaining)`,
    target: g.enemies[0] || g.world.pierPos,
  };
  if (s === 10) return {
    act: 'ACT V · HOIST YOUR OWN FLAG', title: 'Board The Black Gull',
    hint: 'Walk to the Pier and press [R] or [E] to take command of your captured Galleon',
    target: g.world.pierPos,
    interactLabel: '[E / R] Command The Black Gull',
    interactRadius: 4.5,
    onInteract: () => {
      g.openDialogue('rowan', 'Rowan', 'Captain of The Black Gull',
        'Vane carried one Tide-Seal fragment and warned: "They\'re the only things keeping the deep asleep." What flag shall we hoist?',
        [
          { label: 'PATH A: Hoist the Golden Skull (Pirate Freedom & Fleet Raids)', fn: () => { g.pathChoice = 'pirate'; g.stage = 11; g.boardShip(); g.notify('Hoisted the Golden Skull! Hunt the 4 Pirate Captains & rule the sea!'); } },
          { label: 'PATH B: Hunt the Four Tide-Seals (Restore the Silent Reliquary)', fn: () => { g.pathChoice = 'reliquary'; g.stage = 11; g.boardShip(); g.notify('Set course for Ashen Crown to reclaim the first Tide-Seal!'); } },
        ]
      );
    },
  };
  if (s === 11) {
    if (g.seals < 4) {
      const reg = SEAL_REGIONS[g.seals];
      if (g.mode === 'sea') {
        return {
          act: `ACT VI · SEAL ${g.seals + 1} OF 4`,
          title: `Sail to ${reg.region} (${reg.seal})`,
          hint: g.enemyShips.length
            ? `Sink ${reg.boss}'s fleet with [Space] cannons, or press [R] near the island to land!`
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
              `${reg.boss} has fallen! Only ${4 - g.seals} Tide-Seal(s) remain. Board The Black Gull [R] and sail toward ${nxt.region}!`);
            g.boardShip();
          } else {
            g.stage = 12;
            g.travelToIsland(0, 0); // Return to central Silent Reliquary!
            g.showCutscene('ACT VII // THE SILENT RELIQUARY', STORY_ART.reliquary,
              'All four Tide-Seals resonate together. Returning to Oakhaven Sanctuary, the true Silent Reliquary opens beneath the temple. Step inside and make your final choice.');
          }
        },
      };
    }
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
    act: `ACT VIII · INFINITE ARCHIPELAGO (ISLAND #${g.islandNum})`,
    title: g.mode === 'sea' ? 'Pirate Open Seas' : `Explore ${g.world.reg.name}`,
    hint: g.mode === 'sea'
      ? `Fight rival captains [Space] or press [R] to land on Island #${g.islandNum + 1}`
      : 'Gather treasure, build your pirate outpost [C], or press [R] to sail to a new island!',
    target: g.mode === 'sea' ? (g.enemyShips[0] || { x: 0, z: 0 }) : g.world.pierPos,
  };
}
