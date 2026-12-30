# Game Status & Progress Log (`zombie-survival-rts`)

> **Game Agent:** Update this file after every meaningful change and push to `origin main` so any new conversation can pick up immediately.

## Current Status
- **Phase:** 0 — Design Locked & Assets Audited (Ready to Scaffold Milestone 1 in `game/`)
- **Engine:** Godot `4.8.stable.official.6b1d9928d` (`GL Compatibility`, installed & verified in Game Chat VM; headless run + single-threaded Web export verified)
- **GitHub Repo:** `moshi-prog/zombie-survival-rts` (public, attached to project)
- **Assets Synced (`259011b`):**
  - **49 3D `.glb` voxel models** (`+ .vox` sources & `voxel_unit_animator.gd`): 5 urban buildings, **24 modular fortifications** (complete Tier 1 Wood & Tier 2 Concrete walls, hinged/sliding gates, watchtowers, spikes, barbed wire — seam-verified in `voxel_walls_sheet.png`), 3 player troops, 3 zombies, 3 vehicles, 8 props, 3 urban tiles.
  - **74 2D PNGs** (68 original RTS pack + 6 new fortification build-card portraits + 6 extra UI icons in `assets/ui/extras/`).
- **Pending 3D Asset Requests (logged in `ASSET_SYNC.md` Section 2):** 5 articulated 3D Commander Heroes (`cmd_vanguard`, `cmd_engineer`, `cmd_medic`, `cmd_sharpshooter`, `cmd_forger` + deployables & portraits), Tier 1 Wooden Camp buildings + HQ Tier 3 Fortress + Barracks, placeable torches/campfires, 3D Zombie Spitter & Zombie Hive, and 4 natural open-world `4.0m` terrain tiles. *(We can start Milestone 1 immediately using existing `.glb` models + clean voxel stand-ins and swap automatically as `[Asset Chat]` pushes!)*

## Locked User Design Decisions
- **3D Infinite Procedural Open World** (no level-by-level missions, **no classic RTS minimap**).
- **Performance:** Chunked world streaming (`64m × 64m`), View Frustum + Occlusion Culling, `MultiMeshInstance3D` batching, off-screen animation sleep, delta-only saves.
- **Base Progression:** Tier 1 Wood Palisade Camp → Tier 2 Reinforced Concrete/Scrap Urban Outpost → Tier 3 Command Fortress.
- **Day / Night Cycle:** Relatively safe daytime with roaming danger → pitch-dark, much deadlier night with aggressive base-assaulting hordes and lighting hooks (torches, spotlights, flares, Molten Anvil).
- **5 Commander Classes:** Vanguard, Field Engineer, Combat Medic, Sharpshooter, and **Forger (Dwarf-style blacksmith)**.
- **Commander Limit Rule:** Tier 1 = 1 starting Commander → Tier 2 = 2nd Commander → Tier 3 = 3rd Commander, and **unlimited Commanders after reaching Tier 3**.

## Planned 3D Milestones (`game/`)
1. **Milestone 1 — Infinite 3D Open World & Culling Engine:** Scaffold Godot `4.8` 3D project (`game/`), deterministic seed-based chunk streamer (`64m×64m`), frustum culling & `MultiMeshInstance3D` ground/forest/city-ruin generation, 3D RTS camera (pan/zoom/rotate), smooth Day/Night lighting cycle (with dark nights + emissive torches/spotlights), clean minimap-free HUD.
2. **Milestone 2 — Selection, Units & 5 Commander Classes:** Box-select & right-click commands, 3D navigation/steering, articulated `voxel_unit_animator.gd` units, starting Commander selector + all 5 Commander classes (XP/leveling + abilities) + Tier 1→2→3 (unlimited after T3) recruitment logic.
3. **Milestone 3 — Economy, Base Progression & Drag-Built Modular Walls:** Workers harvesting Wood & Scrap, HQ Tier 1→2→3 upgrades, Shelters/Barracks/Foundry/Clinic/Watchtowers, drag-to-place auto-connecting Tier 1 Wood & Tier 2 Concrete walls, hinged wooden & sliding steel gates, spikes & barbed wire traps, delta chunk saving.
4. **Milestone 4 — Day/Night Zombie Survival, Hives & Combat:** Roaming daytime infected, dark-night horde assaults & escalating spawns, Shamblers/Runners/Brutes/Spitters + Zombie Hives, combat VFX/projectiles, building/wall damage states (`*_damaged.glb`), win/survival progression & audio SFX.
5. **Milestone 5 — Playable Exports & Visual Verification:** Headless automated tests + single-threaded Web (HTML5) preview build + desktop export verification.

## Recent Game Chat Updates
- **2026-12-30:** Pulled commit `259011b` (20 new modular 3D wall fortifications + 6 portraits + 49-model 3D registry verified cleanly). Locked full 3D Infinite Open-World design, Day/Night cycle, base progression, and 5 Commander classes (including Dwarf-style Forger) with unlimited Commanders after HQ Tier 3. Logged next 3D asset batch in `ASSET_SYNC.md` Section 2.
- **2026-12-30:** Initialized public GitHub repo `moshi-prog/zombie-survival-rts`, `GEMINI.md`, `ASSET_SYNC.md`, and `instructions/`.
