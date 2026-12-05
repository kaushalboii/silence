# ASHORE: BLACK TIDE

**A real-time 24-hour 3D pixel-art Gaussian/surfel splat survival & pirate saga — compiled into one ~62 KB HTML file with zero external libraries, models, textures, or audio files.**

> *Inspired by [`cobanov/pixelart-gaussiansplat`](https://github.com/cobanov/pixelart-gaussiansplat): fixed screen-space pixel grid, oriented 3D surfel discs, 4×4 Bayer ordered dithering, palette quantization, and silhouette outlines rendered live in WebGL2.*

**▶ Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![Midday pixel-art surfel island with Rowan, palms, and ocean surf](.github/screenshots/day-island.png)

## 24-Hour Live World & Story Showcase

| Midday Shore (`12:36`) | Golden Sunset & Pirate Cove (`17:57`) | Starry Night Campfire (`22:40`) |
|---|---|---|
| ![Midday Island](.github/screenshots/day-island.png) | ![Sunset Pirates](.github/screenshots/sunset-pirates.png) | ![Night Camp](.github/screenshots/night-camp.png) |

## Story & Infinite Progression

1. **Chapter I — The Lone Shore:** Wash ashore alone as **Rowan**. Gather wood/stone/berries (`[E]`) and build a **Campfire** (`[B]`) before nightfall.
2. **Chapter II — A Second Voice:** **Lyra** drifts ashore! Welcome her and ignite a **Signal Pyre** to call passing vessels.
3. **Chapter III — Seeking Help:** Rescued castaways (**Kael**, **Maren**, **Toma**) join your camp. Build a **Survivor Hut** & **Watchtower**.
4. **Chapter IV — Pirate Raid:** Instead of rescuers, **Captain Vane's Black-Sail Pirates** storm your beach! Fight alongside your crew (`[Space]`) and **capture the Pirate Galleon**.
5. **Chapter V → ∞ — Become Pirates & Endless Archipelago:** Sail (`[R]`) across open seas, fire broadside cannons at rival pirate fleets, loot gold/timber, recruit sailors, and land on **infinite seeded 3D islands** with branching sea encounters.

## Controls

| Input | Action |
|---|---|
| `W` `A` `S` `D` / `Arrows` | Walk on island / Steer Pirate Ship at sea |
| `Mouse Drag` / `Scroll` | Orbit 3D camera & zoom |
| `E` | Gather / chop trees, rocks, berries & crates |
| `Space` | Melee strike on land / Fire broadside cannons at sea |
| `F` | Eat rations & heal |
| `R` | Board / Sail captured Pirate Ship / Discover next island |
| `B` | Build structures, weapons & ship upgrades |
| `J` | Open Voyage Story Logbook |
| `T` / `N` | Toggle **Live 24h Clock** vs **Fast Time** / Advance `+4H` watch |
| `C` / `P` / `M` | Cycle Camera / Toggle Pixel Splat size (`2px/3px/4px`) / Mute audio |

## Project Structure

```text
silence/
├── index.html           # Standalone compiled game (~62 KB, ~21 KB gzipped)
└── source/
    ├── package.json     # esbuild devDependency
    ├── build.mjs        # Minifies & bundles source/src/* into ../index.html
    ├── server.mjs       # Local static dev server
    ├── template.html    # Pixel-crisp canvas & maritime HUD
    └── src/
        ├── math.js      # Seeded PRNG, island heightfield & camera matrices
        ├── palette.js   # 24h sky/sun/moon lighting & 4 biome palettes
        ├── audio.js     # Sample-free Web Audio ocean waves, chops, cannons & chimes
        ├── splat.js     # WebGL2 3D surfel-splat engine + Bayer dither + outline pass
        ├── world.js     # Procedural island surfels, trees, castaways & pirate galleons
        ├── story.js     # 5-chapter saga + infinite procedural sea encounters
        ├── game.js      # Survival, crafting, crew AI, naval combat & auto-save
        └── main.js      # Render loop, splat assembly & UI wiring
```
