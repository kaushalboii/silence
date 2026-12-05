# SILENT WITNESS

**A 3D WebGPU forensic echo mystery — built with solid 3D physics, a dual-mode Warm/UV Forensic Torch, interactive timeline pips, and procedural Web Audio inside one ~65 KB HTML file.**

> *Every inanimate object remembers the last 30 seconds (`03:13:30` – `03:14:00`) of whatever interacted with its senses. Explore solid 3D rooms, reveal latent floor marks under UV light, scrub clickable event pips, and catch the one witness whose testimony breaks reality.*

**▶ Play Live: [kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**

![Case 01 — The Study at 03:14 with Silver Mirror sight-cone and golden footstep traces](.github/screenshots/case01-study.jpg)

## Cases & Visuals

| Case | Scene & Forensic Twist |
|---|---|
| **Case 01 — The Study at 03:14** | ![Case 01 The Study at 03:14](.github/screenshots/case01-study.jpg) |
| **Case 02 — The Glass Conservatory** | ![Case 02 The Glass Conservatory](.github/screenshots/case02-conservatory.jpg) |
| **Case 03 — The Silent Vault** | ![Case 03 The Silent Vault](.github/screenshots/case03-vault.jpg) |

## What's Inside

- **Real 3D World & Physics:** Solid AABB furniture collision, jump (`Space`) & crouch (`C`) to inspect low floor marks, and recessed mulioned windows looking out onto a moonlit stormy night sky with falling rain.
- **Forensic Torch (`V`):** Cycle between **Warm Beam**, **UV Latent Spectrum** (revealing hidden drag trails, chalk marks, and boot prints on the floor shader), and **Off**.
- **Interactive Evidence Notebook (`I`) & Clickable Timeline Pips:** Scanning a Witness Object unlocks color-coded event pips on the timeline bar (`-1s`, `+1s`, `0.5x/1x/2x` speed) and lets you jump your camera straight toward any scanned object.
- **6 Sensory Channels:** `VISUAL` sight-cones & silhouettes, `STEP` footstep paths, `THERMAL` heat plumes, `SOUND` expanding shockwaves, `SHADOW` eclipses, and `LOCK` seal pulses.

## Controls

| Input | Action |
|---|---|
| `W` `A` `S` `D` / `Arrows` | Walk (`Shift` to sprint) |
| `Space` | Jump |
| `C` | Toggle Crouch (inspect low clues) |
| `Click` / `Mouse` | Lock camera & look around (or click-drag) |
| `E` / `F` / `Click` | Scan Witness Object under reticle |
| `V` | Cycle Torch (`Warm` / `UV Latent` / `Off`) |
| `P` | Play / Pause 30-second timeline |
| `[` / `]` or `-1s` / `+1s` | Scrub timeline (`03:13:30` – `03:14:00`) |
| `I` | Toggle Evidence Notebook drawer |
| `Tab` | Open / close Forensic Deduction panel |
| `M` | Mute / unmute procedural Web Audio |
| `H` | Toggle Controls card |

## Project Structure

```text
silence/
├── index.html           # Standalone compiled game (~65 KB)
└── source/
    ├── package.json     # esbuild devDependency
    ├── build.mjs        # Minifies & bundles source/src/* into ../index.html
    ├── server.mjs       # Local static dev server
    ├── template.html    # Inline SVG favicon, custom forensic docks, drawer & timeline UI
    └── src/
        ├── math.js      # Reversed-Z matrices, AABB collision & MeshBuilder
        ├── audio.js     # Sample-free Web Audio rain, footsteps, ticks & chimes
        ├── cases.js     # 3 handcrafted 3D forensic cases & event pips
        ├── shaders.js   # WGSL exterior sky, PBR room, UV latent reveal & hologram FX
        ├── scene.js     # Architectural room builder, colliders & timeline FX evaluator
        └── main.js      # WebGPU loop, jump/crouch physics, scanner & deduction logic
```

## Build Locally

```bash
cd source
npm install
npm run build            # writes minified ../index.html
npm run build:readable   # writes unminified ../index.html for debugging
npm start                # serves ../ at http://localhost:8080/
```
