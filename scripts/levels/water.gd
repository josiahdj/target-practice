extends "res://scripts/levels/level.gd"
## Rough Water: plates on buoys and a barge, shot from the deck of a ship.
## Everything floats on the same waves, including the shooter.

const TITLE := "Rough Water"
const BLURB := "The deck won't hold still"

const WATER := preload("res://shaders/water.gdshader")
const DECK := 3.4  # height of the deck above the water
const BARGE := Vector3(-3.0, 0, -27.0)

var _sea := ShaderMaterial.new()
var _far_sea := ShaderMaterial.new()
var _ship := Node3D.new()
var _barge := Node3D.new()
var _buoys: Array[Node3D] = []


func _init() -> void:
	random.seed = 90
	tip = "Shoot when a buoy pauses at the top or bottom of a wave."
	scope_fov = 14.0
	mark_targets = true
	wait_scale = 1.15
	stay_scale = 1.55
	flyers_from = 15.0
	flyer_share = 0.18
	add_sky({
		"top": Color("1c4c98"), "horizon": Color("f0a25c"), "cloud_light": Color("ffb884"), "cloud_dark": Color("4d5a90"), "cover": 0.52,
		"sun": Vector3(-14, 139, 0), "sun_color": Color("ffc484"), "sun_energy": 1.5, "ambient": 0.75, "exposure": 0.95,
		"fog_color": Color("b08f94"), "fog": 0.002,
	})
	_add_sea()
	_build_ship()
	_build_barge()
	_build_buoys()
	_build_lighthouse()
	advance(0.0)


## Must match the waves in shaders/water.gdshader.
func wave(x: float, z: float) -> float:
	return 0.45 * sin(x * 0.11 + z * 0.16 + clock * 0.9) + 0.30 * sin(-x * 0.21 + z * 0.13 + clock * 1.3) + 0.15 * sin(x * 0.37 + z * 0.31 + clock * 1.9)


func animate() -> void:
	_sea.set_shader_parameter("clock", clock)
	_far_sea.set_shader_parameter("clock", clock)
	_ship.position.y = sin(clock * 0.8) * 0.4
	_ship.rotation = Vector3(deg_to_rad(_pitch()), 0, roll(0.0))
	_float(_barge, 3.0, 0.5)
	for buoy in _buoys:
		_float(buoy, 1.0, 1.0)


## Sets something on the water, leaning with the slope across its width.
func _float(thing: Node3D, reach: float, lean: float) -> void:
	var x := thing.position.x
	var z := thing.position.z
	thing.position.y = (wave(x - reach, z) + wave(x + reach, z) + wave(x, z - reach) + wave(x, z + reach)) * 0.25
	thing.rotation.z = atan2(wave(x + reach, z) - wave(x - reach, z), reach * 2.0) * lean
	thing.rotation.x = -atan2(wave(x, z + reach) - wave(x, z - reach), reach * 2.0) * lean


func _pitch() -> float:
	return sin(clock * 0.8 + 1.1) * 1.3


func roll(_elapsed: float) -> float:
	return deg_to_rad(sin(clock * 0.62) * 3.0)


func eye(_elapsed: float) -> Vector3:
	return _ship.transform * Vector3(0, DECK + 1.75, 0)


func tilt(_elapsed: float) -> Vector2:
	return Vector2(_pitch() - 3.0, 0)


## Signal flares lobbed up from the barge.
func flyers(pace: float, _from: Vector3) -> Array[Dictionary]:
	var up := randf_range(7.5, 9.0)
	return [{"from": _barge.transform * Vector3(4.5, 1.2, 0), "velocity": Vector3(randf_range(-4.0, 4.0), up, 0) * lerpf(0.9, 1.1, pace),
		"seconds": 2.0 * up / 4.0, "size": 1.0, "gravity": 4.0}]


func _add_sea() -> void:
	for far: bool in [false, true]:
		var material := _far_sea if far else _sea
		material.shader = WATER
		material.set_shader_parameter("noise_tex", Mats.noise())
		material.set_shader_parameter("swell", 0.0 if far else 1.0)
		var plane := PlaneMesh.new()
		plane.size = Vector2(1400, 700) if far else Vector2(300, 220)
		plane.subdivide_width = 1 if far else 220
		plane.subdivide_depth = 1 if far else 170
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.material_override = material
		node.position = Vector3(0, -0.95, -330) if far else Vector3(0, 0, -100)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 2.0
		add_child(node)


## The bow: planked deck, rail and a few things lashed down.
func _build_ship() -> void:
	var b := Builder.new(91)
	var x := -9.0
	while x < 9.0:
		b.box(Mats.planed(), Builder.at(x, DECK - 0.05, -0.9), Vector3(0.23, 0.1, 5.4), Color.WHITE.darkened(random.randf() * 0.25), 0.012)
		x += 0.245
	b.box(Mats.paint(Color("26394a")), Builder.at(0, DECK - 1.0, -3.7), Vector3(19, 1.8, 0.2), Color.WHITE, 0.03)
	b.box(Mats.timber(), Builder.at(0, DECK + 0.03, -3.65), Vector3(19, 0.22, 0.42), Color.WHITE, 0.03)
	b.box(Mats.planed(), Builder.at(0, DECK + 0.6, -3.65), Vector3(19, 0.1, 0.22), Color(0.8, 0.75, 0.7), 0.03)
	for i in 14:
		b.lathe(Mats.trim(Color("d8d2c2")), Builder.at(-9.1 + i * 1.4, DECK + 0.1, -3.65), PackedVector2Array([Vector2(0.09, 0), Vector2(0.05, 0.08), Vector2(0.08, 0.2), Vector2(0.05, 0.36), Vector2(0.09, 0.48)]), 12)
	for i in 5:
		var coil := 0.42 - i * 0.02
		b.lathe(Mats.canvas(), Builder.at(-3.3, DECK + i * 0.085, -2.7), PackedVector2Array([Vector2(coil - 0.09, 0.045), Vector2(coil - 0.045, 0), Vector2(coil, 0.045), Vector2(coil - 0.045, 0.09), Vector2(coil - 0.09, 0.045)]), 22)
	Props.crate(b, Builder.turned(Vector3(0, 0.2, 0), Vector3(3.5, DECK + 0.33, -2.7)), Vector3(1.0, 0.66, 0.7))
	_ship.add_child(b.instance())
	var light := Props.lamp(Builder.new(1), Vector3.ZERO, 1.0, 2.0)
	light.position = Vector3(0, DECK + 3.0, 0.5)
	_ship.add_child(light)
	add_child(_ship)


func _build_barge() -> void:
	var b := Builder.new(92)
	b.box(Mats.paint(Color("5b2f27")), Builder.at(0, 0.1, 0), Vector3(15, 1.5, 6), Color.WHITE, 0.08)
	b.box(Mats.timber(), Builder.at(0, 0.9, 0), Vector3(15.2, 0.14, 6.2), Color.WHITE, 0.03)
	_barge.position = BARGE
	for i in 5:
		var x := -6.2 + i * 2.5
		var tall := 1.3 if i % 2 == 0 else 1.0
		Props.crate(b, Builder.turned(Vector3(0, random.randf_range(-0.08, 0.08), 0), Vector3(x, 0.97 + tall * 0.5, 1.6)), Vector3(2.1, tall, 1.2))
		_ride(_barge, Vector3(x, 0.97 + tall + 0.95, 0.7), 1.05, "rise")
		var what: String = ["melon", "bottle", "can"][i % 3]
		_ride_bonus(_barge, Vector3(x + 0.95, 0.97 + tall + {"bottle": 0.27, "melon": 0.25, "can": 0.2}[what] * 1.6, 1.7), what)
	b.box(Mats.siding(Color("a9b3b0")), Builder.at(4.8, 2.3, -1.6), Vector3(3.6, 2.8, 2.4), Color.WHITE, 0.03, true)
	b.box(Mats.shingle(), Builder.at(4.8, 3.78, -1.6), Vector3(4.1, 0.16, 2.9), Color.WHITE, 0.03, true)
	b.box(Mats.glowing(Color("ffb765"), 1.3), Builder.at(4.8, 2.6, -0.39), Vector3(1.2, 0.9, 0.04))
	b.lathe(Mats.bark(), Builder.at(-1.0, 0.9, -1.8), PackedVector2Array([Vector2(0.16, 0), Vector2(0.07, 8)]), 10)
	_barge.add_child(b.instance())
	add_child(_barge)


## Lets a spot follow something that floats.
func _ride(thing: Node3D, offset: Vector3, size: float, mode: String) -> void:
	var carry := func() -> Vector3: return thing.transform * offset
	spots.append({"at": carry.call(), "size": size, "mode": mode, "carry": carry})


func _ride_bonus(thing: Node3D, offset: Vector3, what: String) -> void:
	var carry := func() -> Vector3: return thing.transform * offset
	extras.append({"at": carry.call(), "what": what, "scale": 1.6, "carry": carry})


func _build_buoys() -> void:
	var looks := [_buoy(Color("b3402d")), _buoy(Color("2f6b54")), _buoy(Color("d0a02c"))]
	# Evenly spread across the view, as slopes to the left or right of the ship.
	# The far ones leave a space for the barge.
	var places: Array[Vector3] = []
	for i in 7:
		var z := -random.randf_range(13.0, 22.0)
		places.append(Vector3((-0.69 + i * 0.23 + random.randf_range(-0.03, 0.03)) * -z, 0, z))
	for across: float in [-0.74, -0.64, -0.54, -0.44, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7]:
		var z := -random.randf_range(32.0, 58.0)
		places.append(Vector3((across + random.randf_range(-0.015, 0.015)) * -z, 0, z))
	for place in places:
		var z := place.z
		var buoy := MeshInstance3D.new()
		buoy.mesh = looks[_buoys.size() % looks.size()]
		buoy.position = place
		buoy.rotation.y = random.randf() * TAU
		_buoys.append(buoy)
		add_child(buoy)
		var size := clampf(0.62 - z * 0.017, 0.85, 1.6)
		_ride(buoy, Vector3(0, 2.05 + size, 0), size, "flip")


static func _buoy(color: Color) -> ArrayMesh:
	var b := Builder.new(7)
	b.lathe(Mats.paint(color), Transform3D.IDENTITY, PackedVector2Array([Vector2(0, -0.5), Vector2(0.75, -0.4), Vector2(0.95, 0.1), Vector2(0.95, 0.35), Vector2(0.8, 0.5), Vector2(0, 0.55)]), 24)
	b.lathe(Mats.steel(), Transform3D.IDENTITY, PackedVector2Array([Vector2(0.96, 0.12), Vector2(1.03, 0.16), Vector2(1.03, 0.26), Vector2(0.96, 0.3)]), 24)
	for i in 4:
		var angle := TAU * i / 4.0 + 0.4
		var foot := Vector3(cos(angle) * 0.6, 0.5, sin(angle) * 0.6)
		var head := Vector3(cos(angle) * 0.18, 1.95, sin(angle) * 0.18)
		var up := (head - foot).normalized()
		var side := up.cross(Vector3.FORWARD).normalized()
		b.box(Mats.paint(color), Transform3D(Basis(side, up, side.cross(up)), (foot + head) * 0.5), Vector3(0.07, foot.distance_to(head), 0.07), Color.WHITE, 0.01)
	b.lathe(Mats.steel(), Builder.at(0, 1.9, 0), PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.1), Vector2(0, 0.12)]), 16)
	return b.mesh()


func _build_lighthouse() -> void:
	var b := Builder.new(93)
	var at := Vector3(58, 0, -150)
	for i in 9:
		b.lump(Mats.stone(), Builder.turned(Vector3(0, random.randf() * TAU, 0), at + Vector3(random.randf_range(-16, 16), -0.5, random.randf_range(-6, 6))), Vector3(random.randf_range(9, 17), random.randf_range(5, 10), random.randf_range(8, 12)), 0.4)
	b.lathe(Mats.trim(Color("d8d2c2")), Builder.at(at.x, 3, at.z), PackedVector2Array([Vector2(3.2, 0), Vector2(2.2, 19)]), 24)
	b.lathe(Mats.paint(Color("a5402c")), Builder.at(at.x, 11, at.z), PackedVector2Array([Vector2(2.85, 0), Vector2(2.6, 5)]), 24)
	b.lathe(Mats.steel(), Builder.at(at.x, 22, at.z), PackedVector2Array([Vector2(3.0, 0), Vector2(3.0, 0.5), Vector2(1.4, 0.5)]), 24)
	b.lathe(Mats.glowing(Color("ffd890"), 4.0), Builder.at(at.x, 22.5, at.z), PackedVector2Array([Vector2(1.4, 0), Vector2(1.4, 2.6)]), 16)
	b.lathe(Mats.steel(), Builder.at(at.x, 25.1, at.z), PackedVector2Array([Vector2(2.0, 0), Vector2(0, 2.2)]), 16)
	add_child(b.instance())
