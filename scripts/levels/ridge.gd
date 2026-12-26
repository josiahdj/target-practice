extends "res://scripts/levels/level.gd"
## Long Ridge: steel plates across a valley, seen through a scope.

const TITLE := "Long Ridge"
const BLURB := "Use the scope"

const EYE := Vector3(0, 1.75, 0)

var _noise := FastNoiseLite.new()


func _init() -> void:
	random.seed = 5
	scope_fov = 10.0
	starts_scoped = false
	mark_targets = true
	wait_scale = 1.5
	stay_scale = 1.9
	_noise.frequency = 0.022
	_noise.fractal_octaves = 4
	add_sky({
		"top": Color("2464ac"), "horizon": Color("a4cbe4"), "cloud_light": Color("f3efe6"), "cloud_dark": Color("8c9aa8"), "cover": 0.5,
		"sun": Vector3(-30, 52, 0), "sun_color": Color("ffe2b8"), "sun_energy": 2.4, "ambient": 0.55, "exposure": 0.9,
		"fog_color": Color("7fa9cc"), "fog": 0.0013, "shadow_reach": 150.0,
	})
	var bare := func(x: float, z: float) -> float:
		return _noise.get_noise_2d(x * 2.0, z * 2.0) * 0.45 - 0.05
	add_child(Nature.terrain(ground, Rect2(-150, -240, 300, 246), Vector2i(190, 156), bare,
		{"grass_a": Color("28481a"), "grass_b": Color("668a2c"), "earth": Color("5f5544")}))
	add_mountains(250.0, 130.0, 10.0, Color("66788a"))

	var b := Builder.new(6)
	for attempt in 400:
		if spots.size() >= 30:
			break
		var z := random.randf_range(-125.0, -55.0)
		var x := random.randf_range(-0.42, 0.42) * -z
		var at := Vector3(x, ground(x, z) + 2.1, z)
		if not _is_clear(at) or spots.any(func(other: Dictionary) -> bool: return Vector2(other["at"].x / other["at"].z, other["at"].y / other["at"].z).distance_to(Vector2(at.x / at.z, at.y / at.z)) < 0.06):
			continue
		spots.append({"at": at, "size": 1.5, "mode": "flip"})
		for side: float in [-1.0, 1.0]:
			b.box(Mats.timber(), Builder.at(at.x + side * 1.8, at.y - 1.5, z - 0.1), Vector3(0.2, 2.2, 0.2), Color.WHITE, 0.02)
		b.box(Mats.timber(), Builder.at(at.x, at.y - 1.72, z - 0.1), Vector3(3.8, 0.2, 0.2), Color.WHITE, 0.02)
	for i in 6:
		var from := spots[i * 4]
		var at: Vector3 = from["at"] + Vector3(random.randf_range(3.0, 5.0), 0, 2.0)
		var level := ground(at.x, at.z)
		b.lathe(Mats.bark(), Builder.at(at.x, level - 0.3, at.z), PackedVector2Array([Vector2(0.5, 0), Vector2(0.42, 1.3), Vector2(0, 1.3)]), 12)
		extras.append({"at": Vector3(at.x, level + 1.45, at.z), "what": "melon", "scale": 1.8})
	for i in 70:
		var z := random.randf_range(-140.0, -10.0)
		var x := random.randf_range(-0.8, 0.8) * -z
		var size := random.randf_range(0.8, 3.2)
		if _blocks(Vector3(x, 0, z), size):
			continue
		b.lump(Mats.stone(), Builder.turned(Vector3(0, random.randf() * TAU, 0), Vector3(x, ground(x, z), z)), Vector3(size, size * 0.7, size), 0.4)

	# The firing rest in front of the shooter.
	b.box(Mats.timber(), Builder.at(0, 0.62, -2.2), Vector3(5.2, 0.16, 0.3), Color.WHITE, 0.03)
	for x: float in [-2.4, 0.0, 2.4]:
		b.box(Mats.timber(), Builder.at(x, 0.2, -2.2), Vector3(0.18, 1.0, 0.18), Color.WHITE, 0.03)
	for x: float in [-1.5, -0.7, 0.9, 1.75]:
		Props.sandbag(b, Builder.turned(Vector3(0, random.randf_range(-0.15, 0.15), 0), Vector3(x, 0.83, -2.2)))
	add_child(b.instance())

	var trees: Array[Vector3] = []
	for i in 900:
		var z := random.randf_range(-235.0, -16.0)
		var x := random.randf_range(-1.0, 1.0) * minf(145.0, 22.0 - z * 0.9)
		if _noise.get_noise_2d(x * 1.5 + 90.0, z * 1.5) < -0.08 or _blocks(Vector3(x, 0, z), 4.5):
			continue
		trees.append(Vector3(x, ground(x, z) - 0.15, z))
	add_pines(trees)
	var tufts: Array[Vector3] = []
	for i in 9000:
		var z := -pow(random.randf(), 1.6) * 34.0 - 0.8
		var x := random.randf_range(-1.0, 1.0) * (4.0 - z)
		tufts.append(Vector3(x, ground(x, z) - 0.02, z))
	add_grass(tufts, 1.1)


## A flat ledge, then a valley, then a long rising slope.
func ground(x: float, z: float) -> float:
	var out := -z
	var rolling := _noise.get_noise_2d(x, z) * 5.0 * smoothstep(9.0, 36.0, out)
	return -16.0 * smoothstep(4.0, 34.0, out) + 48.0 * smoothstep(40.0, 175.0, out) + rolling + x * x * 0.0012


func eye(elapsed: float) -> Vector3:
	return EYE + Vector3(0, sin(elapsed * 1.6) * 0.012, 0)


func tilt(_elapsed: float) -> Vector2:
	return Vector2(-3.5, 0)


func _is_clear(at: Vector3) -> bool:
	for i in range(1, 60):
		var p := EYE.lerp(at + Vector3.DOWN * 1.4, i / 60.0)
		if p.y < ground(p.x, p.z) + 0.15:
			return false
	return true


## True if something this wide would stand between the shooter and a target.
func _blocks(at: Vector3, width: float) -> bool:
	for spot in spots:
		var target: Vector3 = spot["at"]
		if at.z < target.z - 3.0:
			continue
		var line := target.x * at.z / target.z
		if absf(at.x - line) < width * 0.5 + 1.7 * at.z / target.z:
			return true
	return absf(at.x) < width and at.z > -8.0
