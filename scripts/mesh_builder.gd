extends RefCounted
## Collects many shapes into one mesh with a surface per material.
## UVs are in meters and run along the longest side, so wood grain does too.

var random := RandomNumberGenerator.new()
var _tools := {}


func _init(random_seed := 1) -> void:
	random.seed = random_seed


## A box with rounded-off edges. Set upright for walls and roofs, so that
## boards and shingles stay level.
func box(material: Material, at: Transform3D, size: Vector3, tint := Color.WHITE, bevel := 0.015, upright := false) -> void:
	var half := size * 0.5
	var cut := minf(bevel, half[half.min_axis_index()] * 0.6)
	var inner := half - Vector3.ONE * cut
	var long := size.max_axis_index()
	var shift := Vector2(random.randf(), random.randf()) * 7.0
	var uv := func(p: Vector3) -> Vector2:
		if upright:
			return Vector2(p.x + p.z, p.y)
		return Vector2(p[long], p[(long + 1) % 3] + p[(long + 2) % 3]) + shift

	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var face: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				face.append(_point(axis, side * half[axis], u, corner.x * inner[u], v, corner.y * inner[v]))
			var out := _point(axis, side, u, 0, v, 0)
			var uvs := face.map(uv)
			if axis == long and not upright:
				# The end of the box: run the grain sideways across it.
				uvs = face.map(func(p: Vector3) -> Vector2: return Vector2(p[(long + 2) % 3], p[(long + 1) % 3]) + shift)
			emit(material, at, face, [out, out, out, out], uvs, tint)
		for su: float in [-1.0, 1.0]:
			for sv: float in [-1.0, 1.0]:
				var edge: Array[Vector3] = [
					_point(axis, -inner[axis], u, su * half[u], v, sv * inner[v]),
					_point(axis, inner[axis], u, su * half[u], v, sv * inner[v]),
					_point(axis, inner[axis], u, su * inner[u], v, sv * half[v]),
					_point(axis, -inner[axis], u, su * inner[u], v, sv * half[v]),
				]
				var out_u := _point(axis, 0, u, su, v, 0)
				var out_v := _point(axis, 0, u, 0, v, sv)
				emit(material, at, edge, [out_u, out_u, out_v, out_v], edge.map(uv), tint)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var corner: Array[Vector3] = [Vector3(x * half.x, y * inner.y, z * inner.z), Vector3(x * inner.x, y * half.y, z * inner.z), Vector3(x * inner.x, y * inner.y, z * half.z)]
				emit(material, at, corner, [Vector3(x, 0, 0), Vector3(0, y, 0), Vector3(0, 0, z)], corner.map(uv), tint)


func _point(a: int, a_value: float, b: int, b_value: float, c: int, c_value: float) -> Vector3:
	var p := Vector3.ZERO
	p[a] = a_value
	p[b] = b_value
	p[c] = c_value
	return p


## Spins a profile of (radius, height) points around the Y axis.
func lathe(material: Material, at: Transform3D, profile: PackedVector2Array, sides := 20, tint := Color.WHITE) -> void:
	var normals: Array[Vector2] = []
	for i in profile.size() - 1:
		var step := profile[i + 1] - profile[i]
		normals.append(Vector2(step.y, -step.x).normalized())
	var along := random.randf() * 5.0
	for i in profile.size() - 1:
		var low := profile[i]
		var high := profile[i + 1]
		var low_normal := normals[i]
		var high_normal := normals[i]
		if i > 0 and normals[i - 1].dot(normals[i]) > 0.6:
			low_normal = (normals[i - 1] + normals[i]).normalized()
		if i < normals.size() - 1 and normals[i + 1].dot(normals[i]) > 0.6:
			high_normal = (normals[i + 1] + normals[i]).normalized()
		var length := low.distance_to(high)
		var width := maxf(low.x, high.x)
		for s in sides:
			var a := TAU * s / sides
			var b := TAU * (s + 1) / sides
			emit(material, at,
				[_spin(low, a), _spin(low, b), _spin(high, b), _spin(high, a)],
				[_spin(low_normal, a), _spin(low_normal, b), _spin(high_normal, b), _spin(high_normal, a)],
				[Vector2(along, a * width), Vector2(along, b * width), Vector2(along + length, b * width), Vector2(along + length, a * width)],
				tint)
		along += length


func _spin(p: Vector2, angle: float) -> Vector3:
	return Vector3(cos(angle) * p.x, p.y, sin(angle) * p.x)


## A round shape that follows a bent path, with its own radius at each point.
## Rows of stone or shingles run around it. "gnarl" makes it uneven, like a trunk.
func tube(material: Material, at: Transform3D, path: Array[Vector3], radii: Array[float], sides := 12, tint := Color.WHITE, gnarl := 0.0) -> void:
	var rings: Array[PackedVector3Array] = []
	var outs: Array[PackedVector3Array] = []
	var along: Array[float] = [0.0]
	var side := Vector3.ZERO
	var twist := random.randf() * TAU
	var widest: float = radii.max()
	for i in path.size():
		var before := path[maxi(i - 1, 0)]
		var after := path[mini(i + 1, path.size() - 1)]
		var forward := (after - before).normalized()
		if i == 0:
			side = forward.cross(Vector3.FORWARD if absf(forward.z) < 0.9 else Vector3.RIGHT)
		else:
			along.append(along[i - 1] + path[i].distance_to(path[i - 1]))
		side = (side - forward * side.dot(forward)).normalized()
		var other := forward.cross(side)
		# Lean the normals where the shape narrows or widens.
		var slope := (radii[mini(i + 1, radii.size() - 1)] - radii[maxi(i - 1, 0)]) / maxf(before.distance_to(after), 0.001)
		var ring := PackedVector3Array()
		var out := PackedVector3Array()
		for s in sides:
			var angle := TAU * s / sides
			var away := side * cos(angle) + other * sin(angle)
			var uneven := 1.0 + gnarl * (sin(angle * 3.0 + twist + i * 0.5) * 0.6 + sin(angle * 5.0 - twist * 2.0 + i * 0.9) * 0.4)
			ring.append(path[i] + away * radii[i] * uneven)
			out.append((away - forward * slope).normalized())
		rings.append(ring)
		outs.append(out)
	# Materials without rows have grain, which should run along the tube instead.
	var rows: bool = material is ShaderMaterial and material.get_shader_parameter("course") != null
	for i in path.size() - 1:
		for s in sides:
			var t := (s + 1) % sides
			var u := TAU * widest * s / sides
			var v := TAU * widest * (s + 1) / sides
			var uvs := [Vector2(u, along[i]), Vector2(v, along[i]), Vector2(v, along[i + 1]), Vector2(u, along[i + 1])]
			if not rows:
				uvs = uvs.map(func(p: Vector2) -> Vector2: return Vector2(p.y + twist, p.x))
			emit(material, at, [rings[i][s], rings[i][t], rings[i + 1][t], rings[i + 1][s]],
				[outs[i][s], outs[i][t], outs[i + 1][t], outs[i + 1][s]], uvs, tint)


## A lumpy rounded shape, for rocks and sandbags.
func lump(material: Material, at: Transform3D, size: Vector3, roughness := 0.25, tint := Color.WHITE) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 0.9
	var place := func(row: int, column: int) -> Vector3:
		var up := PI * row / 10.0
		var around := TAU * (column % 16) / 16.0
		var out := Vector3(sin(up) * cos(around), cos(up), sin(up) * sin(around))
		return out * (1.0 + noise.get_noise_3dv(out) * roughness * 2.0) * size * 0.5
	for row in 10:
		for column in 16:
			var face: Array[Vector3] = [place.call(row, column), place.call(row, column + 1), place.call(row + 1, column + 1), place.call(row + 1, column)]
			var normals := face.map(func(p: Vector3) -> Vector3: return (p / size / size).normalized())
			var flat := (face[2] - face[0]).cross(face[3] - face[1]).normalized()
			if flat.dot(normals[0]) < 0:
				flat = -flat
			normals = normals.map(func(n: Vector3) -> Vector3: return n.lerp(flat, minf(roughness * 1.6, 0.6)).normalized())
			emit(material, at, face, normals, face.map(func(p: Vector3) -> Vector2: return Vector2(p.x + p.y * 0.6, p.z + p.y * 0.8)), tint)


## Adds a convex shape as a fan. Triangles are flipped if needed to face the normals.
func emit(material: Material, at: Transform3D, points: Array, normals: Array, uvs: Array, tint := Color.WHITE) -> void:
	if not _tools.has(material):
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material] = made
	var tool: SurfaceTool = _tools[material]
	var placed := points.map(func(p: Vector3) -> Vector3: return at * p)
	var turned := normals.map(func(n: Vector3) -> Vector3: return (at.basis * n).normalized())
	for i in range(1, points.size() - 1):
		var order := [0, i, i + 1]
		var cross: Vector3 = (placed[i] - placed[0]).cross(placed[i + 1] - placed[0])
		if cross.length_squared() < 1e-14:
			continue
		if cross.dot(turned[i]) > 0.0:
			order = [0, i + 1, i]
		for k: int in order:
			tool.set_color(tint)
			tool.set_normal(turned[k])
			tool.set_uv(uvs[k])
			tool.add_vertex(placed[k])


func mesh() -> ArrayMesh:
	var result := ArrayMesh.new()
	for material: Material in _tools:
		var tool: SurfaceTool = _tools[material]
		tool.generate_tangents()
		tool.commit(result)
		result.surface_set_material(result.get_surface_count() - 1, material)
	return result


func instance() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	return node


static func at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func turned(angles: Vector3, origin: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(angles), origin)
