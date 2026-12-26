extends RefCounted
## Terrain, pines and grass.

const Mats := preload("res://scripts/materials.gd")
const Builder := preload("res://scripts/mesh_builder.gd")
const GROUND := preload("res://shaders/ground.gdshader")

static var _pines: Array[ArrayMesh] = []
static var _tuft: ArrayMesh


static func terrain(height: Callable, area: Rect2, cells: Vector2i, bare: Callable, colors := {}) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in cells.y + 1:
		for column in cells.x + 1:
			var x := area.position.x + area.size.x * column / cells.x
			var z := area.position.y + area.size.y * row / cells.y
			tool.set_color(Color(bare.call(x, z), 0, 0))
			tool.add_vertex(Vector3(x, height.call(x, z), z))
	for row in cells.y:
		for column in cells.x:
			var i := row * (cells.x + 1) + column
			for k: int in [i, i + 1, i + cells.x + 1, i + 1, i + cells.x + 2, i + cells.x + 1]:
				tool.add_index(k)
	tool.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = GROUND
	material.set_shader_parameter("noise_tex", Mats.noise())
	for key: String in colors:
		material.set_shader_parameter(key, colors[key])
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	return node


## Three kinds of pine, shared between however many trees are asked for.
static func pines(places: Array[Vector3], random: RandomNumberGenerator) -> Array[MultiMeshInstance3D]:
	if _pines.is_empty():
		for i in 3:
			_pines.append(_pine(i + 1))
	var result: Array[MultiMeshInstance3D] = []
	for kind in 3:
		var spots: Array[Transform3D] = []
		for i in range(kind, places.size(), 3):
			var size := random.randf_range(0.75, 1.35)
			var basis := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * random.randf_range(0.9, 1.25), size))
			spots.append(Transform3D(basis, places[i]))
		if not spots.is_empty():
			result.append(_scatter(_pines[kind], spots))
	return result


static func grass(places: Array[Vector3], random: RandomNumberGenerator, size := 1.0) -> MultiMeshInstance3D:
	if _tuft == null:
		_tuft = _make_tuft()
	var spots: Array[Transform3D] = []
	for place in places:
		var grown := size * random.randf_range(0.6, 1.3)
		spots.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * grown), place))
	var node := _scatter(_tuft, spots)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _scatter(mesh: Mesh, spots: Array[Transform3D]) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	return node


static func _pine(random_seed: int) -> ArrayMesh:
	var builder := Builder.new(random_seed)
	var random := builder.random
	var height := 9.0
	builder.lathe(Mats.bark(), Transform3D.IDENTITY, PackedVector2Array([Vector2(0.26, -0.6), Vector2(0.19, 0.6), Vector2(0.11, 5.0), Vector2(0.015, height)]), 8)
	var y := random.randf_range(0.9, 1.6)
	while y < height - 0.15:
		var reach := pow(1.0 - y / height, 0.85) * 2.5 + 0.2
		var count := 5 + int(reach * 1.6)
		var turn := random.randf() * TAU
		for i in count:
			if random.randf() < 0.08:
				continue
			_branch(builder, turn + TAU * i / count + random.randf_range(-0.25, 0.25), y + random.randf_range(-0.12, 0.12), reach * random.randf_range(0.7, 1.12), height)
		y += lerpf(0.42, 0.2, y / height)
	return builder.mesh()


static func _branch(builder: Builder, angle: float, y: float, reach: float, height: float) -> void:
	var out := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-out.z, 0, out.x)
	var lift := lerpf(-0.05, 0.45, y / height)
	var points: Array[Vector3] = []
	for step in 3:
		var t := step / 2.0
		points.append(Vector3(0, y, 0) + out * reach * t + Vector3.UP * reach * (lift * t - 0.42 * t * t))
	var shade := lerpf(0.62, 1.1, y / height) * builder.random.randf_range(0.85, 1.15)
	for roll: float in [-0.35, 0.5]:
		var wide := (side * cos(roll) + Vector3.UP * sin(roll)) * reach * 0.36
		for step in 2:
			var inner := shade * (0.55 if step == 0 else 1.0)
			var a := points[step]
			var b := points[step + 1]
			var up_a := (out * 0.35 * step + Vector3.UP * 0.8).normalized()
			var up_b := (out * 0.35 * (step + 1) + Vector3.UP * 0.8).normalized()
			builder.emit(Mats.needles(), Transform3D.IDENTITY, [a - wide, a + wide, b + wide, b - wide],
				[up_a, up_a, up_b, up_b],
				[Vector2(step * 0.5, 0), Vector2(step * 0.5, 1), Vector2(step * 0.5 + 0.5, 1), Vector2(step * 0.5 + 0.5, 0)],
				Color(inner, inner, inner))


static func _make_tuft() -> ArrayMesh:
	var builder := Builder.new(5)
	var random := builder.random
	for i in 9:
		var angle := random.randf() * TAU
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-out.z, 0, out.x) * random.randf_range(0.010, 0.018)
		var root := out * random.randf_range(0.0, 0.14)
		var tall := random.randf_range(0.22, 0.5)
		var middle := root + out * tall * 0.18 + Vector3.UP * tall * 0.6
		var tip := root + out * tall * 0.55 + Vector3.UP * tall
		var color := Color("3d6b20").lerp(Color("8f9c36"), random.randf())
		builder.emit(Mats.grass(), Transform3D.IDENTITY, [root - side, root + side, middle + side * 0.8, middle - side * 0.8],
			[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2.ZERO, Vector2.ONE, Vector2.ONE], color.darkened(0.35))
		builder.emit(Mats.grass(), Transform3D.IDENTITY, [middle - side * 0.8, middle + side * 0.8, tip],
			[Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2.ZERO, Vector2.ONE], color)
	return builder.mesh()
