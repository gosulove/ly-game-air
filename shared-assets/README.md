# Shared Cross-Platform HD Assets (`shared-assets/`)

This directory is the **single source of truth** for all high-definition 2D arcade art assets and data-driven JSON configurations shared between iOS (`ios/`) and the upcoming Android version.

## Asset Rules
- **Format**: Lossless 32-bit RGBA PNG (RGB PNG for opaque tiles/app icon), preserving full native HD resolution with zero lossy compression.
- **Naming**: Strictly lowercase English + underscores (`^[a-z0-9_]+\.png$`), compatible with Android Studio `res/drawable/` import without renaming.
- **Orientation**:
  - Player aircraft, player projectiles, patrol boat, and rotating turret tops (`player_jet`, `bullet_*`, `homing_missile`, `patrol_boat`, `*_turret`): face **UP** (`+Y`).
  - Enemy aircraft, Boss Titan, enemy bullets, heavy cannon shells, and enemy SAM missiles (`swift_drone`, `red_interceptor`, `tactical_helicopter`, `twin_prop_bomber`, `heavy_gunship`, `stealth_dart`, `boss_titan_*`, `enemy_*`): face **DOWN** (`-Y`).

## Directory Map
- `sprites/player/` — Player fighter jet (`player_jet.png`)
- `sprites/enemies/` — 6 Stage 1 enemy aircraft (`swift_drone`, `red_interceptor`, `tactical_helicopter`, `twin_prop_bomber`, `heavy_gunship`, `stealth_dart`)
- `sprites/boss/` — Stage 1 Boss Aerial Fortress Titan (`boss_titan_normal.png`, `boss_titan_damaged.png`)
- `projectiles/` — LV.1–LV.4 bullets, `homing_missile`, enemy bullets, `enemy_cannon_shell`, `enemy_sam_missile`, `boss_laser_beam`
- `pickups/` — Power-Up (`P`), Bomb (`B`), Health (`H`), Gold Coin
- `environment/` — Seamless `sea_tile.png`, clouds, islands, HD `patrol_boat.png`, 8 non-turret coastal buildings (`military_hangar`, `radar_station`, `fuel_tanks`, `naval_dock`, `command_tower`, `munitions_depot`, `power_station`, `helipad`), and 3 rotating coastal defense turrets (`aa_battery`, `coastal_cannon`, `sam_launcher` — each with full sprite + `_base` & `_turret` layers)
- `ui/` — `btn_bomb.png`, HP bar graphics, UI icons, arcade explosion frames, bomb shockwave, and 1024x1024 `app_icon.png`
- `design-refs/` — Original & v2 design reference sheets
- `config/` — Cross-platform JSON configs (`game_config.json`, `weapons.json`, `enemies.json`, `level_01.json`)

## Syncing to iOS
After replacing any PNG or editing any JSON config, run:
```bash
python3 scripts/sync_assets.py
```
