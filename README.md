# SILENCE

> *Things are coming for the light. Keep it burning until dawn.*

**SILENCE** is a pure **Godot 4.5.2 (`gl_compatibility`)** 3D lighthouse horror defense game recreated from `last-light-copy`.

## Opening & Running in Godot
1. Install **Godot 4.5.2** (Standard / GDScript edition).
2. Open [`project.godot`](project.godot) in the Godot Project Manager.
3. Press **F5** (Play Project) to launch `res://scenes/main.tscn`.

## Project Structure

```text
silence/
├── project.godot          # Godot 4.5.2 configuration ("SILENCE", gl_compatibility, beam shader globals)
├── LICENSES.txt           # Asset & font attribution
├── assets/
│   ├── fonts/             # NotoSans-Bold, NotoEmoji, NotoSansSymbols2 & default_font.tres
│   ├── models/            # 10 Draco-compressed .glb creature, boss tentacle & Kraken head meshes
│   └── textures/          # PBR albedo/emission/roughness maps & SILENCE title artwork
├── pillowfort/            # Web/local storage & gamepad autoload singletons
├── scenes/                # main.tscn, abyssal_maw.tscn, shadow_eel.tscn
├── scripts/               # Full GDScript gameplay, lighthouse, beam controller, Kraken & HUD
└── shaders/               # 19 custom GLSL canvas & spatial shaders (sea surface, beam wedge, sky, title)
```
