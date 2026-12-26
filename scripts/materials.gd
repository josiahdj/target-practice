extends RefCounted
## Shared materials. Each is made once, the first time something asks for it.

const SURFACE := preload("res://shaders/surface.gdshader")
const FOLIAGE := preload("res://shaders/foliage.gdshader")

static var _made := {}


static func noise() -> Texture2D:
	if not _made.has("noise"):
		var source := FastNoiseLite.new()
		source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		source.frequency = 0.012
		source.fractal_octaves = 5
		var image := source.get_seamless_image(512, 512)
		image.generate_mipmaps()
		_made["noise"] = ImageTexture.create_from_image(image)
	return _made["noise"]


static func surface(color_a: Color, color_b: Color, options := {}) -> ShaderMaterial:
	var key := "%s%s%s" % [color_a, color_b, options]
	if not _made.has(key):
		var material := ShaderMaterial.new()
		material.shader = SURFACE
		material.set_shader_parameter("noise_tex", noise())
		material.set_shader_parameter("color_a", color_a)
		material.set_shader_parameter("color_b", color_b)
		for option: String in options:
			material.set_shader_parameter(option, options[option])
		_made[key] = material
	return _made[key]


static func timber() -> ShaderMaterial:
	return surface(Color("35302b"), Color("857b6e"), {"scale": Vector2(0.3, 3.2), "bump": 0.012, "rough": 0.92})


static func planed() -> ShaderMaterial:
	return surface(Color("57432f"), Color("977a59"), {"scale": Vector2(0.35, 4.0), "bump": 0.005, "rough": 0.75})


static func plywood() -> ShaderMaterial:
	return surface(Color("9a7a4e"), Color("c7a877"), {"scale": Vector2(0.25, 1.7), "bump": 0.002, "rough": 0.8})


static func concrete() -> ShaderMaterial:
	return surface(Color("6d6b66"), Color("98958d"), {"scale": Vector2(0.22, 0.22), "bump": 0.012, "rough": 0.9})


static func bark() -> ShaderMaterial:
	return surface(Color("2a211b"), Color("5d4a3c"), {"scale": Vector2(0.5, 2.0), "bump": 0.03, "rough": 0.95})


static func steel() -> ShaderMaterial:
	return surface(Color("2c2f33"), Color("565b61"), {"scale": Vector2(1.5, 1.5), "bump": 0.002, "rough": 0.5, "metal": 0.8})


static func stone() -> ShaderMaterial:
	return surface(Color("4a4a48"), Color("8b8780"), {"scale": Vector2(0.5, 0.5), "bump": 0.05, "rough": 0.92})


static func canvas() -> ShaderMaterial:
	return surface(Color("6d6146"), Color("93845f"), {"scale": Vector2(1.2, 1.2), "bump": 0.01, "rough": 0.95})


static func shingle() -> ShaderMaterial:
	return surface(Color("2f3238"), Color("565a60"), {"scale": Vector2(1.0, 1.0), "bump": 0.006, "rough": 0.8, "course": 0.24, "course_width": 0.2})


static func brick() -> ShaderMaterial:
	return surface(Color("5c2f25"), Color("8d5140"), {"scale": Vector2(1.0, 1.0), "bump": 0.01, "rough": 0.92, "course": 0.09, "course_width": 0.22})


## Rows of cut stone, for towers and castle walls.
static func masonry() -> ShaderMaterial:
	return surface(Color("4d5560"), Color("98a0a4"), {"scale": Vector2(0.6, 0.6), "bump": 0.02, "rough": 0.92, "course": 0.42, "course_width": 0.8})


## Cut stone with a wash of paint.
static func painted_stone(color: Color) -> ShaderMaterial:
	return surface(color.darkened(0.4), color, {"scale": Vector2(0.6, 0.6), "bump": 0.02, "rough": 0.92, "course": 0.42, "course_width": 0.8})


## Old copper that has turned green.
static func copper() -> ShaderMaterial:
	return surface(Color("2e6a68"), Color("4c8d86"), {"scale": Vector2(0.35, 0.35), "bump": 0.003, "rough": 0.38, "metal": 0.55})


## Large paving slabs, cool gray so that floors do not look like sand.
static func paving() -> ShaderMaterial:
	return surface(Color("3f4a5c"), Color("73819a"), {"scale": Vector2(0.5, 0.5), "bump": 0.012, "rough": 0.85, "course": 1.0, "course_width": 1.5})


## Rounded roof tiles in any color.
static func tiles(color: Color) -> ShaderMaterial:
	return surface(color.darkened(0.45), color, {"scale": Vector2(1.0, 1.0), "bump": 0.008, "rough": 0.7, "course": 0.26, "course_width": 0.24})


static func moss() -> ShaderMaterial:
	return surface(Color("24461c"), Color("6c9433"), {"scale": Vector2(0.6, 0.6), "bump": 0.03, "rough": 0.95})


static func plaster(color: Color) -> ShaderMaterial:
	return surface(color.darkened(0.18), color, {"scale": Vector2(0.5, 0.5), "bump": 0.006, "rough": 0.92})


static func siding(color: Color) -> ShaderMaterial:
	return surface(color.darkened(0.25), color, {"scale": Vector2(0.3, 2.0), "bump": 0.004, "rough": 0.8, "course": 0.19, "wear": 0.35, "wear_color": Color("6e6458")})


## Enamel paint on steel. The faint glow keeps targets readable in shadow.
static func paint(color: Color) -> ShaderMaterial:
	return surface(color.darkened(0.08), color, {"scale": Vector2(0.8, 0.8), "bump": 0.002, "rough": 0.42, "metal": 0.05, "wear": 0.3, "wear_color": Color("44474b"), "glow": 0.1})


static func trim(color: Color) -> ShaderMaterial:
	return surface(color.darkened(0.15), color, {"scale": Vector2(0.4, 3.0), "bump": 0.003, "rough": 0.7})


static func glowing(color: Color, energy: float) -> StandardMaterial3D:
	var key := "glow%s%s" % [color, energy]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = energy
		material.roughness = 0.2
		_made[key] = material
	return _made[key]


static func glass(color: Color) -> StandardMaterial3D:
	var key := "glass%s" % color
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(color, 0.72)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.06
		material.metallic_specular = 0.9
		material.rim_enabled = true
		material.rim = 0.6
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.15
		_made[key] = material
	return _made[key]


static func needles() -> ShaderMaterial:
	if not _made.has("needles"):
		var material := ShaderMaterial.new()
		material.shader = FOLIAGE
		material.set_shader_parameter("card", _branch_picture())
		material.set_shader_parameter("sway", 0.12)
		_made["needles"] = material
	return _made["needles"]


## Broad leaves, for big old trees and ivy. Color them with a tint.
static func leaves() -> ShaderMaterial:
	if not _made.has("leaves"):
		var material := ShaderMaterial.new()
		material.shader = FOLIAGE
		material.set_shader_parameter("card", _leaf_picture())
		material.set_shader_parameter("sway", 0.02)
		_made["leaves"] = material
	return _made["leaves"]


static func grass() -> ShaderMaterial:
	if not _made.has("grass"):
		var material := ShaderMaterial.new()
		material.shader = FOLIAGE
		material.set_shader_parameter("sway", 0.06)
		material.set_shader_parameter("sway_height", 0.5)
		material.set_shader_parameter("through", Color("4a5220"))
		_made["grass"] = material
	return _made["grass"]


## Paints one pine branch, needle by needle, onto a transparent picture.
static func _branch_picture() -> Texture2D:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var image := Image.create(256, 160, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.13, 0.19, 0.10, 0.0))
	_needle_row(image, random, Vector2(0, 80), Vector2(250, 80), 26.0)
	for i in 9:
		var x := 14.0 + i * 24.0
		var reach := lerpf(82.0, 26.0, i / 8.0)
		for side: float in [-1.0, 1.0]:
			var end := Vector2(x + reach * 0.75, 80 + side * reach * 0.82)
			_needle_row(image, random, Vector2(x, 80), end, 15.0)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Paints a loose bunch of pointed leaves, pale so that a tint can color them.
static func _leaf_picture() -> Texture2D:
	var random := RandomNumberGenerator.new()
	random.seed = 12
	var image := Image.create(192, 192, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.6, 0.6, 0.6, 0.0))
	for i in 70:
		var out := Vector2.from_angle(random.randf() * TAU)
		var root := Vector2(96, 96) + out * sqrt(random.randf()) * 66.0
		var along := out.rotated(random.randf_range(-0.9, 0.9))
		var length := random.randf_range(20.0, 30.0)
		var shade := random.randf_range(0.55, 1.0)
		for step in int(length):
			var t := step / length
			var wide := sin(PI * pow(t, 0.75)) * length * 0.24
			for across in range(-ceili(wide), ceili(wide) + 1):
				var pixel := Vector2i(root + along * step + along.orthogonal() * across)
				if absf(across) <= wide and Rect2i(0, 0, 192, 192).has_point(pixel):
					var vein := 0.8 if across == 0 else 1.0
					image.set_pixelv(pixel, Color(shade, shade, shade) * vein + Color(0, 0, 0, 1))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _needle_row(image: Image, random: RandomNumberGenerator, from: Vector2, to: Vector2, length: float) -> void:
	var along := (to - from).normalized()
	var steps := int(from.distance_to(to) / 2.6)
	for i in steps:
		var at := from.lerp(to, float(i) / steps)
		var size := length * lerpf(1.0, 0.45, float(i) / steps) * random.randf_range(0.7, 1.1)
		var green := Color(0.16, 0.25, 0.12).lerp(Color(0.34, 0.43, 0.20), random.randf())
		for side: float in [-1.0, 1.0]:
			_stroke(image, at, at + along.rotated(side * random.randf_range(0.6, 1.0)) * size, green)
	_stroke(image, from, to, Color(0.27, 0.19, 0.12))


static func _stroke(image: Image, from: Vector2, to: Vector2, color: Color) -> void:
	var steps := maxi(1, int(from.distance_to(to)))
	for i in steps + 1:
		var at := Vector2i(from.lerp(to, float(i) / steps))
		for down in 2:
			var pixel := at + Vector2i(0, down)
			if pixel.x >= 0 and pixel.y >= 0 and pixel.x < image.get_width() and pixel.y < image.get_height():
				image.set_pixelv(pixel, color)
