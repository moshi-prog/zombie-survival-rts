# Project Onboarding & Instructions (`zombie-survival-rts`)

Welcome! Read this folder + root `GEMINI.md` and `ASSET_SYNC.md` at the start of **any new conversation** so you immediately have full context on the project.

## Repository Layout

```text
zombie-survival-rts/
├── GEMINI.md                    # Master rules & mandatory GitHub sync loop
├── ASSET_SYNC.md                # Live Asset <-> Game sync contract & Ready Asset Registry
├── instructions/
│   ├── README.md                # This onboarding guide (for new chats)
│   ├── GAME_DESIGN.md           # Full Warcraft-style Zombie Survival RTS design spec
│   ├── GAME_STATUS.md           # Live milestone progress, architecture notes, & next steps
│   └── ASSET_GUIDE.md           # Art/spritesheet/naming rules & Godot 4.8 asset standards
├── assets/                      # OWNED BY ASSET AGENT (raw art, audio, manifest.json)
└── game/                        # OWNED BY GAME AGENT (Godot 4.8 project)
```

## Quick-Start Checklist for Any New Conversation

1. **Pull latest from GitHub first:**
   ```bash
   gh auth status
   git pull --rebase origin main
   ```
2. **Read the 4 core docs in order:**
   - `GEMINI.md` (rules & ownership boundaries)
   - `ASSET_SYNC.md` (locked art specs, pending requests, ready asset registry, recent changes)
   - `instructions/GAME_STATUS.md` (what is already built and what comes next)
   - `instructions/GAME_DESIGN.md` (gameplay mechanics & architecture)
3. **If you are the Game Agent in a fresh cloud VM without Godot 4.8 installed:**
   Run the one-time Godot `4.8.stable` + export templates install:
   ```bash
   mkdir -p ~/.local/bin ~/.local/share/godot/export_templates/4.8.stable /tmp/godot_setup/tpz
   curl -fL "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip" -o /tmp/godot_setup/godot.zip
   unzip -o /tmp/godot_setup/godot.zip -d /tmp/godot_setup/
   mv /tmp/godot_setup/Godot_v4.8-stable_linux.x86_64 ~/.local/bin/godot
   chmod +x ~/.local/bin/godot
   export PATH="$HOME/.local/bin:$PATH"
   curl -fL "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz" -o /tmp/godot_setup/templates.tpz
   unzip -q -o /tmp/godot_setup/templates.tpz -d /tmp/godot_setup/tpz
   mv /tmp/godot_setup/tpz/templates/* ~/.local/share/godot/export_templates/4.8.stable/
   rm -rf /tmp/godot_setup
   godot --version
   ```
4. **After every completed update:**
   - Update `ASSET_SYNC.md` and/or `instructions/GAME_STATUS.md`.
   - Commit and push to `origin main` immediately so GitHub and every other chat stay current.
