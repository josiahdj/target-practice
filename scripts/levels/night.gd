extends "res://scripts/levels/level.gd"
## Night Watch: a rail yard after dark, lit by the light on the shooter's rifle.

const TITLE := "Night Watch"
const BLURB := "Your light follows your aim"

const CAR_FLOOR := 1.1

var _torch := SpotLight3D.new()


func _init() -> void:
	random.seed = 51
	tip = "Lanterns are worth 60, but you lose their light."
	stay_scale = 1.3
	flyer_share = 0.0
	no_shoot_from = 16.0
	add_sky({
		"top": Color("060a14"), "horizon": Color("18263a"), "cloud_light": Color("2a3a50"), "cloud_dark": Color("0c121d"), "cover": 0.5,
		"sun": Vector3(-32, 38, 0), "sun_color": Color("8fb2e8"), "sun_energy": 0.28, "ambient": 0.55, "exposure": 1.25,
		"fog_color": Color("16202e"), "fog": 0.008, "mist": 0.012, "stars": 0.9, "contrast": 1.08, "saturation": 1.2,
	})
	_torch.light_color = Color("fff1d6")
	_torch.light_energy = 14.0
	_torch.spot_range = 48.0
	_torch.spot_angle = 15.0
	_torch.spot_angle_attenuation = 0.7
	_torch.spot_attenuation = 0.7
	_torch.shadow_enabled = true
	_torch.light_volumetric_fog_energy = 0.5
	add_child(_torch)

	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var ground := func(x: float, z: float) -> float:
		return noise.get_noise_2d(x, z) * 0.14 - 0.05 + maxf(0.0, -z - 28.0) * 0.12
	add_child(Nature.terrain(ground, Rect2(-60, -90, 120, 100), Vector2i(100, 90), func(_x: float, z: float) -> float: return 0.75 if z > -24.0 else 0.2,
		{"earth": Color("4c463d")}))

	var b := Builder.new(52)
	_tracks(b)
	_boxcar(b, -7.4, Color("6b3328"))
	_boxcar(b, 5.6, Color("3c4f4a"))
	_foreground(b)
	_water_tower(b)
	add_child(b.instance())

	var trees: Array[Vector3] = []
	for i in 120:
		var z := random.randf_range(-75.0, -27.0)
		var x := random.randf_range(-1.0, 1.0) * (22.0 - z * 0.5)
		trees.append(Vector3(x, ground.call(x, z) - 0.1, z))
	add_pines(trees)
	var tufts: Array[Vector3] = []
	for i in 3500:
		var x := random.randf_range(-18.0, 18.0)
		var z := random.randf_range(-24.0, 0.0)
		if absf(z + 13.0) > 1.6 and absf(z + 18.5) > 1.6:
			tufts.append(Vector3(x, ground.call(x, z) - 0.02, z))
	add_grass(tufts, 1.0)


func eye(_elapsed: float) -> Vector3:
	return Vector3(0, 2.5, 5.0)


func tilt(_elapsed: float) -> Vector2:
	return Vector2(2.0, 0)


func follow_aim(origin: Vector3, direction: Vector3) -> void:
	_torch.position = origin + Vector3(0.3, -0.25, 0)
	_torch.basis = Basis.looking_at(direction)


func _lantern(at: Vector3) -> void:
	extras.append({"at": at, "what": "lantern"})


func _tracks(b: Builder) -> void:
	for z: float in [-13.0, -18.5]:
		var x := -26.0
		while x < 26.0:
			b.box(Mats.timber(), Builder.turned(Vector3(0, random.randf_range(-0.03, 0.03), 0), Vector3(x, 0.05, z)), Vector3(0.24, 0.16, 2.5), Color(0.8, 0.8, 0.8), 0.02)
			x += 0.62
		for side: float in [-0.75, 0.75]:
			b.box(Mats.steel(), Builder.at(0, 0.2, z + side), Vector3(54, 0.15, 0.08), Color(1.3, 1.3, 1.3), 0.01)


## A freight car on the front track, with its door open. Plates rise in the
## doorway and along the roof.
func _boxcar(b: Builder, x: float, color: Color) -> void:
	var z := -13.0
	var long := 9.6
	var high := 2.7
	var side_wall := Mats.siding(color)
	b.box(Mats.steel(), Builder.at(x, CAR_FLOOR - 0.12, z), Vector3(long, 0.24, 2.5), Color.WHITE, 0.03)
	b.box(side_wall, Builder.at(x, CAR_FLOOR + high * 0.5, z - 1.2), Vector3(long, high, 0.1), Color(0.7, 0.7, 0.7), 0.01, true)
	for side: float in [-1.0, 1.0]:
		b.box(side_wall, Builder.at(x + side * (long * 0.25 + 0.7), CAR_FLOOR + high * 0.5, z + 1.2), Vector3(long * 0.5 - 1.4, high, 0.1), Color.WHITE, 0.01, true)
		b.box(side_wall, Builder.at(x + side * long * 0.5, CAR_FLOOR + high * 0.5, z), Vector3(0.1, high, 2.5), Color.WHITE, 0.01, true)
		for rib in 4:
			b.box(Mats.steel(), Builder.at(x + side * (1.45 + rib * 1.1), CAR_FLOOR + high * 0.5, z + 1.28), Vector3(0.1, high, 0.08))
		for axle: float in [2.6, 4.0]:
			for near: float in [-0.75, 0.75]:
				b.lathe(Mats.steel(), Builder.turned(Vector3(PI * 0.5, 0, 0), Vector3(x + side * axle, 0.68, z + near)), PackedVector2Array([Vector2(0.44, -0.06), Vector2(0.42, 0.06), Vector2(0.12, 0.04), Vector2(0.1, 0.12), Vector2(0, 0.12)]), 24)
	b.box(side_wall, Builder.at(x + 2.4, CAR_FLOOR + high * 0.5, z + 1.36), Vector3(2.7, high - 0.1, 0.08), Color(0.85, 0.85, 0.85), 0.01, true)
	b.box(Mats.steel(), Builder.at(x, CAR_FLOOR + high + 0.06, z), Vector3(long + 0.3, 0.14, 2.8), Color.WHITE, 0.03)
	Props.crate(b, Builder.at(x - 0.1, CAR_FLOOR + 0.35, z + 0.3), Vector3(1.9, 0.7, 0.8))
	spots.append({"at": Vector3(x - 0.1, CAR_FLOOR + 1.4, z - 0.3), "size": 0.72, "mode": "rise"})
	for i in 4:
		spots.append({"at": Vector3(x - 3.6 + i * 2.4, CAR_FLOOR + high + 1.02, z - 0.2), "size": 0.85, "mode": "flip"})
	_lantern(Vector3(x + 1.05, CAR_FLOOR + 2.1, z + 1.55))
	b.box(Mats.steel(), Builder.at(x + 1.05, CAR_FLOOR + 2.4, z + 1.45), Vector3(0.04, 0.04, 0.35))


func _foreground(b: Builder) -> void:
	for x: float in [-9.6, 9.8]:
		Props.log_pile(b, Vector3(x, 0, -8.2), 4, 3.4)
		for i in 2:
			spots.append({"at": Vector3(x - 0.7 + i * 1.5, 2.65 - i * 0.1, -10.3), "size": 0.8, "mode": "rise"})
	for place: Vector3 in [Vector3(-5.6, 0, -5.4), Vector3(-2.0, 0, -7.4), Vector3(2.4, 0, -6.4), Vector3(6.0, 0, -5.2)]:
		Props.crate(b, Builder.turned(Vector3(0, random.randf_range(-0.12, 0.12), 0), place + Vector3(-0.62, 0.55, 0)), Vector3(1.15, 1.1, 0.9))
		Props.crate(b, Builder.turned(Vector3(0, random.randf_range(-0.12, 0.12), 0), place + Vector3(0.62, 0.55, 0)), Vector3(1.15, 1.1, 0.9))
		for side: float in [-0.6, 0.6]:
			spots.append({"at": place + Vector3(side, 1.75, -0.75), "size": 0.68, "mode": "rise"})
	_lantern(Vector3(-5.0, 1.41, -5.4))
	_lantern(Vector3(3.0, 1.41, -6.4))
	for x: float in [-3.9, 0.4, 4.3]:
		Props.barrel(b, Builder.at(x, 0, -8.8))
	_lantern(Vector3(0.4, 1.22, -8.12))
	extras.append({"at": Vector3(-3.9, 0.91 + 0.27, -8.12), "what": "bottle"})
	extras.append({"at": Vector3(4.3, 0.91 + 0.27, -8.12), "what": "bottle"})
	# Signal arms along the back track.
	for x: float in [-13.0, -1.0, 12.2]:
		b.lathe(Mats.steel(), Builder.at(x, 0, -16.2), PackedVector2Array([Vector2(0.14, 0), Vector2(0.08, 6.6), Vector2(0, 6.7)]), 12)
		b.box(Mats.steel(), Builder.at(x - signf(x) * 1.1, 6.4, -16.2), Vector3(2.4, 0.09, 0.09))
		spots.append({"at": Vector3(x - signf(x) * 1.2, 5.3, -16.0), "size": 0.95, "mode": "swing"})


func _water_tower(b: Builder) -> void:
	var at := Vector3(-15.5, 0, -25.0)
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.6, 1.6]:
			b.box(Mats.timber(), Builder.turned(Vector3(z * 0.03, 0, -x * 0.03), at + Vector3(x, 3.6, z)), Vector3(0.3, 7.4, 0.3), Color.WHITE, 0.03)
	b.lathe(Mats.timber(), Builder.at(at.x, 7.2, at.z), PackedVector2Array([Vector2(0, 0), Vector2(2.4, 0), Vector2(2.3, 3.6), Vector2(2.6, 3.6), Vector2(0, 5.0)]), 28)
