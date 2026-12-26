extends Node3D
## What every level provides. Levels override the parts that differ.

const Mats := preload("res://scripts/materials.gd")
const Builder := preload("res://scripts/mesh_builder.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Fantasy := preload("res://scripts/fantasy.gd")
const SKY := preload("res://shaders/sky.gdshader")

## Each spot: "at" (target center when up), "size" (radius) and "mode"
## ("rise" from behind cover, "swing" from a bracket, "flip" up from flat, or
## "drop" down from its top edge, for plates that hang in front of something).
## A spot or bonus item that moves also has "carry", which returns its current "at".
var spots: Array[Dictionary] = []
## Each bonus item: "at" (its middle) and "what" (bottle, can, melon or lantern).
var extras: Array[Dictionary] = []

var tip := ""                 # one line of advice shown during the countdown
var clock := 0.0              # runs machinery and water; stops while paused
var flyer_share := 0.22       # chance that a new target is a flyer
var flyers_from := 12.0       # seconds into the round
var no_shoot_share := 0.14
var no_shoot_from := 22.0
var max_no_shoots := 1        # up at the same time
var quiet_seconds := 0        # how long the round may go without targets in view
var scope_fov := 20.0         # smaller zooms in further
var starts_scoped := false
var mark_targets := false     # point out targets as they appear
var wait_scale := 1.0         # more than 1 means targets come less often
var stay_scale := 1.0         # more than 1 means targets stay longer
var random := RandomNumberGenerator.new()

var _environment := Environment.new()
var _grass: Array[MultiMeshInstance3D] = []
var _fog_density := 0.0
var _drifting: Array[Node3D] = []


func eye(_elapsed: float) -> Vector3:
	return Vector3(0, 3, 8)


## Resting pitch and yaw, in degrees.
func tilt(_elapsed: float) -> Vector2:
	return Vector2(5, 0)


## Sideways lean of the view, in radians.
func roll(_elapsed: float) -> float:
	return 0.0


func usable(_spot: Dictionary, _from: Vector3) -> bool:
	return true


## Targets that cross the view, launched together. See setup_flyer in target.gd.
func flyers(_pace: float, _from: Vector3) -> Array[Dictionary]:
	return []


## Called every frame before the camera and the targets move.
func advance(delta: float) -> void:
	clock += delta
	for thing in _drifting:
		var rest: float = thing.get_meta("rest")
		thing.position.y = rest + sin(clock * 0.35 + rest) * 0.8
	animate()
	for list: Array[Dictionary] in [spots, extras]:
		for item in list:
			if item.has("carry"):
				item["at"] = item["carry"].call()


## Moves this level's machinery to match the clock.
func animate() -> void:
	pass


## Called every frame with the line the shooter is aiming along.
func follow_aim(_origin: Vector3, _direction: Vector3) -> void:
	pass


func set_quality(high: bool) -> void:
	_environment.ssao_enabled = high
	_environment.volumetric_fog_enabled = high and _fog_density > 0.0
	for patch in _grass:
		patch.multimesh.visible_instance_count = -1 if high else patch.multimesh.instance_count / 3


func add_sky(look: Dictionary) -> void:
	var material := ShaderMaterial.new()
	material.shader = SKY
	material.set_shader_parameter("noise_tex", Mats.noise())
	for key: String in ["top", "horizon", "cloud_light", "cloud_dark", "cover"]:
		material.set_shader_parameter(key, look[key])
	material.set_shader_parameter("stars", look.get("stars", 0.0))
	var sky := Sky.new()
	sky.sky_material = material
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = look["ambient"]
	_environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_environment.tonemap_exposure = look["exposure"]
	_environment.ssao_radius = 1.2
	_environment.ssao_intensity = 2.5
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.35
	_environment.glow_bloom = 0.04
	_environment.fog_enabled = true
	_environment.fog_light_color = look["fog_color"]
	_environment.fog_density = look["fog"]
	_environment.fog_sky_affect = 0.0
	_environment.fog_sun_scatter = 0.15
	_fog_density = look.get("mist", 0.0)
	_environment.volumetric_fog_density = _fog_density
	_environment.volumetric_fog_albedo = look["fog_color"]
	_environment.volumetric_fog_length = 60.0
	_environment.adjustment_enabled = true
	# AgX tonemapping alone looks flat, so put contrast and color back.
	_environment.adjustment_contrast = look.get("contrast", 1.3)
	_environment.adjustment_saturation = look.get("saturation", 1.4)
	var holder := WorldEnvironment.new()
	holder.environment = _environment
	add_child(holder)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = look["sun"]
	sun.light_color = look["sun_color"]
	sun.light_energy = look["sun_energy"]
	sun.light_angular_distance = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.directional_shadow_max_distance = look.get("shadow_reach", 60.0)
	add_child(sun)


func add_grass(places: Array[Vector3], size := 1.0) -> void:
	var patch := Nature.grass(places, random, size)
	_grass.append(patch)
	add_child(patch)


func add_pines(places: Array[Vector3]) -> void:
	for group in Nature.pines(places, random):
		add_child(group)


## Something big to look at, made once and set down anywhere.
func add_model(mesh: Mesh, at: Vector3, size := 1.0, turn := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


## An island in the sky that rises and sinks slowly.
func add_island(random_seed: int, at: Vector3, radius: float, with_tower: bool, leaf: Color) -> void:
	var node := add_model(Fantasy.island(random_seed, radius, with_tower, leaf), at)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("rest", at.y)
	_drifting.append(node)


## Fireflies or pollen, drifting inside a box.
func add_motes(middle: Vector3, size: Vector3, count: int, color: Color) -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * 0.13
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var round_dot := GradientTexture2D.new()
	round_dot.gradient = fade
	round_dot.fill = GradientTexture2D.FILL_RADIAL
	round_dot.fill_from = Vector2(0.5, 0.5)
	round_dot.fill_to = Vector2(0.5, 0.0)
	var glow := StandardMaterial3D.new()
	glow.albedo_texture = round_dot
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	dot.material = glow
	var motes := CPUParticles3D.new()
	motes.mesh = dot
	motes.amount = count
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.position = middle
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = size * 0.5
	motes.spread = 180.0
	motes.gravity = Vector3(0, 0.03, 0)
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.45
	var pulse := Curve.new()
	for point: Vector2 in [Vector2(0, 0), Vector2(0.25, 1), Vector2(0.5, 0.35), Vector2(0.75, 1), Vector2(1, 0)]:
		pulse.add_point(point)
	motes.scale_amount_curve = pulse
	add_child(motes)


## Rough hills on the horizon, tinted by fog.
func add_mountains(distance: float, height: float, base: float, color: Color) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 0.006
	noise.fractal_octaves = 6
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var shape := func(x: float, z: float) -> float:
		var back := clampf((-z - distance) / 110.0, 0.0, 1.0)
		return base + sin(back * PI) * height * (0.45 + 0.75 * noise.get_noise_2d(x, z))
	var hills := Nature.terrain(shape, Rect2(-420, -distance - 110, 840, 110), Vector2i(150, 22), func(_x: float, _z: float) -> float: return 0.0,
		{"grass_a": color.darkened(0.2), "grass_b": color, "earth": color.lightened(0.1)})
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)
