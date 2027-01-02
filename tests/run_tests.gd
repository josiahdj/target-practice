extends SceneTree
## Run with: godot --headless --path . --script res://tests/run_tests.gd

const Scoring := preload("res://scripts/scoring.gd")
const Aim := preload("res://scripts/aim.gd")
const Target := preload("res://scripts/target.gd")
const SaveData := preload("res://scripts/save_data.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(label: String, passed: bool) -> void:
	print(("ok    " if passed else "FAIL  ") + label)
	if not passed:
		failures += 1


func _run() -> void:
	_test_rules()
	_test_target()
	_test_sounds()
	_test_saves()
	await _test_game()
	print("%d failure(s)" % failures)
	quit(1 if failures else 0)


func _remove_saves(path: String) -> void:
	for suffix: String in ["", ".bak", ".new", ".v%d" % (SaveData.VERSION + 1)]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


## Saves at the given path, so that no test can write over the real save.
func _save_at(path: String, titles: Array) -> SaveData:
	var saved := SaveData.new(titles)
	saved.path = path
	return saved


func _test_saves() -> void:
	var titles: Array = ["Dusk Range", "Harbor Street"]
	var path := "user://test_save.cfg"
	var old_path := "user://test_old.cfg"
	_remove_saves(path)

	var old := ConfigFile.new()
	old.set_value("scores", "level1", 4321)
	old.set_value("aim", "assist", "High")
	old.set_value("sound", "effects", 50)
	old.save(old_path)
	var saved := _save_at(path, titles)
	saved.load_file(path, ["user://not_there.cfg", old_path])
	check("scores and settings from before there were players are kept", saved.best_scores == [4321, 0] and saved.aim_assist == "High" and saved.volume == 50)
	saved.add_player("Ada")
	check("the first player created gets the old scores", saved.players.size() == 1 and saved.players[0]["name"] == "Ada" and saved.best_scores[0] == 4321)

	saved.add_player("Bo")
	check("a later player starts fresh", saved.best_scores == [0, 0] and saved.aim_assist == "Normal")
	check("volume is shared", saved.volume == 50)
	saved.record(0, 100)
	saved.stick_speed = 150
	saved.select_player(0)
	check("each player has their own scores and aiming", saved.best_scores[0] == 4321 and saved.stick_speed == 100 and saved.aim_assist == "High")

	saved.select_player(1)
	saved.save_file()
	var again := _save_at(path, titles)
	again.load_file(path, [old_path])
	check("players are saved", again.players.size() == 2 and again.player == 1 and again.best_scores[0] == 100 and again.stick_speed == 150)
	var file := ConfigFile.new()
	file.load(path)
	check("the save has a version", file.get_value("save", "version", 0) == SaveData.VERSION)
	var untouched := ConfigFile.new()
	untouched.load(old_path)
	check("the old file is left for older builds", untouched.get_value("scores", "level1", 0) == 4321)

	var fewer := _save_at(path, ["Harbor Street"])
	fewer.load_file(path, [])
	fewer.save_file()
	again.load_file(path, [])
	check("scores for a level this build lacks are kept", again.best_scores[0] == 100)

	again.save_file()  # so that there is a backup of these scores
	for damage: String in ["", "[save\nversion="]:
		FileAccess.open(path, FileAccess.WRITE).store_string(damage)
		var recovered := _save_at(path, titles)
		recovered.load_file(path, [old_path])
		check("the backup stands in for a damaged save", recovered.players.size() == 2 and recovered.best_scores[0] == 100)
		recovered.save_file()
		var backup := ConfigFile.new()
		check("a damaged save does not replace the backup", backup.load(path + ".bak") == OK and backup.has_section_key("save", "version"))
		FileAccess.open(path, FileAccess.WRITE).store_string(damage)

	_remove_saves(path)
	var copy := path + ".v%d" % (SaveData.VERSION + 1)
	var newer := ConfigFile.new()
	newer.set_value("save", "version", SaveData.VERSION + 1)
	newer.set_value("save", "medals", "gold")  # something this build knows nothing of
	var older_build := _save_at(path, titles)
	for round_trip in 2:
		newer.set_value("save", "medals", "gold %d" % round_trip)
		newer.save(path)
		older_build.load_file(path, [])
		older_build.save_file()
		older_build.save_file()
		var kept := ConfigFile.new()
		check("a newer save is copied before it is replaced", kept.load(copy) == OK and kept.get_value("save", "medals", "") == "gold %d" % round_trip)

	_remove_saves(path)
	DirAccess.remove_absolute(old_path)


func _test_sounds() -> void:
	var sounds: Dictionary = preload("res://scripts/sfx.gd").SOUNDS
	var bonus: Dictionary = preload("res://scripts/main.gd").BONUS_SOUND
	for what in Scoring.BONUS_POINTS:
		check("a %s has its own sound" % what, sounds.has(bonus.get(what, "")))
	var used := RegEx.create_from_string("(?:sfx\\.play\\(|sound :?= )\"(\\w+)\"")
	for found in used.search_all(FileAccess.get_file_as_string("res://scripts/main.gd")):
		check("the game has a \"%s\" sound" % found.get_string(1), sounds.has(found.get_string(1)))


func _test_rules() -> void:
	var rules := Scoring.new()
	for i in 4:
		rules.register_hit(10)
	check("four hits stay at x1", rules.score == 40 and rules.multiplier() == 1)
	check("fifth hit scores at x2", rules.register_hit(10) == 20)
	rules.register_miss()
	check("miss resets the streak", rules.streak == 0 and rules.best_streak == 5)
	check("accuracy counts misses", rules.accuracy() == 83)
	rules.register_no_shoot()
	check("no-shoot penalty never goes below zero", rules.score == 0)
	for i in 100:
		rules.register_hit(1)
	check("multiplier is capped", rules.multiplier() == Scoring.MAX_MULTIPLIER)
	check("center beats edge", Scoring.target_points(0.0) > Scoring.target_points(0.9))
	check("stick deadzone", Aim.stick_velocity(Vector2(0.1, 0), 0, false) == Vector2.ZERO)
	var free_speed := Aim.stick_velocity(Vector2.RIGHT, 0, false).x
	check("stick slows over a target", Aim.stick_velocity(Vector2.RIGHT, 0, true).x < free_speed)
	check("stick speeds up when held", Aim.stick_velocity(Vector2.RIGHT, 1, false).x > free_speed)
	check("holding the stick does not cancel the slowdown", Aim.stick_velocity(Vector2.RIGHT, 1, true).x < free_speed * 0.35)
	check("a slowed stick can still follow a moving target", Aim.stick_velocity(Vector2.RIGHT, 1, true, 500.0).x > 500.0)


func _test_target() -> void:
	for mode: String in ["rise", "swing", "flip", "drop"]:
		var target := Target.new()
		target.setup(Target.Kind.STANDARD, {"at": Vector3(2, 1, -5), "size": 1.0, "mode": mode}, 1.0, 3.0)
		root.add_child(target)
		check("%s: hidden target cannot be hit" % mode, not target.can_be_hit())
		target._process(1.0)
		check("%s: raised target can be hit" % mode, target.can_be_hit())
		var face: Vector3 = target._model.global_position
		check("%s: picture lines up with the hit area" % mode, face.distance_to(target.global_position) < 0.01)
		var level := Vector3(2, target.position.y, 0)
		check("%s: edge ray lands on the edge" % mode, is_equal_approx(target.hit_offset(level + Vector3.RIGHT, Vector3.FORWARD), 1.0))
		check("%s: backward ray misses" % mode, target.hit_offset(level, Vector3.BACK) == INF)
		target.free()


func _test_game() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check("game starts at the title", game.state == game.State.TITLE)
	check("HUD fills the screen", game.hud.size == game._screen())
	for action: Array in [["fire", JOY_BUTTON_A], ["scope", JOY_BUTTON_LEFT_SHOULDER], ["next", JOY_BUTTON_DPAD_RIGHT]]:
		var button := InputEventJoypadButton.new()
		button.button_index = action[1]
		button.pressed = true
		check("controller button: %s" % action[0], InputMap.event_is_action(button, action[0]))
	for action: Array in [["fire", JOY_AXIS_TRIGGER_RIGHT], ["scope", JOY_AXIS_TRIGGER_LEFT]]:
		var trigger := InputEventJoypadMotion.new()
		trigger.axis = action[1]
		trigger.axis_value = 1.0
		check("controller trigger: %s" % action[0], InputMap.event_is_action(trigger, action[0]))
	check("level cards can be picked", game.hud.card_at(game.hud.card_rect(6).get_center()) == 6 and game.hud.card_at(Vector2.ZERO) == -1)
	check("level cards fit on screen", Rect2(Vector2.ZERO, game._screen()).encloses(game.hud.card_rect(0)) and Rect2(Vector2.ZERO, game._screen()).encloses(game.hud.card_rect(game.LEVELS.size() - 1)))
	game.set_process(false)
	# Never touch the real save, and play with the default settings.
	game.saved.path = "user://test_settings.cfg"
	game.saved.load_file(game.saved.path, [])  # forget the real save that was loaded

	for index in game.LEVELS.size():
		game.show_level(index)
		var title: String = game.LEVELS[index].TITLE
		check("%s: has enough target spots" % title, game.level.spots.size() >= 20)
		check("%s: has bonus items" % title, game.level.extras.size() >= 5)
		var starved := 0
		for second in 58:
			game.time_left = 60.0 - second
			game.level.advance(1.0)
			game._update_camera(1.0)
			var seen := 0
			for spot: Dictionary in game.level.spots:
				if game.level.usable(spot, game.camera.position):
					var at: Vector2 = game.camera.unproject_position(spot["at"])
					if Rect2(Vector2.ZERO, game._screen()).has_point(at):
						seen += 1
			if seen < 3:
				starved += 1
		check("%s: always has targets in view (%d gaps)" % [title, starved], starved <= game.level.quiet_seconds)
		game.start_round()
		check("%s: mentions the scope at the start" % title, game.hud._notice.contains("Scope") and game.hud._notice_left > 3.0)
		game.state = game.State.PLAYING
		var right_click := InputEventMouseButton.new()
		right_click.button_index = MOUSE_BUTTON_RIGHT
		right_click.pressed = true
		check("%s: right-click is a scope button" % title, InputMap.event_is_action(right_click, "scope"))
		Input.action_press("scope")
		game._read_buttons()
		game._read_buttons()
		game._update_camera(1.0)
		check("%s: holding the button keeps the scope up" % title, game.scoped and game.lens.camera.fov < 30.0 and game.camera.fov == game.NORMAL_FOV)
		Input.action_release("scope")
		game._read_buttons()
		check("%s: letting go lowers the scope" % title, not game.scoped and game.camera.fov == game.NORMAL_FOV)

		var strays := 0
		for path: Dictionary in game.level.flyers(0.8, game.camera.position) + game.level.flyers(0.1, game.camera.position):
			var middle: Vector3 = path["from"] + path["velocity"] * path["seconds"] * 0.5 + Vector3.DOWN * path.get("gravity", 0.0) * pow(path["seconds"] * 0.5, 2) * 0.5
			game.scoped = false
			game._update_camera(1.0)
			if game.camera.is_position_behind(middle) or not Rect2(Vector2.ZERO, game._screen()).has_point(game.camera.unproject_position(middle)):
				strays += 1
		check("%s: flyers cross the view" % title, strays == 0)

		var hidden := 0
		var spawns := 0
		for second in range(0, 58, 2):
			game.time_left = 60.0 - second
			game.level.advance(2.0)
			game._update_camera(1.0)
			var spot: Dictionary = game.targets.free_spot(game.level)
			if spot.is_empty():
				continue
			spawns += 1
			if not Rect2(Vector2.ZERO, game._screen()).has_point(game.camera.unproject_position(spot["at"])):
				hidden += 1
		check("%s: targets only appear on screen" % title, spawns > 0 and hidden == 0)
	_test_moving_targets(game)

	game.show_level(0)
	game.start_round()
	for extra in game.targets.get_children():
		extra.free()
	game.state = game.State.PLAYING
	game._update_camera(1.0)
	var view: Basis = game.camera.basis
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(900, 120)
	game._input(motion)
	check("crosshair goes where the mouse points", game.crosshair == Vector2(900, 120))
	game._update_camera(1.0)
	check("aiming does not turn the view", game.camera.basis.is_equal_approx(view))
	motion.position = Vector2.ZERO
	game._input(motion)
	check("a gun can reach the very corner", game.crosshair == Vector2.ZERO)
	var shot := InputEventMouseButton.new()
	shot.button_index = MOUSE_BUTTON_LEFT
	shot.pressed = true
	shot.position = Vector2(640, 500)
	game._input(shot)
	check("a click aims before it fires", game.crosshair == Vector2(640, 500))
	game._clicked = false
	game.shoot()
	check("empty shot is a miss", game.rules.shots == 1 and game.rules.hits == 0)

	var plate := _place(game, Target.Kind.STANDARD, Vector3(0, 2, -3))
	check("aimed shot is a bullseye", game.rules.hits == 1 and game.rules.score == 50 and not plate.alive)
	_place(game, Target.Kind.NO_SHOOT, Vector3(3, 2, -3))
	check("no-shoot costs points and streak", game.rules.score == 0 and game.rules.streak == 0)
	var bottle := Target.new()
	bottle.setup_bonus({"at": Vector3(-3, 1, -3), "what": "bottle"})
	game.targets.add_child(bottle)
	_aim_and_shoot(game, bottle)
	check("bottle scores its bonus", game.rules.score == Scoring.BONUS_POINTS["bottle"])

	for what: String in ["", "bottle", "can", "melon", "lantern"]:
		var slow := Target.new()
		if what == "":
			slow.setup(Target.Kind.STANDARD, {"at": Vector3(0, 2, -3), "size": 1.0, "mode": "rise"}, 1.0, 9.0)
		else:
			slow.setup_bonus({"at": Vector3(0, 2, -3), "what": what})
		game.targets.add_child(slow)
		slow._process(1.0)
		slow._process(0.1)
		game.crosshair = game.camera.unproject_position(slow.global_position)
		var on: Vector2 = game.crosshair
		game._move_by_stick(Vector2.ZERO, 0.016)  # at rest on it first
		game._stick_held = 1.0
		game._move_by_stick(Vector2.RIGHT, 0.016)
		var slowed: float = game.crosshair.distance_to(on)
		slow.free()
		game.crosshair = on
		game._move_by_stick(Vector2.ZERO, 0.016)
		game._stick_held = 1.0
		game._move_by_stick(Vector2.RIGHT, 0.016)
		check("stick slows a lot on a %s" % (what if what != "" else "target"), slowed > 0.0 and slowed < game.crosshair.distance_to(on) * 0.25)
	game._using_stick = false

	var shots: int = game.rules.shots
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game._input(click)
	game._process(0.05)
	check("early click waits", game.rules.shots == shots)
	game._process(0.08)
	game._process(0.01)
	check("early click then fires once", game.rules.shots == shots + 1)

	game.crosshair = Vector2(420, 330)
	game._update_camera(1.0)
	var aimed: Vector3 = game._aim_direction()
	game.toggle_scope()
	check("scope opens on the same point", game.crosshair == Vector2(420, 330) and game._aim_direction().angle_to(aimed) < 0.002)
	check("scope zooms in", game.lens.camera.fov < 25.0)
	check("scope looks where the crosshair is", (-game.lens.camera.basis.z).angle_to(aimed) < 0.002)
	game._move_crosshair(Vector2(60, 0))
	game._update_camera(1.0)
	check("scope follows the crosshair", (-game.lens.camera.basis.z).angle_to(aimed) > 0.01)
	game.toggle_scope()
	check("scope closes without moving the crosshair", game.crosshair == Vector2(480, 330))
	game.crosshair = game._screen() * 0.5
	game._stick_held = 0.0
	game._move_by_stick(Vector2.RIGHT, 0.016)
	var free_step: float = game.crosshair.x - game._screen().x * 0.5
	game.toggle_scope()
	game.crosshair = game._screen() * 0.5
	game._stick_held = 0.0
	game._move_by_stick(Vector2.RIGHT, 0.016)
	check("stick is finer in the scope", game.crosshair.x - game._screen().x * 0.5 < free_step * 0.6)
	game.toggle_scope()

	game._move_crosshair(Vector2(99999, 99999))
	check("crosshair stays fully on screen", game.crosshair == game._screen() - Vector2.ONE * Aim.EDGE_MARGIN)
	game._pause()
	var before: float = game.time_left
	game._process(0.5)
	check("pause stops the clock", game.time_left == before)
	game._resume()
	game.demo = true  # demo rounds never save a best score
	game.time_left = 0.01
	game._process(0.1)
	check("round ends at zero", game.state == game.State.RESULTS)
	await _test_menus(game)
	await _test_settings(game)
	await _test_stick_feel(game)
	_remove_saves(game.saved.path)
	game.free()


func _test_settings(game: Node) -> void:
	game._go_to_title()
	_click_button(game, 1)
	check("Settings opens from the main menu", game.state == game.State.SETTINGS)
	check("settings fit on screen", Rect2(Vector2.ZERO, game._screen()).encloses(game.menu.rect(game.menu.labels.size() - 1, game._screen())))
	_click_button(game, 0)
	check("a shot on a setting moves it on, wrapping", game.saved.volume == 0 and game.menu.labels[0] == "Effects volume: 0%" and game.sfx.volume == 0.0)
	await _press(game, "previous")
	check("left steps a setting back", game.saved.volume == 100)
	await _press(game, "next")
	await _press(game, "next")
	check("right steps it on", game.saved.volume == 25 and game.menu.selected == 0)
	await process_frame  # or the clicks would still see right as just pressed
	for row in range(1, 7):
		_click_button(game, row)
	check("a shot changes each row's setting", game.saved.high_quality != (OS.get_environment("SteamDeck") != "1") and game.saved.stick_speed == 125 and game.saved.aim_assist == "High" and game.saved.crosshair_size == "Large" and game.saved.crosshair_color == "Yellow")
	var kept: RefCounted = game.saved.get_script().new(game.LEVELS.map(func(script: GDScript) -> String: return script.TITLE))
	kept.load_file(game.saved.path)
	for setting: String in game.saved.CHOICES:
		check("the %s setting is saved" % setting, kept.get(setting) == game.saved.get(setting))

	game.saved.best_scores[0] = 900
	_click_button(game, 8)
	check("resetting scores asks first", game.state == game.State.CONFIRM_RESET and game.menu.labels[game.menu.selected] == "Keep")
	_click_button(game, 0)
	check("Keep keeps them", game.state == game.State.SETTINGS and game.saved.best_scores[0] == 900)
	_click_button(game, 8)
	_click_button(game, 1)
	check("Reset clears scores, not settings", game.saved.best_scores[0] == 0 and game.saved.volume == 25)
	_click_button(game, 7)
	_click_button(game, 1)
	check("settings can be reset", game.saved.volume == 100 and game.saved.stick_speed == 100 and game.saved.crosshair_color == "Lime")

	var free_speed := Aim.stick_velocity(Vector2.RIGHT, 0, false).x
	check("stick speed setting scales the stick", is_equal_approx(Aim.stick_velocity(Vector2.RIGHT, 0, false, 0.0, 1.5).x, free_speed * 1.5))
	check("Normal aim assist is the tuned feel", Aim.ASSIST["Normal"] == {"slowdown": Aim.TARGET_SLOWDOWN, "hit_bonus": Aim.STICK_HIT_BONUS})
	check("every assist choice has values", game.saved.CHOICES["aim_assist"].all(func(name: String) -> bool: return Aim.ASSIST.has(name)))
	var levels: Array = game.saved.CHOICES["aim_assist"].map(func(name: String) -> Dictionary: return Aim.ASSIST[name])
	var stronger := range(1, levels.size()).all(func(i: int) -> bool: return levels[i]["slowdown"] < levels[i - 1]["slowdown"] and levels[i]["hit_bonus"] > levels[i - 1]["hit_bonus"])
	check("each aim assist choice is stronger than the one before", stronger)
	_click_button(game, 9)
	check("Back leaves the settings", game.state == game.State.TITLE)


## The crosshair must not lurch while the stick stays pushed.
func _test_stick_feel(game: Node) -> void:
	game.saved.reset_settings()
	game.show_level(0)
	game.targets.clear()
	await process_frame

	# A thumb pushing all the way wavers a little.
	var wavering: Array[float] = []
	for i in 60:
		wavering.append(0.89 if i % 9 == 8 else 0.91)
	check("a wavering stick keeps its speed", _worst_drop(game, wavering, Vector2(40, 100)) < 100.0)

	var steady: Array[float] = []
	steady.resize(60)
	steady.fill(1.0)
	var target := Target.new()
	target.setup(Target.Kind.STANDARD, {"at": Vector3(0, 2, -9), "size": 0.8, "mode": "flip"}, 1.0, 99.0)
	game.targets.add_child(target)
	target._process(1.0)
	var from: Vector2 = game.camera.unproject_position(target.global_position) - Vector2(450, 0)
	game.saved.aim_assist = "High"
	check("aim assist takes hold gradually", _worst_drop(game, steady, from) < 400.0)
	check("and still holds on", game.crosshair.x < from.x + 600.0)
	target.free()
	game.saved.reset_settings()


## The most speed lost between two frames, in pixels per second.
func _worst_drop(game: Node, tilts: Array[float], from: Vector2) -> float:
	game._move_by_stick(Vector2.ZERO, 1.0 / 60.0)
	game.crosshair = from
	var last := 0.0
	var worst := 0.0
	for tilt in tilts:
		var before: float = game.crosshair.x
		game._move_by_stick(Vector2(tilt, 0), 1.0 / 60.0)
		var speed: float = (game.crosshair.x - before) * 60.0
		worst = maxf(worst, last - speed)
		last = speed
	return worst


## A whole session with nothing but a pointer and a left click, then the same
## menus with keys.
func _test_menus(game: Node) -> void:
	check("results offer again, next and levels", game.menu.labels == ["Again", "Next", "Levels"])
	_click_button(game, 0)
	check("results ignore a shot that comes too soon", game.state == game.State.RESULTS)
	game._results_age = game.RESULTS_DELAY
	_click(game, Vector2(40, 40))
	check("a click off the buttons does nothing", game.state == game.State.RESULTS)
	_click_button(game, 1)
	check("Next starts the next level", game.state == game.State.COUNTDOWN and game.level_index == 1 and game.menu == null)

	var corner: Vector2 = game.hud.pause_rect().get_center()
	check("the pause button is on screen", Rect2(Vector2.ZERO, game._screen()).encloses(game.hud.pause_rect()))
	_click(game, corner)
	check("the corner button pauses the countdown", game.state == game.State.PAUSED and game.menu.labels == ["Resume", "Restart", "Settings", "Leave"])
	_click_button(game, 0)
	check("Resume goes back to it", game.state == game.State.COUNTDOWN and game.menu == null)
	game.state = game.State.PLAYING
	game.rules.register_hit(10)
	_click(game, corner)
	check("pausing with a shot is not a miss", game.state == game.State.PAUSED and game.rules.shots == 1 and game._shot_wanted == 0.0)
	_click_button(game, 1)
	check("Restart begins the round again", game.state == game.State.COUNTDOWN and game.rules.shots == 0 and game.targets.process_mode == Node.PROCESS_MODE_INHERIT)
	_click(game, corner)
	_click(game, corner)
	var waiting: int = game._paused_from
	var clock: float = game.level.clock
	_click_button(game, 2)
	check("Settings opens from the pause menu", game.state == game.State.SETTINGS)
	game._process(0.5)
	check("the round waits behind the settings", game.level.clock == clock and game.targets.process_mode == Node.PROCESS_MODE_DISABLED)
	_click_button(game, 6)
	check("a setting changes mid-round", game.saved.aim_assist == "High" and game.state == game.State.SETTINGS)
	_click_button(game, game.menu.labels.find("Back"))
	check("Back returns to the pause menu", game.state == game.State.PAUSED and game.menu.labels[game.menu.selected] == "Settings")
	await _press(game, "fire")
	check("settings reopen on the row last changed", game.state == game.State.SETTINGS and game.menu.selected == 6)
	await _press(game, "pause")
	check("Start goes straight back to the round", game.state == waiting and game.menu == null and game.targets.process_mode == Node.PROCESS_MODE_INHERIT)
	game.saved.reset_settings()
	await process_frame  # or the click would still see Start as just pressed
	_click(game, corner)
	_click_button(game, 2)
	await _press(game, "back")
	check("B returns to the pause menu too", game.state == game.State.PAUSED)
	await process_frame
	_click_button(game, 3)
	check("Leave goes to the levels", game.state == game.State.LEVEL_SELECT and game.menu == null)
	_click(game, game.hud.card_rect(3).get_center())
	check("a click starts the card it lands on", game.state == game.State.COUNTDOWN and game.level_index == 3)

	for round_end in 2:
		game.state = game.State.PLAYING
		game.time_left = 0.01
		game._process(0.1)
		game._results_age = game.RESULTS_DELAY
		if round_end == 0:
			_click_button(game, 0)
			check("Again replays the level", game.state == game.State.COUNTDOWN and game.level_index == 3)
	_click_button(game, 2)
	check("Levels goes to the level screen", game.state == game.State.LEVEL_SELECT and game.menu == null)

	_click(game, Vector2(640, 200))
	check("a click off the cards starts nothing", game.state == game.State.LEVEL_SELECT)
	check("the back button is clear of the cards", game.hud.card_at(game.hud.back_rect().get_center()) == -1)
	_click(game, game.hud.back_rect().get_center())
	check("Back goes to the main menu", game.state == game.State.TITLE and game.menu.labels == ["Play", "Settings", "Quit"])
	_click_button(game, 2)
	check("Quit asks first", game.state == game.State.CONFIRM_QUIT)
	check("the question starts on Quit", game.menu.labels[game.menu.selected] == "Quit")
	_click_button(game, game.menu.labels.find("Stay"))
	check("Stay goes back to the main menu", game.state == game.State.TITLE)
	await _press(game, "pause")
	check("Esc on the main menu asks instead of closing", game.state == game.State.CONFIRM_QUIT)
	await _press(game, "back")
	check("B backs out of the question", game.state == game.State.TITLE)
	await process_frame  # or the click would still see B as just pressed
	_click_button(game, 0)
	check("Play shows the levels", game.state == game.State.LEVEL_SELECT)
	await _press(game, "back")
	check("B leaves the level screen", game.state == game.State.TITLE)
	await _press(game, "fire")
	await _press(game, "fire")
	check("two presses from the main menu start a level", game.state == game.State.COUNTDOWN)

	game.start_round()
	game._pause()
	await _press(game, "menu_down")
	check("arrows and D-pad move the selection", game.menu.selected == 1)
	await _press(game, "menu_up")
	await _press(game, "menu_up")
	check("the selection wraps around", game.menu.selected == 3)
	await _press(game, "fire")
	check("a button chooses what is highlighted", game.state == game.State.LEVEL_SELECT)
	game.start_round()
	game._pause()
	await _press(game, "pause")
	check("Esc or Start still resumes", game.state == game.State.COUNTDOWN)
	game._pause()
	await _press(game, "quit")
	check("Q or Y still leaves", game.state == game.State.LEVEL_SELECT)


func _click(game: Node, at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	game.demo = false  # so that the click aims
	game._input(click)
	game._read_buttons()
	game.demo = true


func _click_button(game: Node, index: int) -> void:
	_click(game, game.menu.rect(index, game._screen()).get_center())


func _press(game: Node, action: String) -> void:
	await process_frame
	Input.action_press(action)
	game._read_buttons()
	Input.action_release(action)


func _test_moving_targets(game: Node) -> void:
	for index in game.LEVELS.size():
		game.show_level(index)
		var moving: Array = game.level.spots.filter(func(spot: Dictionary) -> bool: return spot.has("carry"))
		if moving.is_empty():
			continue
		var title: String = game.LEVELS[index].TITLE
		var target := Target.new()
		target.setup(Target.Kind.STANDARD, moving[0], 1.0, 9.0)
		game.targets.add_child(target)
		target._process(1.0)
		var before := target.global_position
		game.level.advance(0.5)
		target._process(0.01)
		check("%s: targets move with what they ride on" % title, target.global_position.distance_to(before) > 0.01 and target.global_position.is_equal_approx(moving[0]["at"]))
		game.state = game.State.PLAYING
		game._pause()
		var clock: float = game.level.clock
		game._process(0.5)
		check("%s: machinery stops while paused" % title, game.level.clock == clock)
		game._resume()
		game._go_to_title()


func _place(game: Node, kind: int, at: Vector3) -> Target:
	var target := Target.new()
	target.setup(kind, {"at": at, "size": 1.0, "mode": "rise"}, 1.0, 3.0)
	game.targets.add_child(target)
	target._process(1.0)
	_aim_and_shoot(game, target)
	return target


func _aim_and_shoot(game: Node, target: Target) -> void:
	game.crosshair = game.camera.unproject_position(target.global_position)
	game._cooldown = 0.0
	game.shoot()
