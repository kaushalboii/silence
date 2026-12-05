# TIDEBOUND: The Drowned Watch — Dual 2D Pixel & 3D Stylized Campaign

**A dual-view ocean survival and Sunfire Beacon campaign featuring 3 full playable Levels — seamlessly switchable anytime between crisp `480×270` 2D Pixel Art (`Ctrl+2` / `⌘+2`) and smooth stylized Three.js WebGL 3D (`Ctrl+3` / `⌘+3`), with zero blocky voxels and zero external CDN dependencies.**

> *After the Four Tide-Seals shattered, cartographer Rowan awakens on Oakhaven Sanctuary, unites Kael, Lyra, Maren, and Toma, seizes The Black Gull from Captain Vane, and sails north to hold Kael's Sunfire Lighthouse against the Reliquary Leviathan.*

**Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![TIDEBOUND Title Screen](.github/screenshots/tidebound-title.png)

## Instant Dual-View Switching (`2D Pixel` ↔ `3D WebGL`)

| Platform | Switch to 2D Pixel View | Switch to 3D Stylized View | HUD Toggle |
|---|---|---|---|
| **Windows / Linux** | `Ctrl + 2` | `Ctrl + 3` | Top HUD `[2D]` / `[3D]` bar |
| **macOS** | `⌘ + 2` | `⌘ + 3` | Top HUD `[2D]` / `[3D]` bar |

## Campaign Levels

| Level I: Oakhaven Sanctuary (`2D`) | Level II: The Drowned Watch (`3D`) | Level II Underwater Trench (`2D`) |
|---|---|---|
| ![Level 1 Oakhaven](.github/screenshots/tidebound-world.png) | ![Level 2 Drowned Watch](.github/screenshots/tidebound-lastlight.png) | ![Level 2 Underwater](.github/screenshots/tidebound-watch-2d.png) |

### Level I — Oakhaven Sanctuary (*Shipwreck Survival & Four Tide-Seals*)
- Gather Driftwood, Stone & Wild Berries (`[E]`), kindle campfires, climb the Sanctuary terraces, recruit **Lyra**, **Kael**, **Maren**, and **Toma**, craft huts & blades (`[C]`), defeat **Captain Vane**, and sail ***The Black Gull*** (`[R]`) to reclaim the four Tide-Seals.

### Level II — The Drowned Watch (*Watches I & II Storm Defense*)
- **Mouse Hold Aim & Burn:** Sweep the rotating Sunfire Beam across the storm and **Hold Left Mouse** to ignite full **Sunfire Burn** (drains Lamp Oil, refills on release; sputters below `0%` until recharging past `25%`).
- **`[Space]` Aerial ↔ Underwater Trench View:** Smoothly swing between `55°` Aerial Overview and `0°` Side Cutaway Underwater View to scorch diving **Abyssal Eels** and **Ash-Wing Moths**.
- **Flotsam Upgrades & Panes:** Break drifting **Tar Casks** (`+OIL`), **Black Gull Crates** (`+RANGE`), **Keeper Rafts** (`+WIDTH`), and **Tidekeeper Chests** (`+POWER`) while protecting all **5 Lantern Panes**.

### Level III — The Reliquary Leviathan (*Final Boss Awakening*)
- Confront the **Reliquary Leviathan** circling Kael’s crag: sever all **4 towering Tentacles** via their pulsing magenta boils, avoid tentacle slams, and sear the **Leviathan Crown** to ignite Dawn over the Reliquary.

## Project Structure

```text
silence/
├── index.html          # Dual 2D/3D switcher bar, Level UI, edge warnings & modals
├── lib/                # Local Three.js r172 WebGL core & module builds
├── assets/story/       # Original pixel-art campaign banners (PNG)
└── src/
    ├── env24h.js       # 24-hour sky & sunset lighting curves
    ├── audio.js        # Procedural Web Audio surf, sword, cannon, thunder, crack & flare SFX
    ├── px_art.js       # Original 2D 16-bit pixel sprites, ships, crags & creatures
    ├── map1_island.js  # Level I island terrain generation & 2D pixel renderer
    ├── map2_watch.js   # Levels II & III storm simulation + 2D pixel projection
    ├── view3d.js       # Stylized smooth Three.js 3D water shader, beam cone, rain & boss renderer
    ├── story.js        # Levels I–III definitions, chapters, Tide-Seals & quest state
    ├── game.js         # Unified progression, save/load, AI, collision & level transitions
    └── main.js         # Dual 2D/3D loop, Ctrl/Cmd+2 & Ctrl/Cmd+3 shortcuts, HUD & Level Select
```
