# ASSET_SYNC.md — Asset ↔ Game Sync Contract

> **Mandatory:** Run `git pull --rebase origin main` before reading this file, and `git push origin main` after updating it.

---

## Section 1: Project & Art Specs

- **Game Concept:** Warcraft-style Zombie Survival RTS (Godot `4.8.stable`, `GL Compatibility` renderer)
- **Theme / Era:** **Ruined Urban City Micro-Voxel Zombie Survival** — overgrown concrete/brick city ruins, fortified steel & Jersey-barrier barricades, military checkpoints with alarm bells, scrap foundries, armored survivor squad vs. sickly/toxic zombie horde and blighted urban hives.
- **Art Style & Perspective:** Pre-rendered **3D micro-voxel 3/4 top-down RTS sprites** (MagicaVoxel tactile bevels, consistent screen-space **top-left warm golden-hour sunlight** with soft bottom-right ground contact shadows, clean un-premultiplied transparent RGBA alpha with zero halo fringe).
  - Buildings / Props / Hives: Orthographic 3/4 view (`yaw=145°`, `pitch=38°`) showing hero front + right facade.
  - Units: Side-3/4 RTS orthographic view (`yaw=18°`, `pitch=25°`), facing **RIGHT** (`+X`).
  - Reference renders & visual verification contact sheets live in `assets/reference/`.
- **Base Tile Size:** **`128 × 128 px`** per `1×1` tile (`2×2 = 256×256`, `3×3 = 384×384`, tall `watchtower = 256×288`, `2×1` gates `= 256×192`).
- **Color Palette & Team Accents:**
  - **Urban Environment:** Weathered concrete (`#888b88`, `#646867`), city brick (`#8e4a3d`), asphalt (`#3e4146`), rusted steel (`#8c4a2b`, `#667078`), creeping ivy/grass (`#3d6332`, `#58733c`), military sandbags (`#a89977`).
  - **Player Team Accents:** **Cobalt Blue** (`#2a75d6`, highlight `#549cf0`, dark `#1c4e94`) on unit helmets/vests/shields/capes and building banners/flags/awnings.
  - **Zombie / Blight Accents:** Sickly pale green skin (`#7e9670`, `#687d60`), dark fleshy hive tendrils (`#52262e`), pulsing toxic neon-green acid/cysts (`#7dff33`, `#b8fa57`), crimson blood (`#7d1e1b`).
- **Resource Names (2 main resources + supply):**
  - **Wood (`wood`):** Salvaged timber & overgrown city trees (`assets/ui/icon_wood.png`, `assets/resources/resource_wood_*.png`)
  - **Scrap (`primary`):** Urban scrap metal salvaged from rusted cars & wreckage (`assets/ui/icon_primary.png`, `assets/resources/resource_primary_*.png`)
  - **Supply:** Survivor population cap raised by Supply Shelters (`assets/ui/icon_supply.png`, `assets/buildings/shelter.png`)
- **Specialist Unit Role:** **Pyro Heavy / Flamethrower** (`assets/units/player/specialist_sheet.png`)
- **Spritesheet Convention:** Uniform `4×4` grid per unit (`cols=4, rows=4`, equal cell sizes, feet aligned to bottom-center of every cell):
  - **Row 0:** Idle (4 frames)
  - **Row 1:** Walk / Move (4 frames)
  - **Row 2:** Attack — or Gather/Build for Worker (4 frames)
  - **Row 3:** Death (4 frames)
  - Standard units: `512×512` (`128×128` cells); Hero (`~1.2×`) & Brute (`~1.4×`): `640×640` (`160×160` cells).
  - Facing **RIGHT** by default (Godot flips horizontally via `flip_h = true` for left), transparent `RGBA` PNG, **zero baked text** in any sprite or UI image.
- **3D Micro-Voxel Open-World RTS Standards (`assets/models_3d/`):**
  - **Scale & Origin:** World/building/fortification voxel size = **`0.20m`** (`20` voxels = `4.0m` tile; characters = `0.06m/vox`). Every prop/wall/building sits flush on **`Y = 0.0`**, centered at `(X=0, Z=0)` inside its `4.0 × 4.0m` tile (`X, Z ∈ [-2.0, +2.0]`, or `8.0 × 4.0m` for `2×1` gates `X ∈ [-4.0, +4.0]`). Matching MagicaVoxel `.vox` sources live under `assets/models_3d/vox/`.
  - **Auto-Tiling Wall Axis & Rotation Convention (Right-Handed Y-Up Godot):**
    - Straight walls connect **`-X` ↔ `+X`** with exterior facing **`-Z`** (`Z ∈ [-0.8, 0.0]`) and inner defender walkway on **`+Z`** (`Z ∈ [0.0, +1.0]`, deck `Y = 1.2–1.4m`).
    - Perimeter orientation: **North = `0°`**, **East = `-90°`**, **South = `180°`**, **West = `+90°`**.
    - Connectors: **Corner** connects `+X` & `+Z` (NW=`0°`, NE=`-90°`, SE=`180°`, SW=`+90°`); **T-Junction** connects `-X, +X, +Z`; **Cross** connects `±X, ±Z`; **Endcap** connects `-X` and caps toward `+X` (mirror `scale.x = -1` if capping a `-X` terminal edge).
    - **Verification Sheet:** `assets/reference/voxel_walls_sheet.png` (5×5 snapped square forts for both Tier 1 Wood and Tier 2 Concrete snapped directly to untouched `barricade_wall_straight.glb`).
- **Naming Convention:** All registered 2D & 3D assets use lowercase `snake_case` paths. Never rename/move/resize registered paths without marking `UPDATED` in Section 3 and logging `old -> new` in Section 4.

---

## Section 2: Asset Requests

*(Game Agent adds new asset requests or revision requests here as checklist items and logs them tagged `[Game Chat]` in Section 4. Asset Agent checks them off once fulfilled.)*

- [x] `[Game Chat]` Initial Sync: Push all 68 existing ready assets into `assets/` (plus `assets/manifest.json`) and merge the complete Section 1 art specs & Section 3 Ready Asset Registry from the Asset Chat into this file. *(Fulfilled by `[Asset Chat]` on 2026-12-30.)*
- [ ] `[Game Chat]` **Stylized Faceted Low-Poly Upgrade for Walls, Spikes & Existing Units (Keep Buildings Untouched!)**:
  - **Art Direction:** Upgrade **walls, fortifications, spikes/traps, and ALL characters/units** from blocky voxel cubes to **clean stylized flat-shaded low-poly 3D** (BrainchildPL low-poly RTS style: tapered hexagonal/octagonal sharpened timber logs, beveled planks, chamfered sloped concrete barriers, sharp pointed conical spikes, beveled limbs/armor/weapons, warm matte flat-shaded facets). **Do NOT alter existing buildings** — user confirmed buildings are already great!
  - **Fortifications & Spikes to Restyle in-place (mark `UPDATED` in Section 3; keep EXACT filenames, `4.0m` grid, `8.0m` gates, `Y=0.0` origin, and door hinge pivots):**
    - Tier 1 Wood: `wall_wood_straight.glb`, `wall_wood_corner.glb`, `wall_wood_t_junction.glb`, `wall_wood_cross.glb`, `wall_wood_endcap.glb`, `wall_wood_gate_frame.glb`, `wall_wood_gate_door_left.glb`, `wall_wood_gate_door_right.glb`, `wall_wood_damaged.glb`, `tower_wood_watchtower.glb`
    - Tier 2 Concrete: `barricade_wall_straight.glb`, `barricade_wall_corner_snap.glb`, `barricade_wall_t_junction.glb`, `barricade_wall_cross.glb`, `barricade_wall_endcap.glb`, `barricade_wall_rampart.glb`, `barricade_wall_damaged.glb`, `barricade_gate_closed.glb`, `barricade_gate_open.glb`, `watchtower_spotlight.glb`
    - Outer Traps: `fort_wood_spikes.glb` (true sharp tapered pointed stakes), `fort_barbed_wire.glb` (clean low-poly frames + faceted razor coils)
  - **Existing 6 Characters to Restyle in-place (mark `UPDATED` in Section 3; keep EXACT 7-node hierarchy `Torso/Head/ArmLeft/ArmRight/LegLeft/LegRight` for `voxel_unit_animator.gd` & same scale):**
    - Player: `char_scavenger_worker.glb`, `char_survivor_scout.glb`, `char_wall_guard.glb`
    - Zombies: `zombie_shambler.glb`, `zombie_runner.glb`, `zombie_riot_brute.glb`
- [ ] `[Game Chat]` **5 Articulated Low-Poly 3D Commander Heroes** (same clean stylized flat-shaded low-poly style, 7-node hierarchy for `voxel_unit_animator.gd`, cobalt-blue & gold commander accents) + deployables & `128×128` gold-rimmed UI portraits:
  - `assets/models_3d/models/characters/cmd_vanguard.glb` (beveled riot armor, cape/visor, sloped tower shield) + `assets/ui/portrait_cmd_vanguard.png`
  - `assets/models_3d/models/characters/cmd_engineer.glb` (beveled tech backpack, visor, wrench/carbine) + `assets/models_3d/models/fortifications/deploy_auto_turret.glb` + `assets/ui/portrait_cmd_engineer.png`
  - `assets/models_3d/models/characters/cmd_medic.glb` (combat coat, medic pack with cross emblem, stim-carbine) + `assets/ui/portrait_cmd_medic.png`
  - `assets/models_3d/models/characters/cmd_sharpshooter.glb` (angled scout hood/cloak, sleek sniper rifle, rangefinder) + `assets/ui/portrait_cmd_sharpshooter.png`
  - `assets/models_3d/models/characters/cmd_forger.glb` (stocky Dwarf-proportioned bearded scrap-smith in heavy beveled armor wielding a glowing faceted forge-hammer) + `assets/models_3d/models/fortifications/deploy_molten_anvil.glb` (blazing emissive portable forge/anvil) + `assets/ui/portrait_cmd_forger.png`
- [ ] `[Game Chat]` **Missing 3D Progression Buildings, Torches, Enemies & Open-World Terrain Tiles** (buildings keep approved voxel style; enemies/torches match clean low-poly style; `Y=0.0` grounded; tiles `4.0 × 0.4 × 4.0m`):
  - Buildings: `hq_wood_hall.glb` (Tier 1 wood HQ), `hq_fortress_tier3.glb` (Tier 3 armored command fortress), `shelter_wood_cabin.glb` (Tier 1 wooden cabin), `barracks_camp.glb` (troop training barracks)
  - Night Lighting Props: `prop_campfire.glb` & `prop_torch_post.glb` (emissive warm flame facets for dark nights)
  - Enemies: `zombie_spitter.glb` (clean low-poly 7-node articulated acid spitter with emissive toxic green sacs), `zombie_hive_3d.glb` & `zombie_hive_destroyed_3d.glb` (blighted spawner nest)
  - Open-World Terrain Tiles (`4.0 × 0.4 × 4.0m` seamless): `tile_grass_wild.glb`, `tile_dirt_path.glb`, `tile_blight_ground.glb`, `tile_water_canal.glb`
- [x] `[Game Chat]` Modular 3D Wall & Fortification Pack: Deliver Tier 1 Wooden Palisade Walls (10 `.glb`/`.vox`), Tier 2 Concrete & Steel Barricade completions (8 `.glb`/`.vox`, preserving existing files), 2 outer traps (`fort_wood_spikes`, `fort_barbed_wire`), 6 `128×128` UI build-card portraits, snapped-fort verification sheet (`assets/reference/voxel_walls_sheet.png`), and complete 3D Models Registry (`.glb`). *(Fulfilled by `[Asset Chat]` on 2026-12-30.)*

---

## Section 3: Ready Asset Registry

*(Valid statuses: `READY`, `UPDATED`, `DEPRECATED`. All 2D sprites/UI verified RGBA with 0 alpha/border errors and zero baked text; all 49 `.glb` + `.vox` 3D assets verified binary-clean.)*

### 2D Sprites, Terrain, VFX & UI (74 Assets)

| Status | Category | Path | Dimensions (px) | Grid / Footprint | Notes |
|---|---|---|---|---|---|
| `READY` | Terrain (Tile) | `assets/terrain/ground_main_1.png` | `128×128` | `1×1` tile (seamless) | Opaque RGB; cracked concrete & wild city grass |
| `READY` | Terrain (Tile) | `assets/terrain/ground_main_2.png` | `128×128` | `1×1` tile (seamless) | Opaque RGB; overgrown concrete slab variation |
| `READY` | Terrain (Tile) | `assets/terrain/ground_dirt.png` | `128×128` | `1×1` tile (seamless) | Opaque RGB; cleared packed earth / compound path |
| `READY` | Terrain (Tile) | `assets/terrain/ground_blight.png` | `128×128` | `1×1` tile (seamless) | Opaque RGB; infested dark sludge & toxic green blight veins |
| `READY` | Terrain (Tile) | `assets/terrain/ground_water.png` | `128×128` | `1×1` tile (seamless) | Opaque RGB; impassable flooded urban canal water |
| `READY` | Terrain (Prop) | `assets/terrain/obstacle_rock_1.png` | `128×128` | `1×1` tile | Transparent RGBA; collapsed concrete & brick rubble obstacle |
| `READY` | Terrain (Prop) | `assets/terrain/obstacle_rock_2.png` | `128×128` | `1×1` tile | Transparent RGBA; jagged highway slab & rebar obstacle |
| `READY` | Terrain (Prop) | `assets/terrain/prop_ruin_1.png` | `256×256` | `2×2` tiles | Transparent RGBA; ruined brick corner & abandoned police cruiser |
| `READY` | Resource (Wood) | `assets/resources/resource_wood_1.png` | `128×128` | `1×1` tile | Transparent RGBA; overgrown urban pine tree & salvage logs |
| `READY` | Resource (Wood) | `assets/resources/resource_wood_2.png` | `128×128` | `1×1` tile | Transparent RGBA; twin urban trees & stacked lumber |
| `READY` | Resource (Wood) | `assets/resources/resource_wood_depleted.png` | `128×128` | `1×1` tile | Transparent RGBA; chopped tree stumps & woodchips |
| `READY` | Resource (Scrap) | `assets/resources/resource_primary_full.png` | `256×256` | `2×2` tiles | Transparent RGBA; rich urban scrap heap & wrecked car |
| `READY` | Resource (Scrap) | `assets/resources/resource_primary_depleted.png` | `256×256` | `2×2` tiles | Transparent RGBA; stripped rusted car chassis skeleton |
| `READY` | Building | `assets/buildings/hq_tier1.png` | `384×384` | `3×3` tiles | Transparent RGBA; Command HQ Tier 1 (urban firehouse, blue banners) |
| `READY` | Building | `assets/buildings/hq_tier2.png` | `384×384` | `3×3` tiles | Transparent RGBA; Command Fortress Tier 2 (armored penthouse, turrets, beacon) |
| `READY` | Building | `assets/buildings/shelter.png` | `256×256` | `2×2` tiles | Transparent RGBA; Supply Shelter apartment (+population cap) |
| `READY` | Building | `assets/buildings/barracks.png` | `384×384` | `3×3` tiles | Transparent RGBA; Tactical Combat Barracks depot (trains combat units) |
| `READY` | Building | `assets/buildings/armory.png` | `256×256` | `2×2` tiles | Transparent RGBA; Scrap Armory & Tech Foundry (upgrades + Specialist unlock) |
| `READY` | Building | `assets/buildings/watchtower.png` | `256×288` | `2×2` tiles | Transparent RGBA; Defensive Spotlight Guard Watchtower (extra vertical headroom) |
| `READY` | Building | `assets/buildings/wall_segment.png` | `128×128` | `1×1` tile | Transparent RGBA; Modular defensive barricade wall with blue stripe |
| `READY` | Building | `assets/buildings/gate_closed.png` | `256×192` | `2×1` tiles | Transparent RGBA; Checkpoint Gate closed with golden alarm bell |
| `READY` | Building | `assets/buildings/gate_open.png` | `256×192` | `2×1` tiles | Transparent RGBA; Checkpoint Gate open with clear asphalt roadway |
| `READY` | Building | `assets/buildings/construction_site.png` | `256×256` | `2×2` tiles | Transparent RGBA; Active construction scaffolding & concrete foundation |
| `READY` | Building | `assets/buildings/building_rubble.png` | `256×256` | `2×2` tiles | Transparent RGBA; Destroyed smoldering building ruins |
| `READY` | Enemy Structure | `assets/enemies/zombie_hive.png` | `384×384` | `3×3` tiles | Transparent RGBA; Infested urban zombie spawner nest with glowing green cysts |
| `READY` | Enemy Structure | `assets/enemies/zombie_hive_destroyed.png` | `384×384` | `3×3` tiles | Transparent RGBA; Cleared/destroyed charred zombie hive crater |
| `READY` | Player Unit | `assets/units/player/worker_sheet.png` | `512×512` | `4×4` (`128×128` cells) | Facing RIGHT; blue accents; Row0=Idle, Row1=Walk, Row2=Gather/Build, Row3=Death |
| `READY` | Player Unit | `assets/units/player/melee_sheet.png` | `512×512` | `4×4` (`128×128` cells) | Facing RIGHT; Riot Shield Tank (blue shield/trim); Row0–3 standard |
| `READY` | Player Unit | `assets/units/player/ranged_sheet.png` | `512×512` | `4×4` (`128×128` cells) | Facing RIGHT; Rifleman (blue beret/shoulders, muzzle flash); Row0–3 standard |
| `READY` | Player Unit | `assets/units/player/specialist_sheet.png` | `512×512` | `4×4` (`128×128` cells) | Facing RIGHT; Pyro Heavy Flamer (blue tanks, flame jet); Row0–3 standard |
| `READY` | Player Unit | `assets/units/player/hero_sheet.png` | `640×640` | `4×4` (`160×160` cells) | Facing RIGHT; ~1.2× Commander Hero (blue cape, visor, heavy shotgun); Row0–3 standard |
| `READY` | Zombie Unit | `assets/units/zombies/zombie_walker_sheet.png` | `512×512` | `4×4` (`128×128` cells) | Facing RIGHT; slow shambler zombie; Row0=Idle, Row1=Walk, Row2=Attack, Row3=Death |
| `READY` | Zombie Unit | `assets/units/zombies/zombie_runner_sheet.png` | `512×512` | `4×4` (`128×128` cells) | Facing RIGHT; fast hunched red-hoodie sprinter; Row0–3 standard |
| `READY` | Zombie Unit | `assets/units/zombies/zombie_brute_sheet.png` | `640×640` | `4×4` (`160×160` cells) | Facing RIGHT; ~1.4× towering SWAT tank brute (ground slam); Row0–3 standard |
| `READY` | Zombie Unit | `assets/units/zombies/zombie_spitter_sheet.png` | `512×512` | `4×4` (`128×128` cells) | Facing RIGHT; ranged acid spitter (glowing green sacs/spit); Row0–3 standard |
| `READY` | VFX | `assets/vfx/proj_ranged.png` | `64×32` | Static | Transparent RGBA; player tracer bullet facing right |
| `READY` | VFX | `assets/vfx/proj_tower.png` | `64×32` | Static | Transparent RGBA; watchtower heavy tracer shell facing right |
| `READY` | VFX | `assets/vfx/proj_acid.png` | `64×32` | Static | Transparent RGBA; zombie spitter glowing toxic acid projectile facing right |
| `READY` | VFX | `assets/vfx/fx_hit_sheet.png` | `256×64` | `4×1` (`64×64` cells) | Transparent RGBA; 4-frame horizontal ballistic spark impact strip |
| `READY` | VFX | `assets/vfx/fx_acid_splat_sheet.png` | `256×64` | `4×1` (`64×64` cells) | Transparent RGBA; 4-frame horizontal toxic acid splash strip |
| `READY` | VFX | `assets/vfx/fx_explosion_sheet.png` | `640×128` | `5×1` (`128×128` cells) | Transparent RGBA; 5-frame horizontal explosion & smoke strip |
| `READY` | VFX | `assets/vfx/fx_blood_decal.png` | `128×128` | Static | Transparent RGBA; subtle dark crimson/infected ground splatter decal |
| `READY` | UI (Status Icon) | `assets/ui/icon_wood.png` | `64×64` | Static | Transparent RGBA; Wood resource icon (no text) |
| `READY` | UI (Status Icon) | `assets/ui/icon_primary.png` | `64×64` | Static | Transparent RGBA; Scrap resource icon (no text) |
| `READY` | UI (Status Icon) | `assets/ui/icon_supply.png` | `64×64` | Static | Transparent RGBA; Supply / population icon (blue accent, no text) |
| `READY` | UI (Status Icon) | `assets/ui/icon_wave.png` | `64×64` | Static | Transparent RGBA; Zombie wave alert icon (no text) |
| `READY` | UI (Command Icon) | `assets/ui/icon_move.png` | `64×64` | Static | Transparent RGBA; Move command arrow icon (no text) |
| `READY` | UI (Command Icon) | `assets/ui/icon_attack.png` | `64×64` | Static | Transparent RGBA; Attack command crosshair icon (no text) |
| `READY` | UI (Command Icon) | `assets/ui/icon_stop.png` | `64×64` | Static | Transparent RGBA; Stop command halt icon (no text) |
| `READY` | UI (Command Icon) | `assets/ui/icon_build.png` | `64×64` | Static | Transparent RGBA; Build command icon (no text) |
| `READY` | UI (Command Icon) | `assets/ui/icon_repair.png` | `64×64` | Static | Transparent RGBA; Repair command wrench/spark icon (no text) |
| `READY` | UI (Command Icon) | `assets/ui/icon_upgrade.png` | `64×64` | Static | Transparent RGBA; Upgrade command golden chevrons icon (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_hq.png` | `128×128` | Static | Transparent RGBA; Command HQ build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_shelter.png` | `128×128` | Static | Transparent RGBA; Supply Shelter build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_barracks.png` | `128×128` | Static | Transparent RGBA; Combat Barracks build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_armory.png` | `128×128` | Static | Transparent RGBA; Scrap Armory build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_watchtower.png` | `128×128` | Static | Transparent RGBA; Watchtower build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_wall.png` | `128×128` | Static | Transparent RGBA; Barricade Wall build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_gate.png` | `128×128` | Static | Transparent RGBA; Checkpoint Gate build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_wall_wood.png` | `128×128` | Static | Transparent RGBA; Tier 1 Wooden Palisade Wall build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_gate_wood.png` | `128×128` | Static | Transparent RGBA; Tier 1 Wooden Fort Gatehouse build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_watchtower_wood.png` | `128×128` | Static | Transparent RGBA; Tier 1 Wooden Corner Watchtower build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_wall_concrete.png` | `128×128` | Static | Transparent RGBA; Tier 2 Reinforced Concrete Barricade/Rampart portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_spikes.png` | `128×128` | Static | Transparent RGBA; Wooden Anti-Zombie Spike Trap build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_barbed_wire.png` | `128×128` | Static | Transparent RGBA; Barbed Wire Slowdown Trap build-card portrait (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_worker.png` | `128×128` | Static | Transparent RGBA; Worker portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_melee.png` | `128×128` | Static | Transparent RGBA; Riot Melee Tank portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_ranged.png` | `128×128` | Static | Transparent RGBA; Rifleman portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_specialist.png` | `128×128` | Static | Transparent RGBA; Pyro Specialist portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_hero.png` | `128×128` | Static | Transparent RGBA; Commander Hero gold-rimmed portrait card (no text) |
| `READY` | UI (9-Slice Frame) | `assets/ui/ui_panel_frame.png` | `96×96` | 9-slice (`12px` margin) | Transparent RGBA; dark riveted steel HUD panel frame (no text) |
| `READY` | UI (Minimap Frame) | `assets/ui/ui_minimap_frame.png` | `256×256` | Transparent cutout | Transparent RGBA; steel radar bezel with blue corner brackets (no text) |
| `READY` | UI (9-Slice Button) | `assets/ui/ui_button_normal.png` | `96×48` | 9-slice (`10px` margin) | Transparent RGBA; dark steel button normal state (no text) |
| `READY` | UI (9-Slice Button) | `assets/ui/ui_button_hover.png` | `96×48` | 9-slice (`10px` margin) | Transparent RGBA; highlighted blue-steel button hover state (no text) |

---

### 3D Models Registry (`.glb`) — 49 Models (Matching `.vox` Sources in `assets/models_3d/vox/`)

*(All world models use `0.20m` voxels with ground origin `Y = 0.0` and `KHR_materials_emissive_strength`; articulated characters use `0.06m` voxels with 7 hierarchical nodes.)*

| Status | Category | Path | Bounds `W×H×D` (m) | Snap Grid | Notes |
|---|---|---|---|---|---|
| `READY` | Building | `assets/models_3d/models/buildings/hq_fire_station.glb` | `7.2 × 7.6 × 5.2` | `free` (`2×2` tiles) | Command HQ firehouse; `min=[-3.6,0,-2.6]`, emissive windows |
| `READY` | Building | `assets/models_3d/models/buildings/med_clinic_tent.glb` | `4.8 × 3.2 × 4.0` | `free` | Medical field clinic tent; `min=[-2.4,0,-2.0]` |
| `READY` | Building | `assets/models_3d/models/buildings/rooftop_greenhouse.glb` | `5.0 × 3.0 × 4.0` | `free` | Survivor food/supply greenhouse; `min=[-2.5,0,-2.0]` |
| `READY` | Building | `assets/models_3d/models/buildings/scrap_foundry.glb` | `6.4 × 4.0 × 4.4` | `free` | Scrap Armory / Foundry with emissive furnace; `min=[-3.2,0,-2.2]` |
| `READY` | Building | `assets/models_3d/models/buildings/shelter_apartment.glb` | `4.8 × 7.6 × 4.4` | `free` | Multi-story Supply Shelter apartment; `min=[-2.4,0,-2.2]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_straight.glb` | `4.0 × 2.6 × 2.0` | `4.0m` (`1×1`) | Straight `-X`↔`+X`, ext `-Z`, walkway `+Z`, torch; `min=[-2,0,-1] max=[2,2.6,1]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_corner.glb` | `3.0 × 2.8 × 3.0` | `4.0m` (`1×1`) | 90° L-corner (`+X` & `+Z`), NW=`0°`, NE=`-90°`, SE=`180°`, SW=`+90°`; `min=[-1,0,-1] max=[2,2.8,2]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_t_junction.glb` | `4.0 × 2.8 × 2.8` | `4.0m` (`1×1`) | T-junction (`-X`, `+X`, `+Z`); `min=[-2,0,-0.8] max=[2,2.8,2]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_cross.glb` | `4.0 × 3.0 × 4.0` | `4.0m` (`1×1`) | 4-way cross (`±X`, `±Z`); `min=[-2,0,-2] max=[2,3.0,2]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_endcap.glb` | `3.0 × 3.2 × 2.0` | `4.0m` (`1×1`) | Terminal bastion pillar (`-X` connector, caps `+X`); `min=[-2,0,-1] max=[1,3.2,1]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_gate_frame.glb` | `8.0 × 4.6 × 2.2` | `8.0m` (`2×1`) | Twin stone/wood fort gatehouse arch, braziers, brass bell; `2.8×2.2m` opening; `min=[-4,0,-1.2]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_gate_door_left.glb` | `1.4 × 2.2 × 0.4` | Hinge child | Left hinged door pivoted at `X=0` (`[0,1.4]`); mount at `(-1.4,0,-0.4)` on frame, open `rot.y = 0°→-95°` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_gate_door_right.glb` | `1.4 × 2.2 × 0.4` | Hinge child | Right hinged door pivoted at `X=0` (`[-1.4,0]`); mount at `(+1.4,0,-0.4)` on frame, open `rot.y = 0°→+95°` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_damaged.glb` | `4.0 × 2.6 × 2.0` | `4.0m` (`1×1`) | Splintered/breached palisade with intact `±2.0m` connectors; `min=[-2,0,-1] max=[2,2.6,1]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/tower_wood_watchtower.glb` | `4.0 × 6.4 × 4.0` | `4.0m` (`1×1`) | Chamfered timber bastion base (`±2.0m` flush on all 4 edges) + lookout deck, ladder & searchlight |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_straight.glb` | `4.0 × 2.6 × 2.0` | `4.0m` (`1×1`) | *(Existing, untouched)* Concrete Jersey base + steel/wood parapet + inner catwalk (`-X`↔`+X`) |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_corner.glb` | `4.0 × 2.8 × 4.0` | `4.0m` (`1×1`) | *(Existing, untouched)* Legacy outer-edge L-corner; use `barricade_wall_corner_snap.glb` for exact flush auto-tiling |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_corner_snap.glb` | `3.0 × 2.8 × 3.0` | `4.0m` (`1×1`) | Centered 90° L-corner (`+X` & `+Z`) snapping 100% flush to `barricade_wall_straight.glb` (`min=[-1,0,-1] max=[2,2.8,2]`) |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_t_junction.glb` | `4.0 × 2.8 × 3.0` | `4.0m` (`1×1`) | Concrete/steel T-junction (`-X`, `+X`, `+Z`) with blue accent stripe (`min=[-2,0,-1] max=[2,2.8,2]`) |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_cross.glb` | `4.0 × 2.8 × 4.0` | `4.0m` (`1×1`) | Concrete/steel 4-way cross (`±X`, `±Z`); `min=[-2,0,-2] max=[2,2.8,2]` |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_endcap.glb` | `3.2 × 2.8 × 2.0` | `4.0m` (`1×1`) | Concrete bunker terminal pier with hazard stripes & barbed wire (`-X` connector, caps `+X`) |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_rampart.glb` | `4.0 × 2.6 × 2.4` | `4.0m` (`1×1`) | Straight barricade with elevated sandbag firing deck, ammo crate, blue banner & rear steel ladder |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_damaged.glb` | `4.0 × 2.6 × 2.0` | `4.0m` (`1×1`) | Cracked concrete & bent rebar breached wall with intact `±2.0m` connectors |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_gate_closed.glb` | `8.0 × 4.8 × 2.6` | `8.0m` (`2×1`) | Armored steel checkpoint gate (closed), floodlights & bell; snaps flush to `barricade_wall_straight.glb` |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_gate_open.glb` | `8.0 × 4.8 × 2.6` | `8.0m` (`2×1`) | Armored steel checkpoint gate (open roadway), floodlights & bell; snaps flush to `barricade_wall_straight.glb` |
| `READY` | Fortification (Legacy) | `assets/models_3d/models/fortifications/checkpoint_gatehouse.glb` | `6.4 × 4.8 × 2.8` | `free` | *(Existing, untouched)* Standalone `6.4m` checkpoint gatehouse |
| `READY` | Fortification (Tower) | `assets/models_3d/models/fortifications/watchtower_spotlight.glb` | `3.2 × 6.8 × 3.2` | `4.0m` (`1×1`) | *(Existing, untouched)* Steel spotlight guard watchtower |
| `READY` | Fortification (Trap) | `assets/models_3d/models/fortifications/fort_wood_spikes.glb` | `4.0 × 2.0 × 1.6` | `4.0m` (`1×1`) | Sharpened X-crossed timber anti-zombie spike barricade (`-Z` exterior); `min=[-2,0,-0.8] max=[2,2.0,0.8]` |
| `READY` | Fortification (Trap) | `assets/models_3d/models/fortifications/fort_barbed_wire.glb` | `4.0 × 1.2 × 1.2` | `4.0m` (`1×1`) | Military steel & coiled razor-wire slowdown obstacle; `min=[-2,0,-0.6] max=[2,1.2,0.6]` |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_scavenger_worker.glb` | `1.08 × 2.22 × 1.26` | `free` | `0.06m/vox` 7-node articulated worker |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_survivor_scout.glb` | `1.02 × 2.16 × 1.20` | `free` | `0.06m/vox` 7-node articulated survivor scout |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_wall_guard.glb` | `1.02 × 2.22 × 1.20` | `free` | `0.06m/vox` 7-node articulated wall guard |
| `READY` | Character (Zombie) | `assets/models_3d/models/characters/zombie_shambler.glb` | `0.90 × 1.98 × 0.84` | `free` | `0.06m/vox` 7-node articulated shambler zombie |
| `READY` | Character (Zombie) | `assets/models_3d/models/characters/zombie_runner.glb` | `0.90 × 1.62 × 0.90` | `free` | `0.06m/vox` 7-node articulated sprinter zombie |
| `READY` | Character (Zombie) | `assets/models_3d/models/characters/zombie_riot_brute.glb` | `1.62 × 2.58 × 0.72` | `free` | `0.06m/vox` 7-node articulated heavy riot brute |
| `READY` | Vehicle | `assets/models_3d/models/vehicles/vehicle_armored_pickup.glb` | `2.4 × 2.0 × 4.6` | `free` | Armored survivor pickup truck |
| `READY` | Vehicle | `assets/models_3d/models/vehicles/vehicle_police_cruiser.glb` | `2.4 × 1.8 × 4.6` | `free` | Abandoned city police cruiser |
| `READY` | Vehicle | `assets/models_3d/models/vehicles/vehicle_wrecked_sedan.glb` | `2.4 × 1.6 × 4.0` | `free` | Rusted wrecked sedan (scrap salvage / cover) |
| `READY` | Prop | `assets/models_3d/models/props/prop_burn_barrel.glb` | `1.0 × 2.2 × 1.0` | `free` | Flaming burn barrel (emissive fire) |
| `READY` | Prop | `assets/models_3d/models/props/prop_concrete_roadblock.glb` | `3.6 × 1.0 × 1.6` | `free` | Concrete highway Jersey roadblock |
| `READY` | Prop | `assets/models_3d/models/props/prop_dead_tree.glb` | `2.0 × 3.2 × 2.0` | `free` | Dead urban tree |
| `READY` | Prop | `assets/models_3d/models/props/prop_dumpster.glb` | `2.8 × 1.8 × 2.0` | `free` | Urban metal trash dumpster |
| `READY` | Prop | `assets/models_3d/models/props/prop_overgrown_tree.glb` | `2.4 × 4.6 × 2.4` | `free` | Overgrown city tree (wood harvestable) |
| `READY` | Prop | `assets/models_3d/models/props/prop_rubble_pile.glb` | `2.6 × 1.6 × 2.2` | `free` | Concrete & brick rubble pile |
| `READY` | Prop | `assets/models_3d/models/props/prop_streetlamp.glb` | `0.6 × 4.6 × 1.0` | `free` | Urban streetlamp (emissive warm light) |
| `READY` | Prop | `assets/models_3d/models/props/prop_supply_crates.glb` | `2.4 × 1.6 × 1.8` | `free` | Stacked military/wooden supply crates |
| `READY` | Tile (GridMap) | `assets/models_3d/models/tiles/tile_asphalt_road.glb` | `4.0 × 0.4 × 4.0` | `4.0m` (`1×1`) | Seamless modular asphalt road tile |
| `READY` | Tile (GridMap) | `assets/models_3d/models/tiles/tile_sidewalk_curb.glb` | `4.0 × 0.4 × 4.0` | `4.0m` (`1×1`) | Seamless modular sidewalk & curb tile |
| `READY` | Tile (GridMap) | `assets/models_3d/models/tiles/tile_overgrown_lot.glb` | `4.0 × 0.6 × 4.0` | `4.0m` (`1×1`) | Seamless modular overgrown lot tile |

*(Additional preserved files also synced in repo: `assets/manifest.json`, visual references & contact sheets in `assets/reference/` including `voxel_walls_sheet.png`, 6 bonus text-free UI icons in `assets/ui/extras/`, and matching MagicaVoxel `.vox` sources for all 49 models in `assets/models_3d/vox/`.)*

---

## Section 4: Recent Changes

- **2026-12-30 `[Game Chat]`:** Updated Section 2 & `instructions/GAME_DESIGN.md` per user art direction: keep all existing **buildings** untouched, while upgrading **walls/fortifications, spikes/traps, existing 6 characters, and the 5 new Commanders** to a **clean stylized flat-shaded low-poly 3D** style (BrainchildPL RTS reference — tapered hexagonal/octagonal timber logs, beveled planks/armor, sharp pointed conical spikes, chamfered concrete barriers — NOT blocky voxel cubes) while keeping exact filenames, `4.0m` snap grid, `Y=0.0` origin, and 7-node character animation hierarchy.
- **2026-12-30 `[Game Chat]`:** Pulled and verified commit `259011b` (20 modular 3D wall fortifications + 6 build portraits + 49-model 3D registry — zero seam gaps on `voxel_walls_sheet.png`). Updated `instructions/GAME_DESIGN.md` and `instructions/GAME_STATUS.md` with finalized 3D Infinite Open-World design (chunk streaming + frustum/occlusion culling, no classic minimap, Day/Night darkness & horde threat, Tier 1 Wood → Tier 2 Concrete → Tier 3 Fortress, and 5 Commander classes: Vanguard, Field Engineer, Combat Medic, Sharpshooter, and Dwarf-style Forger, with unlimited Commanders after HQ Tier 3). Added Section 2 requests for the 5 articulated 3D Commander models + deployables/portraits and missing Tier 1/3 buildings, torches, Spitter/Hive, and natural terrain tiles.
- **2026-12-30 `[Asset Chat]`:** Added complete **Modular 3D Wall & Fortification Pack** (`20` new `.glb` + `.vox` files in `assets/models_3d/{models,vox}/fortifications/` on exact `4.0m` grid / `0.20m` voxels / `Y=0.0`, keeping all 4 existing fortification files untouched): **Tier 1 Wood** (`wall_wood_straight`, `wall_wood_corner`, `wall_wood_t_junction`, `wall_wood_cross`, `wall_wood_endcap`, `wall_wood_gate_frame`, hinged `wall_wood_gate_door_left`/`right`, `wall_wood_damaged`, `tower_wood_watchtower`), **Tier 2 Concrete** (`barricade_wall_corner_snap` flush with existing `barricade_wall_straight.glb`, `barricade_wall_t_junction`, `barricade_wall_cross`, `barricade_wall_endcap`, `barricade_wall_rampart`, `barricade_wall_damaged`, `barricade_gate_closed`, `barricade_gate_open`), and **Outer Traps** (`fort_wood_spikes`, `fort_barbed_wire`); generated 6 `128×128` RGBA build-card icons (`portrait_wall_wood.png`, `portrait_gate_wood.png`, `portrait_watchtower_wood.png`, `portrait_wall_concrete.png`, `portrait_spikes.png`, `portrait_barbed_wire.png`), rendered snapped-fort verification sheet (`assets/reference/voxel_walls_sheet.png`), and added the full 49-model **3D Models Registry (`.glb`)** to Section 3.
- **2026-12-30 `[Asset Chat]`:** Initial asset push — synced all 68 verified RTS PNG assets (`terrain/`, `resources/`, `buildings/`, `enemies/`, `units/`, `vfx/`, `ui/`), `assets/manifest.json`, style reference renders & contact sheets (`assets/reference/`), and preserved 3D sources/bonus icons (`assets/models_3d/`, `assets/ui/extras/`) to `main`; populated Section 1 locked specs, Section 3 Ready Asset Registry, checked off Section 2 Initial Sync, and updated `instructions/ASSET_GUIDE.md`.
- **2026-12-30 `[Game Chat]`:** Initialized public GitHub repository `moshi-prog/zombie-survival-rts`, created `GEMINI.md`, `ASSET_SYNC.md`, and the `instructions/` onboarding folder. Godot `4.8.stable` + export templates are installed and verified. Ready to scaffold `game/` as soon as `[Asset Chat]` pushes `assets/` and merges the 68-asset registry into Section 3.
