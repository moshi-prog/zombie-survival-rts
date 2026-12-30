# Game Status & Progress Log (`zombie-survival-rts`)

> **Game Agent:** Update this file after every meaningful change and push to `origin main` so any new conversation can pick up immediately.

## Current Status
- **Phase:** **ALL 5 MILESTONES COMPLETE & VERIFIED (`Urban Outbreak — 3D Infinite Open-World Zombie Survival RTS`)**
- **Engine:** Godot `4.8.stable.official.6b1d9928d` (`GL Compatibility`, occlusion culling enabled)
- **Verified Release Exports (`game/export_presets.cfg`):**
  - **Web (HTML5/WASM):** `game/build/web/index.html` (`index.pck` = `3.7 MB`, single-threaded, live preview verified)
  - **Windows Desktop:** `game/build/windows/UrbanOutbreakRTS.exe` (`104 MB`, self-contained embedded PCK)
  - **Linux Desktop:** `game/build/linux/UrbanOutbreakRTS.x86_64` (`77 MB`, self-contained embedded PCK)
- **GitHub Repo:** `moshi-prog/zombie-survival-rts` (public, attached to project)
- **Assets Synced (`556bf9d` → all `READY`):** `72` 3D `.glb` models + `94` 2D PNGs registered in `ASSET_SYNC.md` Section 3 (`0` missing, `0` unverified `UPDATED` entries; `assets/` kept 100% pure).

## Complete Feature Inventory (Milestones 1–5)
1. **Infinite 3D Open World & Performance Culling:**
   - `InfiniteWorldManager.gd` + `WorldChunk.gd` + `RTSCamera.gd` — Deterministic seed `64m × 64m` chunk streaming, `MultiMeshInstance3D` ground/grass batching, View Frustum Culling (`~72%` of surrounding chunks culled behind camera), `VisibleOnScreenNotifier3D` off-screen animation sleep, occlusion culling, and live `[F3]` telemetry.
2. **Commanders, Troops, 5-Seat Army Jeep & Control Groups:**
   - `GameState.gd`, `UnitEntity.gd`, `VehicleEntity.gd`, `DeployableEntity.gd`, `VFXHelper.gd` — All **6 Commander variants** (Vanguard Sword & Chainsword, Tech-Priest Field Engineer, Combat Medic + Orb Drones, Dual-Pistol Sharpshooter, Tall Forger) with XP/leveling and `[Z]/[C]/[V]` active skills + 3D deployables (`deploy_auto_turret`, `deploy_medic_drone`, `deploy_molten_anvil`, aerial `SignalFlare`).
   - **HQ Tier `1 → 2 → 3` Progression:** Tier 1 (`1/1`) → Tier 2 (`2/2`) → **Tier 3+ (`X / ∞` unlimited Commanders!)**.
   - All **8 Human Troop classes** trainable via `[B]` + interactive **5-Seat Army Jeep** (`Seat_0`..`Seat_4` boarding, fast driving, auto night headlights, `[U]` unload) + **Control Groups `1`–`5`** (`Ctrl+1..5` assign, double-tap focus).
3. **Economy, Livestock Farms, Freeform Base Building & Auto-Connecting Modular Walls:**
   - `ResourceNode.gd`, `BuildingEntity.gd`, `FortGridManager.gd` — Workers harvest Wood (trees) & Scrap (wrecked cars/supply crates) and haul to nearest HQ/Outpost, plus repair damaged walls/structures.
   - **Build Menu `[F]`** with 18 buildable items: Expansion HQs, Supply Shelters, **Cattle Ranch / Pig Pen / Chicken Coop** Food Farms, Scrap Foundry, Med Clinic (heal aura), Greenhouse, Night Burn Barrels, and **drag-to-place auto-connecting Tier 1 Wood & Tier 2 Concrete walls** (4-neighbor straight/corner/T/cross/endcap resolution + automatic `*_damaged.glb` breach swaps!), hinged Wood & sliding Steel gates (`[G]`), auto-firing Watchtowers, and Wood Spikes / Barbed Wire traps.
4. **Day/Night Zombie Survival, Zombie Overlord Boss & Procedural Audio:**
   - `DayNightController.gd`, `ZombieDirector.gd`, `AudioSFX.gd` — Golden sunlit days → pitch-dark atmospheric nights lit by burn barrels, streetlamps, watchtower spotlights, Jeep headlights, Signal Flares, and Molten Anvils.
   - Escalating Night Hordes across all **8 zombie types** (Shambler, Runner, Acid Spitter, Riot Brute, Stitched Hulk, Bone Brute, Claw Mutant, and **Zombie Overlord Commander** boss raids with crimson Boss HP bar), Dawn Victory after Night 5 + Endless Survival mode, Game Over flow, and synthesized 16-bit PCM WAV SFX (`[M]` mute toggle).
5. **Minimap-Free Tactical Horizon Compass & Delta Save/Load:**
   - Rotating top **Tactical Horizon Compass** in `HUD.gd` tracking HQ/Outposts, Commanders, Army Jeeps, incoming Night Hordes, and Boss bearings without a classic Warcraft minimap.
   - Quick Save `[F5]` / Quick Load `[F9]` persisting world seed, chunk deltas, structures, troops, Commanders, and Army Jeeps to `user://savegame.json`.

## Recent Game Chat Updates
- **2026-12-30:** Completed & verified **Milestones 3, 4 & 5** (`VERIFY_ALL_OK`, live 3D visual renders of Tier 2 Concrete expansion & Dark Night Zombie Overlord siege, plus Web + Windows `.exe` + Linux release exports).
- **2026-12-30:** Completed & verified **Milestone 2** (`eef332b`).
- **2026-12-30:** Completed & verified **Milestone 1** (`b4c70e1`).
