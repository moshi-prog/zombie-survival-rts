# Asset Guide & Godot 4.8 Standards

This document mirrors our asset pipeline standards so both the **Asset Agent** and any new conversation follow the same format. Live status and exact file paths always live in root `ASSET_SYNC.md`.

## Directory Structure (`assets/`)
```text
assets/
├── manifest.json           # Machine-readable metadata (tile size, theme, resource names, frame grids)
├── terrain/                # Seamless opaque 1x1 ground tiles
├── resources/              # Transparent resource nodes & obstacles/props
├── buildings/              # Transparent player base buildings + construction/rubble states
├── enemies/                # Transparent zombie hives / enemy map structures
├── units/
│   ├── player/             # Uniform 4x4 spritesheets (worker, melee, ranged, specialist, hero)
│   └── zombies/            # Uniform 4x4 spritesheets (walker, runner, brute, spitter)
├── vfx/                    # Transparent projectiles, impact strips, explosions, blood decals
└── ui/                     # Transparent HUD icons, portraits, and 9-slice panel/button frames
```

## Technical Rules for Godot 4.8
1. **Transparency:** All sprites, buildings, props, VFX, and UI elements must be `RGBA` PNGs with clean alpha edges (no solid backgrounds or halo fringe). Only seamless terrain tiles are opaque.
2. **No Baked Text:** Never draw letters, words, or numbers into sprites or UI buttons.
3. **Consistent Camera & Lighting:** Top-down / 3/4 RTS camera angle matching the locked project reference image.
4. **Unit Spritesheets (4×4 uniform grid):**
   - Facing **RIGHT** by default (Godot flips horizontally for left).
   - Equal cell widths/heights, feet anchored bottom-center:
     - **Row 0:** Idle (4 frames)
     - **Row 1:** Walk / Move (4 frames)
     - **Row 2:** Attack — or Gather/Build for Worker (4 frames)
     - **Row 3:** Death (4 frames)
5. **Status Workflow in `ASSET_SYNC.md`:**
   - `READY` — Verified and ready for `game/` to load (or already wired in).
   - `UPDATED` — Modified by `[Asset Chat]`; signals `[Game Chat]` to re-check/re-wire dimensions/frames, then flip back to `READY`.
   - New requests go in **Section 2 (Asset Requests)** and every change is logged in **Section 4 (Recent Changes)** with `[Asset Chat]` or `[Game Chat]`.
