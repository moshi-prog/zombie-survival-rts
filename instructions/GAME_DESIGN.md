# Game Design Document — Warcraft-Style Zombie Survival RTS

## 1. High-Level Concept
A classic **Warcraft-inspired Real-Time Strategy (RTS)** set in a **Zombie Survival** scenario, built in **Godot 4.8** (`GL Compatibility` renderer for Desktop + Web/HTML5 playability).

- **Core Loop:** Gather resources → Build & fortify your base → Train and upgrade an army → Push out to clear zombie hives and claim resource expansions → Survive escalating zombie horde waves.

---

## 2. Controls & Camera (Classic RTS)
- **Camera:** Top-down / 3/4 view with WASD / Arrow keys / middle-mouse drag panning, mouse-wheel zoom, edge-clamping to map bounds, and clickable minimap jump.
- **Selection:** Left-click single unit/building, drag-box multi-unit selection, double-click to select same unit type, Shift-click to add/remove selection, `1`–`5` control groups.
- **Commands:**
  - Right-click ground → Move
  - Right-click enemy/hive → Attack
  - Right-click resource (with Workers) → Gather & auto-return to nearest HQ
  - Right-click damaged/unfinished building (with Workers) → Build / Repair
  - `A` + left-click → Attack-Move
  - `S` → Stop
  - Bottom command card + hotkeys → Build structures, train units, research upgrades, set rally point

---

## 3. Economy & Expansion
- **Resource 1 (Wood / Materials):** Harvested from trees/timber nodes around the map.
- **Resource 2 (Primary Salvage / Gold):** Harvested from primary resource nodes (limited near starting HQ, motivating expansion to contested zones!).
- **Population / Supply Cap:** Raised by building Shelters (`shelter`). Units cannot be trained past cap.
- **Expansion Mechanic:** Starting nodes deplete over time. Players clear zombie pockets and hives to build forward **Command HQs** + walls/watchtowers around rich outer resource zones.

---

## 4. Player Buildings
| Building | Footprint | Role |
|---|---|---|
| **Command HQ (Tier 1 / Tier 2)** | `3×3` | Resource drop-off, trains Workers, upgrades to Tier 2 (unlocks Armory & Hero/Specialist). Can be built at expansions. |
| **Supply Shelter** | `2×2` | Increases max army population cap. |
| **Barracks** | `3×3` | Trains Melee, Ranged, and (once unlocked) Specialist/Hero units with rally point support. |
| **Armory / Workshop** | `2×2` | Researches weapon/armor upgrades and unlocks advanced units. |
| **Watchtower** | `2×2` | Automated ranged defense targeting nearest zombies. |
| **Wall Segment** | `1×1` | Impassable defensive barrier creating chokepoints. |
| **Gate (Open / Closed)** | `2×1` | Toggleable pass-through barrier for player units while blocking zombies when closed. |

---

## 5. Player Units
| Unit | Role |
|---|---|
| **Worker** | Harvests Wood & Primary resource, constructs and repairs buildings. |
| **Melee** | High-HP frontline tank holding zombies away from ranged squads and walls. |
| **Ranged** | Consistent ranged DPS effective behind walls or melee lines. |
| **Specialist** | High-impact support/AoE unit (unlocked via Armory/Tier 2). |
| **Hero / Commander** | Unique leader unit that gains XP/levels from kills with active ability & rally aura. |

---

## 6. Zombie Enemies & Escalation
- **Walker:** Standard slow swarm enemy.
- **Runner:** Fast, fragile flanker that punishes exposed workers or weak walls.
- **Brute:** High-HP siege zombie dealing heavy damage to walls and buildings.
- **Spitter:** Ranged acid zombie forcing active counterattacks instead of pure turtling.
- **Zombie Hives (`3×3`):** Map spawners surrounded by blighted ground. Periodically reinforce roaming packs until destroyed; destroying hives clears space for expansions and grants bonus resources.
- **Wave Director:** Countdown timer to escalating horde waves attacking from map edges / active hives, culminating in a final mega-wave victory condition (plus optional endless mode).

---

## 7. Godot 4.8 Architecture Plan (`game/`)
- `game/project.godot` — `GL Compatibility`, single-threaded Web export preset (`variant/thread_support=false`).
- `game/scripts/autoload/` — `AssetCatalog.gd` (reads exact registered paths/metadata from `ASSET_SYNC.md` / `manifest.json`), `GameState.gd`, `AudioManager.gd`.
- `game/scenes/world/` — TileMap/terrain layer, fog-of-war overlay, AStarGrid2D navigation grid, RTS camera controller.
- `game/scenes/entities/` — Base `Unit.gd`, `Building.gd`, `ResourceNode.gd`, `Projectile.gd`, `ZombieHive.gd`.
- `game/scenes/ui/` — Classic Warcraft-style bottom HUD (minimap, unit portrait/stats, 3×3 command card, top resource/wave bar, build ghost preview, victory/defeat overlay).
