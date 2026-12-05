# TIDEBOUND: The Silent Reliquary (3D Voxel-Pixel Edition)

**A real-time 24-hour 3D voxel-pixel survival adventure, companion RPG, and pirate sea saga built with Three.js — rendered at crisp `400px` pixel resolution with 4×4 Bayer ordered dithering, articulated 3D pixel-skinned castaways & foliage, walkable stone sanctuary stairs, coastline-safe naval sailing, 10 in-game story scenes, and a clean 4-button HUD.**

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

## Controls & Camp Menu

| Key / Button | Action |
|---|---|
| `W` `A` `S` `D` / Arrows | Move (`Shift` sprint + dust puffs) / Steer *The Black Gull* at sea |
| `Mouse Drag` / `Scroll` | Orbit 3D pixel camera & zoom |
| `E` (`Act`) | Gather resources (regrows over time), talk to crew, cook at fires, or trigger story objectives |
| `Space` (`Attack`) | Melee slash arc on land / Fire Broadside Cannons at sea |
| `C` (`Craft`) | Open **Craft & Bag** (Eat rations, Timber Huts, Watchtowers, Blades & Ship Upgrades) |
| `ESC` / `J` / `M` (`Menu`) | Open **Camp Menu**: Story Journal, Tide-Seal Map, Pixel Density (`280p/360p/480p`), Clock & Difficulty Settings |
| `R` (`Sail`) | Board / Sail *The Black Gull* / Land on next island *(unlocked in Act IV)* |
| `F` / `N` / `T` / `V` | Quick hotkeys: Eat Berry, Rest `+4H`, Toggle `24H / Fast`, Toggle SFX |

## Project Structure

```text
silence/
├── index.html             # Minimal 4-button 16-bit RPG HUD & tabbed Camp Menu modal
├── lib/                   # Three.js r172 core & module builds
├── assets/story/          # 10 in-game 3D pixel-art story scenes (PNG)
└── src/
    ├── env24h.js          # Real-time 24h local clock sky, moonlight & sunset curves
    ├── audio.js           # Procedural Web Audio surf, chops, sword, cannon & chimes
    ├── materials.js       # NearestFilter pixel tilesets, 4x4 Bayer dithering & waterfall
    ├── sprites.js         # 3D voxel-pixel character skins, portraits & foliage tiles
    ├── characters3d.js    # Articulated 3D pixel-skinned castaways, pirates & monsters
    ├── world.js           # 3D pixel trees/props, walkable sanctuary stairs & ocean safety
    ├── story.js           # 8-act campaign quests, STORY_CHAPTERS journal & 3 endings
    ├── game.js            # Coastline ship physics, settings, combat, fireflies & save/load
    └── main.js            # 400px nearest-neighbor renderer, tabbed Camp Menu & sea minimap
```
