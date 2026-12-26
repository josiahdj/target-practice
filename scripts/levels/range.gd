extends "res://scripts/levels/level.gd"
## Dusk Range: an outdoor range at dusk. The shooter stands still.

const TITLE := "Dusk Range"
const BLURB := "Stand and shoot"

## Targets rise from just behind each barrier. Farther rows use larger targets.
const ROWS := [
	{"z": -2.0, "top": 1.2, "half_width": 6.0, "size": 1.05, "floor": -1.0},
	{"z": -7.0, "top": 3.2, "half_width": 9.0, "size": 1.35, "floor": 0.5},
	{"z": -13.0, "top": 5.6, "half_width": 12.5, "size": 1.7, "floor": 2.4},
]


func _init() -> void:
	random.seed = 7
	add_sky({
		"top": Color("24438c"), "horizon": Color("f08a48"), "cloud_light": Color("ff9e68"), "cloud_dark": Color("644e8c"), "cover": 0.52,
		"sun": Vector3(-20, 48, 0), "sun_color": Color("ffd2a6"), "sun_energy": 1.9, "ambient": 0.6, "exposure": 0.95,
		"fog_color": Color("c39a80"), "fog": 0.0035,
	})
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	var ground := func(x: float, z: float) -> float:
		var bumps := noise.get_noise_2d(x, z) * 0.25
		if z > -2.2:
			return -1.0 + bumps
		if z > -7.2:
			return 0.5 + bumps
		if z > -13.2:
			return 2.4 + bumps
		return 4.3 + bumps + maxf(0.0, -z - 24.0) * 0.07 + noise.get_noise_2d(x * 0.4, z * 0.4) * maxf(0.0, -z - 24.0) * 0.07
	var bare := func(x: float, z: float) -> float:
		return 0.35 if z > -14.0 else 0.0
	add_child(Nature.terrain(ground, Rect2(-34, -15, 68, 27), Vector2i(68, 135), bare))
	add_child(Nature.terrain(ground, Rect2(-110, -135, 220, 121), Vector2i(90, 50), bare))
	add_mountains(170.0, 62.0, 2.0, Color("4a5364"))

	var b := Builder.new(7)
	for row: Dictionary in ROWS:
		Fantasy.stone_wall(b, Vector3(0, 0, row["z"]), 40.0, float(row["floor"]) - 0.4, row["top"], Color("4d7a2a"))
		var x := -float(row["half_width"])
		while x <= row["half_width"]:
			spots.append({"at": Vector3(x, row["top"] + row["size"] * 0.95, row["z"] - 0.9), "size": row["size"], "mode": "rise"})
			x += row["size"] * 0.8
	for side: float in [-1.0, 1.0]:
		add_child(Props.lamp(b, Vector3(side * 7.4, 0.4, -2.9), 3.4, 3.0))
		add_child(Props.lamp(b, Vector3(side * 11.0, 2.3, -7.9), 3.6, 3.0))
		Props.barrel(b, Builder.at(side * 5.6, -1.05, -0.9))
		Props.barrel(b, Builder.at(side * 6.35, -1.05, -1.1))
	Props.stump(b, Vector3(-3.6, -1.1, -0.9), 0.5, 0.9)
	_wonders(b, ground)
	for i in 26:
		var x := random.randf_range(-30, 30)
		var z := random.randf_range(-34, -16)
		b.lump(Mats.stone(), Builder.turned(Vector3(0, random.randf() * TAU, 0), Vector3(x, ground.call(x, z), z)), Vector3.ONE * random.randf_range(0.5, 1.8), 0.35)
	add_child(b.instance())

	extras = [
		{"at": Vector3(-5.6, 0.17, -0.9), "what": "bottle"}, {"at": Vector3(5.6, 0.22, -0.9), "what": "melon"},
		{"at": Vector3(-3.6, 0.0, -0.9), "what": "can"},
	]
	for i in 5:
		extras.append({"at": Vector3(-7.2 + i * 3.6 + random.randf(), 3.2 + 0.4, -6.85), "what": ["bottle", "can", "bottle"][i % 3]})

	var tufts: Array[Vector3] = []
	for i in 9000:
		var z := random.randf_range(-13.0, 2.0)
		var x := random.randf_range(-15, 15)
		if fposmod(z, 1.0) >= 0.0 and not (absf(z + 2.0) < 0.3 or absf(z + 7.0) < 0.3):
			tufts.append(Vector3(x, ground.call(x, z) - 0.02, z))
	for i in 9000:
		var z := random.randf_range(-40.0, -13.4)
		var x := random.randf_range(-32, 32)
		tufts.append(Vector3(x, ground.call(x, z) - 0.02, z))
	add_grass(tufts, 1.25)
	var trees: Array[Vector3] = []
	for i in 210:
		var z := random.randf_range(-120.0, -21.0)
		var x := random.randf_range(-1.0, 1.0) * (18.0 - z * 0.75)
		if absf(x - 4.0 * z / -112.0) < 4.0 - z * 0.2:
			continue  # keep the castle in view
		trees.append(Vector3(x, ground.call(x, z) - 0.1, z))
	add_pines(trees)


## A castle above the forest, old trees at both sides, and islands in the sky.
func _wonders(b: Builder, ground: Callable) -> void:
	add_model(Fantasy.castle(41), Vector3(4, ground.call(4, -112) - 2.0, -112), 1.15)
	add_model(Fantasy.old_tree(42, Color("4f7a2c")), Vector3(-15.5, 4.0, -17.5), 1.05, 0.4)
	add_model(Fantasy.old_tree(43, Color("5d7d2a")), Vector3(16.0, 4.0, -18.0), 1.15, 2.0)
	add_island(44, Vector3(-42, 39, -95), 9.0, true, Color("6f8f35"))
	add_island(45, Vector3(47, 45, -120), 11.0, false, Color("8a5a9a"))
	add_island(46, Vector3(-15, 53, -150), 6.0, false, Color("6f8f35"))
	var glow := Color("6fe0d0")
	for one: Array in [[-7.9, -1.0, -1.2, 1.1, VIOLET], [-8.8, -1.0, -0.8, 0.7, VIOLET], [-7.2, -1.0, -0.7, 0.45, VIOLET], [8.0, -1.0, -1.2, 1.2, TEAL], [7.2, -1.0, -0.8, 0.6, TEAL],
			[-5.4, 0.5, -6.3, 1.0, TEAL], [-4.6, 0.5, -6.1, 0.6, TEAL], [5.9, 0.5, -6.3, 1.1, VIOLET], [6.8, 0.5, -6.1, 0.65, VIOLET],
			[-12.6, 2.4, -12.2, 1.4, VIOLET], [12.8, 2.4, -12.2, 1.4, TEAL]]:
		Fantasy.mushroom(b, Vector3(one[0], one[1], one[2]), one[3], one[4], glow)
	add_motes(Vector3(0, 4, -8), Vector3(26, 8, 14), 70, Color(1.6, 1.4, 0.7))


const VIOLET := Fantasy.VIOLET
const TEAL := Fantasy.TEAL


func flyers(pace: float, _from: Vector3) -> Array[Dictionary]:
	var side := -1.0 if randf() < 0.5 else 1.0
	var speed := lerpf(3.0, 5.0, pace)
	return [{"from": Vector3(side * 14.0, randf_range(7.5, 9.0), -9.0), "velocity": Vector3(-side * speed, 0, 0), "seconds": 28.0 / speed, "size": 1.15}]
