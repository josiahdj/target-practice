# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## The project

Target Practice is a target-shooting game in Godot 4.8 (GDScript), inspired by the feel of Link's Crossbow Training. Its name, art, levels and sounds are all original; keep them that way. It is played on a Steam Deck, or on a Linux PC connected to a TV with an Xbox controller, so everything must work from a controller and read clearly from a couch.

`README.md` covers the levels, controls, tuning files and installation.

## Working rules

- This repo is public. Keep names, email addresses, hostnames and other identifying details out of files and commits. Commit with the git identity already configured here, which uses a GitHub no-reply address.
- `HANDOFF.md`, when present, is a private local note with the current status and open questions. Read it at the start of a session, and never commit it.
- The game was once called "Dusk Range", which is now only the name of level 1. The old name survives on purpose in `OLD_SAVE` in `save_data.gd`, which finds saves from before the rename.

## Commands

```sh
GODOT=~/Applications/Godot.app/Contents/MacOS/Godot

# Import assets: after a fresh clone, or after changing sounds
$GODOT --headless --path . --import

# All tests
$GODOT --headless --audio-driver Dummy --path . --script res://tests/run_tests.gd

# Let the game play one level by itself and save screenshots (opens a window; the folder must exist)
$GODOT --audio-driver Dummy --path . --fixed-fps 30 --disable-vsync -- --demo=/folder/for/screenshots --level=2

# Export to build/target-practice/target-practice.x86_64 (the folder must exist)
mkdir -p build/target-practice
$GODOT --headless --path . --export-release "Steam Deck"

# Regenerate every file in sounds/, then import
python3 tools/make_sounds.py
```

- `--audio-driver Dummy` keeps automated runs silent. Without it the user hears them.
- The tests are one script with no filter. To run part of it, temporarily comment out calls in `_run()`. Success is `0 failure(s)` and exit code 0; warnings about leaked objects and resources after that line are expected.
- Tests cannot judge looks. After a visual change, run the demo and look at the screenshots.

## Architecture

`main.tscn` is only an entry point. Scenes, meshes, materials, input actions and the HUD are all built in code, so there is nothing to edit in the Godot editor. Scripts refer to each other with `preload` constants, not `class_name`.

**`scripts/main.gd`** owns the game: the state machine, input, shooting, camera and the self-playing demo. It uses `spawner.gd` (the `targets` node: what appears and when), `save_data.gd` (best scores, settings and their file), `scoring.gd` (rules), `aim.gd` (stick feel), `hud.gd` (drawing, reads state from `main.gd`), `lens.gd` (the scope) and `sfx.gd`.

**Menus** are `menu.gd`: labels with callables, layout and selection. `main.gd` sets `menu` while one is up and `hud.gd` draws it. Every screen must work with only a pointer and left click, so a click acts on what is under it and a key or controller button acts on the highlighted item.

**Aiming is absolute**, for light guns: a mouse or gun puts the crosshair where it points, and a stick moves it. The camera follows the level only, never the crosshair, so do not add lean or scope panning. Targets spawn only where they are already on screen.

**Levels** extend `scripts/levels/level.gd` and build their scenery in `_init()`. A level describes places and pacing; `spawner.gd` decides what appears and when.

- `spots` are places where targets can appear, and `extras` are bonus items. Both are plain dictionaries, documented in `level.gd`.
- Pacing is set by variables such as `wait_scale`, `stay_scale` and `no_shoot_from`. Behavior is set by overriding `eye()`, `tilt()`, `roll()`, `usable()`, `flyers()`, `animate()` and `follow_aim()`.
- Moving things are driven by `clock`, which stops while paused. A moving spot has a `carry` callable; `advance()` writes its result to `at`, and the target on that spot follows.
- Each level is built once and reused, so its state carries over between rounds.
- To add a level, define `TITLE` and `BLURB` and add the script to `LEVELS` in `main.gd`. The level screen assumes two rows of cards. The tests run on every level in `LEVELS` and require enough spots, bonus items and targets in view.
- Best scores are saved under the level's `TITLE`, so renaming a level loses its score unless the old key is handled.

**Hits** use no physics. `hit_offset()` in `target.gd` intersects the aim ray with a plane facing +Z, so targets must face +Z and stand in front of the shooter, toward -Z.

**Scenery** comes from `mesh_builder.gd`, which merges many shapes into one mesh with a surface per material. `props.gd`, `nature.gd` and `fantasy.gd` (castles, cottages, old trees, islands) build on it, and `materials.gd` caches shared materials. Use `tube()` for anything curved.

## Things that must stay in step

- `wave()` in `scripts/levels/water.gd` and the waves in `shaders/water.gdshader`, or floating things leave the surface.
- The color bands in `_bullseye()` in `target.gd` and the scoring bands in `target_points()` in `scoring.gd`.
- A new kind of bonus item needs entries in `BONUS_POINTS`, `BONUS_SOUND`, `BONUS_RADIUS` and `BONUS_COLOR`, and a model in `Props.bonus()`.

## Look and sound

- Round targets are worth shooting. The only square one is the blue no-shoot panel. Keep walls and scenery away from target red, gold and no-shoot blue.
- AgX tonemapping looks flat, so `add_sky()` in `level.gd` adds contrast and saturation. If a scene still looks beige, change its paint colors; more saturation will not fix it.
- Hit sounds start 0.05 s after the shot (`HIT_DELAY` in `make_sounds.py`) and have little energy below about 400 Hz. Otherwise they blend into the boom of the shot.
