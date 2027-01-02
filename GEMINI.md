# GEMINI.md — Master Project Rules (`zombie-survival-rts`)

This repository is the **single source of truth** for the **Warcraft-style Zombie Survival RTS** built in **Godot 4.8**, shared across multiple conversations (**Game Agent**, **Asset Agent**, and any future conversations in this project).

Every agent working in this repository MUST follow these rules strictly.

---

## 1. Mandatory GitHub Sync Loop (Every Task, Every Chat)

Because cloud conversations run in separate VMs, GitHub (`moshi-prog/zombie-survival-rts`, branch `main`) is how all chats stay synced.

1. **START of every task (before reading/editing files):**
   ```bash
   gh auth status
   git pull --rebase origin main
   ```
   Then read `ASSET_SYNC.md` (especially **Section 4: Recent Changes**) and `instructions/GAME_STATUS.md`.
2. **END of every task (after making and verifying changes):**
   - Update `ASSET_SYNC.md` and/or `instructions/GAME_STATUS.md` with what changed.
   - Commit with a clear prefix (`[Game Chat]` or `[Asset Chat]`) and push immediately:
     ```bash
     git add -A
     git commit -m "[Game Chat] <short summary>"   # or [Asset Chat]
     git push origin main
     ```
   - Never leave completed work unpushed. The GitHub repo must always reflect the latest state so the other agent and any brand-new conversation stay up to date.

---

## 2. Role & Folder Ownership Boundaries

| Directory / File | Owner | Rules |
|---|---|---|
| `assets/` | **Asset Agent** (`[Asset Chat]`) | All raw art, spritesheets, icons, tiles, VFX, audio, and `assets/manifest.json`. **Game Agent must NEVER modify or overwrite raw files in `assets/`.** |
| `game/` | **Game Agent** (`[Game Chat]`) | Godot `4.8.stable` project (`project.godot`, scenes `.tscn`, scripts `.gd`, shaders `.gdshader`, resources `.tres`, export presets, tests). **Asset Agent must NEVER modify game code or scenes.** |
| `ASSET_SYNC.md` | **Shared** | Live contract between Asset Agent and Game Agent. Follow Section 3 below strictly. |
| `instructions/` | **Shared** | Persistent project guides (`README.md`, `GAME_DESIGN.md`, `GAME_STATUS.md`, `ASSET_GUIDE.md`) kept up to date so any new conversation can onboard instantly. |
| `GEMINI.md` | **Shared** | Master ruleset. Only update when workflow rules change, and log in `instructions/GAME_STATUS.md`. |

---

## 3. `ASSET_SYNC.md` Protocol

- **Asset Agent (`[Asset Chat]`):**
  - Maintains **Section 1 (Project & Art Specs)** and **Section 3 (Ready Asset Registry)**.
  - Checks **Section 2 (Asset Requests)** before every task.
  - Registers every new asset in Section 3 as `READY` with exact relative path (`assets/...`), pixel dimensions, tile footprint (for buildings/props), and spritesheet grid (`cols`, `rows`, `frame_w`, `frame_h`).
  - When modifying an existing asset, marks its status in Section 3 as `UPDATED` and logs the change tagged `[Asset Chat]` in **Section 4 (Recent Changes)**.
  - Uses consistent lowercase naming (`snake_case` or `kebab-case` — strictly matching what is registered in Section 3; never rename registered paths without updating Section 3 and logging it in Section 4).
- **Game Agent (`[Game Chat]`):**
  - Reads `ASSET_SYNC.md` before every task, checking for new `READY` or `UPDATED` entries and reading Section 4.
  - **Only loads assets using exact paths, dimensions, and frame counts listed in Section 3.**
  - Whenever a new asset or adjustment is needed (size, extra animation frames, transparency fix, etc.), adds a clear checklist item to **Section 2 (Asset Requests)** and logs it tagged `[Game Chat]` in **Section 4**.
  - Once an `UPDATED` asset is wired and verified in Godot, changes its status back to `READY` in Section 3 and logs it tagged `[Game Chat]` in **Section 4**.

---

## 4. Technical Standards

- **Engine:** Godot `4.8.stable` (GDScript, `GL Compatibility` renderer so both Desktop and single-threaded Web/HTML5 exports run cleanly).
- **Asset Integration:** Godot project lives in `game/`. Keep raw assets in top-level `assets/` (and wire them via synced read-only import/copy step or symlink documented in `instructions/GAME_STATUS.md`, never mutating files inside `assets/`).
- **Verification:** Game Agent validates every Godot milestone headlessly (`godot --headless --path game ...`) and verifies clean Web release export before pushing.
- **Documentation Continuity:** Whenever major systems, art specs, or milestones change, update `instructions/GAME_STATUS.md` (and `instructions/GAME_DESIGN.md` / `instructions/ASSET_GUIDE.md` if applicable) before pushing.

---

## 5. Installed Game-Development Skills (`.agents/skills/`)

Curated (`40` total) across the 5 open-source GameDev skill repositories specifically for this **Godot `4.8` 3D Infinite Open-World Zombie Survival RTS** (installed in both `.agents/skills/` and Antigravity's skill library):
- **Godogen (`htdt/godogen` — 2):** `engine-guide` (Godot 4 GDScript traps, headless build gates & capture), `asset-gen`
- **Awesome GameDev Agent Skills (`gamedev-skills/awesome-gamedev-agent-skills` — 27):**
  - *Godot 4 Engine (12):* `godot-3d-essentials`, `godot-gdscript`, `godot-ui-control`, `godot-gdscript-headless-testing`, `godot-shaders`, `godot-animation`, `godot-audio`, `godot-export`, `godot-nodes-scenes`, `godot-physics`, `godot-resources`, `godot-signals-groups`
  - *RTS, Visuals, Shaders, AI & Polish Disciplines (15):* `game-feel`, `game-ai`, `ai-behavior-trees-utility-ai`, `performance-optimization`, `procedural-gen`, `save-systems`, `survival-crafting`, `tower-defense`, `game-visuals`, `shader-programming`, `camera-systems`, `game-ui-ux`, `input-systems`, `audio-design`, `level-design`
- **Claude Code Game Studios (`Donchitos/Claude-Code-Game-Studios` — 7, adapted cleanly for Antigravity):** `balance-check`, `design-review`, `ux-review`, `qa-plan`, `smoke-check`, `playtest-report`, `release-checklist`
- **Three.js Game Skills (`majidmanzarpour/threejs-game-skills` — 2 transferable 3D craft guides):** `threejs-aaa-graphics-builder`, `threejs-aaa-vfx-builder` (art direction, lighting, silhouette & 5-beat VFX choreography principles)
- **Agent Sprite Forge (`0x0funky/agent-sprite-forge` — 2 UI/icon/2D FX art skills):** `generate2dsprite`, `generate2dmedia`

For any Godot / gameplay / shader / VFX / AI / audio / UX / balance / QA task, consult the relevant skill in `.agents/skills/` (or Antigravity's skill library) and follow its verification checks before pushing.
