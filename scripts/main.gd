extends Node3D
## Runs the round: input, spawning, shooting, the camera and game state.

enum State { TITLE, COUNTDOWN, PLAYING, PAUSED, RESULTS }

const Scoring := preload("res://scripts/scoring.gd")
const Aim := preload("res://scripts/aim.gd")
const Target := preload("res://scripts/target.gd")
const Level := preload("res://scripts/levels/level.gd")
const Hud := preload("res://scripts/hud.gd")
const Sfx := preload("res://scripts/sfx.gd")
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
## Where scores were saved when there were only three levels.
const OLD_SCORE_KEYS := {"Dusk Range": "level1", "Harbor Street": "level2", "Long Ridge": "level3"}

const ROUND_SECONDS := 60.0
const SHOT_COOLDOWN := 0.12
const CLICK_MEMORY := 0.2  # an early click still fires within this time
const STICK_STEPS := 4  # stick movements per frame
const GOLD_FROM := 12.0  # seconds into the round
const RESULTS_DELAY := 1.2  # stops a last-second shot from skipping the results
const NORMAL_FOV := 55.0
const SAVE_PATH := "user://settings.cfg"
const OLD_SAVE := "Dusk Range/settings.cfg"  # beside our folder, from before the rename

var state: int = State.TITLE
var rules := Scoring.new()
var time_left := ROUND_SECONDS
var countdown := 3.0
var crosshair := Vector2(640, 400)
var over_target := false
var over_no_shoot := false
var scoped := false
var aim_speed := 1.0  # mouse and trackpad only
var high_quality := true
var best_scores := []
var new_best := false
var demo := false  # plays itself; used for testing
var level_index := 0
var level: Level

var targets := Node3D.new()
var camera := Camera3D.new()
var hud := Hud.new()
var sfx := Sfx.new()

var _built := {}
var _look := Vector2.ZERO  # scope pitch and yaw
var _using_stick := false
var _stick_held := 0.0
var _cooldown := 0.0
var _clicked := false
var _shot_wanted := 0.0
var _warned := false
var _spawn_wait := 0.0
var _results_age := 0.0
var _paused_from: int = State.PLAYING
var _shot_dir := ""
var _demo_clock := 0.0
var _demo_shots := 0


func _ready() -> void:
	_setup_input()
	best_scores.resize(LEVELS.size())
	best_scores.fill(0)
	add_child(targets)
	add_child(sfx)
	camera.fov = NORMAL_FOV
	camera.far = 700.0
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	crosshair = _screen() * 0.5
	high_quality = OS.get_environment("SteamDeck") != "1"
	_load_settings()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--demo"):
			demo = true
			_shot_dir = argument.trim_prefix("--demo").trim_prefix("=")
		elif argument.begins_with("--level="):
			level_index = clampi(int(argument.trim_prefix("--level=")) - 1, 0, LEVELS.size() - 1)
	show_level(level_index)


func _setup_input() -> void:
	_action("fire", [KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_action("scope", [KEY_E, KEY_SHIFT], [JOY_BUTTON_LEFT_SHOULDER], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("scope", right_click)
	_action("previous", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("next", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("row", [KEY_UP, KEY_DOWN, KEY_W, KEY_S], [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, -1.0], [JOY_AXIS_LEFT_Y, 1.0]])
	# No stick here: leftover aiming would skip past the results screen.
	_action("next_level", [KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_action("quit", [KEY_Q], [JOY_BUTTON_Y])
	_action("fullscreen", [KEY_F], [])
	_action("quality", [KEY_G], [JOY_BUTTON_X])
	_action("aim_slower", [KEY_BRACKETLEFT, KEY_MINUS], [])
	_action("aim_faster", [KEY_BRACKETRIGHT, KEY_EQUAL], [])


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
	_place_extras()
	_update_camera(1.0)


func _exit_tree() -> void:
	for built: Node in _built.values():
		if built != level:
			built.free()


func _apply_quality() -> void:
	level.set_quality(high_quality)
	get_viewport().msaa_3d = Viewport.MSAA_4X if high_quality else Viewport.MSAA_2X


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not demo:
		if _is_aiming():
			_using_stick = false
			_move_crosshair(event.relative * aim_speed)
		elif state == State.TITLE:
			var card := hud.card_at(event.position)
			if card >= 0 and card != level_index:
				show_level(card)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_clicked = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _is_aiming() and not demo:
		_pause()


func _process(delta: float) -> void:
	if demo:
		_run_demo(delta)
	else:
		_read_buttons()
		if _is_aiming() and get_window().has_focus() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_cooldown = maxf(0.0, _cooldown - delta)
	_shot_wanted = maxf(0.0, _shot_wanted - delta)
	if state != State.PAUSED:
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
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if Input.is_action_just_pressed("quality"):
		high_quality = not high_quality
		_apply_quality()
		hud.show_notice("Graphics: %s" % ("high" if high_quality else "fast"), 1.5)
		_save_settings()
	if Input.is_action_just_pressed("aim_slower"):
		_change_aim_speed(-0.1)
	elif Input.is_action_just_pressed("aim_faster"):
		_change_aim_speed(0.1)
	var fire := _clicked or Input.is_action_just_pressed("fire")
	_clicked = false
	var pause := Input.is_action_just_pressed("pause")
	var next := Input.is_action_just_pressed("next")
	match state:
		State.TITLE:
			if fire:
				start_round()
			elif pause:
				get_tree().quit()
			elif next:
				show_level((level_index + 1) % LEVELS.size())
			elif Input.is_action_just_pressed("previous"):
				show_level(posmod(level_index - 1, LEVELS.size()))
			elif Input.is_action_just_pressed("row"):
				# There are two rows, so up and down both mean the other one.
				show_level((level_index + Hud.CARDS_PER_ROW) % LEVELS.size())
		State.RESULTS:
			if fire and results_ready():
				start_round()
			elif Input.is_action_just_pressed("next_level") and results_ready():
				show_level((level_index + 1) % LEVELS.size())
				start_round()
			elif pause:
				_go_to_title()
		State.PAUSED:
			if pause:
				_resume()
			elif Input.is_action_just_pressed("quit"):
				_go_to_title()
		State.COUNTDOWN, State.PLAYING:
			if pause:
				_pause()
			elif fire and state == State.PLAYING:
				_shot_wanted = CLICK_MEMORY
			# The scope is up only while its button is held.
			if state != State.PAUSED and Input.is_action_pressed("scope") != scoped:
				toggle_scope()


func start_round() -> void:
	rules = Scoring.new()
	time_left = ROUND_SECONDS
	countdown = 3.0
	new_best = false
	scoped = false
	_spawn_wait = 0.0
	_shot_wanted = 0.0
	_warned = false
	crosshair = _screen() * 0.5
	hud.clear_popups()
	_place_extras()
	_update_camera(1.0)
	state = State.COUNTDOWN
	sfx.play("tick")
	hud.show_notice("Scope: hold LT, E or right-click", 5.0)
	if not demo:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _place_extras() -> void:
	for target in targets.get_children():
		target.free()
	for item in level.extras:
		var bonus := Target.new()
		bonus.setup_bonus(item)
		targets.add_child(bonus)


func results_ready() -> bool:
	return _results_age >= RESULTS_DELAY


func elapsed() -> float:
	return ROUND_SECONDS - time_left


func _pause() -> void:
	_paused_from = state
	state = State.PAUSED
	targets.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resume() -> void:
	state = _paused_from
	targets.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _go_to_title() -> void:
	targets.process_mode = Node.PROCESS_MODE_INHERIT
	crosshair = _screen() * 0.5
	state = State.TITLE
	show_level(level_index)


func _run_round(delta: float) -> void:
	var before := ceili(time_left)
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish_round()
		return
	if ceili(time_left) != before and time_left <= 10.0:
		sfx.play("tick", 1.0 + (10.0 - time_left) * 0.03)
	_spawn_wait -= delta
	if _spawn_wait <= 0.0:
		_spawn()


func _finish_round() -> void:
	state = State.RESULTS
	_results_age = 0.0
	scoped = false
	new_best = rules.score > best_scores[level_index]
	if new_best:
		best_scores[level_index] = rules.score
		if not demo:
			_save_settings()
	for target in targets.get_children():
		target.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sfx.play("bell")


## The round starts slow and speeds up steadily. New kinds arrive one at a time.
func _spawn() -> void:
	var pace := elapsed() / ROUND_SECONDS
	_spawn_wait = lerpf(1.7, 0.75, pace) * randf_range(0.85, 1.15) * level.wait_scale
	if elapsed() >= level.no_shoot_from and not _warned:
		_warned = true
		hud.show_notice("Blue squares: DON'T SHOOT", 3.5)
	var roll := randf()
	if elapsed() >= level.flyers_from and roll < level.flyer_share:
		var paths := level.flyers(pace, camera.position)
		for path in paths:
			var flyer := Target.new()
			flyer.setup_flyer(path)
			targets.add_child(flyer)
		if not paths.is_empty():
			return
	var spot := _free_spot()
	if spot.is_empty():
		_spawn_wait = 0.2
		return
	var kind: int = Target.Kind.STANDARD
	var size_scale := 1.0
	var seconds := lerpf(4.2, 2.4, pace) * level.stay_scale
	if elapsed() >= GOLD_FROM and roll > 0.93:
		kind = Target.Kind.GOLD
		size_scale = 0.75
		seconds *= 0.7
	elif elapsed() >= level.no_shoot_from and roll > 0.93 - level.no_shoot_share and _no_shoots_up() < level.max_no_shoots:
		kind = Target.Kind.NO_SHOOT
	var target := Target.new()
	target.setup(kind, spot, size_scale, seconds)
	targets.add_child(target)


func _no_shoots_up() -> int:
	return targets.get_children().filter(func(target: Target) -> bool: return target.kind == Target.Kind.NO_SHOOT).size()


func _free_spot() -> Dictionary:
	var open := level.spots.filter(func(spot: Dictionary) -> bool:
		if not level.usable(spot, camera.position):
			return false
		for other: Target in targets.get_children():
			# Compare them as seen by the shooter, so that a no-shoot never
			# appears right behind something worth hitting.
			var here: Vector3 = spot["at"] - camera.position
			var there := other.global_position - camera.position
			var room: float = spot["size"] / here.length() + other.radius / there.length()
			if other.kind != Target.Kind.BONUS and (here.angle_to(there) < room * 1.2 or other.start.distance_to(spot["at"]) < spot["size"]):
				return false
		return true)
	return {} if open.is_empty() else open.pick_random()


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
	var reach := Aim.STICK_HIT_BONUS if _using_stick else 1.0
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


func _change_aim_speed(amount: float) -> void:
	aim_speed = clampf(aim_speed + amount, Aim.MIN_AIM_SPEED, Aim.MAX_AIM_SPEED)
	hud.show_notice("Aim speed %d%%" % roundi(aim_speed * 100), 1.2)
	_save_settings()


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
	_stick_held = _stick_held + delta if stick.length() > 0.9 else 0.0
	if stick.length() <= Aim.STICK_DEADZONE:
		return
	_using_stick = true
	for i in STICK_STEPS:
		var target := _target_under_crosshair()
		var worth_it := target != null and target.kind != Target.Kind.NO_SHOOT
		if worth_it:
			_stick_held = 0.0  # build up speed again after leaving
		var speed := Aim.stick_velocity(stick, _stick_held, worth_it, _speed_on_screen(target) if worth_it else 0.0)
		_move_crosshair(speed * delta / STICK_STEPS)


## How fast a target crosses the view, in pixels per second.
func _speed_on_screen(target: Target) -> float:
	var line := target.global_position - camera.global_position
	var across := target.moving - target.moving.project(line)
	return across.length() / line.length() * _screen().y / deg_to_rad(camera.fov)


## Normally the crosshair roams the screen. In the scope it stays centered and
## the view turns instead, more slowly the further the scope zooms.
func _move_crosshair(amount: Vector2) -> void:
	if scoped:
		var turn := deg_to_rad(camera.fov) / _screen().y
		_look.x = clampf(_look.x - amount.y * turn, -0.6, 0.6)
		_look.y = clampf(_look.y - amount.x * turn, -0.8, 0.8)
		camera.rotation.x = _look.x
		camera.rotation.y = _look.y
	else:
		crosshair = _on_screen(crosshair + amount)


func _on_screen(at: Vector2) -> Vector2:
	return at.clamp(Vector2.ONE * Aim.EDGE_MARGIN, _screen() - Vector2.ONE * Aim.EDGE_MARGIN)


## Raises or lowers the scope without moving the point being aimed at.
func toggle_scope() -> void:
	var direction := _aim_direction()
	scoped = not scoped
	if scoped:
		_look = Vector2(asin(direction.y), atan2(-direction.x, -direction.z))
		crosshair = _screen() * 0.5
		camera.fov = level.scope_fov * 1.7
	else:
		camera.fov = NORMAL_FOV
		var center := _screen() * 0.5
		crosshair = center
		for i in 8:
			camera.rotation = _resting_view()
			crosshair = _on_screen(camera.unproject_position(camera.global_position + direction * 50.0))
	_update_camera(0.0)


func _is_aiming() -> bool:
	return state == State.PLAYING or state == State.COUNTDOWN


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


## The camera leans gently toward the crosshair.
func _resting_view() -> Vector3:
	var lean := (crosshair / _screen() - Vector2(0.5, 0.5)) * 2.0
	var tilt := level.tilt(elapsed())
	return Vector3(deg_to_rad(tilt.x - lean.y * 2.5), deg_to_rad(tilt.y - lean.x * 6.0), level.roll(elapsed()))


func _update_camera(delta: float) -> void:
	camera.position = level.eye(elapsed())
	if scoped:
		camera.rotation = Vector3(_look.x, _look.y, level.roll(elapsed()))
		camera.fov = lerpf(camera.fov, level.scope_fov, 1.0 - exp(-14.0 * delta))
	else:
		camera.fov = NORMAL_FOV
		camera.rotation = camera.rotation.lerp(_resting_view(), 1.0 - exp(-6.0 * delta) if delta < 1.0 else 1.0)
	level.follow_aim(camera.position, _aim_direction())


func _load_settings(path := SAVE_PATH, old_path := OS.get_user_data_dir().get_base_dir().path_join(OLD_SAVE)) -> void:
	var file := ConfigFile.new()
	if file.load(path if FileAccess.file_exists(path) else old_path) == OK:
		for i in LEVELS.size():
			var title: String = LEVELS[i].TITLE
			var old: int = file.get_value("scores", OLD_SCORE_KEYS.get(title, ""), 0) if OLD_SCORE_KEYS.has(title) else 0
			best_scores[i] = file.get_value("scores", title.to_snake_case(), old)
		aim_speed = file.get_value("controls", "aim_speed", 1.0)
		high_quality = file.get_value("graphics", "high", high_quality)


func _save_settings() -> void:
	var file := ConfigFile.new()
	for i in best_scores.size():
		file.set_value("scores", LEVELS[i].TITLE.to_snake_case(), best_scores[i])
	file.set_value("controls", "aim_speed", aim_speed)
	file.set_value("graphics", "high", high_quality)
	if file.save(SAVE_PATH) != OK:
		push_warning("Could not save the best scores and settings.")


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
