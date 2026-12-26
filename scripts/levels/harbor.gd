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
		Props.house(31, Color("3fa08c"), Color("2f4a5a"), 7.6, 4.9, 8.0),
		Props.house(32, Color("7f9c62"), Color("3a4b38"), 7.0, 5.5, 8.0),
		Props.house(33, Color("9c3a2c"), Color("26313a"), 8.0, 4.6, 8.0),
		Props.house(34, Color("e6cf7a"), Color("6f3b34"), 7.2, 5.2, 8.0),
		Props.house(35, Color("2f7890"), Color("c9b98f"), 7.4, 5.0, 8.0),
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
			b.box(Mats.steel(), Builder.at(side * 4.2, y + 0.98, z - 0.02), Vector3(2.5, 0.07, 0.07), Color.WHITE, 0.01)
			b.box(Mats.steel(), Builder.turned(Vector3(0, 0, -side * 0.6), Vector3(side * 4.95, y + 0.62, z - 0.02)), Vector3(1.1, 0.05, 0.05), Color.WHITE, 0.01)
		else:
			var x := side * random.randf_range(2.7, 3.5)
			Props.crate(b, Builder.turned(Vector3(0, random.randf_range(-0.1, 0.1), 0), Vector3(x - 0.5, 0.55, z)), Vector3(1.0, 1.1, 0.8))
			Props.crate(b, Builder.turned(Vector3(0, random.randf_range(-0.1, 0.1), 0), Vector3(x + 0.55, 0.55, z)), Vector3(1.0, 1.1, 0.8))
			spots.append({"at": Vector3(x, 1.98, z - 0.65), "size": 0.85, "mode": "rise"})
		if random.randf() < 0.55:
			var place := Vector3(-side * random.randf_range(3.7, 4.3), 0, z - 1.3)
			Props.barrel(b, Builder.at(place.x, place.y, place.z))
			var what: String = ["bottle", "melon", "can"][random.randi() % 3]
			extras.append({"at": place + Vector3(0, 0.91 + {"bottle": 0.27, "melon": 0.25, "can": 0.2}[what], 0), "what": what})
		side = -side
		z -= random.randf_range(2.4, 3.2)


## The street ends at a net loft, with masts showing above the roofs.
func _harbor(b: Builder) -> void:
	var loft := MeshInstance3D.new()
	loft.mesh = Props.house(40, Color("7c6a58"), Color("2f4a5a"), 15.0, 6.0, 9.0)
	loft.position = Vector3(0, 0, -99)
	add_child(loft)
	for x: float in [-13.0, -4.0, 9.0, 17.0]:
		b.lathe(Mats.bark(), Builder.at(x, 0, -116), PackedVector2Array([Vector2(0.3, 0), Vector2(0.1, 25)]), 8)
		b.box(Mats.bark(), Builder.at(x, 18, -116), Vector3(7, 0.16, 0.16))
