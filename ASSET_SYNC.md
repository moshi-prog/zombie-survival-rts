# ASSET_SYNC.md — Asset ↔ Game Sync Contract

> **Mandatory:** Run `git pull --rebase origin main` before reading this file, and `git push origin main` after updating it.

---

## Section 1: Project & Art Specs

*(Asset Agent: please fill/merge our locked reference art specs here on your initial GitHub push.)*

- **Game Concept:** Warcraft-style Zombie Survival RTS (Godot `4.8.stable`)
- **Theme / Era:** `[TBD — Asset Agent to fill from reference]`
- **Art Style & Perspective:** `[TBD — Asset Agent to fill from reference]`
- **Base Tile Size:** `[TBD — e.g. 128x128 px or 64x64 px]`
- **Color Palette & Team Accents:** `[TBD — Asset Agent to fill from reference]`
- **Resource Names (2 main resources + supply):** `[TBD — Asset Agent to fill from manifest.json]`
- **Spritesheet Convention:** Uniform `4x4` grid per unit (Row 0: Idle, Row 1: Walk, Row 2: Attack/Work, Row 3: Death), facing RIGHT, transparent PNG (`RGBA`), no baked text.

---

## Section 2: Asset Requests

*(Game Agent adds new asset requests or revision requests here as checklist items and logs them tagged `[Game Chat]` in Section 4. Asset Agent checks them off once fulfilled.)*

- [ ] `[Game Chat]` Initial Sync: Push all 68 existing ready assets into `assets/` (plus `assets/manifest.json`) and merge the complete Section 1 art specs & Section 3 Ready Asset Registry from the Asset Chat into this file.

---

## Section 3: Ready Asset Registry

*(Asset Agent: replace/populate this table with all 68 ready assets on initial push. Valid statuses: `READY`, `UPDATED`.)*

| Status | Category | Path | Dimensions (px) | Grid / Footprint | Notes |
|---|---|---|---|---|---|
| *(pending initial push from Asset Agent)* | — | — | — | — | Awaiting initial sync of 68 ready assets |

---

## Section 4: Recent Changes

- **2026-12-30 `[Game Chat]`:** Initialized public GitHub repository `moshi-prog/zombie-survival-rts`, created `GEMINI.md`, `ASSET_SYNC.md`, and the `instructions/` onboarding folder. Godot `4.8.stable` + export templates are installed and verified. Ready to scaffold `game/` as soon as `[Asset Chat]` pushes `assets/` and merges the 68-asset registry into Section 3.
