extends "res://scripts/levels/level.gd"
## Clay Field: clays thrown across a misty meadow, later in pairs.

const TITLE := "Clay Field"
const BLURB := "Hit them in the air"

const PULL := 4.5  # gentler than real gravity, so clays hang a little
## Where clays leave from: the left tower, the right hut and the middle trench.
const LEFT := Vector3(-11.5, 5.2, -13.0)
const RIGHT := Vector3(11.5, 2.6, -13.0)
const TRENCH := Vector3(0, 1.0, -11.0)

var _noise := FastNoiseLite.new()


func _init() -> void:
	random.seed = 14
	tip = "Clays hang for a moment at the top. Shoot then."
	flyers_from = 0.0
	flyer_share = 0.72
	wait_scale = 1.15
	no_shoot_share = 0.12
	_noise.frequency = 0.03
	add_sky({
		"top": Color("2a68a8"), "horizon": Color("b9cfdc"), "cloud_light": Color("fff1dc"), "cloud_dark": Color("8b97a8"), "cover": 0.52,
		"sun": Vector3(-28, -50, 0), "sun_color": Color("ffdca4"), "sun_energy": 2.2, "ambient": 0.5, "exposure": 0.8,
		"fog_color": Color("9db4c4"), "fog": 0.0016,
	})
	var bare := func(x: float, z: float) -> float:
		return clampf(1.2 - Vector2(x, z + 11.0).length() * 0.25, 0.0, 0.7)
	add_child(Nature.terrain(ground, Rect2(-120, -170, 240, 182), Vector2i(150, 120), bare,
		{"grass_a": Color("2b4d1a"), "grass_b": Color("6a942e"), "earth": Color("6f5d43")}))
	add_mountains(210.0, 55.0, 2.0, Color("7f93a0"))

	var b := Builder.new(15)
	_tower(b, LEFT, 4.4, Fantasy.TEAL)
	_tower(b, RIGHT, 1.8, Fantasy.VIOLET)
	_hollow(b)
	_wonders(b)
	_bales(b)
	_fence(b)
	add_child(b.instance())

	var trees: Array[Vector3] = []
	for i in 260:
		var z := random.randf_range(-150.0, -38.0)
		var x := random.randf_range(-1.0, 1.0) * (30.0 - z * 0.7)
		if absf(x) < 9.0 - z * 0.12 and z > -90.0:
			continue
		trees.append(Vector3(x, ground(x, z) - 0.1, z))
	add_pines(trees)
	var tufts: Array[Vector3] = []
	for i in 15000:
		var z := 4.0 - pow(random.randf(), 1.4) * 46.0
		var x := random.randf_range(-1.0, 1.0) * (8.0 - z)
		if Vector2(x, z + 11.0).length() > 2.8:
			tufts.append(Vector3(x, ground(x, z) - 0.02, z))
	add_grass(tufts, 1.35)


func ground(x: float, z: float) -> float:
	return _noise.get_noise_2d(x, z) * 0.5 + maxf(0.0, -z - 30.0) * (0.05 + _noise.get_noise_2d(x * 0.4, z * 0.4) * 0.06)


func eye(_elapsed: float) -> Vector3:
	return Vector3(0, 2.3, 6.0)


func tilt(_elapsed: float) -> Vector2:
	return Vector2(8.5, 0)


## One clay to begin with. Crossing pairs start a third of the way in.
func flyers(pace: float, _from: Vector3) -> Array[Dictionary]:
	var speed := lerpf(0.82, 1.1, pace)
	if pace > 0.33 and randf() < lerpf(0.25, 0.6, pace):
		return [_from_left(speed), _from_right(speed)]
	return [[_from_left(speed), _from_right(speed), _from_trench(speed)].pick_random()]


func _from_left(speed: float) -> Dictionary:
	return _clay(LEFT + Vector3(0.9, 0, 0.6), Vector3(randf_range(6.5, 8.0), randf_range(3.6, 5.0), randf_range(-1.0, 1.0)) * speed)


func _from_right(speed: float) -> Dictionary:
	return _clay(RIGHT + Vector3(-0.9, 0, 0.6), Vector3(-randf_range(6.5, 8.0), randf_range(6.0, 7.2), randf_range(-1.0, 1.0)) * speed)


func _from_trench(speed: float) -> Dictionary:
	return _clay(TRENCH, Vector3(randf_range(-3.0, 3.0), randf_range(8.0, 9.0), randf_range(-3.5, -1.5)) * speed)


## A clay lasts until it would land.
func _clay(from: Vector3, velocity: Vector3) -> Dictionary:
	var seconds := (velocity.y + sqrt(velocity.y * velocity.y + 2.0 * PULL * (from.y - 0.4))) / PULL
	return {"from": from, "velocity": velocity, "seconds": seconds, "size": 0.85, "gravity": PULL}


## A stone tower with a dark doorway high up, where the clays come out.
func _tower(b: Builder, mouth: Vector3, floor_height: float, roof: Color) -> void:
	var side := signf(mouth.x)
	var radius := 1.6
	var base := Vector3(mouth.x + side * 1.1, ground(mouth.x, mouth.z) - 0.4, mouth.z)
	var tall := (floor_height + 1.7 - base.y) / 0.84
	Fantasy.tower(b, base, radius, tall, roof, 0)
	var turn := -side * 0.65
	var out := Vector3(sin(turn), 0, cos(turn)) * radius
	var place := Transform3D(Basis(Vector3.UP, turn), Vector3(base.x, floor_height, base.z) + out * 1.0)
	Fantasy.arch(b, place, 1.2, 1.6, Fantasy.dark(), Mats.stone(), 0.13)
	b.box(Mats.planed(), place * Builder.at(0, -0.08, 0.15), Vector3(1.6, 0.14, 0.8), Color.WHITE, 0.04)


## A ring of mossy stones around a dark hollow.
func _hollow(b: Builder) -> void:
	b.lathe(Fantasy.dark(), Transform3D(Basis.from_scale(Vector3(2.2, 1, 0.8)), Vector3(0, 0.35, -11)), PackedVector2Array([Vector2(1, 0), Vector2(0, 0.02)]), 24)
	for i in 15:
		var angle := TAU * i / 15.0
		var tall := random.randf_range(0.9, 1.5) * (1.5 if sin(angle) < -0.3 else 0.9)
		b.lump(Mats.stone(), Builder.turned(Vector3(0, random.randf() * TAU, random.randf_range(-0.15, 0.15)), Vector3(cos(angle) * 2.3, 0.3, -11.0 + sin(angle) * 0.95)), Vector3(0.8, tall, 0.6), 0.3, Color(0.85, 1.0, 0.8))


func _wonders(b: Builder) -> void:
	add_model(Fantasy.castle(61), Vector3(38, ground(38, -150) - 3.0, -150), 1.25, -0.2)
	add_model(Fantasy.old_tree(62, Color("5f8f2e")), Vector3(-19, ground(-19, -23) - 0.2, -23), 1.0, 0.8)
	add_model(Fantasy.old_tree(63, Color("6f9a34")), Vector3(20.5, ground(20.5, -25) - 0.2, -25), 1.1, 2.6)
	add_island(64, Vector3(-34, 40, -100), 11.0, true, Color("7da03a"))
	add_island(65, Vector3(-3, 52, -140), 9.0, false, Color("9a5f9c"))
	add_island(66, Vector3(58, 53, -120), 7.0, false, Color("7da03a"))
	for one: Array in [[-9.6, -10.6, 1.7, Fantasy.VIOLET], [-8.5, -10.0, 0.9, Fantasy.VIOLET], [9.4, -10.8, 1.5, Fantasy.PLUM], [10.6, -9.8, 0.8, Fantasy.PLUM], [-7.3, -4.4, 0.7, Fantasy.TEAL], [7.4, -4.2, 0.8, Fantasy.TEAL]]:
		Fantasy.mushroom(b, Vector3(one[0], ground(one[0], one[1]), one[1]), one[2], one[3], Color("8fe8c8"))


## Straw bales in rows, with steel plates that rise behind them.
func _bales(b: Builder) -> void:
	for row: Array in [[-6.5, 4, 0.85, 3.1], [-18.0, 7, 1.15, 3.6], [-26.0, 9, 1.35, 4.2]]:
		var z: float = row[0]
		var radius: float = row[2]
		for i: int in row[1]:
			var x: float = (i - (row[1] - 1) * 0.5) * float(row[3])
			var y := ground(x, z)
			Props.bale(b, Vector3(x, y + radius * 0.94, z), radius, radius * 2.0, random.randf_range(-0.12, 0.12))
			spots.append({"at": Vector3(x, y + radius * 1.9 + radius * 0.85, z - radius - 0.25), "size": radius, "mode": "rise"})
			if i % 2 == 1 and z > -20.0:
				extras.append({"at": Vector3(x + radius * 0.6, y + radius * 1.93 + 0.27, z), "what": ["bottle", "can"][extras.size() % 2]})
	for x: float in [-4.2, 4.6]:
		extras.append({"at": Vector3(x, ground(x, -4.5) + 0.28, -4.5), "what": "melon"})


func _fence(b: Builder) -> void:
	for i in 12:
		var x := -16.5 + i * 3.0
		var y := ground(x, -30.0)
		var lean := random.randf_range(-0.25, 0.25)
		b.tube(Mats.timber(), Transform3D.IDENTITY, [Vector3(x, y - 0.2, -30), Vector3(x + lean * 0.3, y + 0.7, -30), Vector3(x + lean, y + 1.6, -30)], [0.13, 0.11, 0.06], 7)
		for rail: float in [0.55, 1.1]:
			var next_y := ground(x + 3.0, -30.0)
			b.tube(Mats.timber(), Transform3D.IDENTITY, Fantasy.bend(Vector3(x - 0.2, y + rail, -29.9), Vector3(x + 1.5, (y + next_y) * 0.5 + rail - random.randf_range(0.1, 0.4), -29.9), Vector3(x + 3.2, next_y + rail, -29.9), 4), [0.07, 0.07, 0.06, 0.06, 0.04], 6)
