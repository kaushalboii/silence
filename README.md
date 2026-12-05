# SILENCE

> *Things are coming for the light. Keep it burning until dawn.*

**SILENCE** is a pure **Godot 4.5.2 (`gl_compatibility`)** 3D lighthouse horror defense game recreated from `last-light-copy` with automated Godot WebAssembly export for GitHub Pages.

## Playing on GitHub Pages
- Live URL: **[kaushalboii.github.io/silence](https://kaushalboii.github.io/silence/)**
- Because GitHub Pages cannot run raw `.godot`/`.gd` files directly, [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) automatically exports the **Web** preset from [`export_presets.cfg`](export_presets.cfg) on every push to `main`.
- **One-time repo setting:** In GitHub (`Settings → Pages → Build and deployment → Source`), select **GitHub Actions** instead of *Deploy from a branch*.

## Opening & Running Locally in Godot
1. Install **Godot 4.5.2** (Standard / GDScript edition).
2. Open [`project.godot`](project.godot) in the Godot Project Manager.
3. Press **F5** (Play Project) to launch `res://scenes/main.tscn`.

## Project Structure

```text
silence/
├── project.godot                # Godot 4.5.2 configuration ("SILENCE", gl_compatibility, beam shader globals)
├── export_presets.cfg           # Godot Web export preset (thread_support=false for GitHub Pages)
├── LICENSES.txt                 # Asset & font attribution
├── .github/workflows/deploy.yml # Automated Godot 4.5.2 WebAssembly export & GitHub Pages deploy
├── assets/
│   ├── fonts/                   # NotoSans-Bold, NotoEmoji, NotoSansSymbols2 & default_font.tres
│   ├── models/                  # 10 Draco-compressed .glb creature, tentacle & Kraken head meshes
│   ├── shaders/                 # eel_burn_dissolve.gdshader
│   └── textures/                # PBR albedo/emission/roughness maps & SILENCE title artwork
├── pillowfort/                  # Web/local storage & gamepad autoload singletons
├── scenes/                      # main.tscn, abyssal_maw.tscn, shadow_eel.tscn
├── scripts/
│   ├── core/                    # main.gd, lighthouse.gd, beam_controller.gd, flotsam.gd, sound_bank.gd, particle_pool.gd
│   ├── creatures/               # creature.gd, abyssal_creature.gd & 7 enemy species scripts
│   ├── boss/                    # kraken_head.gd, kraken_tentacle.gd, tentacle.gd
│   ├── atmosphere/              # storm_atmosphere.gd, underwater_atmosphere.gd, seabirds.gd
│   └── ui/                      # hud.gd
└── shaders/                     # 19 custom GLSL canvas & spatial shaders (sea surface, beam wedge, sky, title)
```
