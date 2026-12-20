# Shared Cross-Platform HD Assets (`shared-assets/`)

This directory is the **single source of truth** for all high-definition 2D arcade art assets and data-driven JSON configurations shared between iOS (`ios/`) and the upcoming Android version.

## Asset Rules
- **Format**: Lossless 32-bit RGBA PNG (RGB PNG for opaque tiles/app icon), preserving full native HD resolution with zero lossy compression.
- **Naming**: Strictly lowercase English + underscores (`^[a-z0-9_]+\.png$`), compatible with Android Studio `res/drawable/` import without renaming.
- **Orientation**:
  - Player aircraft & player projectiles (`player_jet`, `bullet_*`, `homing_missile`): face **UP** (`+Y`).
  - Enemy aircraft, Boss Titan, & enemy bullets (`swift_drone`, `red_interceptor`, `tactical_helicopter`, `twin_prop_bomber`, `boss_titan_*`, `enemy_bullet_*`): face **DOWN** (`-Y`).

## Directory Map
- `sprites/player/` — Player fighter jet (`player_jet.png`)
- `sprites/enemies/` — Stage 1 enemy aircraft (`swift_drone.png`, `red_interceptor.png`, `tactical_helicopter.png`, `twin_prop_bomber.png`)
- `sprites/boss/` — Stage 1 Boss Aerial Fortress Titan (`boss_titan_normal.png`, `boss_titan_damaged.png`)
- `projectiles/` — LV.1–LV.4 bullets, homing missile, enemy bullets, boss core laser
- `pickups/` — Power-Up (`P`), Bomb (`B`), Health (`H`), Gold Coin
- `environment/` — Seamless `sea_tile.png`, clouds, islands, patrol boat, and 5 coastal military structures
- `ui/` — `btn_bomb.png`, HP bar graphics, UI icons, arcade explosion frames, bomb shockwave, and 1024x1024 `app_icon.png`
- `design-refs/` — Original design reference images
- `config/` — Cross-platform JSON configs (`game_config.json`, `weapons.json`, `enemies.json`, `level_01.json`)

## Syncing to iOS
After replacing any PNG or editing any JSON config, run:
```bash
python3 scripts/sync_assets.py
```
