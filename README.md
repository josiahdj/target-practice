# Target Practice

A shooting gallery in the style of the old Wii game, "Link's Crossbow Training" (2007), with eight 60-second levels, made with Godot 4.8. Double-click `play.command` to play.

1. **Dusk Range**: stand and shoot
2. **Clay Field**: clays thrown through the air, later in pairs
3. **Harbor Street**: targets appear as you move down a street
4. **Machine Shed**: targets ride belts, a wheel and pendulums
5. **Long Ridge**: distant targets that need the scope
6. **Night Watch**: your light follows your aim, and shooting lanterns makes it darker
7. **Shoot House**: four rooms, with many more no-shoots
8. **Rough Water**: buoys and a barge, shot from a rolling deck

| Action | Mouse and keyboard | Xbox controller |
|---|---|---|
| Aim | Point with the mouse | Either stick |
| Shoot | Left click or Space | Right trigger, RB or A |
| Scope (hold) | Right click, E or Shift | Left trigger or LB |
| Choose a level (after Play) | Click, or arrow keys then Space or Enter | D-pad or left stick, then A |
| Go back a screen | Click Back, Esc or Backspace | B |
| Pause | Esc, or shoot the corner button | Start |
| Pick from a menu | Click, or arrow keys then Space or Enter | D-pad or left stick, then A |
| Leave a level | Leave in the pause menu, or Q | Leave in the pause menu, or Y |
| Close the game | Quit on the main menu, or Esc there | Quit on the main menu, or B or Start there |
| Full screen | F | |
| High or fast graphics | G | X |

**Settings**, on the main menu and the pause menu, has effects volume, graphics, full screen and crosshair size and color for everyone, stick speed and aim assist for controller sticks, and resets for settings and best scores. Shoot or click a row to change it, or use left and right. Opened mid-round, Start goes straight back to playing.

The view never turns as you aim; it moves only when a level walks or floats you through the scene. The mouse puts the crosshair where the pointer is, and a stick pushes it around. The scope is a magnifying circle around the crosshair. A light gun that acts as a mouse should work the same way, but none has been tried yet.

## Changing how it feels

- `scripts/scoring.gd`: points, combo length and maximum multiplier
- `scripts/aim.gd`: stick speed and aim assist. `TARGET_SLOWDOWN` is how much the stick slows on a target; lower is slower. `scoped_stick_scale()` is how much it slows in the scope. `ASSIST` is what each aim assist choice does
- `scripts/lens.gd`: size of the scope's circle
- `scripts/spawner.gd`: how often targets appear and how long they stay
- `scripts/levels/`: one file per level. `wait_scale` and `stay_scale` adjust its pace.

Everything you see is generated in code. The sounds in `sounds/` are made by `tools/make_sounds.py`, which needs only Python: change it, run `python3 tools/make_sounds.py`, then open the project in Godot.

## Steam Deck and Linux PCs

Build it from this folder:

    mkdir -p build/target-practice
    ~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --export-release "Steam Deck"

This makes one file, `build/target-practice/target-practice.x86_64`, with everything inside it. To install it:

1. Copy the file to the Deck or PC, for example into `~/Games/target-practice/`.
2. In Desktop Mode, make it executable: `chmod +x ~/Games/target-practice/target-practice.x86_64`
3. In Steam, choose Games > Add a Non-Steam Game > Browse, and pick the file.
4. Start it from Gaming Mode. If the controls don't respond, choose a Gamepad layout in the game's controller settings.

It starts in full screen. On a Steam Deck it starts with fast graphics; X switches to high.

## Testing

    GODOT=~/Applications/Godot.app/Contents/MacOS/Godot
    $GODOT --headless --path . --script res://tests/run_tests.gd
    $GODOT --path . --fixed-fps 30 --disable-vsync -- --demo=/folder/for/screenshots --level=2

The second command plays one level by itself and saves screenshots.

## License

[MIT](LICENSE), covering the code, art and sounds. You may use, change and share them, as long as you keep the copyright notice.
