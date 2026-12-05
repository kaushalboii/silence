# TIDEBOUND: The Drowned Watch — Dual 3D & 2D Pixel Campaign

**A dual-view ocean survival and Sunfire Beacon campaign featuring 3 playable Levels — switchable anytime between crisp **3D View** (`Ctrl+3` / `⌘+3`) and real-time **2D Bayer-Dithered Pixel Art** rendered directly from the live 3D world (`Ctrl+2` / `⌘+2`), with zero external CDN dependencies.**

> *After the Four Tide-Seals shattered, cartographer Rowan awakens on Oakhaven Sanctuary (`1b2c69c` 3D Tidebound world), unites Kael, Lyra, Maren, and Toma, seizes The Black Gull from Captain Vane, and sails north to hold Kael's Sunfire Lighthouse against the Reliquary Leviathan.*

**Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![TIDEBOUND Title Screen](.github/screenshots/tidebound-title.png)

## Instant Dual-View Switching (`2D Pixel` ↔ `3D View`)

| Platform | Switch to 2D Pixel Art | Switch to 3D View | HUD Toggle |
|---|---|---|---|
| **Windows / Linux** | `Ctrl + 2` | `Ctrl + 3` | Top-Right `[2D]` / `[3D]` |
| **macOS** | `⌘ + 2` | `⌘ + 3` | Top-Right `[2D]` / `[3D]` |

## Campaign Levels & Dual Views

| Level I: Oakhaven Sanctuary (`3D`) | Level I: Oakhaven (`2D Pixel`) | Level II: The Drowned Watch (`3D`) | Level III: Reliquary Leviathan (`3D`) |
|---|---|---|---|
| ![Level 1 3D](.github/screenshots/tidebound-world.png) | ![Level 1 2D](.github/screenshots/tidebound-lvl1-2d.png) | ![Level 2 3D](.github/screenshots/tidebound-lastlight.png) | ![Level 3 3D](.github/screenshots/tidebound-boss.png) |

### Level I — Oakhaven Sanctuary (*3D Voxel-Pixel Tidebound + 8-Act Naval Saga*)
- Restored full **Tidebound 3D Sanctuary**: climb carved stone temple stairs (`surfaceHeight`), harvest wood/stone/berries (`[E]`), kindle campfires & harbor beacons, recruit **Lyra**, **Kael**, **Maren**, and **Toma**, fight with `[Space]`, craft structures/upgrades (`[C]`), defeat **Captain Vane**, and sail ***The Black Gull*** (`[R]`) across the Four Tide-Seals.

### Level II — The Drowned Watch (*Sunfire Lighthouse Siege*)
- **Mouse Hold Aim & Burn:** Aim with your cursor and **Hold Left Mouse** to ignite full **Sunfire Burn** (drains Lamp Oil, refills on release; sputters below `0%` until recovering past `25%`).
- **`[Space]` Aerial ↔ Underwater Trench View:** Swing the camera smoothly between `55°` storm overview and `0°` cross-section cutaway underwater view to burn diving **Abyssal Eels** and **Ash-Wing Moths**.
- **Minimal UI & Upgrades:** Clean Lighthouse HUD with Dawn Progress Bar, 5 Lantern Panes, `RNG / WDT / PWR` upgrades from **Tar Casks / Crates / Rafts / Chests**, Brass Oil Gauge, and directional edge warnings.

### Level III — The Reliquary Leviathan (*Final Boss Awakening*)
- Confront the **Reliquary Leviathan** around Kael’s Lighthouse Crag: sever all **4 Tentacles** at their pulsing magenta boils and sear the **Leviathan Crown** until Dawn breaks over the Reliquary.

## Unified HUD & Godot-to-JS Reference Bridge

Every Level shares the same clean, zero-clutter 4-corner layout tuned from `last-light-copy`:
- **Top-Left:** Objective Card (Prologue/Chapters in Level I, Sunfire Panes & Boss HP in Levels II–III)
- **Top-Right:** Dual-View Pill (`2D Ctrl+2` / `3D Ctrl+3`, auto-displaying `⌘` on macOS) above the Tactical Minimap / Storm Radar
- **Bottom-Left:** Vital Panel (`HP / Food / Warm / Resources` in Level I; `5 Panes + RNG/WDT/PWR + Brass Oil Tank` in Levels II–III)
- **Bottom-Center:** Unified 4-button Action Bar (`[E] Act/Salvage`, `[SPC] Attack/Abyss`, `[C] Craft/Levels`, `[ESC] Menu`, plus `[R] Sail` once armed in Level I), with the Boss Health Bar cleanly stacked above in Level III

All core Lighthouse constants, dual-halo optics (`lampHaloInner`/`lampHaloOuter`), plateau crag terrain math (`_island_height_and_color`), beam radius/width/DPS, oil timings, and Kraken thresholds are centralized in [`src/levels.config.js`](src/levels.config.js) so future balance/layout tweaks stay simple and smooth.

## Project Structure

```text
silence/
├── index.html          # Last-Light-style Play title screen + unified 4-corner HUD across Levels I–III
├── lib/                # Local Three.js r172 core, GLTFLoader, DRACOLoader, SkeletonUtils & Draco WASM
├── assets/godot/       # Real Godot .glb creature/boss models, albedo/emission/roughness maps & title art
├── assets/story/       # Original pixel-art campaign banners (PNG)
└── src/
    ├── godotAssets.js  # Async Three.js GLB/DRACO + AnimationMixer bridge for Godot 3D models
    ├── levels.config.js# Shared Godot-matched constants & unified HUD button labels for Levels I–III
    ├── env24h.js       # 24-hour sky dome, sun/moon arcs & sunset lighting
    ├── audio.js        # Procedural Web Audio surf, sword, cannon, thunder, crack & flare SFX
    ├── materials.js    # NearestFilter pixel tilesets, 4x4 Bayer dithering & sky dome shader
    ├── sprites.js      # Pixel character skin atlases, portraits & foliage prop textures
    ├── characters3d.js # Articulated 3D pixel castaways, pirates & jungle monsters
    ├── world.js        # Level I island terrain, carved temple stairs, waterfall, pier & galleons
    ├── map2_watch.js   # Levels II & III storm beacon simulation, upgrades, panes & Leviathan boss
    ├── watch3d.js      # Levels II & III 3D Lighthouse Crag, dual-halo beam, ocean shader & boss meshes
    ├── story.js        # Levels I–III definitions, chapters, Tide-Seals & quest state
    ├── game.js         # Unified save/load, Level switching & physics
    └── main.js         # Dual 3D + 2D Bayer pixel post-process loop & Ctrl/Cmd+2/3 switcher
```
