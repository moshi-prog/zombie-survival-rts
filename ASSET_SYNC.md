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
- **Resource Names (main resources + food + supply):**
  - **Wood (`wood`):** Salvaged timber & overgrown city trees (`assets/ui/icon_wood.png`, `assets/resources/resource_wood_*.png`)
  - **Scrap (`primary`):** Urban scrap metal salvaged from rusted cars & wreckage (`assets/ui/icon_primary.png`, `assets/resources/resource_primary_*.png`)
  - **Food (`food`):** Livestock food produced by human farms (`assets/ui/icon_food.png`, `assets/models_3d/models/buildings/farm_cattle_ranch.glb`, `farm_chicken_coop.glb`, `farm_pig_pen.glb`)
  - **Supply:** Survivor population cap raised by Supply Shelters (`assets/ui/icon_supply.png`, `assets/buildings/shelter.png`)
- **Specialist Unit Role:** **Pyro Heavy / Flamethrower** (`assets/units/player/specialist_sheet.png`)
- **Spritesheet Convention:** Uniform `4×4` grid per unit (`cols=4, rows=4`, equal cell sizes, feet aligned to bottom-center of every cell):
  - **Row 0:** Idle (4 frames)
  - **Row 1:** Walk / Move (4 frames)
  - **Row 2:** Attack — or Gather/Build for Worker (4 frames)
  - **Row 3:** Death (4 frames)
  - Standard units: `512×512` (`128×128` cells); Hero (`~1.2×`) & Brute (`~1.4×`): `640×640` (`160×160` cells).
  - Facing **RIGHT** by default (Godot flips horizontally via `flip_h = true` for left), transparent `RGBA` PNG, **zero baked text** in any sprite or UI image.
- **3D Open-World RTS Standards (`assets/models_3d/`):**
  - **Hybrid Art Direction:** Existing approved **3D Buildings** (`hq_fire_station.glb`, `shelter_apartment.glb`, `scrap_foundry.glb`, `med_clinic_tent.glb`, `rooftop_greenhouse.glb`) and the **3 new Livestock Farm Buildings** (`farm_cattle_ranch.glb`, `farm_chicken_coop.glb`, `farm_pig_pen.glb`) use the approved **micro-voxel building style**. **Walls/Fortifications, Watchtowers, Spikes/Traps, Deployables, the 5-Seat Army Jeep, and ALL 22 Characters/Units (8 human troops + 6 human Commander variants + 7 zombies incl. 3 gray/off-white variants + Zombie Overlord Commander)** use **stylized flat-shaded low-poly 3D** (BrainchildPL RTS reference: crisp flat-shaded polygonal facets, tapered 6–8 sided logs with sharpened conical tips, beveled planks, chamfered sloped concrete Jersey barriers, sharp pointed wooden X-spikes, helical metallic barbed wire, beveled armor/weapons, warm matte roughness `0.86`, metal `0.65`, and `KHR_materials_emissive_strength`).
  - **Scale, Origin & Grid:** Every fortification/prop rests flush on **`Y = 0.0`**, centered at `(X=0, Z=0)` inside its **`4.0 × 4.0m`** snap tile (`X, Z ∈ [-2.0, +2.0]`, or **`8.0 × 4.0m`** for `2×1` gates `X ∈ [-4.0, +4.0]`).
  - **Auto-Tiling Wall Axis & Rotation Convention (Right-Handed Y-Up Godot):**
    - Straight walls connect **`-X` ↔ `+X`** with exterior facing **`-Z`** (`Z ∈ [-0.85, 0.0]`) and inner defender walkway on **`+Z`** (`Z ∈ [0.0, +1.0]`, deck `Y = 1.24–1.34m`).
    - Perimeter orientation: **North = `0°`**, **East = `-90°`**, **South = `180°`**, **West = `+90°`**.
    - Connectors: **Corner** connects `+X` & `+Z` (NW=`0°`, NE=`-90°`, SE=`180°`, SW=`+90°`); **T-Junction** connects `-X, +X, +Z`; **Cross** connects `±X, ±Z`; **Endcap** connects `-X` and caps toward `+X` (mirror `scale.x = -1` if capping a `-X` terminal edge).
  - **Articulated 7-Node Character Convention (`voxel_unit_animator.gd`):** All 22 character `.glb` models face **`-Z` (forward)**, grounded at `Y = 0.0`, with exact 7-node hierarchy: `Root` → `Torso` → (`Head`, `ArmLeft`, `ArmRight`), plus `LegLeft`, `LegRight`.
  - **Vehicle Seat Marker Convention:** `vehicle_army_jeep.glb` includes 5 empty glTF transform nodes (`Seat_0`..`Seat_4`, imported as `Node3D` children of `vehicle_army_jeep` in Godot) for attaching up to 5 seated human units.
  - **Verification & Catalog Sheets:** `assets/reference/lowpoly_walls_sheet.png` (5×5 snapped low-poly Tier 1 Wood & Tier 2 Concrete forts + 24 individual cards), `assets/reference/lowpoly_units_commanders_sheet.png` (6 Commander variants + Medic Drone + 7 base troops/zombies + scale lineup + 6 gold-rimmed UI portraits), `assets/reference/master_catalog_buildings_world.png` (5 base buildings, 3 legacy vehicles, 3 deployables, 2 legacy forts, 8 urban props & 3 GridMap tiles), and `assets/reference/new_units_zombies_farms_sheet.png` (5 new human troops, 5-seat Army Jeep empty & loaded, 3 gray/off-white zombies, Zombie Overlord Commander, 3 livestock farms, scale lineup & 14 new UI icons/portraits).
- **Naming Convention:** All registered 2D & 3D assets use lowercase `snake_case` paths. Never rename/move/resize registered paths without marking `UPDATED` in Section 3 and logging `old -> new` in Section 4.

---

## Section 2: Asset Requests

*(Game Agent adds new asset requests or revision requests here as checklist items and logs them tagged `[Game Chat]` in Section 4. Asset Agent checks them off once fulfilled.)*

- [x] `[Game Chat]` Initial Sync: Push all 68 existing ready assets into `assets/` (plus `assets/manifest.json`) and merge the complete Section 1 art specs & Section 3 Ready Asset Registry from the Asset Chat into this file. *(Fulfilled by `[Asset Chat]` on 2026-12-30.)*
- [x] `[Game Chat]` **Stylized Faceted Low-Poly Upgrade for Walls, Spikes & Existing Units (Keep Buildings Untouched!)**:
  - **Art Direction:** Upgrade **walls, fortifications, spikes/traps, and ALL characters/units** from blocky voxel cubes to **clean stylized flat-shaded low-poly 3D** (BrainchildPL low-poly RTS style). **All 5 existing buildings kept untouched.** *(Fulfilled by `[Asset Chat]` on 2026-12-30 — all 22 fortifications/traps & 6 existing characters restyled in-place and marked `UPDATED` in Section 3; verified in `lowpoly_walls_sheet.png` and `lowpoly_units_commanders_sheet.png`.)*
- [x] `[Game Chat]` **5 Articulated Low-Poly 3D Commander Heroes** (same clean stylized flat-shaded low-poly style, 7-node hierarchy for `voxel_unit_animator.gd`, cobalt-blue & gold commander accents) + deployables (`deploy_auto_turret.glb`, `deploy_molten_anvil.glb`) & 5 gold-rimmed `128×128` UI portraits (`portrait_cmd_*.png`). *(Fulfilled by `[Asset Chat]` on 2026-12-30 — all 5 Commanders including Dwarf-proportioned Forger, 2 deployables, and 5 portraits marked `READY` in Section 3.)*
- [x] `[User / Asset Chat]` **Expansion Pack — 5 Human Troops, 5-Seat Army Jeep, 3 Gray/Off-White Zombie Variants, Zombie Overlord Commander & 3 Livestock Food Farms**:
  - 5 Human Troops (`char_melee_machete.glb`, `char_field_medic.glb`, `char_grenadier.glb`, `char_sniper.glb`, `char_flamethrower.glb`), 5-seat `vehicle_army_jeep.glb` (`Seat_0`..`Seat_4`), 3 gray & off-white zombies (`zombie_stitched_hulk.glb`, `zombie_bone_brute.glb`, `zombie_claw_mutant.glb`), `cmd_zombie_overlord.glb`, 3 micro-voxel livestock farms (`farm_cattle_ranch.glb`, `farm_chicken_coop.glb`, `farm_pig_pen.glb` + `.vox`), `assets/ui/icon_food.png`, and 13 `128×128` UI portraits. *(Fulfilled by `[Asset Chat]` on 2026-12-30; verified in `assets/reference/new_units_zombies_farms_sheet.png`.)*
- [ ] `[Game Chat]` **Missing 3D Progression Buildings, Torches, Enemies & Open-World Terrain Tiles** (buildings keep approved voxel style; enemies/torches match clean low-poly style; `Y=0.0` grounded; tiles `4.0 × 0.4 × 4.0m`):
  - Buildings: `hq_wood_hall.glb` (Tier 1 wood HQ), `hq_fortress_tier3.glb` (Tier 3 armored command fortress), `shelter_wood_cabin.glb` (Tier 1 wooden cabin), `barracks_camp.glb` (troop training barracks)
  - Night Lighting Props: `prop_campfire.glb` & `prop_torch_post.glb` (emissive warm flame facets for dark nights)
  - Enemies: ~~`zombie_spitter.glb`~~ *(DONE — delivered `READY` on 2026-12-30!)*, `zombie_hive_3d.glb` & `zombie_hive_destroyed_3d.glb` (blighted spawner nest)
  - Open-World Terrain Tiles (`4.0 × 0.4 × 4.0m` seamless): `tile_grass_wild.glb`, `tile_dirt_path.glb`, `tile_blight_ground.glb`, `tile_water_canal.glb`
- [x] `[Game Chat]` Modular 3D Wall & Fortification Pack: Deliver Tier 1 Wooden Palisade Walls (10 `.glb`/`.vox`), Tier 2 Concrete & Steel Barricade completions (8 `.glb`/`.vox`, preserving existing files), 2 outer traps (`fort_wood_spikes`, `fort_barbed_wire`), 6 `128×128` UI build-card portraits, snapped-fort verification sheet (`assets/reference/voxel_walls_sheet.png`), and complete 3D Models Registry (`.glb`). *(Fulfilled by `[Asset Chat]` on 2026-12-30.)*

---

## Section 3: Ready Asset Registry

*(Valid statuses: `READY`, `UPDATED`, `DEPRECATED`. All 2D sprites/UI verified RGBA with 0 alpha/border errors and zero baked text; all 72 `.glb` 3D assets verified binary-clean with exact 7-node hierarchy on all 22 articulated characters.)*

### 2D Sprites, Terrain, VFX & UI (94 Assets)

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
| `READY` | UI (Status Icon) | `assets/ui/icon_food.png` | `64×64` | Static | Transparent RGBA; Food resource icon (roasted meat & golden wheat, no text) |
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
| `READY` | UI (Build Portrait) | `assets/ui/portrait_farm_cattle.png` | `128×128` | Static | Transparent RGBA; Cattle Ranch (Cows) food farm build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_farm_chicken.png` | `128×128` | Static | Transparent RGBA; Chicken Coop (Chickens) food farm build-card portrait (no text) |
| `READY` | UI (Build Portrait) | `assets/ui/portrait_farm_pig.png` | `128×128` | Static | Transparent RGBA; Pig Pen (Pigs) food farm build-card portrait (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_worker.png` | `128×128` | Static | Transparent RGBA; Worker portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_melee.png` | `128×128` | Static | Transparent RGBA; Riot Melee Tank portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_ranged.png` | `128×128` | Static | Transparent RGBA; Rifleman portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_specialist.png` | `128×128` | Static | Transparent RGBA; Pyro Specialist portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_hero.png` | `128×128` | Static | Transparent RGBA; Commander Hero gold-rimmed portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_char_melee_machete.png` | `128×128` | Static | Transparent RGBA; Machete-Bat Melee troop portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_char_field_medic.png` | `128×128` | Static | Transparent RGBA; Field Medic troop portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_char_grenadier.png` | `128×128` | Static | Transparent RGBA; Grenadier troop portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_char_sniper.png` | `128×128` | Static | Transparent RGBA; Ghillie Sniper troop portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_char_flamethrower.png` | `128×128` | Static | Transparent RGBA; Flamethrower Pyro troop portrait card (no text) |
| `READY` | UI (Vehicle Portrait) | `assets/ui/portrait_vehicle_army_jeep.png` | `128×128` | Static | Transparent RGBA; 5-Seat Army Jeep transport portrait card (no text) |
| `READY` | UI (Zombie Portrait) | `assets/ui/portrait_zombie_stitched_hulk.png` | `128×128` | Static | Transparent RGBA; Gray/Off-White Stitched Hulk zombie portrait card (no text) |
| `READY` | UI (Zombie Portrait) | `assets/ui/portrait_zombie_bone_brute.png` | `128×128` | Static | Transparent RGBA; Gray/Off-White Bone Brute zombie portrait card (no text) |
| `READY` | UI (Zombie Portrait) | `assets/ui/portrait_zombie_claw_mutant.png` | `128×128` | Static | Transparent RGBA; Gray/Off-White Claw Mutant zombie portrait card (no text) |
| `READY` | UI (Boss Portrait) | `assets/ui/portrait_cmd_zombie_overlord.png` | `128×128` | Static | Transparent RGBA; Gold/crimson-rimmed Zombie Overlord Commander portrait card (no text) |
| `READY` | UI (Commander Portrait) | `assets/ui/portrait_cmd_vanguard.png` | `128×128` | Static | Transparent RGBA; Bare-headed Power-Armor Vanguard (Power Sword, Iron Halo, Storm Shield, no text) |
| `READY` | UI (Commander Portrait) | `assets/ui/portrait_cmd_vanguard_chainsword.png` | `128×128` | Static | Transparent RGBA; Bare-headed Power-Armor Vanguard (Chainsword variant, Iron Halo, Storm Shield, no text) |
| `READY` | UI (Commander Portrait) | `assets/ui/portrait_cmd_engineer.png` | `128×128` | Static | Transparent RGBA; Crimson-robed Tech-Priest Field Engineer (Cog-Axe Staff & Servo-Skull, no text) |
| `READY` | UI (Commander Portrait) | `assets/ui/portrait_cmd_medic.png` | `128×128` | Static | Transparent RGBA; White fur-mantled neon-green visor Combat Medic flanked by 2 Orb Drones (no text) |
| `READY` | UI (Commander Portrait) | `assets/ui/portrait_cmd_sharpshooter.png` | `128×128` | Static | Transparent RGBA; Peaked-cap crimson-lined Dual-Pistol Officer Sharpshooter (no text) |
| `READY` | UI (Commander Portrait) | `assets/ui/portrait_cmd_forger.png` | `128×128` | Static | Transparent RGBA; Tall heroic bearded horned-helm Forger Commander (molten hammer, no text) |
| `READY` | UI (9-Slice Frame) | `assets/ui/ui_panel_frame.png` | `96×96` | 9-slice (`12px` margin) | Transparent RGBA; dark riveted steel HUD panel frame (no text) |
| `READY` | UI (Minimap Frame) | `assets/ui/ui_minimap_frame.png` | `256×256` | Transparent cutout | Transparent RGBA; steel radar bezel with blue corner brackets (no text) |
| `READY` | UI (9-Slice Button) | `assets/ui/ui_button_normal.png` | `96×48` | 9-slice (`10px` margin) | Transparent RGBA; dark steel button normal state (no text) |
| `READY` | UI (9-Slice Button) | `assets/ui/ui_button_hover.png` | `96×48` | 9-slice (`10px` margin) | Transparent RGBA; highlighted blue-steel button hover state (no text) |

---

### 3D Models Registry (`.glb`) — 72 Models

*(All models sit flush on `Y = 0.0` with vertex-colored PBR + `KHR_materials_emissive_strength`. Existing 5 base buildings and 3 new livestock farms use the approved micro-voxel building style; all 22 fortifications/traps, 3 deployables, the 5-seat Army Jeep, and all 22 articulated characters use **stylized flat-shaded low-poly 3D**.)*

| Status | Category | Path | Bounds `W×H×D` (m) | Snap Grid | Notes |
|---|---|---|---|---|---|
| `READY` | Building *(Untouched)* | `assets/models_3d/models/buildings/hq_fire_station.glb` | `7.2 × 7.6 × 5.2` | `free` (`2×2` tiles) | Approved voxel Command HQ firehouse; `min=[-3.6,0,-2.6]` |
| `READY` | Building *(Untouched)* | `assets/models_3d/models/buildings/med_clinic_tent.glb` | `4.8 × 3.2 × 4.0` | `free` | Approved voxel medical clinic tent; `min=[-2.4,0,-2.0]` |
| `READY` | Building *(Untouched)* | `assets/models_3d/models/buildings/rooftop_greenhouse.glb` | `5.0 × 3.0 × 4.0` | `free` | Approved voxel survivor greenhouse; `min=[-2.5,0,-2.0]` |
| `READY` | Building *(Untouched)* | `assets/models_3d/models/buildings/scrap_foundry.glb` | `6.4 × 4.0 × 4.4` | `free` | Approved voxel Scrap Armory / Foundry; `min=[-3.2,0,-2.2]` |
| `READY` | Building *(Untouched)* | `assets/models_3d/models/buildings/shelter_apartment.glb` | `4.8 × 7.6 × 4.4` | `free` | Approved voxel Supply Shelter apartment; `min=[-2.4,0,-2.2]` |
| `READY` | Building (Food Farm) | `assets/models_3d/models/buildings/farm_cattle_ranch.glb` | `5.2 × 3.2 × 4.4` | `free` | Micro-voxel Cattle Ranch (+ `.vox`): red timber barn, cobalt awning, hay bales, water trough, fenced corral & **3 spotted cows** |
| `READY` | Building (Food Farm) | `assets/models_3d/models/buildings/farm_chicken_coop.glb` | `5.2 × 3.2 × 4.4` | `free` | Micro-voxel Chicken Coop (+ `.vox`): stilted wooden coop, ramp, nesting eggs, feed trough, fenced run & **7 chickens/rooster** |
| `READY` | Building (Food Farm) | `assets/models_3d/models/buildings/farm_pig_pen.glb` | `5.2 × 2.0 × 4.4` | `free` | Micro-voxel Pig Pen (+ `.vox`): corrugated-roof lean-to sty, mud wallow, feed trough, hay bales, fenced pen & **4 pink pigs** |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_straight.glb` | `4.0 × 2.61 × 1.98` | `4.0m` (`1×1`) | Low-poly tapered octagonal sharpened logs, beveled walkway `+Z`, torch; `min=[-2,0,-1]` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_corner.glb` | `3.02 × 2.80 × 3.02` | `4.0m` (`1×1`) | Low-poly 90° L-corner (`+X & +Z`), octagonal bastion post; NW=`0°`, NE=`-90°`, SE=`180°`, SW=`+90°` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_t_junction.glb` | `4.0 × 2.82 × 3.0` | `4.0m` (`1×1`) | Low-poly T-junction (`-X, +X, +Z`), octagonal nexus post & torch |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_cross.glb` | `4.0 × 3.0 × 4.0` | `4.0m` (`1×1`) | Low-poly 4-way cross (`±X, ±Z`), central bastion pillar & walkways |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_endcap.glb` | `3.04 × 3.35 × 2.0` | `4.0m` (`1×1`) | Low-poly terminal octagonal pillar + brazier torch (`-X` connector, caps `+X`) |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_gate_frame.glb` | `8.0 × 4.60 × 2.12` | `8.0m` (`2×1`) | Low-poly twin stone/timber towers, braziers, sloped belfry roof & brass bell (`2.8×2.2m` opening) |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_gate_door_left.glb` | `1.40 × 2.20 × 0.41` | Hinge child | Low-poly beveled oak door pivoted at `X=0` (`[0,1.4]`); mount at `(-1.4,0,-0.4)`, open `rot.y: 0°→-95°` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_gate_door_right.glb` | `1.40 × 2.20 × 0.41` | Hinge child | Low-poly beveled oak door pivoted at `X=0` (`[-1.4,0]`); mount at `(+1.4,0,-0.4)`, open `rot.y: 0°→+95°` |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/wall_wood_damaged.glb` | `4.0 × 2.50 × 1.91` | `4.0m` (`1×1`) | Low-poly shattered/leaning logs & splintered planks with intact `±2.0m` connectors |
| `READY` | Fortification (T1 Wood) | `assets/models_3d/models/fortifications/tower_wood_watchtower.glb` | `4.0 × 6.40 × 4.0` | `4.0m` (`1×1`) | Low-poly chamfered octagonal bastion base (`±2.0m` flush all 4 sides), stilts, X-braces, hip roof & spotlight |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_straight.glb` | `4.0 × 2.60 × 1.98` | `4.0m` (`1×1`) | Low-poly sloped chamfered Jersey barrier, beveled steel plates, sandbags, blue stripe, catwalk (`-X↔+X`) |
| `READY` | Fortification (Legacy) | `assets/models_3d/models/fortifications/barricade_wall_corner.glb` | `4.0 × 2.8 × 4.0` | `4.0m` (`1×1`) | *(Untouched legacy)* Outer-edge L-corner; use `barricade_wall_corner_snap.glb` for exact flush auto-tiling |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_corner_snap.glb` | `3.03 × 2.80 × 3.03` | `4.0m` (`1×1`) | Low-poly centered 90° L-corner (`+X & +Z`) snapping 100% flush to `barricade_wall_straight.glb` |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_t_junction.glb` | `4.0 × 2.80 × 3.02` | `4.0m` (`1×1`) | Low-poly sloped concrete/steel T-junction (`-X, +X, +Z`) with chamfered pier & blue stripe |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_cross.glb` | `4.0 × 2.82 × 4.0` | `4.0m` (`1×1`) | Low-poly concrete/steel 4-way cross (`±X, ±Z`) |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_endcap.glb` | `3.17 × 2.77 × 2.02` | `4.0m` (`1×1`) | Low-poly chamfered bunker terminal pier, hazard stripes & coiled barbed wire (`-X` connector, caps `+X`) |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_rampart.glb` | `4.0 × 2.60 × 2.36` | `4.0m` (`1×1`) | Low-poly barricade with elevated sandbag firing platform, blue banner, ammo crate & rear steel ladder |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_wall_damaged.glb` | `4.0 × 2.60 × 1.93` | `4.0m` (`1×1`) | Low-poly fractured concrete slabs & twisted polygonal rebar rods with intact `±2.0m` connectors |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_gate_closed.glb` | `8.0 × 4.80 × 2.45` | `8.0m` (`2×1`) | Low-poly armored sliding steel checkpoint gate (closed), floodlights & bell; snaps flush to `barricade_wall_straight.glb` |
| `READY` | Fortification (T2 Concrete) | `assets/models_3d/models/fortifications/barricade_gate_open.glb` | `8.0 × 4.80 × 2.45` | `8.0m` (`2×1`) | Low-poly armored checkpoint gate (open roadway), floodlights & bell; snaps flush to `barricade_wall_straight.glb` |
| `READY` | Fortification (Legacy) | `assets/models_3d/models/fortifications/checkpoint_gatehouse.glb` | `6.4 × 4.8 × 2.8` | `free` | *(Untouched legacy)* Standalone `6.4m` checkpoint gatehouse |
| `READY` | Fortification (Tower) | `assets/models_3d/models/fortifications/watchtower_spotlight.glb` | `3.37 × 6.83 × 3.42` | `4.0m` (`1×1`) | Low-poly octagonal concrete base, steel truss, armored cabin, twin glowing spotlights & antenna |
| `READY` | Fortification (Trap) | `assets/models_3d/models/fortifications/fort_wood_spikes.glb` | `4.0 × 1.85 × 1.58` | `4.0m` (`1×1`) | Low-poly razor-sharp tapered conical wooden X-stakes lashed to spine cross-log (`-Z` exterior) |
| `READY` | Fortification (Trap) | `assets/models_3d/models/fortifications/fort_barbed_wire.glb` | `4.0 × 1.20 × 1.06` | `4.0m` (`1×1`) | Low-poly angled steel X-frames wrapped in continuous faceted metallic helical razor-wire coils |
| `READY` | Deployable (Engineer) | `assets/models_3d/models/fortifications/deploy_auto_turret.glb` | `1.51 × 2.04 × 2.12` | `free` | Low-poly Field Engineer twin-barrel armored tripod auto-turret with glowing cyan/red optics (`-Z` forward) |
| `READY` | Deployable (Forger) | `assets/models_3d/models/fortifications/deploy_molten_anvil.glb` | `1.91 × 1.60 × 1.75` | `free` | Low-poly Forger portable blazing forge hearth & glowing rune-etched blacksmith anvil |
| `READY` | Deployable (Medic) | `assets/models_3d/models/fortifications/deploy_medic_drone.glb` | `1.43 × 0.78 × 0.88` | `free` | Low-poly Combat Medic hovering armored spherical Orb Drone (segmented grey/white shell, orange marks, glowing cyan eye, twin thrusters) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_scavenger_worker.glb` | `0.91 × 2.04 × 1.26` | `free` | Low-poly 7-node articulated worker (blue hard-hat, headlamp, timber pack, salvage pickaxe) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_survivor_scout.glb` | `0.98 × 2.01 × 1.65` | `free` | Low-poly 7-node articulated scout (tactical goggles, blue scarf/cap, recon pack, carbine) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_wall_guard.glb` | `1.08 × 2.09 × 1.75` | `free` | Low-poly 7-node articulated wall guard (blue chestplate, tactical helmet/visor, assault rifle) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_melee_machete.glb` | `1.11 × 2.03 × 1.39` | `free` | Low-poly 7-node melee brawler (cobalt vest, headband, black bat w/ taped grip & 3-bolt steel machete blade) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_field_medic.glb` | `0.99 × 2.05 × 1.24` | `free` | Low-poly 7-node field medic troop (white/cobalt kit, red cross helmet & armband, medkit case & sidearm pistol) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_grenadier.glb` | `1.18 × 2.12 × 1.70` | `free` | Low-poly 7-node grenadier (cobalt blast vest, 40mm grenade bandolier, visor helmet, 6-chamber rotary drum launcher) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_sniper.glb` | `0.95 × 2.08 × 2.23` | `free` | Low-poly 7-node sniper (olive ghillie cloak/hood, cyan targeting monocle, extra-long scoped sniper rifle & bipod) |
| `READY` | Character (Player) | `assets/models_3d/models/characters/char_flamethrower.glb` | `1.15 × 2.10 × 2.16` | `free` | Low-poly 7-node pyro trooper (gas mask, twin red/orange fuel tanks on back, flamer lance w/ glowing pilot flame) |
| `READY` | Character (Zombie) | `assets/models_3d/models/characters/zombie_shambler.glb` | `0.78 × 1.84 × 0.88` | `free` | Low-poly 7-node articulated shambler (tattered coat, gaunt faceted skull, glowing acid eyes) |
| `READY` | Character (Zombie) | `assets/models_3d/models/characters/zombie_runner.glb` | `0.73 × 1.56 × 1.06` | `free` | Low-poly 7-node articulated crouched red-hoodie sprinter (blazing red eyes, forward lunge) |
| `READY` | Character (Zombie) | `assets/models_3d/models/characters/zombie_riot_brute.glb` | `1.71 × 2.46 × 0.94` | `free` | Low-poly 7-node articulated mutated SWAT tank brute (glowing spine pustules, huge fists) |
| `READY` | Character (Zombie) | `assets/models_3d/models/characters/zombie_spitter.glb` | `0.74 × 1.85 × 1.05` | `free` | Low-poly 7-node articulated hunched acid spitter with bulbous glowing toxic green acid sacs |
| `READY` | Character (Zombie Gray/Off-White) | `assets/models_3d/models/characters/zombie_stitched_hulk.glb` | `1.52 × 2.48 × 0.92` | `free` | Low-poly 7-node gray/off-white Frankenstein stitched brute (flat-top head, neck bolts, stitched chest, spiked iron gauntlets) |
| `READY` | Character (Zombie Gray/Off-White) | `assets/models_3d/models/characters/zombie_bone_brute.glb` | `1.86 × 2.60 × 0.92` | `free` | Low-poly 7-node pale off-white/gray Hulk brute (cracked stone spiked pauldron, chest strap, iron wrist cuffs, bare feet) |
| `READY` | Character (Zombie Gray/Off-White) | `assets/models_3d/models/characters/zombie_claw_mutant.glb` | `1.50 × 2.45 × 1.49` | `free` | Low-poly 7-node gray/off-white Tyrant mutant (exposed crimson heart & ribs, long hair, giant 4-talon off-white bone claw arm) |
| `READY` | Commander (Zombie Boss) | `assets/models_3d/models/characters/cmd_zombie_overlord.glb` | `2.00 × 2.92 × 2.26` | `free` | Low-poly 7-node towering (`2.92m`) gray/off-white Zombie Overlord Commander (5-tine bone crown, rib cuirass, tattered cape, bone-iron cleaver halberd) |
| `READY` | Commander Hero (1A) | `assets/models_3d/models/characters/cmd_vanguard.glb` | `1.77 × 2.61 × 2.30` | `free` | Redesigned 7-node bare-headed (NO helmet) Power-Armor Vanguard (bionic red eye, spiked Iron Halo, Storm Shield & Power Sword) |
| `READY` | Commander Hero (1B) | `assets/models_3d/models/characters/cmd_vanguard_chainsword.glb` | `1.77 × 2.61 × 2.17` | `free` | New 7-node bare-headed Power-Armor Vanguard wielding ornate Gold/Gunmetal/Crimson-Hilt toothed Chainsword + Storm Shield & Iron Halo |
| `READY` | Commander Hero (2) | `assets/models_3d/models/characters/cmd_engineer.glb` | `1.44 × 2.80 × 1.60` | `free` | Redesigned 7-node Crimson-Robed Tech-Priest Engineer (hooded cyber skull-mask, green coolant vials, Omnissian Cog-Axe Staff & hovering Servo-Skull) |
| `READY` | Commander Hero (3) | `assets/models_3d/models/characters/cmd_medic.glb` | `2.28 × 2.21 × 1.32` | `free` | Redesigned 7-node White/Charcoal Exo-Armor Medic (white fur mantle, glowing neon-green V-visor & chest cross, flanked by 2 hovering Orb Drones) |
| `READY` | Commander Hero (4) | `assets/models_3d/models/characters/cmd_sharpshooter.glb` | `1.28 × 2.28 × 1.56` | `free` | Redesigned 7-node Peaked-Cap Naval/Commissar Officer Sharpshooter (red monocle, crimson-lined dark/gold coat, gold greaves, DUAL PISTOLS — no rifle) |
| `READY` | Commander Hero (5) | `assets/models_3d/models/characters/cmd_forger.glb` | `1.70 × 2.44 × 2.08` | `free` | Tall heroic (`2.44m`, scaled up from `2.02m`!) 7-node Forger Commander (braided beard, horned helm, furnace pack, buckler & blazing molten Forge-Hammer) |
| `READY` | Vehicle (5-Seat Transport) | `assets/models_3d/models/vehicles/vehicle_army_jeep.glb` | `2.64 × 2.72 × 4.54` | `free` | Low-poly open-top olive/cobalt 4×4 Army Jeep with 5 empty `Node3D` seat markers: `Seat_0` `(-0.46,0.88,-0.26)`, `Seat_1` `(0.46,0.88,-0.26)`, `Seat_2` `(-0.58,0.90,0.86)`, `Seat_3` `(0.0,0.96,1.02)`, `Seat_4` `(0.58,0.90,0.86)` |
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

*(Additional preserved files also synced in repo: `assets/manifest.json`, visual references & master catalog sheets in `assets/reference/` including `lowpoly_walls_sheet.png`, `lowpoly_units_commanders_sheet.png`, `master_catalog_buildings_world.png`, and `new_units_zombies_farms_sheet.png`, 6 bonus text-free UI icons in `assets/ui/extras/`, and `.vox` sources in `assets/models_3d/vox/`.)*

---

## Section 4: Recent Changes

- **2026-12-30 `[Game Chat]`:** **Milestone 2 Complete & Verified in Godot `4.8.stable`!** Added interactive **5-Seat Army Jeep** (`VehicleEntity.gd` wired to `vehicle_army_jeep.glb` `Seat_0`..`Seat_4` boarding, high-speed driving, auto night headlights, and `[U]` Unload All), **Commander Active Abilities & Deployables** (`DeployableEntity.gd` wiring `deploy_auto_turret.glb`, `deploy_medic_drone.glb`, `deploy_molten_anvil.glb` with night firelight, and aerial `SignalFlare`, plus `[Z]/[C]/[V]` skills for all 6 Commander variants with XP/leveling and auto-combat/Field Medic healing in `UnitEntity.gd` & `VFXHelper.gd`), **HQ Tier 1→2→3 Progression** (`GameState.gd` enforcing 1→2→**unlimited `∞`** Commanders after Tier 3), **Control Groups `1`–`5`** (`Ctrl+1..5` assign, double-tap focus), and upgraded minimap-free `HUD.gd` with the **Barracks & Motor Pool Drawer `[B]`** (all 8 human troop classes + Jeep) and **Commander Recruitment Drawer `[R]`**. Verified headlessly (`VERIFY_M2_OK`, 5/5 Jeep seats, 5 Commanders at Tier 3 `∞`, 4 deployables), captured live Day/Night 3D previews, and updated Web release export (`3.7 MB` `.pck`).
- **2026-12-30 `[Game Chat]`:** **Milestone 1 Complete & Verified in Godot `4.8.stable`!** Scaffolded `game/` (`project.godot` GL Compatibility + occlusion culling, `export_presets.cfg`, read-only `game/assets -> ../assets` symlink; `assets/**/*.import` gitignored so `assets/` stays untouched). Built `AssetCatalog.gd` (all 72 `.glb` models & 49 UI textures verified — 0 missing), `GameState.gd` (Wood/Scrap/Food/Supply, HQ Tier 1→2→3 with unlimited Commanders after T3, 6 Commander definitions), `RTSCamera.gd` (pan/zoom/orbit + frustum AABB culling), `InfiniteWorldManager.gd` + `WorldChunk.gd` (deterministic seed `64m×64m` chunks with `MultiMeshInstance3D` ground/tuft batching & View Frustum Culling hiding ~72% of off-camera chunks), `DayNightController.gd` (golden daylight → deep dark night with burn barrels, streetlamps & watchtower spotlights), `BaseFortShowcase.gd` (100% flush `8×8` low-poly Wooden Palisade fort with animated hinged doors, Chicken Coop, Scrap Foundry & parked 5-Seat Army Jeep), `UnitEntity.gd` (7-node `voxel_unit_animator.gd` + off-screen animation sleep), and minimap-free `HUD.gd` + 6-Commander picker modal. Verified cleanly via headless import/check, rendered live 3D Day/Night previews, exported single-threaded Web release (`game/build/web/`, `3.6 MB` `.pck`), and flipped all 38 wired `UPDATED` assets back to `READY` in Section 3.
- **2026-12-30 `[Asset Chat]`:** Added **13 new 3D `.glb` models** + **14 new UI PNGs** (all verified binary-clean, `Y=0.0` grounded, exact 7-node rig on all 22 characters, zero existing buildings touched; contact sheet `assets/reference/new_units_zombies_farms_sheet.png`):
  - **5 Human Troops (`READY`, low-poly):** `char_melee_machete.glb` (black baseball bat w/ taped grip & 3-bolt steel machete blade), `char_field_medic.glb`, `char_grenadier.glb` (rotary drum launcher + bandolier), `char_sniper.glb` (ghillie cloak + long scoped rifle), `char_flamethrower.glb` (gas mask, twin fuel tanks, pilot flame).
  - **5-Seat Army Jeep (`READY`, low-poly):** `assets/models_3d/models/vehicles/vehicle_army_jeep.glb` (`2.64×2.72×4.54m`, open-top olive/cobalt 4×4 with **5 empty glTF `Node3D` seat markers `Seat_0`..`Seat_4`** directly under root for attaching up to 5 seated human troops).
  - **3 Gray & Off-White Zombie Variants + Zombie Overlord Commander (`READY`, low-poly):** `zombie_stitched_hulk.glb` (Frankenstein stitched brute, neck bolts, spiked iron gauntlets), `zombie_bone_brute.glb` (pale Hulk brute, stone spiked pauldron, wrist cuffs), `zombie_claw_mutant.glb` (Tyrant mutant, exposed red heart, giant 4-talon off-white bone claw arm), and `cmd_zombie_overlord.glb` (`2.92m` towering gray/off-white bone-crowned Undead Commander with cleaver halberd).
  - **3 Micro-Voxel Livestock Food Farms (`READY`, `.glb` + `.vox`):** `farm_cattle_ranch.glb` (3 cows), `farm_chicken_coop.glb` (7 chickens/rooster), `farm_pig_pen.glb` (4 pigs) + `assets/ui/icon_food.png` (`64×64` RGBA, no text) and 13 `128×128` RGBA UI portraits. **Note for `[Game Chat]`:** Wire the new **Food (`food`)** resource economy/HUD (`icon_food.png`) and the Army Jeep's `Seat_0`..`Seat_4` troop boarding slots! Registry now tracks **94 2D assets** and **72 3D `.glb` models**.
- **2026-12-30 `[Asset Chat]`:** Redesigned **Commanders 1–4** in stylized flat-shaded low-poly 3D per user visual references (preserving exact 7-node hierarchy for `voxel_unit_animator.gd` & `Y=0.0` grounding, keeping all 5 buildings untouched) and scaled up **Forger** (`cmd_forger.glb`: `2.02m` → **`2.44m`** tall heroic stature):
  - **Vanguard (2 Variants):** Bare-headed (NO helmet, red bionic eye) cobalt/gold Power Armor with Iron Halo & Storm Shield — updated `cmd_vanguard.glb` (`1.52×2.29×1.82` → `1.77×2.61×2.30`, Power Sword) and added new `cmd_vanguard_chainsword.glb` (`1.77×2.61×2.17`, ornate toothed Chainsword, `READY`) + `portrait_cmd_vanguard.png` (`UPDATED`) & `portrait_cmd_vanguard_chainsword.png` (`READY`).
  - **Field Engineer (`cmd_engineer.glb`, `UPDATED`):** `1.19×2.20×1.88` → `1.44×2.80×1.60` Crimson-robed Tech-Priest with hooded cyber skull-mask, green coolant vials, Omnissian Cog-Axe Staff & hovering Servo-Skull + updated `portrait_cmd_engineer.png`.
  - **Combat Medic (`cmd_medic.glb`, `UPDATED`):** `1.12×2.19×1.82` → `2.28×2.21×1.32` White/charcoal exo-armor with plush white fur mantle, glowing neon-green V-visor & chest cross, flanked by 2 hovering Armored Orb Drones + added standalone `assets/models_3d/models/fortifications/deploy_medic_drone.glb` (`1.43×0.78×0.88`, `READY`) + updated `portrait_cmd_medic.png`.
  - **Sharpshooter (`cmd_sharpshooter.glb`, `UPDATED`):** `1.09×2.18×2.37` → `1.28×2.28×1.56` Peaked-cap crimson-lined dark/gold Naval/Commissar Officer with red monocle, gold greaves, and **DUAL PISTOLS** (no rifle) + updated `portrait_cmd_sharpshooter.png`.
  - **Forger (`cmd_forger.glb`, `UPDATED`):** `1.67×2.02×2.00` → `1.70×2.44×2.08` full tall heroic stature + updated `portrait_cmd_forger.png`.
  - Updated `assets/reference/lowpoly_units_commanders_sheet.png` (all 13 articulated units, scale lineup & 6 portraits) and added `assets/reference/master_catalog_buildings_world.png` (all 5 buildings, 3 vehicles, 3 deployables, 2 legacy forts, 8 urban props & 3 GridMap tiles). Registry now tracks **80 2D assets** and **59 3D `.glb` models**.
- **2026-12-30 `[Asset Chat]`:** Upgraded **walls/fortifications, watchtowers, spikes/barbed wire (22 `.glb`s)** and **existing 6 articulated characters** in-place to **stylized flat-shaded low-poly 3D** (marked `UPDATED`, preserving exact filenames, `4.0m`/`8.0m` snap grid, `Y=0.0` origin, door hinge pivots, and 7-node hierarchy for `voxel_unit_animator.gd` — **all 5 existing buildings kept untouched**). Created **5 new articulated low-poly Commander Heroes** (`cmd_vanguard`, `cmd_engineer`, `cmd_medic`, `cmd_sharpshooter`, and Dwarf-proportioned bearded `cmd_forger`), **2 Commander deployables** (`deploy_auto_turret.glb`, `deploy_molten_anvil.glb`), **bonus `zombie_spitter.glb`**, and **5 gold-rimmed `128×128` RGBA Commander UI portraits** (`portrait_cmd_*.png`, zero text) — all marked `READY`. Rendered direct-`.glb` verification sheets `assets/reference/lowpoly_walls_sheet.png` and `assets/reference/lowpoly_units_commanders_sheet.png`.
- **2026-12-30 `[Game Chat]`:** Updated Section 2 & `instructions/GAME_DESIGN.md` per user art direction: keep all existing **buildings** untouched, while upgrading **walls/fortifications, spikes/traps, existing 6 characters, and the 5 new Commanders** to a **clean stylized flat-shaded low-poly 3D** style (BrainchildPL RTS reference — tapered hexagonal/octagonal timber logs, beveled planks/armor, sharp pointed conical spikes, chamfered concrete barriers — NOT blocky voxel cubes) while keeping exact filenames, `4.0m` snap grid, `Y=0.0` origin, and 7-node character animation hierarchy.
- **2026-12-30 `[Game Chat]`:** Pulled and verified commit `259011b` (20 modular 3D wall fortifications + 6 build portraits + 49-model 3D registry — zero seam gaps on `voxel_walls_sheet.png`). Updated `instructions/GAME_DESIGN.md` and `instructions/GAME_STATUS.md` with finalized 3D Infinite Open-World design (chunk streaming + frustum/occlusion culling, no classic minimap, Day/Night darkness & horde threat, Tier 1 Wood → Tier 2 Concrete → Tier 3 Fortress, and 5 Commander classes: Vanguard, Field Engineer, Combat Medic, Sharpshooter, and Dwarf-style Forger, with unlimited Commanders after HQ Tier 3). Added Section 2 requests for the 5 articulated 3D Commander models + deployables/portraits and missing Tier 1/3 buildings, torches, Spitter/Hive, and natural terrain tiles.
- **2026-12-30 `[Asset Chat]`:** Added complete **Modular 3D Wall & Fortification Pack** (`20` new `.glb` + `.vox` files in `assets/models_3d/{models,vox}/fortifications/` on exact `4.0m` grid / `0.20m` voxels / `Y=0.0`, keeping all 4 existing fortification files untouched): **Tier 1 Wood** (`wall_wood_straight`, `wall_wood_corner`, `wall_wood_t_junction`, `wall_wood_cross`, `wall_wood_endcap`, `wall_wood_gate_frame`, hinged `wall_wood_gate_door_left`/`right`, `wall_wood_damaged`, `tower_wood_watchtower`), **Tier 2 Concrete** (`barricade_wall_corner_snap` flush with existing `barricade_wall_straight.glb`, `barricade_wall_t_junction`, `barricade_wall_cross`, `barricade_wall_endcap`, `barricade_wall_rampart`, `barricade_wall_damaged`, `barricade_gate_closed`, `barricade_gate_open`), and **Outer Traps** (`fort_wood_spikes`, `fort_barbed_wire`); generated 6 `128×128` RGBA build-card icons (`portrait_wall_wood.png`, `portrait_gate_wood.png`, `portrait_watchtower_wood.png`, `portrait_wall_concrete.png`, `portrait_spikes.png`, `portrait_barbed_wire.png`), rendered snapped-fort verification sheet (`assets/reference/voxel_walls_sheet.png`), and added the full 49-model **3D Models Registry (`.glb`)** to Section 3.
- **2026-12-30 `[Asset Chat]`:** Initial asset push — synced all 68 verified RTS PNG assets (`terrain/`, `resources/`, `buildings/`, `enemies/`, `units/`, `vfx/`, `ui/`), `assets/manifest.json`, style reference renders & contact sheets (`assets/reference/`), and preserved 3D sources/bonus icons (`assets/models_3d/`, `assets/ui/extras/`) to `main`; populated Section 1 locked specs, Section 3 Ready Asset Registry, checked off Section 2 Initial Sync, and updated `instructions/ASSET_GUIDE.md`.
- **2026-12-30 `[Game Chat]`:** Initialized public GitHub repository `moshi-prog/zombie-survival-rts`, created `GEMINI.md`, `ASSET_SYNC.md`, and the `instructions/` onboarding folder. Godot `4.8.stable` + export templates are installed and verified. Ready to scaffold `game/` as soon as `[Asset Chat]` pushes `assets/` and merges the 68-asset registry into Section 3.
