# Asset Guide & Godot 4.8 Standards

This document mirrors our locked asset pipeline standards so both the **Asset Agent** and any new conversation follow the exact same format. Live status and exact file paths always live in root `ASSET_SYNC.md` and `assets/manifest.json`.

## Locked Theme, Palette & Scale
- **Setting / Era:** Ruined Urban City Micro-Voxel Zombie Survival (overgrown concrete/brick ruins, steel & Jersey-barrier barricades, military checkpoints with alarm bells, scrap foundries, blue-accented survivors vs. sickly/toxic zombie hordes & blighted hives).
- **Art Style & Camera:** Pre-rendered 3D micro-voxel 3/4 top-down RTS sprites (`yaw=145°, pitch=38°` for buildings/props/hives; `yaw=18°, pitch=25°` right-facing for units) with unified screen-space **top-left warm golden-hour sunlight** and soft bottom-right contact shadows.
- **Base Tile Size:** **`128 × 128 px`** per `1×1` tile (`2×2 = 256×256`, `3×3 = 384×384`, `watchtower = 256×288`, `2×1` gates `= 256×192`).
- **Resources + Food + Supply:** **Wood** (`wood` — salvaged timber/trees), **Scrap** (`primary` — urban scrap metal/wrecked cars), **Food** (`food` — produced by the 3 livestock farms: Cattle Ranch, Chicken Coop, Pig Pen), plus **Supply** (Shelters raise population cap).
- **Team Accents:** Player units & buildings use **cobalt-blue** accents (`#2a75d6` / `#549cf0`); standard zombies & hives use sickly pale green (`#7e9670`), dark fleshy tendrils (`#52262e`), and glowing toxic neon-green acid (`#7dff33`), while the 3 elite mutant zombie variants and Zombie Overlord Commander use an **ashen gray & pale off-white/bone** palette with crimson accents.
- **Specialist Unit Archetype:** **Pyro Heavy / Flamethrower** (`assets/units/player/specialist_sheet.png`).

## Directory Structure (`assets/`)
```text
assets/
├── manifest.json           # Machine-readable metadata (tile size, theme, resource names, frame grids)
├── reference/              # Locked 3D voxel style references & visual verification contact sheets
├── terrain/                # 5 opaque seamless 1x1 ground tiles + 3 transparent map obstacles/ruins
├── resources/              # 5 transparent Wood & Scrap resource nodes (full & depleted states)
├── buildings/              # 11 transparent player base buildings + construction/rubble states
├── enemies/                # 2 transparent zombie hive states (active & destroyed)
├── units/
│   ├── player/             # 5 uniform 4x4 spritesheets (worker, melee, ranged, specialist, hero)
│   └── zombies/            # 4 uniform 4x4 spritesheets (walker, runner, brute, spitter)
├── vfx/                    # 7 transparent projectiles, horizontal FX strips, and blood decal
├── ui/                     # 52 transparent HUD icons (incl. icon_food), 128x128 portraits, 9-slice frames (+ extras/)
├── models_3d/              # 98 Godot 4.8 .glb models (8 voxel buildings incl. 3 livestock farms + stylized low-poly walls, traps, Army Jeep, 22 articulated characters, 16 POI/forest props, 10 Action VFX + scripts/)
└── sprites_25d/            # 66 baked 8-dir 2.5D pixel-art unit sheets (*_albedo, *_normal, *_emission PNGs), manifest_25d.json & sprite_25d_lit.gdshader
```

## Technical Rules for Godot 4.8
1. **Transparency:** All sprites, buildings, props, VFX, and UI elements must be clean un-premultiplied `RGBA` PNGs (no solid backgrounds or halo fringe). Only the 5 seamless terrain tiles (`ground_*.png`) are opaque `RGB` PNGs.
2. **No Baked Text:** Never draw letters, words, or numbers into sprites, portraits, minimap bezels, or UI buttons — Godot renders all labels dynamically.
3. **Consistent Camera & Lighting:** Match the locked reference renders in `assets/reference/` (3/4 top-down RTS perspective, top-left warm sun, subtle bottom-right drop shadow).
4. **Unit Spritesheets (Legacy 4×4 & New 2.5D 20×8 Normal-Mapped):**
   - **2.5D Multi-Directional Normal-Mapped Pixel-Art Sheets (`assets/sprites_25d/units/`):** `1920 × 768` RGBA (`hframes = 20`, `vframes = 8`, `96 × 96 px` crisp 1px-outlined cells at uniform `22.22 px/m`, feet anchor `(48, 81)` px). Every unit ships as a trio: `*_albedo.png`, `*_normal.png` (OpenGL `+X right / +Y up / +Z out` tangent normal for dynamic 3D campfire/torch/spotlight/sun lighting), and `*_emission.png` (glow mask), paired with `sprite_25d_lit.gdshader` and reusable Blender 4.0+/5.3+ baker `assets/models_3d/scripts/blender_bake_25d_sprites.py`.
     - **Rows 0..7 (8 Directions clockwise):** `S, SW, W, NW, N, NE, E, SE`.
     - **Cols 0..19 (4 Clips):** `0..3 Idle (4f)`, `4..9 Walk/Shamble (6f)`, `10..15 Attack + Emissive VFX (6f)`, `16..19 Grounded Death (4f)`.
   - **Legacy 2D 4×4 Sheets (`assets/units/`):** Facing RIGHT (`128×128` or `160×160` cells), Row 0 Idle / Row 1 Walk / Row 2 Attack / Row 3 Death.
5. **3D Open-World & Modular Wall Grid (`assets/models_3d/`):**
   - **Hybrid Style:** Keep all 5 approved base **buildings** and the 3 **Livestock Farm buildings** (`farm_cattle_ranch`, `farm_chicken_coop`, `farm_pig_pen`) in micro-voxel style. **Walls, watchtowers, spikes/traps, deployables, the 5-seat Army Jeep, and the 16 Environment & Open-World POI models** use clean **stylized flat-shaded low-poly 3D**. **ALL 22 articulated characters** (8 human troops, 6 Commander variants, 7 zombies, Zombie Overlord Commander) use the **Decay Athletic Low-Poly (v4)** style (sleek ~5.3-head survivalist proportions, grounded palette, vertex-colored PBR + `KHR_materials_emissive_strength`).
   - **Origin & Grid:** Centered at `(0, 0, 0)` on **`4.0 × 4.0m`** tile (`X, Z ∈ [-2.0, +2.0]`, `8.0m` gates `X ∈ [-4.0, +4.0]`), resting flush on **`Y = 0.0`**.
   - **Connectors:** Straight runs `-X`↔`+X` (exterior `-Z`, inner walkway `+Z`); Corner connects `+X` & `+Z` (NW=`0°`, NE=`-90°`, SE=`180°`, SW=`+90°`); T-Junction connects `-X, +X, +Z`; Cross connects `±X, ±Z`; Endcap connects `-X` and caps `+X`.
   - **Hinged Wood Gate Doors:** Mount `wall_wood_gate_door_left.glb` at `(-1.4, 0, -0.4)` (`rot.y: 0°→-95°`) and `wall_wood_gate_door_right.glb` at `(+1.4, 0, -0.4)` (`rot.y: 0°→+95°`) under `wall_wood_gate_frame.glb`.
   - **Articulated Character Hierarchy:** All 22 characters (`char_*`, `zombie_*`, `cmd_*`) face **`-Z`** forward, grounded at `Y = 0.0`, using exact 7-node hierarchy (`Root` → `Torso` → `Head`/`ArmLeft`/`ArmRight`, plus `LegLeft`/`LegRight`) compatible with `voxel_unit_animator.gd`.
   - **Army Jeep Seat Markers:** `vehicle_army_jeep.glb` exports 5 empty `Node3D` seat transforms (`Seat_0`..`Seat_4`) directly under root for seating up to 5 human units.
   - **Tier 2 Corner Note:** Use `barricade_wall_corner_snap.glb` for exact flush auto-tiling with `barricade_wall_straight.glb` (legacy `barricade_wall_corner.glb` is preserved untouched).
6. **Naming Convention & Stability:**
   - All registered 2D & 3D assets use lowercase **`snake_case`** matching `ASSET_SYNC.md`.
   - Never rename, move, or resize any registered asset without marking it `UPDATED` (or `DEPRECATED`) in `ASSET_SYNC.md` Section 3 and logging the exact `old -> new` change in Section 4.
   - New additions should keep strictly lowercase paths (`snake_case` matching existing files in the same folder, or exact filenames specified in Section 2 requests).
7. **Status Workflow in `ASSET_SYNC.md`:**
   - `READY` — Verified and ready for `game/` to load (or already wired in).
   - `UPDATED` — Modified by `[Asset Chat]`; signals `[Game Chat]` to re-check/re-wire dimensions/frames, then flip back to `READY`.
   - New requests go in **Section 2 (Asset Requests)** and every change is logged in **Section 4 (Recent Changes)** with `[Asset Chat]` or `[Game Chat]`.
