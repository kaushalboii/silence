# SILENT WITNESS

**A 3D WebGPU forensic echo mystery — compiled into a single ~51 KB HTML file with zero external textures, models, or audio files.**

> *Every inanimate object remembers the last 30 seconds (`03:13:30` – `03:14:00`) of whatever interacted with its senses. Scrub time, overlap their holographic memories in 3D, and catch the one witness whose story breaks physical reality.*

**▶ Play Live: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![Case 01 — The Study at 03:14 with Silver Mirror sight-cone and golden footstep traces](.github/screenshots/case01-study.jpg)

## Cases & Visuals

| Case | Scene & Forensic Twist |
|---|---|
| **Case 01 — The Study at 03:14** | ![Case 01 The Study at 03:14](.github/screenshots/case01-study.jpg) |
| **Case 02 — The Glass Conservatory** | ![Case 02 The Glass Conservatory](.github/screenshots/case02-conservatory.jpg) |
| **Case 03 — The Silent Vault** | ![Case 03 The Silent Vault](.github/screenshots/case03-vault.jpg) |

## How to Play

1. Open **[kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)** in desktop **Chrome** or **Edge** (WebGPU required), **or** download [`index.html`](index.html) and open it directly from disk.
2. Walk the room (`WASD` / Arrows), click to look around, and press `E` (or click) while aiming at glowing Witness Objects to unlock their 30-second sensory channels:
   - **VISUAL** (Mirrors / Water Basin) — projects translucent 3D sight-cones and silhouettes
   - **STEP** (Floorboards / Gravel / Tiles) — pulses glowing footstep paths and drag trails
   - **THERMAL** (Teacup / Plinth / Hearth) — emits rising heat plumes at contact timestamps
   - **SOUND** (Clock / Bell Jar / Chronometer) — radiates expanding 3D acoustic shockwave rings
   - **SHADOW** (Desk Lamp / Skylight Prism) — records overhead and directional light eclipses
   - **LOCK** (Wall Safe / Corridor Lock / Vault Seal) — logs dial turns and forced entry pulses
3. Drag the bottom **Forensic Timeline** (`Space` play/pause, `[` / `]` scrub) to overlap memories in real time, then press `Tab` (**ACCUSE**) to lock in the lying witness object, contradiction timestamp, and true reconstruction.

## Controls

| Input | Action |
|---|---|
| `W` `A` `S` `D` / `Arrows` | Walk (`Shift` to sprint) |
| `Click` / `Mouse` | Lock camera & look around (or click-drag) |
| `E` / `F` / `Click` | Scan Witness Object under reticle |
| `Space` | Play / Pause 30-second timeline |
| `[` / `]` or Slider | Scrub timeline backward / forward (`03:13:30` – `03:14:00`) |
| `Tab` | Open / close Forensic Deduction panel |
| `M` | Mute / unmute procedural Web Audio |
| `H` | Toggle minimalist HUD |

## Project Structure

```text
silence/
├── index.html           # Standalone compiled game (~51 KB)
└── source/
    ├── package.json     # esbuild devDependency
    ├── build.mjs        # Minifies & bundles source/src/* into ../index.html
    ├── server.mjs       # Local static dev server
    ├── template.html    # Inline SVG favicon, canvas & timeline UI
    └── src/
        ├── math.js      # Reversed-Z matrices & procedural MeshBuilder
        ├── audio.js     # Sample-free Web Audio rain, ticks & witness chimes
        ├── cases.js     # 3 handcrafted 3D forensic cases & timelines
        ├── shaders.js   # WGSL PBR room, hologram & acoustic FX shaders
        ├── scene.js     # Room mesh builder & timeline FX evaluator
        └── main.js      # WebGPU loop, raycast scanner & deduction logic
```

## Build Locally

```bash
cd source
npm install
npm run build            # writes minified ../index.html
npm run build:readable   # writes unminified ../index.html for debugging
npm start                # serves ../ at http://localhost:8080/
```
