# ly-game-air (Stage 1: Sea Front)

Native iOS vertical arcade shoot-'em-up built with **SwiftUI + SpriteKit**, featuring decoupled lossless HD 2D arcade assets ready for future Android porting and a modular, data-driven architecture.

## Highlights
- **Instant Launch**: Launches directly into **STAGE 1: SEA FRONT** (no pre-game menus or aircraft selection).
- **Devices**: iPhone 17 & iPad (Portrait, adaptive logical canvas, 120Hz ProMotion support).
- **Controls**: Full-screen single-finger drag (`Touch to Move`) with smooth interpolation and upward finger-clearance offset (`touchOffsetY`); automatic continuous shooting; bottom-left red `BOMB` button (`x2` start, `x3` max).
- **Weapon Upgrades (LV.1 – LV.4)**:
  - **LV.1 `BASE CANNON`**: Dual straight golden rounds.
  - **LV.2 `TRIPLE SPREAD`**: 3-way spread (±15°).
  - **LV.3 `FIVE-WAY FAN`**: 5-way heavy fan (35° span with high-damage orange-red wing rounds).
  - **LV.4 `MAX OVERDRIVE`**: 5-way heavy cannon + 2 wing-mounted auto-seeking homing missiles every 1.5s.
- **Stage 1 Boss**: **AERIAL FORTRESS TITAN (BF-99)** (HP 2500) at 45s with Phase 1 wing turret barrages and Phase 2 damaged core wide laser + Swift Drone launchers.

## Repository Structure
```text
├── shared-assets/                 # Lossless HD PNGs & shared JSON configs (iOS + future Android)
│   ├── sprites/player/            # player_jet.png
│   ├── sprites/enemies/           # swift_drone, red_interceptor, tactical_helicopter, twin_prop_bomber
│   ├── sprites/boss/              # boss_titan_normal, boss_titan_damaged
│   ├── projectiles/               # LV.1–LV.4 bullets, homing_missile, enemy bullets, boss_laser_beam
│   ├── pickups/                   # pickup_power, pickup_bomb, pickup_health, pickup_coin
│   ├── environment/               # sea_tile, islands, clouds, patrol_boat, 5 coastal structures
│   ├── ui/                        # btn_bomb, HUD bars, explosions, shockwave, app_icon
│   ├── design-refs/               # Original design reference sheets
│   └── config/                    # game_config.json, weapons.json, enemies.json, level_01.json
├── ios/
│   ├── project.yml                # XcodeGen project specification
│   ├── ly-game-air/               # SwiftUI + SpriteKit iOS source & synced Resources
│   └── ly-game-airTests/          # XCTest suite validating configs & combat specs
├── scripts/
│   └── sync_assets.py             # Validates naming & syncs shared-assets -> ios/Resources
├── docs/
│   └── TESTFLIGHT_SETUP.md        # GitHub Actions TestFlight signing & upload guide
└── .github/workflows/
    ├── ios-ci.yml                 # Automated macOS Xcode build & unit tests
    └── ios-testflight.yml         # Automated IPA archive & TestFlight upload
```

## Quick Start on macOS (Xcode)
```bash
# 1. Sync shared-assets & JSON configs (run whenever you edit assets/configs)
python3 scripts/sync_assets.py

# 2. Generate Xcode project (requires XcodeGen: brew install xcodegen)
cd ios && xcodegen generate

# 3. Open in Xcode and run on iPhone 17 / iPad
open ly-game-air.xcodeproj
```

## Tuning Gameplay & Adding Stage 2+
- All player stats, hitbox (`6x6`), touch offset, damage table (`-20 / -25 / -30 HP`), bomb specs, weapons (`LV.1–LV.4`), enemy/Boss HP, and Stage 1 wave/coastal timelines live in [`shared-assets/config/`](shared-assets/config/).
- Edit any JSON value or replace any PNG in `shared-assets/`, run `python3 scripts/sync_assets.py`, and rebuild—no Swift logic changes needed.
- To add Stage 2 later, create `shared-assets/config/level_02.json` and pass `levelFile: "level_02"` to `ConfigLoader`.

## TestFlight CI/CD
See [docs/TESTFLIGHT_SETUP.md](docs/TESTFLIGHT_SETUP.md) for configuring App Store Connect secrets and uploading builds automatically via GitHub Actions.
