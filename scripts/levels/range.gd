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
		_barrier(b, row)
		var x := -float(row["half_width"])
		while x <= row["half_width"]:
			spots.append({"at": Vector3(x, row["top"] + row["size"] * 0.95, row["z"] - 0.9), "size": row["size"], "mode": "rise"})
			x += row["size"] * 0.8
	for side: float in [-1.0, 1.0]:
		add_child(Props.lamp(b, Vector3(side * 7.4, 0.4, -2.9), 3.4, 3.0))
		add_child(Props.lamp(b, Vector3(side * 11.0, 2.3, -7.9), 3.6, 3.0))
		Props.barrel(b, Builder.at(side * 5.6, -1.05, -0.9))
		Props.barrel(b, Builder.at(side * 6.35, -1.05, -1.1))
	Props.crate(b, Builder.turned(Vector3(0, 0.2, 0), Vector3(-3.6, -0.6, -0.9)), Vector3(1.0, 0.8, 0.8))
	for i in 9:
		Props.sandbag(b, Builder.turned(Vector3(0, random.randf_range(-0.2, 0.2), 0), Vector3(1.4 + (i % 5) * 0.75 + (0.37 if i > 4 else 0.0), -0.88 + (0.26 if i > 4 else 0.0), -1.0)))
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
		trees.append(Vector3(x, ground.call(x, z) - 0.1, z))
	add_pines(trees)


func _barrier(b: Builder, row: Dictionary) -> void:
	var z: float = row["z"]
	var top: float = row["top"]
	var low: float = float(row["floor"]) - 0.5
	var x := -20.0
	b.box(Mats.timber(), Builder.at(0, (top + low) * 0.5, z - 0.08), Vector3(41, top - low, 0.06), Color(0.3, 0.3, 0.3))
	while x < 20.0:
		var width := random.randf_range(0.24, 0.36)
		var lift := random.randf_range(0.0, 0.03)
		var tint := Color(1, 1, 1).lerp(Color(0.62, 0.55, 0.5), random.randf())
		var place := Builder.turned(Vector3(random.randf_range(-0.012, 0.012), 0, random.randf_range(-0.007, 0.007)), Vector3(x, (top + low + lift) * 0.5, z + random.randf_range(-0.012, 0.012)))
		b.box(Mats.timber(), place, Vector3(width - 0.012, top - low + lift, 0.07), tint, 0.012)
		x += width
	for post in 11:
		b.box(Mats.timber(), Builder.at(-20.0 + post * 4.0, (top + low) * 0.5 - 0.05, z + 0.1), Vector3(0.2, top - low - 0.02, 0.16), Color(0.75, 0.7, 0.66), 0.02)
	b.box(Mats.timber(), Builder.at(0, top - 0.32, z + 0.1), Vector3(40, 0.17, 0.1), Color(0.85, 0.8, 0.75), 0.02)
	b.box(Mats.planed(), Builder.at(0, top + 0.06, z + 0.05), Vector3(40, 0.07, 0.34), Color(0.8, 0.76, 0.72), 0.015)


func flyers(pace: float, _from: Vector3) -> Array[Dictionary]:
	var side := -1.0 if randf() < 0.5 else 1.0
	var speed := lerpf(3.0, 5.0, pace)
	return [{"from": Vector3(side * 14.0, randf_range(7.5, 9.0), -9.0), "velocity": Vector3(-side * speed, 0, 0), "seconds": 28.0 / speed, "size": 1.15}]
