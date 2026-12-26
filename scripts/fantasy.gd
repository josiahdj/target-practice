extends RefCounted
## Storybook scenery: bent roofs, castles, ancient trees, giant mushrooms and
## floating islands. Roof colors stay clear of target red, gold and no-shoot blue.

const Mats := preload("res://scripts/materials.gd")
const Builder := preload("res://scripts/mesh_builder.gd")

const VIOLET := Color("6d4a94")
const TEAL := Color("2a8078")
const PLUM := Color("5f3d6e")
const MOSS := Color("5d7f3a")


## Points along a smooth curve through a start, a pull point and an end.
static func bend(from: Vector3, pull: Vector3, to: Vector3, steps := 8) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i in steps + 1:
		var t := float(i) / steps
		path.append(from.lerp(pull, t).lerp(pull.lerp(to, t), t))
	return path


## A pointed roof that flares at the bottom and droops at the tip.
static func hat(b: Builder, at: Vector3, radius: float, height: float, color: Color) -> void:
	var droop := Vector3(b.random.randf_range(-0.7, 0.7), 0, b.random.randf_range(-0.3, 0.3)) * radius
	var path := bend(at, at + Vector3(0, height * 0.6, 0), at + Vector3(0, height, 0) + droop, 9)
	var radii: Array[float] = []
	for i in path.size():
		radii.append(radius * (pow(1.0 - i / 9.0, 1.45) * 0.98 + 0.02))
	b.tube(Mats.tiles(color), Transform3D.IDENTITY, path, radii, 20)
	b.lathe(Mats.timber(), Builder.at(at.x, at.y, at.z), PackedVector2Array([Vector2(0, -0.04), Vector2(radius, -0.04), Vector2(radius, 0.02)]), 20, Color(0.6, 0.6, 0.6))
	var tip := path[-1]
	b.lathe(Mats.glowing(Color("ffe2a0"), 1.2), Builder.at(tip.x, tip.y, tip.z), PackedVector2Array([Vector2(0, -0.1), Vector2(0.1, 0.02), Vector2(0, 0.3)]), 8)


## A window or doorway with a pointed top, facing +Z, in a rounded frame.
static func arch(b: Builder, at: Transform3D, wide: float, high: float, inside: Material, frame: Material, thick := 0.07) -> void:
	var half := wide * 0.5
	var spring := high - wide * 0.8
	var outline: Array[Vector3] = [Vector3(half, 0, 0)]
	outline.append_array(bend(Vector3(half, spring, 0), Vector3(half * 0.95, high * 0.92, 0), Vector3(0, high, 0), 5))
	var left := bend(Vector3(0, high, 0), Vector3(-half * 0.95, high * 0.92, 0), Vector3(-half, spring, 0), 5)
	outline.append_array(left.slice(1))
	outline.append(Vector3(-half, 0, 0))
	var normals := outline.map(func(_p: Vector3) -> Vector3: return Vector3.BACK)
	b.emit(inside, at, outline, normals, outline.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))
	var radii: Array[float] = []
	radii.resize(outline.size())
	radii.fill(thick)
	b.tube(frame, at, outline, radii, 8)
	b.tube(frame, at, [Vector3(-half - thick * 2.0, 0, 0.02), Vector3(half + thick * 2.0, 0, 0.02)], [thick * 1.3, thick * 1.3], 8)


## Rounds off the top of a square hole in a wall and frames it. "at" is the
## middle of the hole's bottom edge.
static func rounded_hole(b: Builder, at: Vector3, wide: float, high: float, wall: Material, sill: bool) -> void:
	var half := wide * 0.5
	var rise := 0.45
	var frame: Array[Vector3] = [at + Vector3(half, 0, 0)]
	for i in 11:
		var angle := PI * i / 10.0
		frame.append(at + Vector3(cos(angle) * half, high - rise + sin(angle) * rise, 0))
	frame.append(at + Vector3(-half, 0, 0))
	for side: float in [-1.0, 1.0]:
		var fill: Array[Vector3] = [at + Vector3(side * half, high, 0)]
		fill.append_array(frame.slice(1, 7) if side > 0.0 else frame.slice(6, 12))
		b.emit(wall, Transform3D.IDENTITY, fill, fill.map(func(_p: Vector3) -> Vector3: return Vector3.BACK), fill.map(func(p: Vector3) -> Vector2: return Vector2(p.x + p.z, p.y)))
	var radii: Array[float] = []
	radii.resize(frame.size())
	radii.fill(0.09)
	b.tube(Mats.stone(), Transform3D.IDENTITY, frame, radii, 8, Color(1.15, 1.15, 1.1))
	if sill:
		b.box(Mats.stone(), Builder.at(at.x, at.y, at.z + 0.05), Vector3(wide + 0.4, 0.16, 0.3), Color(1.15, 1.15, 1.1), 0.06)


## A fat pot of glowing brew, about as high as it is wide.
static func cauldron(b: Builder, at: Vector3, radius: float) -> void:
	b.lathe(Mats.steel(), Transform3D(Basis.from_scale(Vector3.ONE * radius), at), PackedVector2Array([Vector2(0, 0.12), Vector2(0.6, 0.2), Vector2(0.95, 0.6), Vector2(1.0, 1.0), Vector2(0.82, 1.5), Vector2(0.95, 1.62), Vector2(0.95, 1.7), Vector2(0.78, 1.7), Vector2(0.76, 1.5)]), 24)
	b.lathe(Mats.glowing(Color("7be08a"), 1.4), Builder.at(at.x, at.y + radius * 1.52, at.z), PackedVector2Array([Vector2(radius * 0.8, 0), Vector2(0, 0.03)]), 24)
	for i in 3:
		var angle := TAU * i / 3.0 + 0.5
		var out := Vector3(cos(angle), 0, sin(angle)) * radius
		b.tube(Mats.steel(), Transform3D.IDENTITY, [at + out * 0.6 + Vector3(0, radius * 0.35, 0), at + out * 0.95], [radius * 0.12, radius * 0.08], 7)


static func lit() -> Material:
	return Mats.glowing(Color("ffbd6b"), 1.5)


static func dark() -> Material:
	return Mats.glowing(Color("171c26"), 0.1)


## A round stone tower with a bent roof. Windows face the shooter.
static func tower(b: Builder, at: Vector3, radius: float, height: float, color: Color, windows := 2) -> void:
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	for step: Vector2 in [Vector2(0, 1.22), Vector2(0.08, 1.08), Vector2(0.4, 0.98), Vector2(0.8, 0.94), Vector2(0.84, 1.0), Vector2(0.88, 1.2), Vector2(1.0, 1.2)]:
		path.append(at + Vector3(0, step.x * height, 0))
		radii.append(step.y * radius)
	b.tube(Mats.masonry(), Transform3D.IDENTITY, path, radii, 20)
	# Stone brackets under the wider top floor.
	for i in 12:
		var angle := TAU * i / 12.0
		var out := Vector3(cos(angle), 0, sin(angle)) * radius
		b.tube(Mats.stone(), Transform3D.IDENTITY, [at + out * 0.94 + Vector3(0, height * 0.79, 0), at + out * 1.2 + Vector3(0, height * 0.885, 0)], [radius * 0.05, radius * 0.1], 6)
	hat(b, at + Vector3(0, height * 1.0, 0), radius * 1.5, radius * 3.6, color)
	var wide := radius * 0.42
	for i in windows:
		var turn := b.random.randf_range(-0.35, 0.35)
		var up := lerpf(0.25, 0.66, (i + 0.5) / windows)
		var place := Transform3D(Basis(Vector3.UP, turn), at + Vector3(sin(turn), 0, cos(turn)) * radius * 1.02 + Vector3(0, up * height, 0))
		arch(b, place, wide, wide * 2.0, lit() if b.random.randf() < 0.7 else dark(), Mats.stone(), wide * 0.13)
	arch(b, Builder.at(at.x, at.y + height * 0.9, at.z + radius * 1.21), wide * 0.8, height * 0.08 + wide * 0.4, lit(), Mats.stone(), wide * 0.12)


## A castle for the horizon, about 50 m wide and 50 m tall, with its base at y = 0.
static func castle(random_seed: int) -> ArrayMesh:
	var b := Builder.new(random_seed)
	var towers := [
		[Vector3(0, 0, -7), 4.2, 30.0, VIOLET, 4], [Vector3(-7.5, 0, -3), 2.8, 21.0, TEAL, 3], [Vector3(8, 0, -4), 3.0, 24.0, VIOLET, 3],
		[Vector3(-15, 0, 1), 2.6, 14.0, VIOLET, 2], [Vector3(15.5, 0, 1), 2.6, 15.5, TEAL, 2], [Vector3(-3.6, 0, 3), 1.9, 13.0, TEAL, 2],
		[Vector3(3.6, 0, 3), 1.9, 13.0, TEAL, 2], [Vector3(-24, 0, -2), 2.2, 10.0, TEAL, 1], [Vector3(24, 0, -2), 2.4, 11.0, VIOLET, 1],
	]
	for one: Array in towers:
		tower(b, one[0], one[1], one[2], one[3], one[4])
	# Curtain walls between the towers, each dipping in the middle.
	for wall: Array in [[Vector3(-24, 0, -2), Vector3(-15, 0, 1), 6.5], [Vector3(-15, 0, 1), Vector3(-3.6, 0, 3), 8.0], [Vector3(3.6, 0, 3), Vector3(15.5, 0, 1), 8.0], [Vector3(15.5, 0, 1), Vector3(24, 0, -2), 6.5], [Vector3(-3.6, 0, 3), Vector3(3.6, 0, 3), 9.5]]:
		var from: Vector3 = wall[0]
		var to: Vector3 = wall[1]
		var long := from.distance_to(to)
		var turn := Basis(Vector3.UP, -atan2(to.z - from.z, to.x - from.x))
		b.box(Mats.masonry(), Transform3D(turn, (from + to) * 0.5 + Vector3(0, wall[2] * 0.5, 0)), Vector3(long, wall[2], 1.6), Color.WHITE, 0.05, true)
		for i in int(long / 1.5):
			b.box(Mats.stone(), Transform3D(turn, from.lerp(to, (i + 0.5) / int(long / 1.5)) + Vector3(0, wall[2] + 0.4, 0)), Vector3(0.8, 0.9, 1.7), Color.WHITE, 0.12)
	arch(b, Builder.at(0, 0, 3.9), 3.4, 6.0, dark(), Mats.stone(), 0.35)
	# A bridge up to the main tower.
	b.tube(Mats.masonry(), Transform3D.IDENTITY, bend(Vector3(-7.5, 14, -3), Vector3(-4, 18, -5), Vector3(0, 17.5, -7)), [0.9, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9] as Array[float], 10)
	return b.mesh()


## A bunch of leaves around a point, lit as if it were one round shape.
static func foliage(b: Builder, at: Vector3, size: Vector3, count: int, color: Color, card := 1.0) -> void:
	for i in count:
		var up := 1.0 - 2.0 * (i + 0.5) / count
		var around := i * 2.39996
		var flat := sqrt(1.0 - up * up)
		var out := Vector3(cos(around) * flat, up, sin(around) * flat)
		var place := at + out * size * b.random.randf_range(0.55, 1.0)
		var facing := (out + Vector3(b.random.randf_range(-0.7, 0.7), b.random.randf_range(-0.7, 0.7), b.random.randf_range(-0.7, 0.7))).normalized()
		var right := facing.cross(Vector3.UP if absf(facing.y) < 0.9 else Vector3.RIGHT).normalized() * card
		var over := right.cross(facing)
		var tint := color * (lerpf(0.5, 1.1, up * 0.5 + 0.5) * b.random.randf_range(0.8, 1.2))
		b.emit(Mats.leaves(), Transform3D.IDENTITY, [place - right - over, place + right - over, place + right + over, place - right + over],
			[out, out, out, out], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], tint)


## A huge old tree about 13 m tall, with a twisted trunk and spreading roots.
static func old_tree(random_seed: int, color: Color) -> ArrayMesh:
	var b := Builder.new(random_seed)
	var r := b.random
	var lean := Vector3(r.randf_range(-1.6, 1.6), 0, r.randf_range(-0.8, 0.8))
	var trunk := bend(Vector3(0, -0.5, 0), Vector3(-lean.x, 3.5, -lean.z), lean + Vector3(0, 7.5, 0), 10)
	var radii: Array[float] = []
	for i in trunk.size():
		radii.append(lerpf(1.25, 0.5, pow(i / 10.0, 0.5)))
	b.tube(Mats.bark(), Transform3D.IDENTITY, trunk, radii, 16, Color(1.5, 1.4, 1.3), 0.16)
	for i in 8:
		var angle := TAU * i / 8.0 + r.randf_range(-0.3, 0.3)
		var out := Vector3(cos(angle), 0, sin(angle))
		var reach := r.randf_range(2.2, 3.8)
		b.tube(Mats.bark(), Transform3D.IDENTITY, bend(out * 0.5 + Vector3(0, 1.7, 0), out * reach * 0.45 + Vector3(0, 0.25, 0), out * reach + Vector3(0, -0.35, 0), 6), [0.5, 0.42, 0.35, 0.28, 0.22, 0.16, 0.08], 8, Color(1.4, 1.3, 1.2), 0.12)
	for i in 7:
		var angle := TAU * i / 7.0 + r.randf_range(-0.3, 0.3)
		var out := Vector3(cos(angle), 0, sin(angle))
		var from := trunk[r.randi_range(6, 10)]
		var end := from + out * r.randf_range(3.0, 5.2) + Vector3(0, r.randf_range(1.2, 3.8), 0)
		b.tube(Mats.bark(), Transform3D.IDENTITY, bend(from, from + out * 2.6 + Vector3(0, -0.2, 0), end, 6), [0.4, 0.34, 0.28, 0.22, 0.17, 0.12, 0.05], 8, Color(1.4, 1.3, 1.2), 0.1)
		foliage(b, end, Vector3(2.5, 1.5, 2.5) * r.randf_range(0.85, 1.2), 95, color, 0.75)
	foliage(b, trunk[-1] + Vector3(0, 2.6, 0), Vector3(3.6, 2.2, 3.6), 170, color, 0.8)
	return b.mesh()


## A toadstool with glowing gills. "size" is the width of its cap.
static func mushroom(b: Builder, at: Vector3, size: float, color: Color, glow: Color) -> void:
	var tall := size * b.random.randf_range(0.8, 1.25)
	var lean := Vector3(b.random.randf_range(-0.25, 0.25), 0, b.random.randf_range(-0.1, 0.1)) * size
	var stem := bend(at + Vector3(0, -0.1, 0), at + Vector3(0, tall * 0.6, 0) - lean * 0.6, at + lean + Vector3(0, tall, 0), 6)
	b.tube(Mats.plaster(Color("cfc6b4")), Transform3D.IDENTITY, stem, [size * 0.17, size * 0.13, size * 0.1, size * 0.09, size * 0.09, size * 0.1, size * 0.12], 12)
	var top := stem[-1]
	var place := Builder.turned(Vector3(lean.z, 0, -lean.x) / size * 0.8, top)
	var half := size * 0.5
	b.lathe(Mats.plaster(color), place, PackedVector2Array([Vector2(half * 0.97, -half * 0.14), Vector2(half, 0), Vector2(half * 0.9, half * 0.28), Vector2(half * 0.68, half * 0.52), Vector2(half * 0.36, half * 0.7), Vector2(0, half * 0.76)]), 24)
	b.lathe(Mats.glowing(glow, 1.3), place, PackedVector2Array([Vector2(half * 0.15, 0.0), Vector2(half * 0.6, half * 0.05), Vector2(half * 0.97, -half * 0.14)]), 24)
	for i in 9:
		var around := i * 2.4
		var out := lerpf(0.2, 0.85, i / 8.0)
		var up := half * 0.76 * sqrt(maxf(0.0, 1.0 - out * out * 0.93))
		var spot := size * b.random.randf_range(0.035, 0.065)
		b.lathe(Mats.plaster(Color("e6dfc8")), place * Transform3D(Basis(Quaternion(Vector3.UP, Vector3(cos(around) * out, 1.0 - out * 0.6, sin(around) * out).normalized())), Vector3(cos(around) * out * half, up, sin(around) * out * half)),
			PackedVector2Array([Vector2(spot, -spot * 0.3), Vector2(spot * 0.7, spot * 0.3), Vector2(0, spot * 0.4)]), 10)


## A rock that floats, with grass on top, a tree or tower, and a waterfall.
static func island(random_seed: int, radius: float, with_tower: bool, leaf: Color) -> ArrayMesh:
	var b := Builder.new(random_seed)
	var noise := FastNoiseLite.new()
	noise.seed = random_seed
	noise.frequency = 0.35
	var sides := 26
	var place := func(profile: Vector2, s: int) -> Vector3:
		var angle := TAU * (s % sides) / sides
		var out := Vector3(cos(angle), 0, sin(angle))
		var rough := 1.0 + noise.get_noise_3dv(out * 4.0 + Vector3(0, profile.y * 5.0, 0)) * 0.75
		var hang := 1.0 + noise.get_noise_2dv(Vector2(out.x, out.z) * 5.0) * 0.8
		return Vector3(out.x * profile.x * rough, profile.y * (hang if profile.y < -0.2 else 1.0), out.z * profile.x * rough) * radius
	var profiles: Array[Vector2] = [Vector2(0, 0.14), Vector2(0.45, 0.13), Vector2(0.85, 0.06), Vector2(1.0, -0.04), Vector2(0.95, -0.14), Vector2(0.74, -0.45), Vector2(0.5, -0.8), Vector2(0.24, -1.2), Vector2(0, -1.6)]
	for i in profiles.size() - 1:
		for s in sides:
			var face: Array[Vector3] = [place.call(profiles[i], s), place.call(profiles[i], s + 1), place.call(profiles[i + 1], s + 1), place.call(profiles[i + 1], s)]
			var normal := (face[2] - face[0]).cross(face[3] - face[1]).normalized()
			var middle := (face[0] + face[2]) * 0.5
			if normal.dot(Vector3(middle.x, 1.0 if i < 3 else -radius * 0.2, middle.z)) < 0.0:
				normal = -normal
			b.emit(Mats.moss() if i < 4 else Mats.stone(), Transform3D.IDENTITY, face, [normal, normal, normal, normal], face.map(func(p: Vector3) -> Vector2: return Vector2(p.x + p.z, p.y + p.z * 0.4)))
	if with_tower:
		tower(b, Vector3(-radius * 0.15, radius * 0.08, 0), radius * 0.2, radius * 1.0, VIOLET, 2)
	for i in 5:
		var angle := TAU * i / 5.0 + 0.5
		var at := Vector3(cos(angle) * radius * 0.6, radius * 0.1, sin(angle) * radius * 0.5)
		var tall := radius * b.random.randf_range(0.25, 0.42)
		b.tube(Mats.bark(), Transform3D.IDENTITY, bend(at, at + Vector3(radius * 0.05, tall * 0.5, 0), at + Vector3(0, tall, 0), 4), [radius * 0.035, radius * 0.03, radius * 0.025, radius * 0.02, radius * 0.01], 7)
		foliage(b, at + Vector3(0, tall * 1.1, 0), Vector3.ONE * tall * 0.6, 60, leaf, tall * 0.24)
	var water := bend(Vector3(radius * 0.35, radius * 0.1, radius * 0.8), Vector3(radius * 0.4, radius * 0.12, radius * 1.25), Vector3(radius * 0.4, -radius * 2.3, radius * 1.2), 9)
	var widths: Array[float] = []
	for i in water.size():
		widths.append(radius * lerpf(0.055, 0.012, i / 9.0))
	b.tube(Mats.glowing(Color("cfe9ee"), 0.35), Transform3D.IDENTITY, water, widths, 8)
	return b.mesh()


## A crumbling wall of rounded stones, with ivy. Its top is level, so things can stand on it.
static func stone_wall(b: Builder, middle: Vector3, wide: float, low: float, top: float, leaf: Color) -> void:
	b.box(Mats.stone(), Builder.at(middle.x, (top + low) * 0.5, middle.z - 0.1), Vector3(wide, top - low - 0.1, 0.12), Color(0.25, 0.25, 0.28))
	var rows := ceili((top - low - 0.2) / 0.44)
	var high := (top - low - 0.2) / rows
	for row in rows:
		var x := -wide * 0.5 - b.random.randf() * 0.6
		while x < wide * 0.5:
			var long := b.random.randf_range(0.5, 1.15)
			# Cool and mossy, so the walls do not turn brown in warm light.
			var shade := Color(0.78, 0.95, 1.1).lerp(Color(0.62, 0.95, 0.6), b.random.randf() * 0.8).darkened(b.random.randf() * 0.35)
			b.box(Mats.stone(), Builder.turned(Vector3(b.random.randf_range(-0.05, 0.05), b.random.randf_range(-0.05, 0.05), b.random.randf_range(-0.025, 0.025)), Vector3(middle.x + x + long * 0.5, low + (row + 0.5) * high, middle.z + b.random.randf_range(-0.03, 0.06))), Vector3(long - 0.03, high - 0.025, 0.36), shade, 0.09)
			x += long
	var x := -wide * 0.5
	while x < wide * 0.5:
		var long := b.random.randf_range(0.9, 1.5)
		b.box(Mats.stone(), Builder.at(middle.x + x + long * 0.5, top, middle.z + 0.05), Vector3(long - 0.03, 0.2, 0.56), Color(0.95, 1.15, 1.2), 0.07)
		x += long
	# Old archways and round buttresses break up the length.
	var arches := int(wide / 6.5)
	for i in arches:
		var at := Vector3(middle.x + (i + 0.5) * wide / arches - wide * 0.5, low + 0.3, middle.z + 0.26)
		var tall := (top - low) * 0.72
		arch(b, Builder.at(at.x, at.y, at.z), tall * 0.72, tall, dark(), Mats.stone(), 0.13)
		var post := Vector3(at.x + wide / arches * 0.5, low, middle.z + 0.05)
		b.tube(Mats.stone(), Transform3D.IDENTITY, [post, post + Vector3(0, (top - low) * 0.5, 0), post + Vector3(0, top - low - 0.35, 0), post + Vector3(0, top - low - 0.05, 0)], [0.62, 0.45, 0.4, 0.55], 14, Color(0.8, 0.98, 1.05), 0.03)
	# Ivy hangs from the top in clumps, mostly down the front.
	for i in int(wide / 2.4):
		var at := Vector3(middle.x + b.random.randf_range(-0.5, 0.5) * wide, top - 0.16, middle.z + 0.3)
		var drop := b.random.randf_range(0.5, 1.0) * (top - low) * 0.7
		foliage(b, at + Vector3(0, -drop * 0.5, 0), Vector3(b.random.randf_range(0.3, 0.8), drop * 0.5, 0.1), int(20 + drop * 22), leaf, 0.2)


## A round stone well, 1.05 m high, open at the top.
static func well(b: Builder, at: Vector3) -> void:
	for row in 3:
		for i in 11:
			var angle := TAU * (i + row * 0.5) / 11.0
			b.box(Mats.stone(), Transform3D(Basis(Vector3.UP, PI * 0.5 - angle), at + Vector3(cos(angle) * 0.85, 0.16 + row * 0.31, sin(angle) * 0.85)), Vector3(0.52, 0.29, 0.3), Color.WHITE.darkened(b.random.randf() * 0.3), 0.07)
	b.lathe(Mats.stone(), Builder.at(at.x, at.y, at.z), PackedVector2Array([Vector2(1.02, 0.93), Vector2(1.08, 0.98), Vector2(1.04, 1.05), Vector2(0.72, 1.05), Vector2(0.7, 0.9), Vector2(0.7, 0.1), Vector2(0, 0.1)]), 26, Color(1.1, 1.1, 1.1))


## A crooked half-timbered house with a swooping roof. Its front faces +Z.
static func cottage(random_seed: int, wall_color: Color, roof: Color, wide: float, high: float, deep: float, turret: float) -> ArrayMesh:
	var b := Builder.new(random_seed)
	var r := b.random
	var half := wide * 0.5
	var beam := Mats.timber()
	var brown := Color(0.62, 0.5, 0.42)
	var wall := Mats.plaster(wall_color)
	var floor_top := 2.7
	var out := 0.35  # how far the upper floor hangs over the street
	b.box(Mats.masonry(), Builder.at(0, floor_top * 0.5, -deep * 0.5), Vector3(wide - 0.3, floor_top, deep), Color.WHITE, 0.12, true)
	b.box(wall, Builder.at(0, (floor_top + high) * 0.5, (out - deep) * 0.5), Vector3(wide, high - floor_top, deep + out), Color.WHITE, 0.03, true)
	for i in 6:
		var x := lerpf(-half + 0.3, half - 0.3, i / 5.0)
		b.tube(beam, Transform3D.IDENTITY, bend(Vector3(x, floor_top - 0.65, 0.02), Vector3(x, floor_top - 0.15, 0.05), Vector3(x, floor_top + 0.02, out + 0.05), 4), [0.09, 0.09, 0.09, 0.09, 0.09], 7, brown)

	# The roof line, from the ridge (t = 0) to the eaves (t = 1).
	var peak := wide * r.randf_range(0.62, 0.78)
	var lean := r.randf_range(-0.55, 0.55)
	var line := func(side: float, t: float, z: float) -> Vector3:
		var along := clampf(-z / deep, 0.0, 1.0)
		var sag := sin(along * PI) * 0.45 * (1.0 - t)
		return Vector3(side * t * (half + 0.55) + lean * pow(1.0 - t, 1.5), high - 0.35 + (peak + 0.35) * pow(1.0 - t, 1.4) - sag, z)
	var gable: Array[Vector3] = [Vector3(0, high - 0.4, out)]
	for i in range(8, 0, -1):
		gable.append(line.call(1.0, i / 8.0, out) - Vector3(0, 0.06, 0))
	for i in 9:
		gable.append(line.call(-1.0, i / 8.0, out) - Vector3(0, 0.06, 0))
	b.emit(wall, Transform3D.IDENTITY, gable, gable.map(func(_p: Vector3) -> Vector3: return Vector3.BACK), gable.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))
	var front := out + 0.6
	for side: float in [-1.0, 1.0]:
		for i in 8:
			for k in 6:
				var z_a := lerpf(front, -deep, k / 6.0)
				var z_b := lerpf(front, -deep, (k + 1) / 6.0)
				var face: Array[Vector3] = [line.call(side, i / 8.0, z_a), line.call(side, (i + 1) / 8.0, z_a), line.call(side, (i + 1) / 8.0, z_b), line.call(side, i / 8.0, z_b)]
				var normal := (face[1] - face[0]).cross(face[3] - face[0]).normalized()
				if normal.y < 0.0:
					normal = -normal
				var uvs := [Vector2(z_a, -i * 0.72), Vector2(z_a, -(i + 1) * 0.72), Vector2(z_b, -(i + 1) * 0.72), Vector2(z_b, -i * 0.72)]
				b.emit(Mats.tiles(roof), Builder.at(0, 0.14, 0), face, [normal, normal, normal, normal], uvs)
				b.emit(beam, Transform3D.IDENTITY, face, [-normal, -normal, -normal, -normal], uvs, Color(0.4, 0.35, 0.3))
		# A curved board along the front edge of the roof.
		var edge: Array[Vector3] = []
		var thick: Array[float] = []
		for i in 9:
			edge.append(line.call(side, i / 8.0, front) + Vector3(0, 0.06, 0))
			thick.append(lerpf(0.1, 0.15, i / 8.0))
		edge.append(edge[-1] + Vector3(side * 0.22, 0.12, 0))
		thick.append(0.05)
		b.tube(beam, Transform3D.IDENTITY, edge, thick, 8, brown)

	# Timber framing, with curved braces.
	var face_z := out + 0.02
	for y: float in [floor_top + 0.1, high - 0.32]:
		b.box(beam, Builder.at(0, y, face_z), Vector3(wide + 0.1, 0.2, 0.14), brown, 0.04)
	for i in 5:
		var x := lerpf(-half + 0.1, half - 0.1, i / 4.0)
		b.box(beam, Builder.turned(Vector3(0, 0, r.randf_range(-0.03, 0.03)), Vector3(x, (floor_top + high) * 0.5 - 0.1, face_z)), Vector3(0.18, high - floor_top - 0.3, 0.12), brown, 0.04)
	for side: float in [-1.0, 1.0]:
		b.tube(beam, Transform3D.IDENTITY, bend(Vector3(side * (half - 0.15), floor_top + 0.3, face_z), Vector3(side * half * 0.62, floor_top + 0.5, face_z), Vector3(side * half * 0.55, high - 0.4, face_z)), [0.08, 0.08, 0.08, 0.08, 0.08, 0.08, 0.08, 0.08, 0.08], 6, brown)
		b.tube(beam, Transform3D.IDENTITY, bend(Vector3(side * half * 0.62, high - 0.2, face_z), Vector3(side * half * 0.4, high + peak * 0.12, face_z), Vector3(lean * 0.4 + side * 0.1, high + peak * 0.5, face_z)), [0.08, 0.08, 0.08, 0.08, 0.08, 0.08, 0.08, 0.08, 0.08], 6, brown)

	var door := -wide * 0.24
	arch(b, Builder.at(door, 0.1, 0.03), 1.3, 2.35, Mats.trim(roof.darkened(0.25)), Mats.stone(), 0.13)
	b.lathe(Mats.steel(), Builder.at(door + 0.38, 1.1, 0.08), PackedVector2Array([Vector2(0, -0.05), Vector2(0.05, 0), Vector2(0, 0.05)]), 10)
	b.lathe(Mats.stone(), Builder.at(door, 0, 0.1), PackedVector2Array([Vector2(1.0, 0), Vector2(0.95, 0.12), Vector2(0, 0.12)]), 18)
	_pane(b, Vector3(wide * 0.2, 0.95, 0.03), 1.25, 1.55, true, Mats.stone())
	for x: float in [-0.25, 0.25]:
		_pane(b, Vector3(x * wide, floor_top + 0.5, face_z + 0.02), 0.85, minf(1.45, high - floor_top - 0.9), r.randf() < 0.6, beam)
	_pane(b, Vector3(lean * 0.35, high + 0.2, face_z + 0.02), 0.75, 1.25, r.randf() < 0.6, beam)

	var stack := Vector3(half * 0.45 * signf(-turret if turret != 0.0 else 1.0), high, -deep * 0.45)
	var crook := r.randf_range(-0.6, 0.6)
	b.tube(Mats.masonry(), Transform3D.IDENTITY, bend(stack, stack + Vector3(crook, peak * 0.7, 0), stack + Vector3(-crook * 0.4, peak * 1.15, 0), 7), [0.6, 0.55, 0.5, 0.48, 0.46, 0.45, 0.45, 0.55], 10)
	if turret != 0.0:
		var at := Vector3(turret * (half - 0.45), 0, -0.15)
		var from := 3.1
		var path: Array[Vector3] = []
		for y: float in [from - 0.9, from - 0.5, from, from + 0.15, high + 1.3]:
			path.append(at + Vector3(0, y, 0))
		b.tube(wall, Transform3D.IDENTITY, path, [0.08, 0.5, 0.95, 1.0, 1.0], 18)
		for y: float in [from + 0.1, high + 1.2]:
			b.lathe(beam, Builder.at(at.x, y, at.z), PackedVector2Array([Vector2(1.0, -0.1), Vector2(1.08, -0.08), Vector2(1.08, 0.08), Vector2(1.0, 0.1)]), 18, brown)
		hat(b, at + Vector3(0, high + 1.25, 0), 1.45, 3.9, roof)
		_pane(b, at + Vector3(0, high - 0.3, 1.02), 0.6, 1.15, true, beam)
	return b.mesh()


static func _pane(b: Builder, at: Vector3, wide: float, high: float, bright: bool, frame: Material) -> void:
	arch(b, Builder.at(at.x, at.y, at.z), wide, high, lit() if bright else dark(), frame, 0.08)
	b.tube(frame, Transform3D.IDENTITY, [at, at + Vector3(0, high, 0)], [0.03, 0.03], 6)
	b.tube(frame, Transform3D.IDENTITY, [at + Vector3(-wide * 0.5, high * 0.45, 0), at + Vector3(wide * 0.5, high * 0.45, 0)], [0.03, 0.03], 6)
