# Asset Guide & Godot 4.8 Standards

This document mirrors our locked asset pipeline standards so both the **Asset Agent** and any new conversation follow the exact same format. Live status and exact file paths always live in root `ASSET_SYNC.md` and `assets/manifest.json`.

## Locked Theme, Palette & Scale
- **Setting / Era:** Ruined Urban City Micro-Voxel Zombie Survival (overgrown concrete/brick ruins, steel & Jersey-barrier barricades, military checkpoints with alarm bells, scrap foundries, blue-accented survivors vs. sickly/toxic zombie hordes & blighted hives).
- **Art Style & Camera:** Pre-rendered 3D micro-voxel 3/4 top-down RTS sprites (`yaw=145°, pitch=38°` for buildings/props/hives; `yaw=18°, pitch=25°` right-facing for units) with unified screen-space **top-left warm golden-hour sunlight** and soft bottom-right contact shadows.
- **Base Tile Size:** **`128 × 128 px`** per `1×1` tile (`2×2 = 256×256`, `3×3 = 384×384`, `watchtower = 256×288`, `2×1` gates `= 256×192`).
- **Two Main Resources + Supply:** **Wood** (`wood` — salvaged timber/trees) and **Scrap** (`primary` — urban scrap metal/wrecked cars), plus **Supply** (Shelters raise population cap).
- **Team Accents:** Player units & buildings use **cobalt-blue** accents (`#2a75d6` / `#549cf0`); zombies & hives use sickly pale green (`#7e9670`), dark fleshy tendrils (`#52262e`), and glowing toxic neon-green acid (`#7dff33`).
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
├── ui/                     # 38 transparent HUD icons, 128x128 portraits (incl. 6 gold Commander cards), 9-slice frames (+ extras/)
└── models_3d/              # 59 Godot 4.8 .glb models (approved voxel buildings + stylized flat-shaded low-poly walls, traps, troops, zombies & 6 Commander variants)
```

## Technical Rules for Godot 4.8
1. **Transparency:** All sprites, buildings, props, VFX, and UI elements must be clean un-premultiplied `RGBA` PNGs (no solid backgrounds or halo fringe). Only the 5 seamless terrain tiles (`ground_*.png`) are opaque `RGB` PNGs.
2. **No Baked Text:** Never draw letters, words, or numbers into sprites, portraits, minimap bezels, or UI buttons — Godot renders all labels dynamically.
3. **Consistent Camera & Lighting:** Match the locked reference renders in `assets/reference/` (3/4 top-down RTS perspective, top-left warm sun, subtle bottom-right drop shadow).
4. **Unit Spritesheets (4×4 uniform grid):**
   - Facing **RIGHT** by default (Godot flips horizontally via `flip_h` for left).
   - Equal cell widths/heights (`128×128` for standard units → `512×512` sheet; `160×160` for Hero ~1.2× & Brute ~1.4× → `640×640` sheet), feet anchored bottom-center with zero border clipping:
     - **Row 0:** Idle (4 frames)
     - **Row 1:** Walk / Move (4 frames)
     - **Row 2:** Attack — or Gather/Build for Worker (4 frames)
     - **Row 3:** Death (4 frames)
5. **3D Open-World & Modular Wall Grid (`assets/models_3d/`):**
   - **Hybrid Style:** Keep existing 5 approved **buildings** in micro-voxel style. All **walls, watchtowers, spikes/traps, deployables, and ALL 13 articulated characters (troops, zombies, 6 Commander variants)** use **stylized flat-shaded low-poly 3D** (beveled planks, tapered octagonal logs with conical tips, chamfered sloped concrete barriers, sharp conical X-spikes, faceted armor/weapons, vertex-colored PBR + `KHR_materials_emissive_strength`).
   - **Origin & Grid:** Centered at `(0, 0, 0)` on **`4.0 × 4.0m`** tile (`X, Z ∈ [-2.0, +2.0]`, `8.0m` gates `X ∈ [-4.0, +4.0]`), resting flush on **`Y = 0.0`**.
   - **Connectors:** Straight runs `-X`↔`+X` (exterior `-Z`, inner walkway `+Z`); Corner connects `+X` & `+Z` (NW=`0°`, NE=`-90°`, SE=`180°`, SW=`+90°`); T-Junction connects `-X, +X, +Z`; Cross connects `±X, ±Z`; Endcap connects `-X` and caps `+X`.
   - **Hinged Wood Gate Doors:** Mount `wall_wood_gate_door_left.glb` at `(-1.4, 0, -0.4)` (`rot.y: 0°→-95°`) and `wall_wood_gate_door_right.glb` at `(+1.4, 0, -0.4)` (`rot.y: 0°→+95°`) under `wall_wood_gate_frame.glb`.
   - **Articulated Character Hierarchy:** All 13 characters (`char_*`, `zombie_*`, `cmd_*`) face **`-Z`** forward, grounded at `Y = 0.0`, using exact 7-node hierarchy (`Root` → `Torso` → `Head`/`ArmLeft`/`ArmRight`, plus `LegLeft`/`LegRight`) compatible with `voxel_unit_animator.gd`.
   - **Tier 2 Corner Note:** Use `barricade_wall_corner_snap.glb` for exact flush auto-tiling with `barricade_wall_straight.glb` (legacy `barricade_wall_corner.glb` is preserved untouched).
6. **Naming Convention & Stability:**
   - All registered 2D & 3D assets use lowercase **`snake_case`** matching `ASSET_SYNC.md`.
   - Never rename, move, or resize any registered asset without marking it `UPDATED` (or `DEPRECATED`) in `ASSET_SYNC.md` Section 3 and logging the exact `old -> new` change in Section 4.
   - New additions should keep strictly lowercase paths (`snake_case` matching existing files in the same folder, or exact filenames specified in Section 2 requests).
7. **Status Workflow in `ASSET_SYNC.md`:**
   - `READY` — Verified and ready for `game/` to load (or already wired in).
   - `UPDATED` — Modified by `[Asset Chat]`; signals `[Game Chat]` to re-check/re-wire dimensions/frames, then flip back to `READY`.
   - New requests go in **Section 2 (Asset Requests)** and every change is logged in **Section 4 (Recent Changes)** with `[Asset Chat]` or `[Game Chat]`.
