extends RefCounted
## Things built out of shapes: barrels, crates, lamps, houses and bonus items.

const Mats := preload("res://scripts/materials.gd")
const Builder := preload("res://scripts/mesh_builder.gd")


static func barrel(b: Builder, at: Transform3D) -> void:
	var tint := Color.WHITE.darkened(b.random.randf() * 0.25)
	b.lathe(Mats.planed(), at, PackedVector2Array([Vector2(0.27, 0), Vector2(0.33, 0.25), Vector2(0.35, 0.48), Vector2(0.33, 0.7), Vector2(0.27, 0.95), Vector2(0.25, 0.95), Vector2(0.25, 0.91), Vector2(0, 0.91)]), 20, tint)
	for hoop: Vector2 in [Vector2(0.302, 0.12), Vector2(0.347, 0.36), Vector2(0.347, 0.6), Vector2(0.302, 0.83)]:
		b.lathe(Mats.steel(), at, PackedVector2Array([Vector2(hoop.x - 0.02, hoop.y - 0.025), Vector2(hoop.x + 0.012, hoop.y - 0.025), Vector2(hoop.x + 0.012, hoop.y + 0.025), Vector2(hoop.x - 0.02, hoop.y + 0.025)]), 20)


static func crate(b: Builder, at: Transform3D, size: Vector3) -> void:
	b.box(Mats.timber(), at, size * 0.94, Color(0.5, 0.5, 0.5))
	var slats := maxi(3, int(size.y / 0.2))
	for i in slats:
		var y := -size.y * 0.5 + size.y * (i + 0.5) / slats
		var tint := Color.WHITE.darkened(b.random.randf() * 0.35)
		b.box(Mats.planed(), at * Builder.at(0, y, 0), Vector3(size.x, size.y / slats - 0.018, size.z), tint, 0.008)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(Mats.planed(), at * Builder.at(x * (size.x * 0.5 - 0.04), 0, z * size.z * 0.5), Vector3(0.09, size.y, 0.05), Color(0.8, 0.8, 0.8), 0.008)


static func sandbag(b: Builder, at: Transform3D) -> void:
	b.lump(Mats.canvas(), at, Vector3(0.85, 0.3, 0.45), 0.08, Color.WHITE.darkened(b.random.randf() * 0.2))


## A tree stump with roots, to stand things on.
static func stump(b: Builder, at: Vector3, radius: float, tall: float) -> void:
	var up: Array[Vector3] = [at, at + Vector3(0, tall * 0.3, 0), at + Vector3(0, tall * 0.99, 0)]
	b.tube(Mats.bark(), Transform3D.IDENTITY, up, [radius * 1.25, radius * 0.95, radius * 0.9], 16, Color(1.5, 1.4, 1.3), 0.06)
	var cut := Mats.surface(Color("8a6a42"), Color("c9a873"), {"scale": Vector2(3.0, 0.4), "bump": 0.004, "rough": 0.85})
	b.lathe(cut, Builder.at(at.x, at.y + tall * 0.98, at.z), PackedVector2Array([Vector2(radius * 0.92, 0), Vector2(0, tall * 0.02)]), 16)
	for i in 5:
		var angle := TAU * i / 5.0 + 0.4
		var out := Vector3(cos(angle), 0, sin(angle)) * radius
		b.tube(Mats.bark(), Transform3D.IDENTITY, [at + out * 0.7 + Vector3(0, tall * 0.4, 0), at + out * 1.2 + Vector3(0, tall * 0.12, 0), at + out * 1.8 - Vector3(0, tall * 0.05, 0)], [radius * 0.28, radius * 0.22, radius * 0.08], 7, Color(1.4, 1.3, 1.2))


## A stack of worn tires.
static func tires(b: Builder, at: Vector3, count: int) -> void:
	var rubber := Mats.surface(Color("17181a"), Color("34363a"), {"scale": Vector2(1.5, 1.5), "bump": 0.012, "rough": 0.9})
	for i in count:
		var place := Builder.at(at.x + b.random.randf_range(-0.05, 0.05), at.y + i * 0.23, at.z + b.random.randf_range(-0.05, 0.05))
		b.lathe(rubber, place, PackedVector2Array([Vector2(0.22, 0.05), Vector2(0.38, 0.0), Vector2(0.42, 0.05), Vector2(0.42, 0.17), Vector2(0.38, 0.22), Vector2(0.22, 0.17), Vector2(0.22, 0.05)]), 22)


## A round straw bale lying on its side, with its flat ends to the left and right.
static func bale(b: Builder, at: Vector3, radius: float, width: float, turn: float) -> void:
	var straw := Mats.surface(Color("7d6431"), Color("cdb06a"), {"scale": Vector2(9.0, 0.5), "bump": 0.008, "rough": 0.95})
	var half := width * 0.5
	var profile := PackedVector2Array([Vector2(0, -half)])
	for ring in 5:
		var out := radius * (ring + 1) / 5.0
		profile.append(Vector2(out - 0.04, -half - 0.02 * (ring % 2)))
	profile.append(Vector2(radius, -half + 0.06))
	profile.append(Vector2(radius, half - 0.06))
	for ring in 5:
		profile.append(Vector2(radius * (5 - ring) / 5.0 - 0.04, half + 0.02 * (ring % 2)))
	profile.append(Vector2(0, half))
	b.lathe(straw, Builder.turned(Vector3(0, turn, PI * 0.5), at), profile, 28)


## Logs lying front to back, stacked in a wedge.
static func log_pile(b: Builder, at: Vector3, across: int, length: float) -> void:
	var cut := Mats.surface(Color("8a6a42"), Color("c9a873"), {"scale": Vector2(3.0, 0.4), "bump": 0.004, "rough": 0.85})
	for row in across:
		for i in across - row:
			var size := b.random.randf_range(0.27, 0.32)
			var place := Builder.turned(Vector3(PI * 0.5, 0, 0), at + Vector3((i + row * 0.5 - (across - 1) * 0.5) * 0.62, 0.3 + row * 0.53, b.random.randf_range(-0.15, 0.15)))
			b.lathe(Mats.bark(), place, PackedVector2Array([Vector2(size, -length * 0.5), Vector2(size * 0.94, length * 0.5)]), 12)
			b.lathe(cut, place, PackedVector2Array([Vector2(size * 0.94, length * 0.5), Vector2(0, length * 0.5 + 0.01)]), 12)


## A street or yard lamp. Returns its light, for the level to add.
static func lamp(b: Builder, at: Vector3, height: float, energy: float) -> OmniLight3D:
	b.lathe(Mats.steel(), Builder.at(at.x, at.y, at.z), PackedVector2Array([Vector2(0.16, 0), Vector2(0.16, 0.12), Vector2(0.08, 0.3), Vector2(0.05, 0.5), Vector2(0.04, height), Vector2(0.13, height + 0.04), Vector2(0, height + 0.04)]), 12)
	b.lathe(Mats.glowing(Color("ffcf8f"), 3.0), Builder.at(at.x, at.y + height, at.z), PackedVector2Array([Vector2(0.09, 0.05), Vector2(0.15, 0.38), Vector2(0, 0.38)]), 6)
	b.lathe(Mats.steel(), Builder.at(at.x, at.y + height, at.z), PackedVector2Array([Vector2(0.21, 0.36), Vector2(0.2, 0.41), Vector2(0.05, 0.56), Vector2(0, 0.66)]), 6)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, height + 0.1, 0.15)
	light.light_color = Color("ffbf78")
	light.light_energy = energy
	light.omni_range = 11.0
	light.omni_attenuation = 1.3
	return light


## Bonus items, centered on their middle. Each has a hit radius in target.gd.
static func bonus(what: String) -> ArrayMesh:
	var b := Builder.new(3)
	match what:
		"bottle":
			b.lathe(Mats.glass(Color("2f7a4a")), Builder.at(0, -0.27, 0), PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0), Vector2(0.105, 0.02), Vector2(0.105, 0.28), Vector2(0.09, 0.34), Vector2(0.04, 0.4), Vector2(0.035, 0.52), Vector2(0.045, 0.52), Vector2(0.045, 0.55), Vector2(0, 0.55)]), 20)
			b.lathe(Mats.trim(Color("d9cba6")), Builder.at(0, -0.27, 0), PackedVector2Array([Vector2(0.108, 0.08), Vector2(0.108, 0.22)]), 20)
		"can":
			b.lathe(Mats.paint(Color("c9ced2")), Builder.at(0, -0.2, 0), PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.4), Vector2(0.15, 0.4), Vector2(0.15, 0.37), Vector2(0, 0.37)]), 24)
			b.lathe(Mats.paint(Color("2b8f86")), Builder.at(0, -0.2, 0), PackedVector2Array([Vector2(0.174, 0.06), Vector2(0.174, 0.33)]), 24)
		"lantern":
			b.lathe(Mats.steel(), Builder.at(0, -0.3, 0), PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.09), Vector2(0.11, 0.14)]), 18)
			b.lathe(Mats.glowing(Color("ffc06a"), 2.6), Builder.at(0, -0.3, 0), PackedVector2Array([Vector2(0.1, 0.13), Vector2(0.14, 0.24), Vector2(0.1, 0.37)]), 18)
			b.lathe(Mats.steel(), Builder.at(0, -0.3, 0), PackedVector2Array([Vector2(0.15, 0.36), Vector2(0.13, 0.42), Vector2(0.05, 0.5), Vector2(0, 0.52)]), 18)
			for side: float in [-1.0, 1.0]:
				b.box(Mats.steel(), Builder.at(side * 0.16, 0.0, 0), Vector3(0.02, 0.5, 0.02))
			b.box(Mats.steel(), Builder.at(0, 0.27, 0), Vector3(0.33, 0.02, 0.02))
		"melon":
			var dark := Mats.surface(Color("1f3d1c"), Color("8aa64f"), {"scale": Vector2(0.05, 2.6), "bump": 0.001, "rough": 0.35})
			var profile := PackedVector2Array()
			for i in 13:
				var angle := PI * i / 12.0
				profile.append(Vector2(sin(angle) * 0.25, -cos(angle) * 0.3))
			b.lathe(dark, Builder.turned(Vector3(0, 0, 1.35), Vector3.ZERO), profile, 24)
	return b.mesh()


## A clapboard house. Its front faces +Z with the ground floor at y = 0.
static func house(random_seed: int, color: Color, accent: Color, width: float, wall: float, depth: float) -> ArrayMesh:
	var b := Builder.new(random_seed)
	var siding := Mats.siding(color)
	var white := Mats.trim(Color("d8d2c2"))
	var peak := width * 0.42
	b.box(Mats.stone(), Builder.at(0, 0.2, -depth * 0.5), Vector3(width + 0.16, 0.5, depth + 0.16), Color(0.8, 0.8, 0.8), 0.04)
	b.box(siding, Builder.at(0, 0.4 + wall * 0.5, -depth * 0.5), Vector3(width, wall, depth), Color.WHITE, 0.02, true)
	var top := 0.4 + wall
	for z: float in [0.0, -depth]:
		var facing := Vector3(0, 0, 1 if z == 0.0 else -1)
		var gable := [Vector3(-width * 0.5, top, z), Vector3(width * 0.5, top, z), Vector3(0, top + peak, z)]
		b.emit(siding, Transform3D.IDENTITY, gable, [facing, facing, facing], gable.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))
	var slope := atan2(peak, width * 0.5)
	var run := Vector2(peak, width * 0.5).length() + 0.45
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(side * (width * 0.25 + 0.12), top + peak * 0.5 - 0.02, -depth * 0.5)
		# The slab's long side runs front to back; its upright axis runs up the roof.
		var up := Vector3(-side * cos(slope), sin(slope), 0)
		var out := Vector3(side * sin(slope), cos(slope), 0)
		var across := up.cross(out)
		b.box(Mats.shingle(), Transform3D(Basis(across, up, out), middle), Vector3(depth + 0.8, run, 0.12), Color.WHITE, 0.02, true)
		b.box(white, Transform3D(Basis(across, up, out), middle + Vector3(0, -0.02, depth * 0.5 + 0.38)), Vector3(0.07, run, 0.2))
		b.box(white, Builder.at(side * width * 0.5, 0.4 + wall * 0.5, 0.0), Vector3(0.2, wall, 0.08))
	b.box(Mats.brick(), Builder.at(width * 0.26, top + peak * 0.95, -depth * 0.6), Vector3(0.7, peak * 1.1 + 0.6, 0.7), Color.WHITE, 0.02, true)

	var door_x := -width * 0.26
	_door(b, Vector3(door_x, 0.4, 0), accent)
	_window(b, Vector3(width * 0.2, 1.75, 0), Vector2(1.5, 1.35), accent, b.random.randf() < 0.75)
	for x: float in [-width * 0.25, width * 0.25]:
		if wall > 4.2:
			_window(b, Vector3(x, 4.1, 0), Vector2(0.95, 1.3), accent, b.random.randf() < 0.55)
	_window(b, Vector3(0, top + peak * 0.33, 0), Vector2(0.7, 0.8), accent, b.random.randf() < 0.4)
	return b.mesh()


static func _window(b: Builder, at: Vector3, size: Vector2, accent: Color, lit: bool) -> void:
	var white := Mats.trim(Color("d8d2c2"))
	var pane: Material = Mats.glowing(Color("ffb765"), 1.3) if lit else Mats.glowing(Color("26313d"), 0.15)
	b.box(pane, Builder.at(at.x, at.y, at.z + 0.01), Vector3(size.x, size.y, 0.04))
	for side: float in [-1.0, 1.0]:
		b.box(white, Builder.at(at.x + side * size.x * 0.5, at.y, at.z + 0.05), Vector3(0.11, size.y + 0.1, 0.1))
		b.box(white, Builder.at(at.x, at.y + side * size.y * 0.5, at.z + 0.05), Vector3(size.x + 0.12, 0.11, 0.1))
		var shutter := at.x + side * (size.x * 0.5 + 0.27)
		b.box(Mats.siding(accent), Builder.at(shutter, at.y, at.z + 0.05), Vector3(0.4, size.y + 0.08, 0.05), Color.WHITE, 0.01, true)
	b.box(white, Builder.at(at.x, at.y, at.z + 0.045), Vector3(0.05, size.y, 0.05))
	b.box(white, Builder.at(at.x, at.y + size.y * 0.08, at.z + 0.045), Vector3(size.x, 0.05, 0.05))
	b.box(white, Builder.at(at.x, at.y - size.y * 0.5 - 0.09, at.z + 0.1), Vector3(size.x + 0.3, 0.07, 0.24))


static func _door(b: Builder, at: Vector3, accent: Color) -> void:
	var white := Mats.trim(Color("d8d2c2"))
	for i in 5:
		b.box(Mats.trim(accent), Builder.at(at.x - 0.4 + i * 0.2, at.y + 1.05, 0.04), Vector3(0.19, 2.1, 0.06), Color.WHITE.darkened(b.random.randf() * 0.15), 0.01)
	for side: float in [-1.0, 1.0]:
		b.box(white, Builder.at(at.x + side * 0.57, at.y + 1.08, 0.06), Vector3(0.14, 2.2, 0.12))
	b.box(white, Builder.at(at.x, at.y + 2.24, 0.08), Vector3(1.45, 0.18, 0.2))
	b.lathe(Mats.steel(), Builder.at(at.x + 0.38, at.y + 1.0, 0.12), PackedVector2Array([Vector2(0, -0.04), Vector2(0.04, 0), Vector2(0, 0.04)]), 10)
	b.box(Mats.stone(), Builder.at(at.x, at.y - 0.12, 0.35), Vector3(1.4, 0.2, 0.7), Color.WHITE, 0.03)
