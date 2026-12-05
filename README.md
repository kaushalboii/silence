# TIDEBOUND & LAST LIGHT — Original 16-Bit Pixel Adventure

**A 100% pure, original 2D 16-bit pixel-art survival adventure, pirate sea saga, and storm-lighthouse defense campaign — rendered natively on a crisp `480×270` pixelated canvas with Bayer-dithered coastlines, hand-crafted pixel sprites, dynamic 24-hour local lighting, zero external dependencies, and two interconnected playable maps.**

> *Centuries after the Tide-Seals shattered, cartographer Rowan wakes beside a broken astrolabe on a sanctuary island. Build a castaway refuge, capture The Black Gull, claim the Four Tide-Seals, and sail north into Map 2 (**Last Light**) to guard the storm-battered Lighthouse Crag against the Abyssal Kraken.*

**Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![TIDEBOUND & LAST LIGHT Title Screen](.github/screenshots/tidebound-title.png)

## Dual-Map Pixel Art Worlds

| Map 1: Morning Sanctuary (`10:05`) | Map 1: Golden Sunset (`17:33`) | Map 2: Last Light Storm & Abyss |
|---|---|---|
| ![Morning Sanctuary](.github/screenshots/tidebound-world.png) | ![Sunset Sanctuary](.github/screenshots/tidebound-sunset.png) | ![Last Light Lighthouse Defense](.github/screenshots/tidebound-lastlight.png) |

## Map 1 — Tidebound Sanctuary & Archipelago Seas

1. **Prologue & Act I (*The Lone Shore*):** Follow the golden quest arrow, harvest driftwood, stone & berries (`[E]`), build a flickering **Campfire**, climb the cobblestone **Tidekeeper Sanctuary** to ignite the **Signal Brazier**, and battle **Shadow Crabs** & **Reef Lurkers** (`[Space]`).
2. **Acts II–III (*A Second Voice & Sanctuary*):** Recruit **Lyra** at the East Waterfall Lagoon, repair the Harbor Pier, welcome **Kael**, **Maren**, and **Toma**, craft **Timber Huts**, **Watchtowers**, and **Blades** (`[C]`), and ignite the **Great Harbor Beacon**.
3. **Acts IV–VIII (*The Black Gull & Four Tide-Seals*):** Defeat **Captain Vane**, command ***The Black Gull*** (`[R]`) across the **Four Tide-Seals** (*Ashen Crown*, *Greenveil*, *Shiverreach*, *Drowned Expanse*), trigger one of **3 Endings**, and unlock sea passage north to **Last Light**.

## Map 2 — Last Light (Storm Lighthouse Defense)

Playable seamlessly after Map 1 — or directly from the Title Screen (`MAP 2: LAST LIGHT`) or Camp Menu (`World Maps`):

- **360° Searchlight Beam:** Aim with your **mouse cursor** (or `WASD` / Arrow keys) to burn away incoming storm threats inside the beam cone before they reach the crag.
- **5 Lighthouse Glass Panes & Lamp Oil:** Keep all 5 panes intact while collecting/burning floating **Flotsam Barrels** (`[E]` or Sweep Beam) to replenish Lamp Oil.
- **Solar Flare (`[Space]`):** Spend Lamp Oil for a wide blinding flare that scorches all nearby abyssal creatures and sears boss weak points.
- **Surface Storm vs. Underwater Abyss (`[Tab]`):** Toggle between the rain-lashed cliffside watch and the swaying bioluminescent **Abyss View** below the waves.
- **3 Escalating Night Waves & The Kraken Finale:** Repel **Ember Moths**, **Shadow Eels**, **Lantern Anglers**, **Gloom Rays**, and **Abyssal Maws**, then sever all **4 Kraken Tentacles** and burn the **Kraken Core** to bring Dawn Victory.

## Controls & Camp Menu

| Key / Button | Map 1 (Tidebound) | Map 2 (Last Light) |
|---|---|---|
| `W` `A` `S` `D` / Arrows | Walk (`Shift` sprint) / Steer *The Black Gull* | Rotate Searchlight Beam |
| `Mouse Move` | Hover inspection | Aim Lighthouse Searchlight Beam |
| `E` (`Act`) | Gather, Talk, Cook, Repair, Beacon | Collect nearest Flotsam Oil Barrel |
| `Space` (`Attack`) | Sword Slash Arc / Broadside Cannons | Fire Blinding Solar Flare |
| `C` (`Craft`) | Open Craft & Bag Modal | Open Craft & Bag / Map Status |
| `R` (`Sail`) | Board / Sail / Land *The Black Gull* | Return South / Open World Maps |
| `Tab` | — | Toggle Surface Storm / Underwater Abyss View |
| `ESC` / `M` (`Menu`) | Open **Camp Menu**: Journal, **World Maps**, Resolution (`360p/480p/640p`), Clock & Difficulty | Same |
| `F` / `N` / `T` / `V` | Eat Berry / Rest `+4H` / Toggle `24H` vs `Fast` / Toggle SFX | Same |

## Project Structure

```text
silence/
├── index.html               # Minimal 4-button 16-bit RPG HUD & tabbed Camp Menu modal
├── assets/story/            # Original pixel-art story scene banners (PNG)
└── src/
    ├── env24h.js            # Pure 24h local clock sky, dusk, moonlight & color curves
    ├── audio.js             # Procedural Web Audio surf, sword, cannons, thunder, flare & chimes
    ├── px_art.js            # Original 16-bit pixel sprites, foliage, galleon, lighthouse & Kraken
    ├── map1_island.js       # Bayer-dithered island terrain, pier, waterfall & 2.5D Y-sorted renderer
    ├── map2_lastlight.js    # Map 2 storm lighthouse beam physics, Abyss View, waves & Kraken boss
    ├── story.js             # Dual-map campaign chapters, quest tracker & 3 endings
    ├── game.js              # Player/ship state, collision, AI companions, settings & save/load
    └── main.js              # 480x270 native pixel canvas loop, HUD & tabbed World Maps menu
```
