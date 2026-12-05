// ============================================================================
// Multi-Chapter Story Arc & Infinite Procedural Pirate Archipelago Encounters
// ============================================================================
const CHAPTERS = [
  {
    id: 0,
    title: 'CHAPTER I // THE LONE SHORE',
    text: 'Rowan washes ashore alone. Gather driftwood [E] and build a Campfire [B] before night falls.',
    goal: (g) => g.hasStruct('fire'),
    onComplete: (g) => {
      g.log('Day ' + g.day + ': Lit the first campfire against the dark tide.');
      g.spawnCastaway('girl', 'Lyra', 13, 10);
      if (sfx) sfx.chime();
    },
  },
  {
    id: 1,
    title: 'CHAPTER II // A SECOND VOICE',
    text: 'Through the surf drifts Lyra—another survivor! Walk near her or build a Signal Pyre [B] to seek help.',
    choices: [
      { label: 'Share rations & welcome Lyra (+Crew)', fn: (g) => { g.food = min(100, g.food + 15); g.girlJoined = true; g.log('Lyra joined camp: "We build a signal pyre, then find a way off this rock."'); } },
    ],
    goal: (g) => g.girlJoined && g.hasStruct('pyre'),
    onComplete: (g) => {
      g.log('The Signal Pyre blazes across the waves. More castaways spot your smoke!');
      g.spawnCastaway('crew', 'Kael', -12, 9);
      g.spawnCastaway('crew', 'Maren', 10, -12);
      if (sfx) sfx.chime();
    },
  },
  {
    id: 2,
    title: 'CHAPTER III // SEEKING HELP',
    text: 'Kael & Maren reached your shore! Build a Shelter Hut & Watchtower [B] so passing vessels spot your SOS.',
    goal: (g) => g.hasStruct('hut') && g.hasStruct('tower'),
    onComplete: (g) => {
      g.log('Sails on the horizon! Not rescuers—Captain Vane’s Black-Sail Pirates spotted your tower!');
      g.spawnCastaway('crew', 'Toma', -6, -11);
      g.spawnPirateRaid(3, true);
      if (sfx) sfx.warn();
    },
  },
  {
    id: 3,
    title: 'CHAPTER IV // PIRATE RAID!',
    text: 'Pirates stormed the beach! Fight off Captain Vane & his raiders [Space] alongside your crew to seize their galleon!',
    goal: (g) => g.piratesDefeated >= 3 && g.enemies.length === 0,
    onComplete: (g) => {
      g.captureShip();
      g.log('Captain Vane defeated! Rowan, Lyra & the crew captured the Black-Sail Galleon!');
      if (sfx) sfx.chime();
    },
  },
  {
    id: 4,
    title: 'CHAPTER V // HOIST THE BLACK FLAG',
    text: 'You are pirates now. Board your captured ship [R] to sail open waters, raid rival pirates, and explore endless islands!',
    goal: (g) => g.mode === 'sea' && g.shipsSunk >= 1,
    onComplete: (g) => {
      g.log('First rival pirate vessel plundered! The endless archipelago opens before your fleet.');
      if (sfx) sfx.chime();
    },
  },
];

const SEA_STORIES = [
  {
    title: 'RIVAL CORSAIR FLEET',
    text: 'A crimson-flag frigate crosses your bow. Broadside them with cannons [Space] or hail for a dark bargain!',
    choices: [
      { label: 'Broadside Attack! (+Rival Ship)', fn: (g) => { g.spawnEnemyShip(); g.log('Cannons run out—engaged rival corsair!'); } },
      { label: 'Trade 15 Wood for 30 Gold', fn: (g) => { if (g.res.wood >= 15) { g.res.wood -= 15; g.res.gold += 30; g.log('Smuggled timber for pirate gold.'); } else g.log('Not enough wood to trade.'); } },
    ],
  },
  {
    title: 'STRANDED CASTAWAYS ON REEF',
    text: 'Lyra spots smoke on a distant jagged reef. Rescue the survivors or loot the wreck?',
    choices: [
      { label: 'Rescue Survivor (+1 Crew, -10 Food)', fn: (g) => { g.res.food = max(0, g.res.food - 10); g.crewCount++; g.log('Recruited a new sailor to the crew!'); if (sfx) sfx.chime(); } },
      { label: 'Salvage Hull Timber (+12 Wood, +15 Gold)', fn: (g) => { g.res.wood += 12; g.res.gold += 15; g.log('Salvaged plank timber & doubloons from the reef.'); } },
    ],
  },
  {
    title: 'SUNKEN TREASURE CHART',
    text: 'Maren decodes a bottle chart pointing to an uncharted cove guarded by sea-raiders.',
    choices: [
      { label: 'Sail to Charted Island (Next Island)', fn: (g) => { g.nextIsland(); g.res.gold += 25; g.log('Landed on charted island! +25 Gold.'); } },
      { label: 'Hunt Raiders at Sea (+Rival Ship)', fn: (g) => { g.spawnEnemyShip(); g.log('Sighted treasure-hunting pirates!'); } },
    ],
  },
  {
    title: 'BLACK MARKET PORT',
    text: 'Under cover of dusk, smugglers offer cannon upgrades and spiced rations.',
    choices: [
      { label: 'Buy Cannon Upgrade (-30 Gold, +1 Dmg)', fn: (g) => { if (g.res.gold >= 30) { g.res.gold -= 30; g.ship.dmg++; g.log('Upgraded ship broadside cannons!'); } else g.log('Need 30 Gold.'); } },
      { label: 'Stock Rations (-15 Gold, +8 Food)', fn: (g) => { if (g.res.gold >= 15) { g.res.gold -= 15; g.res.food += 8; g.log('Bought salted rations for the crew.'); } else g.log('Need 15 Gold.'); } },
    ],
  },
];
