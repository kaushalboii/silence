# TIDEBOUND: The Silent Reliquary (16-Bit HD-2D Pixel Edition)

**A real-time 24-hour HD-2D pixel-art survival adventure, companion RPG, and pirate sea saga built with Three.js — rendered at crisp native 480px pixel resolution (`NearestFilter`), featuring `sprite-gen` integer-pixel castaways, pixel-tiled sanctuary ruins, cascading pixel waterfalls, segmented 16-bit HUD, and an 8-act story leading into an endless archipelago.**

> *Centuries after four pirate lords shattered the Tide-Seals and vanished the Tidekeepers, cartographer Rowan wakes shipwrecked on an uncharted sanctuary. Build a home with fellow castaways, uncover the secret of the Heart of the Tide, capture The Black Gull, and command the seas.*

**▶ Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![TIDEBOUND 16-Bit Title Screen](.github/screenshots/tidebound-title.png)

## HD-2D Pixel World & 24-Hour Live Lighting

| Morning Sanctuary (`10:05`) | Golden Sunset (`17:33`) |
|---|---|
| ![Morning Sanctuary](.github/screenshots/tidebound-world.png) | ![Sunset Sanctuary](.github/screenshots/tidebound-sunset.png) |

## Complete Story & Gameplay Features

1. **Prologue — *The Astrolabe Wreck*:** Opening 5s pixel-art camera pan synced to your local 24h clock. Rowan wakes beside a spinning compass pointing toward the ancient stepped sanctuary.
2. **Act I — *The Lone Shore*:** Follow the Golden Beacon to gather driftwood & berries (`[E]`), build a flickering pixel **Campfire** at the Stone Ring, climb the temple stairs to light the **Signal Brazier**, and fend off **Shadow Crabs** & **Reef Lurkers** (`[Space]`) with visible sword slash arcs and floating damage numbers.
3. **Act II — *A Second Voice*:** Meet **Lyra** by the East Waterfall Lagoon in pixel portrait dialogue; she joins your crew, fires glowing pixel arrows in battle, and translates the Tidekeeper inscriptions.
4. **Act III — *The Castaway Sanctuary*:** Repair the Harbor Pier to welcome **Kael** (Shipwright, +Wood bonus), **Maren** (Botanist, herbal heals), and **Toma** (Lookout). Craft timber huts, watchtowers, and blades (`[C]`), then ignite the **Great Harbor Beacon**.
5. **Act IV — *False Rescue: Captain Vane's Raid*:** Defeat **Captain Vane** alongside your crew and capture ***The Black Gull***.
6. **Act V — *Hoist Your Own Flag*:** Choose **Path A (Golden Skull Pirate Brotherhood)** or **Path B (Hunt the Four Tide-Seals)**.
7. **Act VI — *The Four Tide-Seals*:** Sail (`[R]`) across **Ashen Crown**, **Greenveil**, **Shiverreach**, and **Drowned Expanse** to defeat rival pirate lords.
8. **Act VII — *The Silent Reliquary*:** Choose from **3 Endings** (*Restore the Tide*, *Rule the Seven Seas*, or *The Silent Choice*).
9. **Act VIII — *Infinite Archipelago*:** Keep sailing forever across procedurally seeded pixel-art islands with auto-save (`Continue Voyage`).

## Controls

| Key | Action |
|---|---|
| `W` `A` `S` `D` / Arrows | Move (`Shift` to sprint) / Steer *The Black Gull* at sea |
| `Mouse Drag` / `Scroll` | Orbit 3D pixel camera & zoom |
| `E` | Gather resources (with regrowth) / Talk to crew / Interact & Light Beacons |
| `Space` | Melee slash attack on land / Fire Broadside Cannons at sea |
| `F` | Eat rations & heal |
| `C` | Open Crafting, Settlement & Ship Upgrade menu |
| `N` / `T` | Rest `+4H` / Toggle **Live 24H Clock** vs **Fast Time** |
| `R` | Board / Sail *The Black Gull* / Land on next island |
| `M` / `V` | Open Archipelago Tide-Seal Chart / Mute Web Audio |

## Project Structure

```text
silence/
├── index.html             # 16-bit pixel RPG HUD, importmap & crisp pixelated WebGL canvas
├── lib/                   # Three.js r172 core & module builds
├── assets/story/          # Curated prologue, sanctuary, pirate & ending illustrations
└── src/
    ├── env24h.js          # Real-time 24h local clock sky, moonlight & sunset curves
    ├── audio.js           # Procedural Web Audio surf, chops, sword, cannon & chimes
    ├── materials.js       # NearestFilter pixel tilesets, quantized sky & pixel waterfall
    ├── sprites.js         # 32x32 integer-pixel sprite sheets & prop sprites (NearestFilter)
    ├── characters3d.js    # Camera-facing HD-2D sprite billboards, shadows & enemy HP bars
    ├── world.js           # Pixel-tiled island terrain, carved stone sanctuary & galleons
    ├── story.js           # 8-act campaign quests, Tide-Seal regions & 3 endings
    ├── game.js            # Survival, crafting, companion AI, pixel FX, regrowth & localStorage save
    └── main.js            # 480px nearest-neighbor renderer, 68x68 minimap, compass & HUD
```
