extends "res://scripts/levels/level.gd"
## Night Watch: a wagon camp below a castle after dark, lit by the light on the shooter's rifle.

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
	_wagon(b, -7.4, Color("2f6a62"))
	_wagon(b, 5.6, Color("5a4482"))
	_foreground(b)
	Fantasy.tower(b, Vector3(-9.5, 0, -27.0), 2.1, 10.0, Fantasy.VIOLET, 3)
	_wonders(b, ground)
	add_child(b.instance())

	var trees: Array[Vector3] = []
	for i in 120:
		var z := random.randf_range(-75.0, -27.0)
		var x := random.randf_range(-1.0, 1.0) * (22.0 - z * 0.5)
		if absf(x - 13.0 * z / -96.0) < 2.0 - z * 0.2 or Vector2(x + 9.5, z + 27.0).length() < 4.0:
			continue  # keep the castle and the tower in view
		trees.append(Vector3(x, ground.call(x, z) - 0.1, z))
	add_pines(trees)
	var tufts: Array[Vector3] = []
	for i in 3500:
		var x := random.randf_range(-18.0, 18.0)
		var z := random.randf_range(-24.0, 0.0)
		if absf(z + 13.0) > 1.6:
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


## A castle with its lights on, a big moon, old trees and glowing mushrooms.
func _wonders(b: Builder, ground: Callable) -> void:
	add_model(Fantasy.castle(81), Vector3(13, 5, -96), 0.95, -0.1)
	b.lump(Mats.stone(), Builder.at(13, 2, -98), Vector3(75, 18, 30), 0.3)
	add_model(Fantasy.old_tree(82, Color("3f6a3a")), Vector3(-17.5, 0, -20), 1.0, 1.0)
	add_model(Fantasy.old_tree(83, Color("3f6a3a")), Vector3(18.0, 0, -20), 1.05, 2.9)
	add_island(84, Vector3(-32, 34, -80), 8.0, true, Color("4a6f4a"))
	var moon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 11.0
	ball.height = 22.0
	moon.mesh = ball
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.albedo_texture = Mats.noise()
	pale.albedo_color = Color(1.9, 2.0, 2.2)
	pale.disable_fog = true
	moon.material_override = pale
	moon.position = Vector3(-38, 92, -250)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)
	var glow := Color("58e8d0")
	for one: Array in [[-8.2, -4.6, 1.1, Fantasy.VIOLET], [-7.5, -4.2, 0.6, Fantasy.VIOLET], [8.6, -4.4, 1.2, Fantasy.TEAL], [7.9, -4.0, 0.6, Fantasy.TEAL],
			[0.1, -5.2, 0.6, Fantasy.VIOLET], [-0.5, -5.0, 0.4, Fantasy.VIOLET], [-13.5, -12.0, 2.2, Fantasy.TEAL], [13.2, -12.2, 2.4, Fantasy.VIOLET], [-0.9, -14.0, 1.9, Fantasy.PLUM]]:
		Fantasy.mushroom(b, Vector3(one[0], ground.call(one[0], one[1]), one[1]), one[2], one[3], glow)
	for at: Vector3 in [Vector3(-7.9, 0.7, -4.2), Vector3(8.3, 0.7, -4.0), Vector3(-13.3, 1.4, -11.0), Vector3(13.0, 1.4, -11.0)]:
		var light := OmniLight3D.new()
		light.position = at
		light.light_color = glow
		light.light_energy = 1.6
		light.omni_range = 5.0
		add_child(light)
	add_motes(Vector3(0, 3, -9), Vector3(28, 6, 16), 90, Color(0.8, 1.8, 1.3))


## A traveler's wagon with its door open. Plates rise in the doorway and along
## the roof.
func _wagon(b: Builder, x: float, color: Color) -> void:
	var z := -13.0
	var long := 9.6
	var high := 2.7
	var side_wall := Mats.siding(color)
	b.box(Mats.steel(), Builder.at(x, CAR_FLOOR - 0.12, z), Vector3(long, 0.24, 2.5), Color.WHITE, 0.03)
	b.box(side_wall, Builder.at(x, CAR_FLOOR + high * 0.5, z - 1.2), Vector3(long, high, 0.1), Color(0.7, 0.7, 0.7), 0.01, true)
	for side: float in [-1.0, 1.0]:
		b.box(side_wall, Builder.at(x + side * (long * 0.25 + 0.7), CAR_FLOOR + high * 0.5, z + 1.2), Vector3(long * 0.5 - 1.4, high, 0.1), Color.WHITE, 0.01, true)
		b.box(side_wall, Builder.at(x + side * long * 0.5, CAR_FLOOR + high * 0.5, z), Vector3(0.1, high, 2.5), Color.WHITE, 0.01, true)
		for post: float in [1.42, 4.75]:
			b.tube(Mats.timber(), Transform3D.IDENTITY, Fantasy.bend(Vector3(x + side * post, CAR_FLOOR - 0.1, z + 1.3), Vector3(x + side * (post + 0.25), CAR_FLOOR + high * 0.5, z + 1.36), Vector3(x + side * post, CAR_FLOOR + high, z + 1.3), 6), [0.13, 0.11, 0.1, 0.1, 0.1, 0.11, 0.13], 8)
		Fantasy.arch(b, Builder.at(x + side * 3.1, CAR_FLOOR + 0.75, z + 1.28), 0.9, 1.45, Fantasy.lit(), Mats.timber(), 0.09)
		b.tube(Mats.timber(), Transform3D.IDENTITY, [Vector3(x + side * 3.1, CAR_FLOOR + 0.75, z + 1.3), Vector3(x + side * 3.1, CAR_FLOOR + 2.2, z + 1.3)], [0.035, 0.035], 6)
		_spoked_wheel(b, Vector3(x + side * 3.4, 0.72, z + 1.5), 0.78)
		# Curled ends on the roof edge.
		b.tube(Mats.timber(), Transform3D.IDENTITY, [Vector3(x, CAR_FLOOR + high + 0.02, z + 1.45), Vector3(x + side * 4.7, CAR_FLOOR + high + 0.02, z + 1.45), Vector3(x + side * 5.15, CAR_FLOOR + high + 0.12, z + 1.45), Vector3(x + side * 5.35, CAR_FLOOR + high + 0.4, z + 1.45), Vector3(x + side * 5.15, CAR_FLOOR + high + 0.55, z + 1.45)], [0.11, 0.11, 0.1, 0.08, 0.04], 8)
	var vault := Transform3D(Basis.from_scale(Vector3(1, 0.1, 1)), Vector3(x, CAR_FLOOR + high, z))
	b.tube(Mats.tiles(Fantasy.VIOLET if x < 0.0 else Fantasy.TEAL), vault, [Vector3(-long * 0.52, 0, 0), Vector3(long * 0.52, 0, 0)], [1.5, 1.5], 24)
	for i in 3:
		Props.barrel(b, Transform3D(Basis.from_scale(Vector3(0.9, 0.74, 0.9)), Vector3(x - 0.72 + i * 0.62, CAR_FLOOR, z + 0.3)))
	spots.append({"at": Vector3(x - 0.1, CAR_FLOOR + 1.4, z - 0.3), "size": 0.72, "mode": "rise"})
	for i in 4:
		spots.append({"at": Vector3(x - 3.6 + i * 2.4, CAR_FLOOR + high + 1.02, z - 0.2), "size": 0.85, "mode": "flip"})
	_lantern(Vector3(x + 1.05, CAR_FLOOR + 2.1, z + 1.55))
	b.box(Mats.steel(), Builder.at(x + 1.05, CAR_FLOOR + 2.4, z + 1.45), Vector3(0.04, 0.04, 0.35))


func _spoked_wheel(b: Builder, at: Vector3, radius: float) -> void:
	var rim: Array[Vector3] = []
	var radii: Array[float] = []
	for i in 21:
		var out := Vector3(cos(TAU * i / 20.0), sin(TAU * i / 20.0), 0) * radius
		rim.append(at + out)
		radii.append(0.07)
		if i % 2 == 0:
			b.tube(Mats.planed(), Transform3D.IDENTITY, [at, at + out], [0.05, 0.035], 6)
	b.tube(Mats.planed(), Transform3D.IDENTITY, rim, radii, 8)
	b.lathe(Mats.copper(), Builder.turned(Vector3(PI * 0.5, 0, 0), at), PackedVector2Array([Vector2(0.15, -0.1), Vector2(0.15, 0.1), Vector2(0, 0.16)]), 14)


func _foreground(b: Builder) -> void:
	for x: float in [-9.6, 9.8]:
		Props.log_pile(b, Vector3(x, 0, -8.2), 4, 3.4)
		for i in 2:
			spots.append({"at": Vector3(x - 0.7 + i * 1.5, 2.65 - i * 0.1, -10.3), "size": 0.8, "mode": "rise"})
	for place: Vector3 in [Vector3(-5.6, 0, -5.4), Vector3(-2.0, 0, -7.4), Vector3(2.4, 0, -6.4), Vector3(6.0, 0, -5.2)]:
		# A broken piece of wall. Its cap stones end at 1.1 m, where the lanterns stand.
		Fantasy.stone_wall(b, place, 2.4, -0.2, 1.0, Color("4a7a3a"))
		for side: float in [-0.6, 0.6]:
			spots.append({"at": place + Vector3(side, 1.75, -0.75), "size": 0.68, "mode": "rise"})
	_lantern(Vector3(-5.0, 1.41, -5.4))
	_lantern(Vector3(3.0, 1.41, -6.4))
	for x: float in [-3.9, 0.4, 4.3]:
		Props.barrel(b, Builder.at(x, 0, -8.8))
	_lantern(Vector3(0.4, 1.22, -8.12))
	extras.append({"at": Vector3(-3.9, 0.91 + 0.27, -8.12), "what": "bottle"})
	extras.append({"at": Vector3(4.3, 0.91 + 0.27, -8.12), "what": "bottle"})
	# Crooked posts behind the wagons, each with an arm for a hanging plate.
	for x: float in [-13.0, -1.0, 12.2]:
		var inward := -signf(x)
		b.tube(Mats.bark(), Transform3D.IDENTITY, [Vector3(x, -0.2, -16.2), Vector3(x - inward * 0.3, 2.5, -16.2), Vector3(x + inward * 0.05, 5.0, -16.2), Vector3(x + inward * 0.5, 6.3, -16.2), Vector3(x + inward * 1.4, 6.75, -16.2), Vector3(x + inward * 2.3, 6.5, -16.2), Vector3(x + inward * 2.45, 6.1, -16.2)], [0.3, 0.2, 0.16, 0.14, 0.11, 0.08, 0.04], 9, Color(1.4, 1.3, 1.2), 0.1)
		spots.append({"at": Vector3(x - signf(x) * 1.2, 5.3, -16.0), "size": 0.95, "mode": "swing"})
