# Game Design Document — 3D Infinite Open-World Zombie Survival RTS

## 1. High-Level Concept
A **3D Micro-Voxel Open-World Zombie Survival RTS** inspired by classic **Warcraft III**, built in **Godot `4.8.stable`** (`GL Compatibility` renderer for smooth Desktop and Web/HTML5 playability).

- **No Level-by-Level Campaigns:** One continuous, **infinite procedural 3D open world** generated deterministically from a world seed. Explore freely, scout new urban/wilderness sectors, build bases and outposts anywhere, and survive escalating nights.
- **No Classic RTS Minimap:** The HUD intentionally omits a Warcraft-style minimap / navigation radar (reserved for a custom in-world navigation feature to be designed later).
- **Art & Progression Style:** True **3D `.glb` open-world RTS** (`4.0m × 4.0m` grid, `Y = 0.0` grounded) combining our approved **micro-voxel buildings** with **clean stylized flat-shaded low-poly walls, spikes/traps, and articulated 7-node units/Commanders** (BrainchildPL-inspired tapered logs, beveled armor, sharp spikes—not overly blocky cubes; animated via `voxel_unit_animator.gd`), paired with crisp 2D portraits/icons from `assets/ui/`.

---

## 2. Infinite Open-World Performance Architecture
Applying **View Frustum Culling + Occlusion Culling** tailored to a 3D RTS so infinite exploration stays lightweight on modest PCs:
1. **Deterministic Seed Chunk Streaming (`16×16` tiles = `64m × 64m` chunks):** Unexplored chunks cost zero RAM and zero disk. Only chunks intersecting the camera frustum + a small border buffer spawn 3D geometry.
2. **Delta-Only Persistence:** Untouched explored chunks are discarded and regenerated identically from the seed if revisited; only player-modified chunks (bases, walls, chopped trees, cleared hives) store tiny diff records.
3. **Frustum Culling + Off-Screen Sleep:** Godot's `Camera3D` frustum-culls meshes outside view; `VisibleOnScreenNotifier3D` and distance ranges (`visibility_range_end`) pause off-screen skeletal/limb animation & shadows while running bases and combat on a lightweight low-frequency simulation tick.
4. **Occlusion Culling & `MultiMeshInstance3D` Batching:** Large buildings and fortified walls provide occlusion volumes, while terrain tiles, trees, props, and wall segments render via batched `MultiMeshInstance3D` draw calls.
5. **Bounded Distant Zombie Spawns:** Wild zombies far outside both camera view and active player bases despawn back into lightweight zone-threat density values.

---

## 3. Controls & 3D RTS Camera
- **Camera3D:** Smooth angled overhead RTS camera — `WASD` / Arrow keys / middle-mouse drag panning, mouse-wheel zoom, `Q`/`E` smooth orbit rotation to inspect bases & walls from any angle.
- **Selection:** Left-click unit/building, drag-box multi-selection, double-click same type, `Shift`-click toggle, `1`–`5` control groups.
- **Commands:** Right-click move / attack / gather / repair, `A` + left-click Attack-Move, `S` Stop, bottom command card + hotkeys for building, training, abilities, and drag-placing auto-connecting walls.

---

## 4. Base Progression & Modular Fortifications
- **Resources:** **Wood** (trees/timber), **Scrap** (wrecked vehicles/urban metal), and **Supply** (population cap from Shelters).
- **Tech Progression:**
  - **Tier 1 — Frontier Camp (Wood):** Timber Command Hall, Wooden Shelters, Barracks Camp, **Tier 1 Modular Wooden Palisades** (`wall_wood_*`), Hinged Fort Gates, Wooden Watchtowers, Wood Spikes, Campfires/Torches.
  - **Tier 2 — Urban Outpost (Concrete & Scrap):** Upgraded Firehouse Command HQ (`hq_fire_station.glb`), Multi-Story Apartment Shelters (`shelter_apartment.glb`), Scrap Foundry (`scrap_foundry.glb`), Field Med Clinic (`med_clinic_tent.glb`), Greenhouse (`rooftop_greenhouse.glb`), **Tier 2 Reinforced Concrete & Steel Barricades** (`barricade_wall_*`), Ramparts, Armored Gates, Spotlight Watchtowers, Barbed Wire.
  - **Tier 3 — Command Fortress:** Top-tier HQ Fortress unlocking advanced upgrades and **unlimited Commander recruitment** for expanding across the infinite open world.
- **Auto-Connecting Modular Walls:** Drag-to-place on the `4.0m` grid automatically resolves straights, 90° corners, T-junctions, 4-way crosses, endcaps, ramparts, gates, and damaged breach meshes.

---

## 5. Commanders (Warcraft III-Style Hero System)
### Unlock & Recruitment Rule
- **HQ Tier 1:** Pick **1 starting Commander** (free leader).
- **HQ Tier 2:** Unlock a **2nd Commander** slot.
- **HQ Tier 3:** Unlock a **3rd Commander** slot — **and once HQ Tier 3 is reached, there is NO cap on recruiting additional Commanders** (train as many Commanders as your economy and supply support to lead multiple squads/outposts across the infinite world!).
- Every Commander gains **XP from combat**, levels up stats, and unlocks/ranks up 3 active/passive abilities.

### Locked Roster (5 Commander Classes)
1. **Vanguard Commander** *(Tank / Frontline Leader)*
   - Heavy riot armor & shield; *Rally Aura* (boosts nearby troops' armor/damage), *Shockwave Slam* (AoE knockback/stun), *Hold the Line* (heavy armor/taunt).
2. **Field Engineer Commander** *(Tech / Defense Specialist)*
   - Fortification & turret builder; *Deploy Auto-Turret*, *Rapid Field Repair* (repairs walls/gates/buildings mid-siege), *Shock/Spike Trap*.
3. **Combat Medic Commander** *(Support / Healer)*
   - Expedition sustain specialist; *Healing Pulse* (AoE squad heal), *Adrenaline Stim* (fire-rate & move-speed buff), *Emergency Shield*.
4. **Sharpshooter Commander** *(Ranged / Recon)*
   - Long-range precision & night scout; *Piercing Snipe* (high single-target damage vs Brutes/Spitters), *Signal Flare* (illuminates pitch-dark night zones & reveals threats), *Rapid Volley*.
5. **Forger Commander** *(Dwarf-Inspired Master Blacksmith / Heavy Bruiser & Crafter)*
   - Stocky, bearded scrap-smith wielding a massive forge hammer; *Forge Hammer Slam* (heavy AoE stun & armor-shatter), *Masterwork Temper* (buffs nearby troops' weapon/armor & strengthens fortifications), *Molten Anvil* (drops a blazing portable forge that lights up dark nights, buffs nearby fighters, and scorches adjacent zombies).

---

## 6. Troops & Day/Night Zombie Survival
- **Regular Troops:** Scavenger Worker (`char_scavenger_worker.glb`), Survivor Scout / Rifleman (`char_survivor_scout.glb`), Wall Guard / Heavy Defender (`char_wall_guard.glb`).
- **Day / Night Cycle:**
  - **Day:** Bright warm sunlight; relatively safe for exploring, scouting, gathering Wood/Scrap, and building — while roaming infected packs and urban ruins/hives still pose real danger.
  - **Night:** Deep darkness (built with dynamic torch/campfire/spotlight/flare light-radius architecture so deeper darkness & light survival mechanics can be expanded as we iterate); **much deadlier**, with heightened zombie spawns and coordinated hordes assaulting player bases!
- **Zombie Roster:** Shambler (`zombie_shambler.glb`), Fast Runner (`zombie_runner.glb`), Armored Riot Brute (`zombie_riot_brute.glb`), Acid Spitter (requested 3D), and Zombie Hives (requested 3D) in blighted districts.
