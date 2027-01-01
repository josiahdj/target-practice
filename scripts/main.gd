extends Node3D
## Runs the round: input, shooting, the camera and game state.

enum State { TITLE, LEVEL_SELECT, CONFIRM_QUIT, COUNTDOWN, PLAYING, PAUSED, RESULTS, SETTINGS, CONFIRM_RESET }

const Scoring := preload("res://scripts/scoring.gd")
const Aim := preload("res://scripts/aim.gd")
const Target := preload("res://scripts/target.gd")
const Level := preload("res://scripts/levels/level.gd")
const Hud := preload("res://scripts/hud.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Lens := preload("res://scripts/lens.gd")
const SaveData := preload("res://scripts/save_data.gd")
const Spawner := preload("res://scripts/spawner.gd")
const Menu := preload("res://scripts/menu.gd")
const BONUS_SOUND := {"bottle": "glass", "can": "can", "melon": "melon", "lantern": "glass"}
const LEVELS := [
	preload("res://scripts/levels/range.gd"),
	preload("res://scripts/levels/clays.gd"),
	preload("res://scripts/levels/harbor.gd"),
	preload("res://scripts/levels/shed.gd"),
	preload("res://scripts/levels/ridge.gd"),
	preload("res://scripts/levels/night.gd"),
	preload("res://scripts/levels/house.gd"),
	preload("res://scripts/levels/water.gd"),
]

const ROUND_SECONDS := 60.0
const SHOT_COOLDOWN := 0.12
const CLICK_MEMORY := 0.2  # an early click still fires within this time
const STICK_STEPS := 4  # stick movements per frame
const RESULTS_DELAY := 1.2  # stops a last-second shot from skipping the results
const NORMAL_FOV := 55.0

var state: int = State.TITLE
var rules := Scoring.new()
var time_left := ROUND_SECONDS
var countdown := 3.0
var crosshair := Vector2(640, 400)
var over_target := false
var over_no_shoot := false
var scoped := false
var saved := SaveData.new(LEVELS.map(func(script: GDScript) -> String: return script.TITLE))
var new_best := false
var demo := false  # plays itself; used for testing
var level_index := 0
var level: Level
var menu: Menu  # null on the level screen and during a round

var camera := Camera3D.new()
var targets := Spawner.new(camera)
var hud := Hud.new()
var sfx := Sfx.new()
var lens := Lens.new()

var _built := {}
var _using_stick := false
var _stick_held := 0.0
var _grip := 0.0  # how far aim assist has taken hold of the stick, 0 to 1
var _cooldown := 0.0
var _clicked := false
var _shot_wanted := 0.0
var _results_age := 0.0
var _paused_from: int = State.PLAYING
var _settings_row := 0  # the row last changed, to come back to it mid-round
var _shot_dir := ""
var _demo_clock := 0.0
var _demo_shots := 0


func _ready() -> void:
	_setup_input()
	targets.no_shoots_started.connect(hud.show_notice.bind("Blue squares: DON'T SHOOT", 3.5))
	add_child(targets)
	add_child(sfx)
	camera.fov = NORMAL_FOV
	camera.far = 700.0
	add_child(camera)
	add_child(lens)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	crosshair = _screen() * 0.5
	saved.load_file()
	_apply_settings()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--demo"):
			demo = true
			_shot_dir = argument.trim_prefix("--demo").trim_prefix("=")
		elif argument.begins_with("--level="):
			level_index = clampi(int(argument.trim_prefix("--level=")) - 1, 0, LEVELS.size() - 1)
	_go_to_title()


func _setup_input() -> void:
	_action("fire", [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],[JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_action("scope", [KEY_E, KEY_SHIFT], [JOY_BUTTON_LEFT_SHOULDER], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("scope", right_click)
	_action("previous", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("next", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("row", [KEY_UP, KEY_DOWN, KEY_W, KEY_S], [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, -1.0], [JOY_AXIS_LEFT_Y, 1.0]])
	_action("menu_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_action("menu_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_action("back", [KEY_BACKSPACE], [JOY_BUTTON_B])
	_action("quit", [KEY_Q], [JOY_BUTTON_Y])
	_action("fullscreen", [KEY_F], [])
	_action("quality", [KEY_G], [JOY_BUTTON_X])


func _action(action: String, keys: Array, buttons: Array, axes := []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.4)
	for key: Key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button: JoyButton in buttons:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.device = -1
		InputMap.action_add_event(action, event)
	for axis: Array in axes:
		var event := InputEventJoypadMotion.new()
		event.axis = axis[0]
		event.axis_value = axis[1]
		event.device = -1
		InputMap.action_add_event(action, event)


## Swaps the scenery. A level is built the first time it is shown.
func show_level(index: int) -> void:
	level_index = index
	if level != null:
		remove_child(level)
	if not _built.has(index):
		_built[index] = LEVELS[index].new()
	level = _built[index]
	add_child(level)
	_apply_quality()
	scoped = false
	time_left = ROUND_SECONDS
	targets.place_extras(level)
	_update_camera(1.0)


func _exit_tree() -> void:
	for built: Node in _built.values():
		if built != level:
			built.free()


func _apply_quality() -> void:
	level.set_quality(saved.high_quality)
	get_viewport().msaa_3d = Viewport.MSAA_4X if saved.high_quality else Viewport.MSAA_2X
	lens.msaa_3d = get_viewport().msaa_3d


## Puts the saved settings to work. Stick speed, aim assist and the crosshair
## are read from `saved` where they are used.
func _apply_settings() -> void:
	sfx.volume = saved.volume / 100.0
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != saved.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if saved.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if level != null:
		_apply_quality()


func _change_setting(by: int, setting: String) -> void:
	saved.change(setting, by)
	_apply_settings()
	saved.save_file()
	if state == State.SETTINGS:
		_settings_row = menu.selected
		_show_settings(_settings_row)
		if setting == "volume":
			sfx.play("hit")  # to hear how loud it now is


func _show_settings(selected := 0) -> void:
	state = State.SETTINGS
	var entries := []
	for row: Array in [
		["volume", "Effects volume: %d%%" % saved.volume],
		["high_quality", "Graphics: %s" % ("High" if saved.high_quality else "Fast")],
		["fullscreen", "Full screen: %s" % ("On" if saved.fullscreen else "Off")],
		["crosshair_size", "Crosshair size: %s" % saved.crosshair_size],
		["crosshair_color", "Crosshair color: %s" % saved.crosshair_color],
		# A mouse or gun points straight at things, so these are for sticks alone.
		["stick_speed", "Stick speed: %d%%" % saved.stick_speed],
		["aim_assist", "Aim assist: %s" % saved.aim_assist],
	]:
		entries.append([row[1], _change_setting.bind(1, row[0]), _change_setting.bind(row[0])])
	entries.append(["Reset settings", _ask_to_reset.bind("settings")])
	entries.append(["Reset scores", _ask_to_reset.bind("scores")])
	entries.append(["Back", _leave_settings])
	menu = Menu.new(entries)
	menu.button = Vector2(520, 48)
	menu.gap = 6.0
	menu.top = -288.0
	# The empty heading only sets the resets and Back apart.
	menu.headings = {0: "EVERYONE", 5: "CONTROLLER STICK", 7: ""}
	menu.heading_space = 32.0
	menu.selected = selected


## what is "settings" or "scores".
func _ask_to_reset(what: String) -> void:
	var row: int = menu.selected
	state = State.CONFIRM_RESET
	# Keep comes first, so that pressing twice by accident loses nothing.
	menu = Menu.new([["Keep", _show_settings.bind(row)], ["Reset", _reset.bind(what, row)]])


func _reset(what: String, row: int) -> void:
	if what == "scores":
		saved.reset_scores()
	else:
		saved.reset_settings()
		_apply_settings()
	saved.save_file()
	_show_settings(row)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not demo:
		_point_at(event.position)
		if state == State.LEVEL_SELECT:
			var card := hud.card_at(event.position)
			if card >= 0 and card != level_index:
				show_level(card)
		elif menu != null and _menu_ready():
			menu.point_at(event.position, _screen())
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# A light gun can fire from a new place without having moved there first.
		if not demo:
			_point_at(event.position)
		_clicked = true


## A mouse or light gun puts the crosshair exactly where it points.
func _point_at(at: Vector2) -> void:
	_using_stick = false
	crosshair = at.clamp(Vector2.ZERO, _screen())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _is_aiming() and not demo:
		_pause()


func _process(delta: float) -> void:
	if demo:
		_run_demo(delta)
	else:
		_read_buttons()
		if _is_aiming() and get_window().has_focus() and Input.mouse_mode != Input.MOUSE_MODE_CONFINED_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	_cooldown = maxf(0.0, _cooldown - delta)
	_shot_wanted = maxf(0.0, _shot_wanted - delta)
	if not _in_pause():
		level.advance(delta)
	match state:
		State.COUNTDOWN:
			var before := ceili(countdown)
			countdown -= delta
			if countdown <= 0.0:
				state = State.PLAYING
				sfx.play("bell", 1.25)
			elif ceili(countdown) != before:
				sfx.play("tick")
		State.PLAYING:
			_run_round(delta)
		State.RESULTS:
			_results_age += delta
	if _is_aiming() and not demo:
		_read_stick(delta)
	_update_camera(delta)
	if _shot_wanted > 0.0 and _cooldown <= 0.0:
		shoot()
	if _is_aiming():
		_check_crosshair()


func _read_buttons() -> void:
	if Input.is_action_just_pressed("fullscreen"):
		_change_setting(1, "fullscreen")
	if Input.is_action_just_pressed("quality"):
		_change_setting(1, "high_quality")
		# The settings screen already shows it.
		if state != State.SETTINGS:
			hud.show_notice("Graphics: %s" % ("high" if saved.high_quality else "fast"), 1.5)
	var clicked := _clicked
	var fire := clicked or Input.is_action_just_pressed("fire")
	_clicked = false
	var pause := Input.is_action_just_pressed("pause")
	var back := pause or Input.is_action_just_pressed("back")
	match state:
		State.TITLE:
			if back:
				_ask_to_quit()
			else:
				_read_menu(clicked, fire)
		State.CONFIRM_QUIT:
			if back:
				_go_to_title()
			else:
				_read_menu(clicked, fire)
		State.SETTINGS:
			# Start goes straight back into a paused round, to try a change.
			if pause and _in_pause():
				_resume()
			elif back:
				_leave_settings()
			else:
				_read_menu(clicked, fire)
		State.CONFIRM_RESET:
			if back:
				_show_settings()
			else:
				_read_menu(clicked, fire)
		State.LEVEL_SELECT:
			_read_level_select(clicked, fire, back)
		State.RESULTS:
			if pause:
				_go_to_level_select()
			elif _menu_ready():
				_read_menu(clicked, fire)
		State.PAUSED:
			if pause:
				_resume()
			elif Input.is_action_just_pressed("quit"):
				_go_to_level_select()
			else:
				_read_menu(clicked, fire)
		State.COUNTDOWN, State.PLAYING:
			# Shooting the corner button pauses, and is not counted as a shot.
			if pause or (fire and hud.pause_rect().has_point(crosshair)):
				_pause()
			elif fire and state == State.PLAYING:
				_shot_wanted = CLICK_MEMORY
			# The scope is up only while its button is held.
			if state != State.PAUSED and Input.is_action_pressed("scope") != scoped:
				toggle_scope()


## The level cards are a grid, so they are read apart from the menus.
func _read_level_select(clicked: bool, fire: bool, back: bool) -> void:
	if back:
		_go_to_title()
	elif clicked:
		# A gun can shoot a card it was never moved over.
		var card := hud.card_at(crosshair)
		if card >= 0:
			if card != level_index:
				show_level(card)
			start_round()
		elif hud.back_rect().has_point(crosshair):
			_go_to_title()
	elif fire:
		start_round()
	elif Input.is_action_just_pressed("next"):
		show_level((level_index + 1) % LEVELS.size())
	elif Input.is_action_just_pressed("previous"):
		show_level(posmod(level_index - 1, LEVELS.size()))
	elif Input.is_action_just_pressed("row"):
		# There are two rows, so up and down both mean the other one.
		show_level((level_index + Hud.CARDS_PER_ROW) % LEVELS.size())


## A click chooses the button it lands on; a key or controller button chooses
## the highlighted one.
func _read_menu(clicked: bool, fire: bool) -> void:
	if Input.is_action_just_pressed("menu_up"):
		menu.step(-1)
	elif Input.is_action_just_pressed("menu_down"):
		menu.step(1)
	elif Input.is_action_just_pressed("previous"):
		menu.adjust(-1)
	elif Input.is_action_just_pressed("next"):
		menu.adjust(1)
	elif fire:
		menu.choose(menu.item_at(crosshair, _screen()) if clicked else menu.selected)


func _menu_ready() -> bool:
	return state != State.RESULTS or results_ready()


func _next_level() -> void:
	show_level((level_index + 1) % LEVELS.size())
	start_round()


func start_round() -> void:
	menu = null
	targets.process_mode = Node.PROCESS_MODE_INHERIT  # a restart comes from the pause menu
	rules = Scoring.new()
	time_left = ROUND_SECONDS
	countdown = 3.0
	new_best = false
	scoped = false
	_shot_wanted = 0.0
	# A mouse or gun is already pointing somewhere; only the stick starts over.
	if _using_stick:
		crosshair = _screen() * 0.5
	hud.clear_popups()
	targets.start_round(level)
	_update_camera(1.0)
	state = State.COUNTDOWN
	sfx.play("tick")
	hud.show_notice("Scope: hold LT, E or right-click", 5.0)
	if not demo:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN


func results_ready() -> bool:
	return _results_age >= RESULTS_DELAY


func elapsed() -> float:
	return ROUND_SECONDS - time_left


func _pause() -> void:
	_paused_from = state
	targets.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_pause_menu()


func _show_pause_menu(selected := 0) -> void:
	state = State.PAUSED
	menu = Menu.new([["Resume", _resume], ["Restart", start_round], ["Settings", _show_settings_mid_round], ["Leave", _go_to_level_select]])
	menu.top = -80.0  # four buttons, clear of the notices along the bottom
	menu.selected = selected


func _show_settings_mid_round() -> void:
	_show_settings(_settings_row)


## Whether a round is waiting, on the pause menu or the settings opened from it.
func _in_pause() -> bool:
	return targets.process_mode == Node.PROCESS_MODE_DISABLED


func _leave_settings() -> void:
	if _in_pause():
		_show_pause_menu(2)  # still on Settings, to go straight back in
	else:
		_go_to_title()


func _resume() -> void:
	state = _paused_from
	menu = null
	targets.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN


func _go_to_title() -> void:
	_leave_round(State.TITLE)
	menu = Menu.new([["Play", _go_to_level_select], ["Settings", _show_settings], ["Quit", _ask_to_quit]])


func _go_to_level_select() -> void:
	_leave_round(State.LEVEL_SELECT)


## Common to every screen that is outside a round.
func _leave_round(to: State) -> void:
	targets.process_mode = Node.PROCESS_MODE_INHERIT
	state = to
	menu = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show_level(level_index)


func _ask_to_quit() -> void:
	state = State.CONFIRM_QUIT
	menu = Menu.new([["Stay", _go_to_title], ["Quit", get_tree().quit]])
	# Quit starts highlighted, under the button just used, so quitting is quick.
	menu.selected = 1


func _run_round(delta: float) -> void:
	var before := ceili(time_left)
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish_round()
		return
	if ceili(time_left) != before and time_left <= 10.0:
		sfx.play("tick", 1.0 + (10.0 - time_left) * 0.03)
	targets.advance(delta, level, elapsed(), elapsed() / ROUND_SECONDS)


func _finish_round() -> void:
	state = State.RESULTS
	_results_age = 0.0
	menu = Menu.new([["Again", start_round], ["Next", _next_level], ["Levels", _go_to_level_select]])
	scoped = false
	new_best = saved.record(level_index, rules.score)
	if new_best and not demo:
		saved.save_file()
	targets.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sfx.play("bell")


func shoot() -> void:
	if state != State.PLAYING or _cooldown > 0.0:
		return
	_shot_wanted = 0.0
	_cooldown = SHOT_COOLDOWN
	hud.kick()
	sfx.play("shot", randf_range(0.95, 1.05))
	var target: Target = _target_under_crosshair()
	if target == null:
		rules.register_miss()
		sfx.play("miss")
		hud.popup("miss", crosshair, Color("b9c2d8"))
		return
	target.knock_down()
	if target.kind == Target.Kind.NO_SHOOT:
		rules.register_no_shoot()
		sfx.play("wrong")
		hud.popup("-%d  NO-SHOOT" % Scoring.NO_SHOOT_PENALTY, crosshair, Color("8fc1ff"))
		_burst(target, Color("1f5fbf"))
		return
	var points := 75
	var color := Color("ff9a3d")
	var sound := "hit"
	match target.kind:
		Target.Kind.STANDARD:
			points = Scoring.target_points(target.hit_offset(camera.global_position, _aim_direction()))
			color = Color("ffffff")
			if points == 50:
				sound = "bullseye"
		Target.Kind.GOLD:
			points = 200
			color = Color("ffc531")
			sound = "gold"
		Target.Kind.BONUS:
			points = Scoring.BONUS_POINTS[target.what]
			color = Target.BONUS_COLOR[target.what]
			sound = BONUS_SOUND[target.what]
	var gained := rules.register_hit(points)
	# A long streak lifts the pitch a little, never enough to sound thin.
	sfx.play(sound, randf_range(0.98, 1.02) + minf(rules.streak, 24) * 0.005)
	hud.popup(("+%d bullseye" if points == 50 and target.kind == Target.Kind.STANDARD else "+%d") % gained, crosshair, color)
	_burst(target, color)


## Flying chips plus a soft puff of dust.
func _burst(target: Target, color: Color) -> void:
	var size := maxf(target.radius, 0.4)
	var chip := PrismMesh.new()
	chip.size = Vector3(0.12, 0.1, 0.03) * size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.5
	chip.material = paint
	_particles(target.global_position, chip, 26, 0.7, 5.0 * size, 9.8, 1.0)

	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.9 * size
	var smoke := StandardMaterial3D.new()
	smoke.albedo_color = Color(0.75, 0.7, 0.64, 0.22)
	smoke.albedo_texture = _soft_dot()
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	puff.material = smoke
	_particles(target.global_position + Vector3(0, 0, 0.1), puff, 9, 0.8, 0.9 * size, -0.4, 0.0)


func _soft_dot() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot


func _particles(at: Vector3, mesh: Mesh, amount: int, seconds: float, speed: float, gravity: float, spin: float) -> void:
	var burst := CPUParticles3D.new()
	burst.mesh = mesh
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = amount
	burst.lifetime = seconds
	burst.direction = Vector3(0, 0.5, 1)
	burst.spread = 80
	burst.gravity = Vector3(0, -gravity, 0)
	burst.initial_velocity_min = speed * 0.3
	burst.initial_velocity_max = speed
	burst.particle_flag_rotate_y = spin > 0.0
	burst.angle_max = 360.0 * spin
	burst.angular_velocity_max = 720.0 * spin
	burst.scale_amount_min = 0.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.6 if spin == 0.0 else 1.0))
	shrink.add_point(Vector2(0.4, 1))
	shrink.add_point(Vector2(1, 0))
	burst.scale_amount_curve = shrink
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


func _target_under_crosshair() -> Target:
	var origin := camera.global_position
	var direction := _aim_direction()
	var reach: float = Aim.ASSIST[saved.aim_assist]["hit_bonus"] if _using_stick else 1.0
	var best: Target = null
	for target: Target in targets.get_children():
		var limit := 1.0 if target.kind == Target.Kind.NO_SHOOT else reach
		if not target.can_be_hit() or target.hit_offset(origin, direction) > limit:
			continue
		if best == null or target.global_position.z > best.global_position.z:
			best = target
	return best


func _check_crosshair() -> void:
	var target := _target_under_crosshair()
	over_no_shoot = target != null and target.kind == Target.Kind.NO_SHOOT
	over_target = target != null and not over_no_shoot


func _aim_direction() -> Vector3:
	return camera.project_ray_normal(crosshair)


func _read_stick(delta: float) -> void:
	var stick := Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var left := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		var right := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		for candidate: Vector2 in [left, right]:
			if candidate.length() > stick.length():
				stick = candidate
	_move_by_stick(stick, delta)


## Moves in short steps, so a fast crosshair cannot jump over a small target
## without slowing down on it.
func _move_by_stick(stick: Vector2, delta: float) -> void:
	var tilt := stick.length()
	if tilt > Aim.BOOST_FROM:
		_stick_held += delta
	elif tilt < Aim.BOOST_KEEP:
		_stick_held = 0.0
	var slowdown: float = Aim.ASSIST[saved.aim_assist]["slowdown"]
	if tilt <= Aim.STICK_DEADZONE:
		# A stick starting out on a target is already gripped by it.
		_grip = 1.0 if _gripping_target(slowdown) != null else 0.0
		return
	_using_stick = true
	var slow := Aim.scoped_stick_scale(level.scope_fov, NORMAL_FOV) if scoped else 1.0
	var top: float = saved.stick_speed / 100.0
	for i in STICK_STEPS:
		var target := _gripping_target(slowdown)
		_grip = move_toward(_grip, 0.0 if target == null else 1.0, delta / STICK_STEPS / Aim.GRIP_TIME)
		# The boost drains as the grip takes hold, so leaving builds it up again.
		_stick_held = minf(_stick_held, Aim.BOOST_TIME * (1.0 - _grip))
		# Scaling the target's speed too keeps the scoped stick able to follow it.
		var target_speed := _speed_on_screen(target) / slow if target != null else 0.0
		var loose := Aim.stick_velocity(stick, _stick_held, false, 0.0, top, slowdown)
		var held := Aim.stick_velocity(stick, _stick_held, true, target_speed, top, slowdown)
		_move_crosshair(loose.lerp(held, _grip) * slow * delta / STICK_STEPS)


## The target that aim assist slows the stick on, or null.
func _gripping_target(slowdown: float) -> Target:
	if slowdown >= 1.0:
		return null
	var target := _target_under_crosshair()
	return null if target != null and target.kind == Target.Kind.NO_SHOOT else target


## How fast a target crosses the view, in pixels per second.
func _speed_on_screen(target: Target) -> float:
	var line := target.global_position - camera.global_position
	var across := target.moving - target.moving.project(line)
	return across.length() / line.length() * _screen().y / deg_to_rad(camera.fov)


## Moves the crosshair from where it is, for the stick and the demo.
func _move_crosshair(amount: Vector2) -> void:
	crosshair = _on_screen(crosshair + amount)


func _on_screen(at: Vector2) -> Vector2:
	return at.clamp(Vector2.ONE * Aim.EDGE_MARGIN, _screen() - Vector2.ONE * Aim.EDGE_MARGIN)


## Raises or lowers the scope. It magnifies around the crosshair and moves nothing.
func toggle_scope() -> void:
	scoped = not scoped
	_update_lens()


func _is_aiming() -> bool:
	return state == State.PLAYING or state == State.COUNTDOWN


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


## The view follows the level alone, never the crosshair, so that whatever a
## light gun or mouse points at stays put.
func _update_camera(delta: float) -> void:
	camera.position = level.eye(elapsed())
	var tilt := level.tilt(elapsed())
	var view := Vector3(deg_to_rad(tilt.x), deg_to_rad(tilt.y), level.roll(elapsed()))
	camera.rotation = camera.rotation.lerp(view, 1.0 - exp(-6.0 * delta) if delta < 1.0 else 1.0)
	level.follow_aim(camera.position, _aim_direction())
	_update_lens()


func _update_lens() -> void:
	if scoped:
		var pixels := get_viewport().get_screen_transform().get_scale().y
		lens.look_along(camera, _aim_direction(), level.scope_fov, _screen().y, pixels)
	else:
		lens.put_away()


func _run_demo(delta: float) -> void:
	_demo_clock += delta
	if _demo_clock > 1.0 and state == State.TITLE:
		_save_picture()
		start_round()
	if state == State.PLAYING:
		var goal: Target = null
		for target: Target in targets.get_children():
			if target.can_be_hit() and target.kind != Target.Kind.NO_SHOOT and target.kind != Target.Kind.BONUS:
				goal = target
				break
		if goal != null:
			if level.mark_targets and not scoped:
				toggle_scope()
			var at := camera.unproject_position(goal.global_position)
			_move_crosshair((at - crosshair) * (1.0 - exp(-24.0 * delta)))
			if goal.hit_offset(camera.global_position, _aim_direction()) < 0.6:
				shoot()
		elif scoped:
			toggle_scope()
		if _demo_clock > 8.0 * _demo_shots and (goal != null or _demo_clock > 8.0 * _demo_shots + 3.0):
			_save_picture()
	if state == State.RESULTS and _results_age > 1.5:
		_save_picture()
		print("DEMO level=%d score=%d accuracy=%d streak=%d shots=%d" % [level_index + 1, rules.score, rules.accuracy(), rules.best_streak, rules.shots])
		get_tree().quit()


func _save_picture() -> void:
	_demo_shots += 1
	if _shot_dir != "":
		get_viewport().get_texture().get_image().save_png("%s/shot%d.png" % [_shot_dir, _demo_shots])
