# Game Status & Progress Log (`zombie-survival-rts`)

> **Game Agent:** Update this file after every meaningful change and push to `origin main` so any new conversation can pick up immediately.

## Current Status
- **Phase:** **Milestone 2 Complete & Verified** → Ready for Milestone 3 (Economy, Food Farms, Freeform Base Building & Drag-Built Auto-Connecting Modular Walls)
- **Engine:** Godot `4.8.stable.official.6b1d9928d` (`GL Compatibility`, occlusion culling enabled, single-threaded Web export verified — `index.pck` = `3.7 MB`)
- **GitHub Repo:** `moshi-prog/zombie-survival-rts` (public, attached to project)
- **Assets Synced (`556bf9d` → all `READY`):** `72` 3D `.glb` models + `94` 2D PNGs registered in `ASSET_SYNC.md` Section 3 (`0` missing, `0` unverified `UPDATED` entries).

## What's Built & Verified in `game/`
### Milestone 1 (Complete)
- Infinite deterministic `64m × 64m` chunk streamer (`InfiniteWorldManager.gd`, `WorldChunk.gd`) with `MultiMeshInstance3D` ground/grass batching, View Frustum Culling (`~72%` off-camera chunks culled), and `VisibleOnScreenNotifier3D` off-screen animation sleep.
- Smooth 3D RTS camera (`RTSCamera.gd`: pan/zoom/orbit/focus), 24h Day/Night lighting cycle (`DayNightController.gd`), flush `8×8` Tier 1 Wooden Palisade starter fort with animated hinged doors (`BaseFortShowcase.gd`), and minimap-free HUD (`HUD.gd`).

### Milestone 2 (Complete)
- **5-Seat Army Jeep (`VehicleEntity.gd`):** Uses real `Seat_0`..`Seat_4` glTF nodes in `vehicle_army_jeep.glb`; right-click Jeep with troops/Commanders to physically board up to 5 passengers, drive at `13.5 m/s` with automatic night `SpotLight3D` headlights, and press `[U]` / click **Unload All** to disembark.
- **All 6 Commander Variants + Active Abilities (`DeployableEntity.gd`, `UnitEntity.gd`, `VFXHelper.gd`, `Main.gd`):**
  - Hotkeys `[Z]`, `[C]`, `[V]` (or HUD buttons) with live cooldown timers, XP & Level-Up scaling, and real 3D deployables: Field Engineer's **Auto-Turret**, Combat Medic's hovering **Orb Drone**, Forger's blazing **Molten Anvil** (night light + buff + scorch), and Sharpshooter's aerial **Signal Flare** (wide night illumination).
- **HQ Tier `1 → 2 → 3` & Unlimited Commanders (`GameState.gd`):** Tier 1 (`1/1`) → Tier 2 (`2/2`, unlocks Grenadier/Sniper/Flamer) → Tier 3 (`X / ∞` **unlimited Commander recruitment** via `[R]`).
- **8 Human Troop Classes & Combat:** All 8 classes trainable via `[B]` Barracks & Motor Pool drawer (`Worker`, `Machete Brawler`, `Survivor Scout`, `Wall Guard`, `Field Medic` auto-healer, `Grenadier` splash AoE, `Ghillie Sniper`, `Pyro Flamer` cone AoE) + **Control Groups `1`–`5`** (`Ctrl+1..5` assign, `1..5` recall, double-tap focus).

## Upcoming Milestones
- **Milestone 3 — Economy, Food Farms, Base Progression & Drag-Built Modular Walls:** Workers harvesting Wood (trees) & Scrap (wrecked cars/ruins), building **Cattle/Chicken/Pig Farms** for Food, Shelters for Supply, Med Clinics/Foundries/Greenhouses, **drag-to-place auto-connecting Tier 1 Wood & Tier 2 Concrete walls** (straights, corners, T-junctions, crosses, endcaps, ramparts, hinged/sliding gates, watchtowers, wood spikes, barbed wire), and chunk delta saving.
- **Milestone 4 — Day/Night Zombie Survival, Hives, Combat & Zombie Overlord Boss:** Daytime roaming danger vs. deadly dark-night horde assaults scaling by night (all 7 zombie types + **Zombie Overlord** boss raids), wall/building damage states (`*_damaged.glb`), worker repair, and audio SFX.
- **Milestone 5 — Deeper Night/Torch Mechanics, Custom Navigation Feature & Final Exports:** Co-design the dark-night torch/light survival system and custom minimap-replacement navigation feature with the user, plus polished Web & Desktop builds.

## Recent Game Chat Updates
- **2026-12-30:** Completed & verified **Milestone 2** (5-Seat Army Jeep `Seat_0`..`Seat_4` boarding/driving/headlights, all 6 Commanders' `[Z]/[C]/[V]` active abilities & 3D deployables, XP/leveling, auto-combat & Field Medic healing, HQ Tier `1→2→3` unlimited Commanders, 8 troop classes `[B]`, Commander Recruitment `[R]`, Control Groups `1`–`5`, live 3D captures & `3.7 MB` Web export).
- **2026-12-30:** Completed & verified **Milestone 1** (`b4c70e1`).
