# Game Status & Progress Log (`zombie-survival-rts`)

> **Game Agent:** Update this file after every meaningful change and push to `origin main` so any new conversation can pick up immediately.

## Current Status
- **Phase:** **Milestone 1 Complete & Verified** → Ready for Milestone 2 (Full Combat, Commander Abilities, Jeep Boarding & Troop Training)
- **Engine:** Godot `4.8.stable.official.6b1d9928d` (`GL Compatibility`, occlusion culling enabled, single-threaded Web export verified — `index.pck` = `3.6 MB`)
- **GitHub Repo:** `moshi-prog/zombie-survival-rts` (public, attached to project)
- **Assets Synced (`556bf9d` → all `READY`):**
  - **72 3D `.glb` models** + **94 2D PNGs** registered in `ASSET_SYNC.md` Section 3 (0 missing, 0 unverified `UPDATED` entries remaining).
  - Read-only linked into Godot via `game/assets -> ../assets` with `assets/**/*.import` gitignored so `assets/` stays 100% pure for `[Asset Chat]`.

## What's Built & Verified in `game/` (Milestone 1)
- `game/project.godot` & `game/export_presets.cfg` — 3D `GL Compatibility` project, occlusion culling on, RTS keybindings (`WASD`/Arrows, `Q`/`E`, `Space`, `G`, `T`, `X`, `F3`), single-threaded Web release preset.
- `game/scripts/autoload/AssetCatalog.gd` — Lazy-cached loader for all 72 `.glb` models & UI textures with `visibility_range_end` distance culling and `voxel_unit_animator.gd` attachment.
- `game/scripts/autoload/GameState.gd` — Economy (**Wood**, **Scrap**, **Food**, **Supply**), HQ Tiers (`1→2→3`, unlimited Commanders after Tier 3), 24h Day/Night clock, and all 6 Commander definitions.
- `game/scripts/camera/RTSCamera.gd` — Smooth angled 3D RTS camera (pan, zoom, orbit, middle-drag, ground raycasting, `is_aabb_in_frustum()` culling helper).
- `game/scripts/world/WorldChunk.gd` & `InfiniteWorldManager.gd` — Deterministic seed-based infinite open world (`64m × 64m` chunks), `MultiMeshInstance3D` ground & grass-tuft batching, delta modification storage, ruined road corridors/forests/blight zones, and live View Frustum Culling (`~72%` of surrounding chunks culled behind camera).
- `game/scripts/world/DayNightController.gd` — Smooth 24h warm daylight → dusk → dark atmospheric night cycle with dynamic watchtower spotlights, flickering burn barrels, streetlamps, and Commander night lantern glow (`T` preview toggle).
- `game/scripts/world/BaseFortShowcase.gd` — Flush `8×8` low-poly Tier 1 Wooden Palisade starter fort (`±14m`), animated swinging hinged South Gate (`G`), outer wooden spikes, Command HQ, Chicken Coop Food Farm, Scrap Foundry, and parked 5-Seat Army Jeep.
- `game/scripts/entities/UnitEntity.gd` — 7-node articulated 3D units (Commanders, Troops, Zombies) with cobalt/gold selection rings, formation movement, and `VisibleOnScreenNotifier3D` off-screen animation sleep.
- `game/scripts/ui/HUD.gd` & `game/scripts/Main.gd` — Minimap-free Warcraft-style HUD (Wood/Scrap/Food/Supply, Day/Night alert, selection portrait & command card, toggleable `F3` culling stats), 6-Commander starting picker modal, drag-box selection, and right-click formation movement.

## Upcoming Milestones
- **Milestone 2 — Selection, Troops, 5-Seat Army Jeep & 6 Commanders:** Control groups (`1`–`5`), active Commander abilities (Auto-Turret, Medic Orb Drones, Molten Anvil light/buff, Signal Flare, Rally/Slam), XP/leveling, HQ Tier `1→2→3` + unlimited post-T3 Commander recruitment, working **5-Seat Army Jeep** (`Seat_0`..`Seat_4`) boarding & driving, and Barracks/HQ unit training for all 8 human troop classes.
- **Milestone 3 — Economy, Food Farms, Base Progression & Drag-Built Modular Walls:** Workers harvesting Wood & Scrap, Cattle/Chicken/Pig Farms generating Food, Shelters raising Supply, freeform building placement, drag-to-place auto-connecting **Tier 1 Wood** & **Tier 2 Concrete** walls/gates/ramparts/watchtowers/traps, and delta-chunk save/load.
- **Milestone 4 — Day/Night Zombie Survival, Hives, Combat & Overlord Boss:** Full ranged/melee/flamethrower/grenade/medic combat, daytime roaming danger vs. deadly dark-night horde assaults (all 7 zombie types + **Zombie Overlord** boss raids), wall/building damage states (`*_damaged.glb`), worker repair, and audio SFX.
- **Milestone 5 — Deeper Night/Torch Mechanics, Custom Navigation Feature & Final Exports:** Co-design the dark-night torch/light survival system and custom minimap-replacement navigation feature with the user, plus polished Web & Desktop builds.

## Recent Game Chat Updates
- **2026-12-30:** Completed & verified **Milestone 1** (Godot `4.8` 3D infinite open world, frustum culling, Day/Night lighting, flush `8×8` low-poly starter fort with hinged gate, minimap-free HUD, 6-Commander picker, live 3D visual renders, and `3.6 MB` Web export). Flipped all 38 wired `UPDATED` assets back to `READY` in `ASSET_SYNC.md`.
- **2026-12-30:** Pulled commit `259011b`, locked 3D infinite open-world design & 5 Commander classes, and requested low-poly walls/units/Commanders.
- **2026-12-30:** Initialized public GitHub repo `moshi-prog/zombie-survival-rts`, `GEMINI.md`, `ASSET_SYNC.md`, and `instructions/`.
