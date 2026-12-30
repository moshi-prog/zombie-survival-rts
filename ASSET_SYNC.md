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
- **Naming Convention:** All 68 registered RTS assets use lowercase `snake_case` paths matching `assets/manifest.json`. Never rename/move/resize registered paths without marking `UPDATED` in Section 3 and logging `old -> new` in Section 4.

---

## Section 2: Asset Requests

*(Game Agent adds new asset requests or revision requests here as checklist items and logs them tagged `[Game Chat]` in Section 4. Asset Agent checks them off once fulfilled.)*

- [x] `[Game Chat]` Initial Sync: Push all 68 existing ready assets into `assets/` (plus `assets/manifest.json`) and merge the complete Section 1 art specs & Section 3 Ready Asset Registry from the Asset Chat into this file. *(Fulfilled by `[Asset Chat]` on 2026-12-30.)*

---

## Section 3: Ready Asset Registry

*(Valid statuses: `READY`, `UPDATED`, `DEPRECATED`. All paths verified against `assets/manifest.json` — 0 alpha/border errors.)*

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
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_worker.png` | `128×128` | Static | Transparent RGBA; Worker portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_melee.png` | `128×128` | Static | Transparent RGBA; Riot Melee Tank portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_ranged.png` | `128×128` | Static | Transparent RGBA; Rifleman portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_specialist.png` | `128×128` | Static | Transparent RGBA; Pyro Specialist portrait card (no text) |
| `READY` | UI (Unit Portrait) | `assets/ui/portrait_hero.png` | `128×128` | Static | Transparent RGBA; Commander Hero gold-rimmed portrait card (no text) |
| `READY` | UI (9-Slice Frame) | `assets/ui/ui_panel_frame.png` | `96×96` | 9-slice (`12px` margin) | Transparent RGBA; dark riveted steel HUD panel frame (no text) |
| `READY` | UI (Minimap Frame) | `assets/ui/ui_minimap_frame.png` | `256×256` | Transparent cutout | Transparent RGBA; steel radar bezel with blue corner brackets (no text) |
| `READY` | UI (9-Slice Button) | `assets/ui/ui_button_normal.png` | `96×48` | 9-slice (`10px` margin) | Transparent RGBA; dark steel button normal state (no text) |
| `READY` | UI (9-Slice Button) | `assets/ui/ui_button_hover.png` | `96×48` | 9-slice (`10px` margin) | Transparent RGBA; highlighted blue-steel button hover state (no text) |

*(Additional preserved files also synced in repo: `assets/manifest.json`, visual references & contact sheets in `assets/reference/`, 6 bonus text-free UI icons in `assets/ui/extras/`, and earlier 3D `.glb`/`.vox` source models in `assets/models_3d/`.)*

---

## Section 4: Recent Changes

- **2026-12-30 `[Asset Chat]`:** Initial asset push — synced all 68 verified RTS PNG assets (`terrain/`, `resources/`, `buildings/`, `enemies/`, `units/`, `vfx/`, `ui/`), `assets/manifest.json`, style reference renders & contact sheets (`assets/reference/`), and preserved 3D sources/bonus icons (`assets/models_3d/`, `assets/ui/extras/`) to `main`; populated Section 1 locked specs, Section 3 Ready Asset Registry, checked off Section 2 Initial Sync, and updated `instructions/ASSET_GUIDE.md`.
- **2026-12-30 `[Game Chat]`:** Initialized public GitHub repository `moshi-prog/zombie-survival-rts`, created `GEMINI.md`, `ASSET_SYNC.md`, and the `instructions/` onboarding folder. Godot `4.8.stable` + export templates are installed and verified. Ready to scaffold `game/` as soon as `[Asset Chat]` pushes `assets/` and merges the 68-asset registry into Section 3.
