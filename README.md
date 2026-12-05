# TIDEBOUND: The Drowned Watch — Dual 2D Pixel & 3D Stylized Adventure

**A dual-view ocean survival & Sunfire Lighthouse defense adventure uniting crisp `480×270` 2D Pixel Art (`Ctrl+2` / `⌘+2`) and smooth stylized Three.js WebGL 3D (`Ctrl+3` / `⌘+3`) across two interconnected maps — zero blocky voxels, zero external CDN dependencies.**

> *After the Four Tide-Seals shattered, cartographer Rowan awakens on Oakhaven Sanctuary, unites Kael, Lyra, Maren, and Toma, seizes The Black Gull from Captain Vane, and sails north to **The Drowned Watch** — guarding Kael's Sunfire Lighthouse against Abyssal Horrors and the Reliquary Leviathan until dawn breaks.*

**Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![TIDEBOUND Title Screen](.github/screenshots/tidebound-title.png)

## Instant Dual-View Switching (`2D Pixel` ↔ `3D WebGL`)

| Platform | Switch to 2D Pixel View | Switch to 3D Stylized View | HUD Toggle |
|---|---|---|---|
| **Windows / Linux** | `Ctrl + 2` | `Ctrl + 3` | Top HUD `[2D]` / `[3D]` bar |
| **macOS** | `⌘ + 2` | `⌘ + 3` | Top HUD `[2D]` / `[3D]` bar |

## Worlds & Gameplay Mechanics

| Map 1: Sanctuary Island (`10:05`) | Map 1: Golden Sunset (`17:33`) | Map 2: The Drowned Watch (`3D View`) |
|---|---|---|
| ![Morning Sanctuary](.github/screenshots/tidebound-world.png) | ![Sunset Sanctuary](.github/screenshots/tidebound-sunset.png) | ![The Drowned Watch](.github/screenshots/tidebound-lastlight.png) |

### Map 1 — Tidebound Sanctuary & Archipelago Seas
- Gather Driftwood, Stone & Wild Berries (`[E]`), kindle campfires, climb the Sanctuary terraces, recruit **Lyra**, **Kael**, **Maren**, and **Toma**, craft structures & gear (`[C]`), defeat **Captain Vane**, and sail ***The Black Gull*** (`[R]`) across four Tide-Seal regions before choosing an ending leading to Map 2.

### Map 2 — The Drowned Watch (Watches I–III & The Reliquary Leviathan)
- **Mouse Hold Aim & Burn:** Move your cursor to aim the rotating Sunfire Beam across the storm; **Hold Left Mouse** to ignite full **Sunfire Burn** (drains Lamp Oil, refills on release; sputters below `0%` until recharging past `25%`).
- **`[Space]` Aerial ↔ Underwater Trench View:** Swing the camera smoothly between `55°` storm overview and `0°` cross-section cutaway underwater view to scorch diving **Abyssal Eels** and **Ash-Wing Moths**.
- **Flotsam Upgrades & Panes:** Break drifting **Tar Casks** (`+OIL`), **Black Gull Crates** (`+RANGE`), **Keeper Rafts** (`+WIDTH`), and **Tidekeeper Chests** (`+POWER`) while defending all **5 Lantern Panes** through Watch I, Watch II, and **Watch III: The Reliquary Leviathan** (`4 Tentacles + Leviathan Crown`).

## Project Structure

```text
silence/
├── index.html          # Dual 2D/3D switcher bar, Last-Light-inspired Drowned Watch HUD & menus
├── lib/                # Local Three.js r172 WebGL core & module builds
├── assets/story/       # Original pixel-art campaign banners (PNG)
└── src/
    ├── env24h.js       # 24-hour sky & sunset color lighting curves
    ├── audio.js        # Procedural Web Audio surf, sword, cannon, thunder, crack & flare SFX
    ├── px_art.js       # Original 2D 16-bit pixel sprites, ships, crags & creatures
    ├── map1_island.js  # Sanctuary Island terrain generation & 2D pixel renderer
    ├── map2_watch.js   # The Drowned Watch 3D simulation + 2D pixel projection
    ├── view3d.js       # Stylized smooth Three.js 3D water shader, beam cone, abyss & boss renderer
    ├── story.js        # Tidebound chapters, quests, Tide-Seals & Map 2 lore
    ├── game.js         # Shared progression, save/load, AI, collision & Dual-Map state
    └── main.js         # Dual 2D/3D loop, Ctrl/Cmd+2 & Ctrl/Cmd+3 shortcuts, HUD & boss modals
```
