# Game Status & Progress Log (`zombie-survival-rts`)

> **Game Agent:** Update this file after every meaningful change and push to `origin main` so any new conversation can pick up immediately.

## Current Status
- **Phase:** **ALL 5 MILESTONES COMPLETE & VERIFIED (`Urban Outbreak — 3D Infinite Open-World Zombie Survival RTS`)**
- **Engine:** Godot `4.8.stable.official.6b1d9928d` (`GL Compatibility`, occlusion culling enabled)
- **Verified Release Exports (`game/export_presets.cfg`):**
  - **Web (HTML5/WASM — Live on GitHub Pages):** `https://moshi-prog.github.io/zombie-survival-rts/` (`game/build/web/index.html`, `index.pck` = `3.7 MB`, single-threaded, deployed on orphan `gh-pages` branch)
  - **Windows Desktop:** `game/build/windows/UrbanOutbreakRTS.exe` (`104 MB`, self-contained embedded PCK)
  - **Linux Desktop:** `game/build/linux/UrbanOutbreakRTS.x86_64` (`77 MB`, self-contained embedded PCK)
- **GitHub Repo:** `moshi-prog/zombie-survival-rts` (public, attached to project)
- **Installed GameDev Skills (`.agents/skills/` — 40 curated across 5 repos, documented in `GEMINI.md` Section 5):**
  - *Godogen (2):* `engine-guide`, `asset-gen`
  - *Awesome GameDev (27):* 12 Godot 4 skills (`godot-3d-essentials`, `godot-gdscript`, `godot-ui-control`, `godot-gdscript-headless-testing`, `godot-shaders`, `godot-animation`, `godot-audio`, `godot-export`, `godot-nodes-scenes`, `godot-physics`, `godot-resources`, `godot-signals-groups`) + 15 RTS/Visual/Shader/Audio/AI disciplines (`game-feel`, `game-ai`, `ai-behavior-trees-utility-ai`, `performance-optimization`, `procedural-gen`, `save-systems`, `survival-crafting`, `tower-defense`, `game-visuals`, `shader-programming`, `camera-systems`, `game-ui-ux`, `input-systems`, `audio-design`, `level-design`)
  - *Claude Code Game Studios (7):* `balance-check`, `design-review`, `ux-review`, `qa-plan`, `smoke-check`, `playtest-report`, `release-checklist`
  - *Three.js AAA Craft (2):* `threejs-aaa-graphics-builder`, `threejs-aaa-vfx-builder`
  - *Agent Sprite Forge (2):* `generate2dsprite`, `generate2dmedia`
- **Assets Synced (ready to wire next from `19e4b2e`):** `114` 3D `.glb` models (incl. Environment/POI Pack, 10 3D Action VFX, 16 Gore Gibs, Decay v4 units), `97` 2D sprites/UI, `114` 2.5D unit sheets (`manifest_25d.json` v2), and `19` 2.5D VFX/Gore sheets (`assets/` kept 100% pure).

## Complete Feature Inventory (Milestones 1–5 + GameDev-Skills & Visual Overhaul)
1. **Infinite 3D Open World, Stylized Flat Shading, Windy Foliage, Moving Clouds, Cascaded Shadows & DoF:**
   - `InfiniteWorldManager.gd` + `WorldChunk.gd` + `CloudSystem.gd` + `DayNightController.gd` + `RTSCamera.gd` + `game/shaders/` (`flat_terrain`, `wind_tree`, `wind_grass`, `flat_shaded_prop`, `tilt_shift_dof`).
   - Seamless **faceted triangulated low-poly terrain** (`1` draw call/chunk), **true per-face flat shading** (`dFdx`/`dFdy`) across terrain/props/buildings/units, **animated windy trees** (trunk bend + rolling forest gusts + canopy flutter) & **3-blade swaying grass + wildflowers**, **GPU-instanced moving 3D low-poly clouds + synchronized ground cloud shadows + drifting leaves/fireflies**, **4-Split Cascaded Shadow Maps (`SHADOW_PARALLEL_4_SPLITS`, PCF13)**, **Godot 4.8 GL Compatibility SSAO + Glow/Bloom + AgX**, and **zoom-synced WebGL2 Depth of Field** (`DoF: ON/OFF` HUD toggle + `Alt+Middle-Drag` pitch tilt).
   - View Frustum Culling (`~72%` of surrounding chunks culled behind camera), `VisibleOnScreenNotifier3D` off-screen animation sleep, occlusion culling, pooled VFX meshes, and live `[F3]` telemetry.
2. **Commanders, Troops, Crowd Separation AI, 5-Seat Army Jeep & Control Groups:**
   - `GameState.gd`, `UnitEntity.gd`, `SpatialHash.gd`, `VehicleEntity.gd`, `DeployableEntity.gd`, `VFXHelper.gd` — All **6 Commander variants** (Vanguard Sword & Chainsword, Tech-Priest Field Engineer, Combat Medic + Orb Drones, Dual-Pistol Sharpshooter, Tall Forger) with XP/leveling and `[Z]/[C]/[V]` active skills + 3D deployables (`deploy_auto_turret`, `deploy_medic_drone`, `deploy_molten_anvil`, aerial `SignalFlare`).
   - **O(1) Spatial Hash Boid Separation (`SpatialHash.gd`):** Smooth XZ neighbor repulsion prevents friendly squads and 40+ Night Horde zombies from stacking onto a single point.
   - **HQ Tier `1 → 2 → 3` Progression:** Tier 1 (`1/1`) → Tier 2 (`2/2`) → **Tier 3+ (`X / ∞` unlimited Commanders!)**.
   - All **8 Human Troop classes** trainable via `[B]` + interactive **5-Seat Army Jeep** (`Seat_0`..`Seat_4` boarding, fast driving, auto night headlights, `[U]` unload) + **Control Groups `1`–`5`** (`Ctrl+1..5` assign, double-tap focus).
3. **Game Feel, Combat Juice & Accessibility:**
   - Real-time **trauma screen shake** (wall-clock `Time.get_ticks_usec()`, immune to hit-stop freeze) + single-owner overlapping-safe **hit-stop** in `RTSCamera.gd` (with `Shake: ON/OFF` & `DoF: ON/OFF` toggle buttons in `HUD.gd`), squash-and-stretch hit recoil (`UnitEntity.gd`), eased `TRANS_BACK` building placement pops (`BuildingEntity.gd` / `FortGridManager.gd`), and 3D `Label3D` floating damage/level-up/resource popups (`VFXHelper.gd`).
4. **Economy, Livestock Farms, Freeform Base Building & Auto-Connecting Modular Walls:**
   - `ResourceNode.gd`, `BuildingEntity.gd`, `FortGridManager.gd` — Workers harvest Wood (trees) & Scrap (wrecked cars/supply crates) and haul to nearest HQ/Outpost, plus repair damaged walls/structures.
   - **Build Menu `[F]`** with 18 buildable items: Expansion HQs, Supply Shelters, **Cattle Ranch / Pig Pen / Chicken Coop** Food Farms, Scrap Foundry, Med Clinic (heal aura), Greenhouse, Night Burn Barrels, and **drag-to-place auto-connecting Tier 1 Wood & Tier 2 Concrete walls** (4-neighbor straight/corner/T/cross/endcap resolution + automatic `*_damaged.glb` breach swaps!), hinged Wood & sliding Steel gates (`[G]`), auto-firing Watchtowers, and Wood Spikes / Barbed Wire traps.
5. **Day/Night Zombie Survival, Zombie Overlord Boss & Procedural Audio:**
   - `DayNightController.gd`, `ZombieDirector.gd`, `AudioSFX.gd` — Golden sunlit days → pitch-dark atmospheric nights lit by burn barrels, streetlamps, watchtower spotlights, Jeep headlights, Signal Flares, and Molten Anvils.
   - Escalating Night Hordes across all **8 zombie types** (Shambler, Runner, Acid Spitter, Riot Brute, Stitched Hulk, Bone Brute, Claw Mutant, and **Zombie Overlord Commander** boss raids with crimson Boss HP bar), Dawn Victory after Night 5 + Endless Survival mode, Game Over flow, and synthesized 16-bit PCM WAV SFX (`[M]` mute toggle).
6. **Minimap-Free Tactical Horizon Compass & Atomic Versioned Save/Load:**
   - Rotating top **Tactical Horizon Compass** in `HUD.gd` tracking HQ/Outposts, Commanders, Army Jeeps, incoming Night Hordes, and Boss bearings without a classic Warcraft minimap.
   - `SaveManager.gd` autoload — Quick Save `[F5]` / Quick Load `[F9]` + safe-boundary Dawn autosave with `SAVE_VERSION = 1`, stringified world seed, atomic `.tmp` → `.bak` rotation → rename, and automatic corrupt-primary fallback to `.bak`.

## Recent Game Chat Updates
- **2027-01-02:** Installed **30 additional curated GameDev skills** across all 5 featured GitHub repos (`htdt/godogen`, `gamedev-skills/awesome-gamedev-agent-skills`, `Donchitos/Claude-Code-Game-Studios`, `majidmanzarpour/threejs-game-skills`, `0x0funky/agent-sprite-forge`), bringing total installed skills to **40** in `.agents/skills/` and Antigravity's skill library (`GEMINI.md` Section 5 updated).
- **2026-12-30:** **Stylized 3D Visual Overhaul** — Added true flat shading (`flat_terrain`, `flat_shaded_prop`), faceted triangulated terrain, windy trees (`wind_tree`) & swaying 3-blade grass/wildflowers (`wind_grass`), GPU-instanced moving 3D clouds + synchronized moving cloud shadows + wind leaves/night fireflies (`CloudSystem.gd`), **4-Split Cascaded Shadow Maps (PSSM + PCF13)**, **SSAO + Glow + AgX color grading**, and **zoom-synced WebGL2 Depth of Field** (`tilt_shift_dof.gdshader` + `DoF: ON/OFF` HUD toggle + `Alt+Middle-Drag` pitch tilt). Verified visually in OpenGL3 and re-deployed to GitHub Pages.
- **2026-12-30:** Installed 10 curated skills from `awesome-gamedev-agent-skills` (`.agents/skills/` + Antigravity skill library) and incorporated `SpatialHash` boid separation, `SaveManager` atomic `.bak` persistence + Dawn autosave, `RTSCamera` trauma shake + hit-stop (`Shake: ON/OFF` HUD toggle), `VFXHelper` pooled meshes & `Label3D` floating popups, `TONE_MAPPER_AGX`, placement/recoil squash-and-stretch, and zero-leak cleanup. Re-verified headlessly (`VERIFY_ALL_OK` + `check_3d_scene.gd`) and re-deployed to GitHub Pages (`https://moshi-prog.github.io/zombie-survival-rts/`).
- **2026-12-30:** Published live Web build on GitHub Pages (`gh-pages` branch) at `https://moshi-prog.github.io/zombie-survival-rts/`.
- **2026-12-30:** Completed & verified **Milestones 3, 4 & 5** (`VERIFY_ALL_OK`, live 3D visual renders of Tier 2 Concrete expansion & Dark Night Zombie Overlord siege, plus Web + Windows `.exe` + Linux release exports).
- **2026-12-30:** Completed & verified **Milestone 2** (`eef332b`).
- **2026-12-30:** Completed & verified **Milestone 1** (`b4c70e1`).
