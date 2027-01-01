extends Node3D
## Holds the targets on the level, and decides what appears and when.

## The first no-shoot of a round is about to be allowed.
signal no_shoots_started

const Target := preload("res://scripts/target.gd")
const Level := preload("res://scripts/levels/level.gd")

const GOLD_FROM := 12.0  # seconds into the round
const SPAWN_MARGIN := 40.0  # targets appear at least this far inside the screen

var _camera: Camera3D
var _wait := 0.0
var _warned := false


func _init(camera: Camera3D) -> void:
	_camera = camera


## Clears the level and sets out its bonus items, ready to be shot.
func place_extras(level: Level) -> void:
	for target in get_children():
		target.free()
	for item in level.extras:
		var bonus := Target.new()
		bonus.setup_bonus(item)
		add_child(bonus)


func start_round(level: Level) -> void:
	_wait = 0.0
	_warned = false
	place_extras(level)


func clear() -> void:
	for target in get_children():
		target.queue_free()


## The round starts slow and speeds up steadily. New kinds arrive one at a time.
## `elapsed` is in seconds; `pace` goes from 0 at the start of a round to 1 at the end.
func advance(delta: float, level: Level, elapsed: float, pace: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = lerpf(1.7, 0.75, pace) * randf_range(0.85, 1.15) * level.wait_scale
	if elapsed >= level.no_shoot_from and not _warned:
		_warned = true
		no_shoots_started.emit()
	var roll := randf()
	if elapsed >= level.flyers_from and roll < level.flyer_share:
		var paths := level.flyers(pace, _camera.position)
		for path in paths:
			var flyer := Target.new()
			flyer.setup_flyer(path)
			add_child(flyer)
		if not paths.is_empty():
			return
	var spot := free_spot(level)
	if spot.is_empty():
		_wait = 0.2
		return
	var kind: int = Target.Kind.STANDARD
	var size_scale := 1.0
	var seconds := lerpf(4.2, 2.4, pace) * level.stay_scale
	if elapsed >= GOLD_FROM and roll > 0.93:
		kind = Target.Kind.GOLD
		size_scale = 0.75
		seconds *= 0.7
	elif elapsed >= level.no_shoot_from and roll > 0.93 - level.no_shoot_share and _no_shoots_up() < level.max_no_shoots:
		kind = Target.Kind.NO_SHOOT
	var target := Target.new()
	target.setup(kind, spot, size_scale, seconds)
	add_child(target)


## A random spot where a target can appear now, or an empty dictionary.
func free_spot(level: Level) -> Dictionary:
	var open := level.spots.filter(func(spot: Dictionary) -> bool:
		if not level.usable(spot, _camera.position) or not _in_view(spot["at"]):
			return false
		for other: Target in get_children():
			# Compare them as seen by the shooter, so that a no-shoot never
			# appears right behind something worth hitting.
			var here: Vector3 = spot["at"] - _camera.position
			var there := other.global_position - _camera.position
			var room: float = spot["size"] / here.length() + other.radius / there.length()
			if other.kind != Target.Kind.BONUS and (here.angle_to(there) < room * 1.2 or other.start.distance_to(spot["at"]) < spot["size"]):
				return false
		return true)
	return {} if open.is_empty() else open.pick_random()


func _no_shoots_up() -> int:
	return get_children().filter(func(target: Target) -> bool: return target.kind == Target.Kind.NO_SHOOT).size()


## The view never turns toward the crosshair, so a target off screen is out of reach.
func _in_view(at: Vector3) -> bool:
	var screen := get_viewport().get_visible_rect()
	return not _camera.is_position_behind(at) and Rect2(Vector2.ZERO, screen.size).grow(-SPAWN_MARGIN).has_point(_camera.unproject_position(at))
