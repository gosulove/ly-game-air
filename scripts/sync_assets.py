#!/usr/bin/env python3
"""Sync lossless shared-assets/ sprites & JSON configs into the iOS Xcode project.

Usage:
    python3 scripts/sync_assets.py [--check]

Enforces strict lowercase+underscore naming across shared-assets/ so the same
assets can be directly imported into Android Studio (res/drawable/) later.
"""

import argparse
import json
import os
import re
import shutil
import sys

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED_ASSETS = os.path.join(REPO_ROOT, "shared-assets")
IOS_RESOURCES = os.path.join(REPO_ROOT, "ios", "ly-game-air", "Resources")
XCASSETS = os.path.join(IOS_RESOURCES, "Assets.xcassets")
IOS_CONFIG = os.path.join(IOS_RESOURCES, "Config")
IOS_AUDIO = os.path.join(IOS_RESOURCES, "Audio")

SPRITE_FOLDERS = ["sprites", "projectiles", "pickups", "environment", "ui"]
AUDIO_EXTENSIONS = (".mp3", ".wav", ".m4a", ".ogg")
NAME_PATTERN = re.compile(r"^[a-z0-9_]+\.(png|json|jpeg|jpg|mp3|wav|m4a|ogg)$")


def validate_naming() -> list[str]:
    errors = []
    for root, _, files in os.walk(SHARED_ASSETS):
        for fname in files:
            if fname.startswith(".") or fname == "README.md":
                continue
            if not NAME_PATTERN.match(fname):
                rel = os.path.relpath(os.path.join(root, fname), REPO_ROOT)
                errors.append(f"Invalid asset filename (must be lowercase + underscores): {rel}")
    return errors


def write_json(path: str, data: dict):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


def sync_ios_assets():
    if os.path.exists(XCASSETS):
        shutil.rmtree(XCASSETS)
    os.makedirs(XCASSETS, exist_ok=True)

    # Root Assets.xcassets Contents.json
    write_json(
        os.path.join(XCASSETS, "Contents.json"),
        {"info": {"author": "xcode", "version": 1}},
    )

    # LaunchOcean.colorset matching Stage 1 sea palette (#144775)
    colorset_dir = os.path.join(XCASSETS, "LaunchOcean.colorset")
    write_json(
        os.path.join(colorset_dir, "Contents.json"),
        {
            "colors": [
                {
                    "color": {
                        "color-space": "srgb",
                        "components": {
                            "alpha": "1.000",
                            "blue": "0.459",
                            "green": "0.278",
                            "red": "0.078",
                        },
                    },
                    "idiom": "universal",
                }
            ],
            "info": {"author": "xcode", "version": 1},
        },
    )

    # AppIcon.appiconset from shared-assets/ui/app_icon.png
    app_icon_src = os.path.join(SHARED_ASSETS, "ui", "app_icon.png")
    appicon_dir = os.path.join(XCASSETS, "AppIcon.appiconset")
    os.makedirs(appicon_dir, exist_ok=True)
    if os.path.exists(app_icon_src):
        shutil.copy2(app_icon_src, os.path.join(appicon_dir, "app_icon.png"))
        write_json(
            os.path.join(appicon_dir, "Contents.json"),
            {
                "images": [
                    {
                        "filename": "app_icon.png",
                        "idiom": "universal",
                        "platform": "ios",
                        "size": "1024x1024",
                    }
                ],
                "info": {"author": "xcode", "version": 1},
            },
        )

    # Sync every lossless PNG sprite into its own universal HD imageset
    synced_count = 0
    seen_names: dict[str, str] = {}
    for folder in SPRITE_FOLDERS:
        folder_path = os.path.join(SHARED_ASSETS, folder)
        if not os.path.isdir(folder_path):
            continue
        for root, _, files in os.walk(folder_path):
            for fname in sorted(files):
                if not fname.endswith(".png") or fname == "app_icon.png":
                    continue
                stem = os.path.splitext(fname)[0]
                src_path = os.path.join(root, fname)
                if stem in seen_names:
                    raise RuntimeError(
                        f"Duplicate asset name '{stem}': {seen_names[stem]} and {src_path}"
                    )
                seen_names[stem] = src_path

                imageset_dir = os.path.join(XCASSETS, f"{stem}.imageset")
                os.makedirs(imageset_dir, exist_ok=True)
                shutil.copy2(src_path, os.path.join(imageset_dir, fname))
                write_json(
                    os.path.join(imageset_dir, "Contents.json"),
                    {
                        "images": [
                            {
                                "filename": fname,
                                "idiom": "universal",
                            }
                        ],
                        "info": {"author": "xcode", "version": 1},
                    },
                )
                synced_count += 1

    # Sync JSON configs
    if os.path.exists(IOS_CONFIG):
        shutil.rmtree(IOS_CONFIG)
    os.makedirs(IOS_CONFIG, exist_ok=True)
    config_src_dir = os.path.join(SHARED_ASSETS, "config")
    config_count = 0
    if os.path.isdir(config_src_dir):
        for fname in sorted(os.listdir(config_src_dir)):
            if fname.endswith(".json"):
                src = os.path.join(config_src_dir, fname)
                # Validate valid JSON while syncing
                with open(src, "r", encoding="utf-8") as f:
                    json.load(f)
                shutil.copy2(src, os.path.join(IOS_CONFIG, fname))
                config_count += 1

    # Sync Audio files (BGM / SFX)
    if os.path.exists(IOS_AUDIO):
        shutil.rmtree(IOS_AUDIO)
    os.makedirs(IOS_AUDIO, exist_ok=True)
    audio_src_dir = os.path.join(SHARED_ASSETS, "audio")
    audio_count = 0
    if os.path.isdir(audio_src_dir):
        for fname in sorted(os.listdir(audio_src_dir)):
            if fname.lower().endswith(AUDIO_EXTENSIONS):
                src = os.path.join(audio_src_dir, fname)
                shutil.copy2(src, os.path.join(IOS_AUDIO, fname))
                audio_count += 1

    print(
        f"Synced {synced_count} lossless PNG imagesets + AppIcon, "
        f"{config_count} JSON configs, and {audio_count} audio files to iOS Resources."
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="Only validate naming and JSON integrity")
    args = parser.parse_args()

    errors = validate_naming()
    if errors:
        for e in errors:
            print(f"ERROR: {e}", file=sys.stderr)
        sys.exit(1)

    if args.check:
        # Validate JSON files
        config_src_dir = os.path.join(SHARED_ASSETS, "config")
        for fname in sorted(os.listdir(config_src_dir)):
            if fname.endswith(".json"):
                with open(os.path.join(config_src_dir, fname), "r", encoding="utf-8") as f:
                    json.load(f)
        print("Asset naming & JSON config validation PASSED.")
        return

    sync_ios_assets()


if __name__ == "__main__":
    main()
