# SILENCE

**Hold the light until dawn.** Guard the lonely offshore lighthouse through stormy nights, swing between surface storm and the underwater trench, salvage floating flotsam for lamp upgrades, and confront the Kraken beneath the waves.

**Live URL: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![SILENCE Title Screen](.github/screenshots/silence-title.png)

## Controls & Gameplay
- **Aim & Sweep Beam:** Move mouse cursor to direct the lighthouse searchlight beam across the ocean, sky, and trench.
- **Hold Left Click:** Ignite full Sunfire Burn to obliterate horrors and smash floating barrels/crates/rafts/chests (drains Oil, refills on release; sputtering lock clears at 25% oil).
- **`[Space]`:** Swing camera smoothly between `55°` storm overview and `0°` underwater trench cutaway to burn submerged horrors and sinking crates.
- **`[Esc]`:** Return to the title screen.

## Campaign Screenshots

| Guided Watch (`Tutorial`) | Underwater Trench (`[Space]`) | The Kraken (`Night III Boss`) |
|---|---|---|
| ![Tutorial](.github/screenshots/silence-tutorial.png) | ![Underwater](.github/screenshots/silence-underwater.png) | ![Kraken](.github/screenshots/silence-kraken.png) |

## Project Structure

```text
silence/
├── index.html             # Fullscreen SILENCE menu, minimal HUD, Dawn Summary & Victory/Game-Over overlays
├── lib/                   # Self-hosted Three.js r172, GLTFLoader, DRACOLoader, SkeletonUtils & Draco WASM
├── assets/
│   ├── silence_title.jpg  # SILENCE maritime key art & title screen illustration
│   └── godot/             # 3D sculpted .glb models & PBR textures (albedo, emission, roughness)
└── src/
    ├── godotAssets.js     # Async GLTF/DRACO loader, PBR material binding & AnimationMixer manager
    ├── sim.js             # Nights 0–3 state machine, beam burn math, oil sputter, flotsam & Kraken boss
    ├── scene3d.js         # Ocean shader, crag island, lighthouse tower, volumetric beam cone & GLB sync
    ├── audio.js           # Procedural Web Audio surf, hiss, thunder, crack, whoosh & dawn chords
    └── main.js            # WebGL loop, input handling, HUD sync & outcomes
```
