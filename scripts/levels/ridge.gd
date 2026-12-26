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
		# A cradle of two curling horns.
		for side: float in [-1.0, 1.0]:
			b.tube(Mats.timber(), Transform3D.IDENTITY, Fantasy.bend(Vector3(at.x + side * 0.2, at.y - 2.2, z - 0.1), Vector3(at.x + side * 2.3, at.y - 2.1, z - 0.1), Vector3(at.x + side * 1.9, at.y - 0.2, z - 0.1), 7), [0.24, 0.23, 0.21, 0.18, 0.15, 0.12, 0.09, 0.04], 8)
			b.lump(Mats.stone(), Builder.at(at.x + side * 0.9, at.y - 2.2, z), Vector3(1.4, 0.9, 1.0), 0.3)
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
	for i in 15:
		var row := i % 2
		b.lump(Mats.stone(), Builder.turned(Vector3(0, b.random.randf_range(-0.3, 0.3), b.random.randf_range(-0.08, 0.08)), Vector3(-2.9 + i * 0.41, 0.6 - row * 0.12, -2.3 + row * 0.16)), Vector3(b.random.randf_range(0.65, 0.9), 0.46, 0.6), 0.14, Color(0.75, 0.95, 0.85).darkened(b.random.randf() * 0.25))
	for x: float in [-2.1, -0.75, 0.35, 2.2]:
		Fantasy.foliage(b, Vector3(x, 0.68, -2.1), Vector3(0.26, 0.12, 0.16), 34, Color("4d7a2a"), 0.07)
	Fantasy.mushroom(b, Vector3(-1.62, 0.8, -2.3), 0.3, Fantasy.VIOLET, Color("8fe8c8"))
	Fantasy.mushroom(b, Vector3(1.7, 0.8, -2.25), 0.22, Fantasy.TEAL, Color("8fe8c8"))
	_wonders(b)
	add_child(b.instance())

	var trees: Array[Vector3] = []
	for i in 900:
		var z := random.randf_range(-235.0, -16.0)
		var x := random.randf_range(-1.0, 1.0) * minf(145.0, 22.0 - z * 0.9)
		if _noise.get_noise_2d(x * 1.5 + 90.0, z * 1.5) < -0.08 or _blocks(Vector3(x, 0, z), 4.5):
			continue
		if z < -110.0 and absf(x - CASTLE.x * z / CASTLE.y) < 26.0:
			continue  # keep the castle in view
		trees.append(Vector3(x, ground(x, z) - 0.15, z))
	add_pines(trees)
	var tufts: Array[Vector3] = []
	for i in 9000:
		var z := -pow(random.randf(), 1.6) * 34.0 - 0.8
		var x := random.randf_range(-1.0, 1.0) * (4.0 - z)
		tufts.append(Vector3(x, ground(x, z) - 0.02, z))
	add_grass(tufts, 1.1)


## A castle on the far ridge, islands above it, and giant mushrooms in the valley.
func _wonders(b: Builder) -> void:
	add_model(Fantasy.castle(71), Vector3(CASTLE.x, ground(CASTLE.x, CASTLE.y) - 3.0, CASTLE.y), 1.05, 0.12)
	add_island(72, Vector3(52, 62, -165), 11.0, true, Color("7da03a"))
	add_island(73, Vector3(12, 70, -190), 7.0, false, Color("9a5f9c"))
	add_island(74, Vector3(-88, 66, -170), 9.0, false, Color("7da03a"))
	add_model(Fantasy.old_tree(75, Color("5f8f2e")), Vector3(-24, ground(-24, -34) - 0.3, -34), 1.0, 0.5)
	add_model(Fantasy.old_tree(76, Color("6f9a34")), Vector3(25, ground(25, -35) - 0.3, -35), 1.1, 2.2)
	var grown := 0
	for attempt in 300:
		if grown >= 16:
			break
		var z := b.random.randf_range(-120.0, -40.0)
		var x := b.random.randf_range(-0.6, 0.6) * -z
		var size := b.random.randf_range(3.5, 7.0)
		if _blocks(Vector3(x, 0, z), size * 1.2):
			continue
		grown += 1
		Fantasy.mushroom(b, Vector3(x, ground(x, z) - 0.2, z), size, [Fantasy.VIOLET, Fantasy.TEAL, Fantasy.PLUM][grown % 3], Color("8fe8c8"))


const CASTLE := Vector2(-34, -205)  # x and z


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
