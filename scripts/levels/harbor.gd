extends "res://scripts/levels/level.gd"
## Harbor Street: a fishing village street after rain. The shooter walks down it.

const TITLE := "Harbor Street"
const BLURB := "Shoot while you move"

const COBBLE := preload("res://shaders/cobble.gdshader")
const WALK_SPEED := 1.25
const FACADE := 5.4  # distance from the middle of the street to the houses


func _init() -> void:
	random.seed = 21
	wait_scale = 0.9
	stay_scale = 1.1
	scope_fov = 28.0
	add_sky({
		"top": Color("1d4488"), "horizon": Color("e0946c"), "cloud_light": Color("eba888"), "cloud_dark": Color("4a5688"), "cover": 0.5,
		"sun": Vector3(-32, 24, 0), "sun_color": Color("ffcf9f"), "sun_energy": 1.2, "ambient": 0.65, "exposure": 1.05,
		"fog_color": Color("7f86b0"), "fog": 0.005, "mist": 0.003,
	})
	var street := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 130)
	street.mesh = plane
	street.position.z = -45
	var cobble := ShaderMaterial.new()
	cobble.shader = COBBLE
	cobble.set_shader_parameter("noise_tex", Mats.noise())
	street.material_override = cobble
	add_child(street)

	_houses()
	var b := Builder.new(22)
	for side: float in [-1.0, 1.0]:
		var z := 8.0
		while z > -96.0:
			b.box(Mats.stone(), Builder.at(side * 4.95, 0.06, z), Vector3(0.9, 0.16, 1.46), Color.WHITE.darkened(random.randf() * 0.2), 0.03)
			z -= 1.5
	for i in 7:
		var side := -1.0 if i % 2 == 0 else 1.0
		add_child(Props.lamp(b, Vector3(side * 4.7, 0.1, -3.0 - i * 13.0), 3.6, 5.0))
	_street_spots(b)
	_harbor(b)
	add_child(b.instance())


func eye(elapsed: float) -> Vector3:
	return Vector3(sin(elapsed * 0.21) * 0.8, 1.9 + sin(elapsed * 5.2) * 0.025, 6.0 - elapsed * WALK_SPEED)


func tilt(elapsed: float) -> Vector2:
	return Vector2(5.0, sin(elapsed * 0.33) * 3.0)


func usable(spot: Dictionary, from: Vector3) -> bool:
	var ahead: float = from.z - spot["at"].z
	return ahead > 9.5 and ahead < 22.0


func flyers(pace: float, from: Vector3) -> Array[Dictionary]:
	var side := -1.0 if randf() < 0.5 else 1.0
	var speed := lerpf(2.0, 3.4, pace)
	return [{"from": Vector3(side * 4.2, randf_range(4.8, 5.6), from.z - randf_range(14.0, 19.0)), "velocity": Vector3(-side * speed, 0, 0), "seconds": 8.4 / speed, "size": 0.8}]


func _houses() -> void:
	var looks := [
		Fantasy.cottage(31, Color("4fa890"), Fantasy.VIOLET, 7.6, 5.2, 8.0, 1.0),
		Fantasy.cottage(32, Color("8fae66"), Fantasy.PLUM, 7.0, 5.7, 8.0, 0.0),
		Fantasy.cottage(33, Color("8478b0"), Fantasy.TEAL, 8.0, 5.0, 8.0, -1.0),
		Fantasy.cottage(34, Color("e3d2a0"), Fantasy.MOSS, 7.2, 5.4, 8.0, 0.0),
		Fantasy.cottage(35, Color("3f8a9c"), Fantasy.PLUM, 7.4, 5.2, 8.0, 1.0),
	]
	for side: float in [-1.0, 1.0]:
		var pick := 0 if side < 0 else 2
		var z := 7.0
		while z > -92.0:
			var node := MeshInstance3D.new()
			node.mesh = looks[pick % looks.size()]
			node.position = Vector3(side * (FACADE + random.randf() * 0.35), 0, z)
			node.rotation.y = -side * PI * 0.5
			add_child(node)
			pick += 1 + random.randi() % 2
			z -= 8.7


func _street_spots(b: Builder) -> void:
	var z := -6.0
	var side := 1.0
	while z > -88.0:
		if random.randf() < 0.5:
			# A shop-sign bracket: the plate swings out from the wall.
			var y := random.randf_range(3.0, 3.9)
			spots.append({"at": Vector3(side * 3.75, y, z), "size": 0.85, "mode": "swing"})
			_bracket(b, side, y + 0.98, z - 0.02)
		else:
			var x := side * random.randf_range(2.7, 3.5)
			var kind := random.randf()
			var nudge := random.randf_range(-0.08, 0.08)
			if kind < 0.55:
				Fantasy.well(b, Vector3(x, 0, z - 0.2))
			else:
				for i in 3:
					Props.barrel(b, Builder.at(x - 0.72 + i * 0.72, 0, z + nudge * (i - 1)))
			spots.append({"at": Vector3(x, 1.98, z - 0.65), "size": 0.85, "mode": "rise"})
		if random.randf() < 0.55:
			var place := Vector3(-side * random.randf_range(3.7, 4.3), 0, z - 1.3)
			Props.barrel(b, Builder.at(place.x, place.y, place.z))
			var what: String = ["bottle", "melon", "can"][random.randi() % 3]
			extras.append({"at": place + Vector3(0, 0.91 + {"bottle": 0.27, "melon": 0.25, "can": 0.2}[what], 0), "what": what})
		side = -side
		z -= random.randf_range(2.4, 3.2)


## A curled iron arm for a hanging sign.
func _bracket(b: Builder, side: float, y: float, z: float) -> void:
	var wall := side * 5.5
	b.tube(Mats.steel(), Transform3D.IDENTITY, [Vector3(wall, y, z), Vector3(side * 2.95, y, z), Vector3(side * 2.8, y + 0.08, z), Vector3(side * 2.8, y + 0.2, z), Vector3(side * 2.92, y + 0.25, z)], [0.045, 0.045, 0.04, 0.035, 0.03], 7)
	b.tube(Mats.steel(), Transform3D.IDENTITY, Fantasy.bend(Vector3(wall, y - 0.9, z), Vector3(side * 4.4, y - 0.7, z), Vector3(side * 4.1, y, z), 6), [0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03], 6)


## The street ends at a great hall below a castle, with masts beyond the roofs.
func _harbor(b: Builder) -> void:
	add_model(Fantasy.cottage(40, Color("8f86a8"), Fantasy.TEAL, 9.0, 5.4, 9.0, 1.0), Vector3(0, 0, -99), 1.5)
	add_model(Fantasy.castle(47), Vector3(0, 9, -165), 1.7)
	b.lump(Mats.stone(), Builder.at(0, 0, -165), Vector3(130, 34, 60), 0.3)
	add_island(48, Vector3(-34, 46, -120), 9.0, true, Color("7d9a3c"))
	add_island(49, Vector3(38, 56, -140), 10.0, false, Color("9a5f9c"))
	add_motes(Vector3(0, 3, -40), Vector3(9, 6, 90), 130, Color(1.7, 1.3, 0.6))
	for x: float in [-13.0, -4.0, 9.0, 17.0]:
		b.lathe(Mats.bark(), Builder.at(x, 0, -116), PackedVector2Array([Vector2(0.3, 0), Vector2(0.1, 25)]), 8)
		b.box(Mats.bark(), Builder.at(x, 18, -116), Vector3(7, 0.16, 0.16))
