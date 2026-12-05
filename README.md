# TIDEBOUND: The Silent Reliquary

**A real-time 24-hour 3D survival adventure, companion RPG, and pirate sea saga built with Three.js — featuring procedural PBR shaders, carved stone temple ruins, multi-tier waterfalls, articulated 3D characters, and an 8-act story leading into an endless archipelago.**

> *Centuries after four pirate lords shattered the Tide-Seals and vanished the Tidekeepers, cartographer Rowan wakes shipwrecked on an uncharted sanctuary. Build a home with fellow castaways, uncover the secret of the Heart of the Tide, capture The Black Gull, and command the seas.*

**▶ Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![TIDEBOUND Title Screen — The Astrolabe Shipwreck](.github/screenshots/tidebound-title.png)

## World & 24-Hour Live Lighting

| Morning Sanctuary (`10:31`) | Golden Sunset (`17:36`) |
|---|---|
| ![Morning Sanctuary](.github/screenshots/tidebound-world.png) | ![Sunset Sanctuary](.github/screenshots/tidebound-sunset.png) |

## Complete Story & Progression

1. **Prologue — *The Astrolabe Wreck*:** Opening cinematic glides across the waterfall, ancient stepped temple, and cove synced to your local 24h clock. Rowan wakes beside a spinning compass pointing toward the sanctuary.
2. **Act I — *The Lone Shore*:** Follow the Golden Beacon to gather driftwood & berries, build a **Campfire** at the Stone Ring, climb the temple stairs to light the **Signal Brazier**, and survive **Night Creatures** (`Shadow Crabs` & `Reef Lurkers`).
3. **Act II — *A Second Voice*:** Follow footprints to the East Waterfall Lagoon and meet **Lyra** via interactive portrait dialogue. She joins your crew and translates the Tidekeeper carvings.
4. **Act III — *The Castaway Sanctuary*:** Repair the Harbor Pier to welcome **Kael** (Shipwright), **Maren** (Botanist), and **Toma** (Lookout). Recover *Astrolabe* gear and ignite the **Great Harbor Beacon**.
5. **Act IV — *False Rescue: Captain Vane's Raid*:** Black sails enter the cove! Fight alongside your crew to defeat **Captain Vane** and capture ***The Black Gull***.
6. **Act V — *Hoist Your Own Flag*:** Choose **Path A (Golden Skull Pirate Brotherhood)** or **Path B (Hunt the Four Tide-Seals)**.
7. **Act VI — *The Four Tide-Seals*:** Sail to **Ashen Crown** (`Ember Seal`), **Greenveil** (`Verdant Seal`), **Shiverreach** (`Frost Seal`), and **Drowned Expanse** (`Abyssal Seal`) and defeat the 4 legendary pirate captains.
8. **Act VII — *The Silent Reliquary*:** Return to the Heart of the Tide and choose from **3 Endings** (*Restore the Tide*, *Rule the Seven Seas*, or *The Silent Choice*).
9. **Act VIII — *Infinite Archipelago*:** Keep sailing forever across procedurally generated islands, naval broadside battles, and settlements.

## Controls

| Key | Action |
|---|---|
| `W` `A` `S` `D` / `Arrows` | Move (`Shift` to sprint) / Steer *The Black Gull* at sea |
| `Mouse Drag` / `Scroll` | Orbit 3D camera & zoom |
| `E` | Context Interact / Gather / Talk / Light Beacons |
| `Space` | Melee Attack on land / Fire Broadside Cannons at sea |
| `F` | Eat rations & heal |
| `C` | Craft huts, watchtowers, tonics, blades & ship upgrades |
| `N` / `T` | Rest `+4H` / Toggle **Live 24H Clock** vs **Fast Time** |
| `R` | Board / Sail *The Black Gull* / Land on next island |
| `M` / `V` | Open Archipelago Tide-Seal Chart / Mute Web Audio |

## Project Structure

```text
silence/
├── index.html             # Entry point, importmap, compass/minimap HUD & story modals
├── lib/                   # Three.js r172 core & module builds
├── assets/story/          # Curated prologue, sanctuary, pirate & ending illustrations
└── src/
    ├── env24h.js          # Real-time 24h local clock sky, sun/moon & fog curves
    ├── audio.js           # Procedural Web Audio surf, chops, sword, cannon & chimes
    ├── materials.js       # World-space PBR GLSL shader patches, waterfall & sky dome
    ├── sprites.js         # Component-row character atlas & 128x128 dialogue portraits
    ├── characters3d.js    # Articulated 3D Rowan, Lyra, Kael, Maren, Toma, Vane & creatures
    ├── world.js           # Procedural sanctuary masonry, waterfall, lagoon, trees & galleons
    ├── story.js           # 8-act campaign quests, Tide-Seal regions & 3 endings
    ├── game.js            # Survival, crafting, companion AI, naval combat & island travel
    └── main.js            # Three.js renderer, opening cinematic, compass, minimap & loop
```
