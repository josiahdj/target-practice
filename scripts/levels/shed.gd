extends "res://scripts/levels/level.gd"
## Machine Shed: targets ride belts, a turning wheel and pendulums.

const TITLE := "Machine Shed"
const BLURB := "Every target is moving"

const HALF_WIDTH := 13.0
const BACK := -21.0
const WALL := 8.5
const PEAK := 12.0
## Two belts that run opposite ways. "way" is the direction along X.
const BELTS := [
	{"y": 1.3, "z": -7.5, "way": 1.0, "speed": 1.5, "size": 0.75},
	{"y": 3.3, "z": -12.5, "way": -1.0, "speed": 1.9, "size": 0.9},
]
const BELT_HALF := 10.0
const SLOTS := 10
const WHEEL := Vector3(0, 7.4, -18.5)
const WHEEL_RADIUS := 3.1
const WHEEL_SPEED := 0.4
const ARM := 4.4

var _carriers: Array[Node3D] = []
var _rollers: Array[Node3D] = []
var _wheel: Node3D
var _pendulums: Array[Dictionary] = []


func _init() -> void:
	random.seed = 33
	tip = "Aim ahead of the belts, or wait for a plate to reach you."
	flyer_share = 0.0
	stay_scale = 1.15
	add_sky({
		"top": Color("6f93b5"), "horizon": Color("dfe0d6"), "cloud_light": Color("f5f1e6"), "cloud_dark": Color("a5adb5"), "cover": 0.5,
		"sun": Vector3(-52, 28, 0), "sun_color": Color("ffe3b8"), "sun_energy": 2.8, "ambient": 0.36, "exposure": 1.05,
		"fog_color": Color("c9a468"), "fog": 0.001, "mist": 0.005,
	})
	var b := Builder.new(34)
	_building(b)
	for belt: Dictionary in BELTS:
		_belt(b, belt)
	_big_wheel(b)
	for place: Vector3 in [Vector3(-6.4, 9.0, -5.0), Vector3(6.4, 9.0, -5.0), Vector3(-9.0, 10.2, -15.5), Vector3(9.0, 10.2, -15.5)]:
		_pendulum(b, place)
	_clutter(b)
	add_child(b.instance())
	advance(0.0)


func eye(_elapsed: float) -> Vector3:
	return Vector3(0, 3.0, 5.0)


func tilt(_elapsed: float) -> Vector2:
	return Vector2(5.0, 0)


## A belt slot must stay in the open for as long as its target is up.
func usable(spot: Dictionary, _from: Vector3) -> bool:
	if not spot.has("way"):
		return true
	var along: float = spot["at"].x * spot["way"]
	return along > -7.8 and along < 1.5


func animate() -> void:
	for carrier in _carriers:
		var belt: Dictionary = carrier.get_meta("belt")
		carrier.position.x = _belt_x(belt, carrier.get_meta("slot"))
	for roller in _rollers:
		roller.rotation.z = -clock * float(roller.get_meta("spin"))
	_wheel.rotation.z = -clock * WHEEL_SPEED
	for pendulum in _pendulums:
		pendulum["node"].rotation.z = _swing(pendulum["phase"])


func _belt_x(belt: Dictionary, slot: int) -> float:
	var span := BELT_HALF * 2.0
	return belt["way"] * (fposmod(slot * span / SLOTS + clock * belt["speed"], span) - BELT_HALF)


func _swing(phase: float) -> float:
	return sin(clock * 1.35 + phase) * 0.42


func _belt(b: Builder, belt: Dictionary) -> void:
	var y: float = belt["y"]
	var z: float = belt["z"]
	var rubber := Mats.surface(Color("191a1b"), Color("333436"), {"scale": Vector2(2.0, 0.6), "bump": 0.006, "rough": 0.85})
	b.box(rubber, Builder.at(0, y, z), Vector3(BELT_HALF * 2.0, 0.07, 0.8))
	b.box(rubber, Builder.at(0, y - 0.42, z), Vector3(BELT_HALF * 2.0, 0.05, 0.8))
	b.box(Mats.timber(), Builder.at(0, y - 0.2, z + 0.44), Vector3(BELT_HALF * 2.0, 0.34, 0.1), Color.WHITE, 0.03)
	for edge: float in [-0.02, -0.38]:
		b.tube(Mats.copper(), Transform3D.IDENTITY, [Vector3(-BELT_HALF, y + edge, z + 0.48), Vector3(BELT_HALF, y + edge, z + 0.48)], [0.05, 0.05], 8)
	var x := -8.0
	while x <= 8.0:
		# Splayed legs, bent like a table's.
		for deep: float in [-1.0, 1.0]:
			b.tube(Mats.timber(), Transform3D.IDENTITY, Fantasy.bend(Vector3(x, y - 0.35, z + deep * 0.3), Vector3(x, y * 0.3, z + deep * 0.25), Vector3(x + deep * 0.3, 0, z + deep * 0.6), 5), [0.15, 0.12, 0.1, 0.1, 0.11, 0.16], 9)
		x += 4.0
	# Domed furnaces at both ends hide the plates as they turn round.
	for side: float in [-1.0, 1.0]:
		var top := y + 1.0
		b.lathe(Mats.copper(), Builder.at(side * 10.4, 0, z), PackedVector2Array([Vector2(1.4, 0), Vector2(1.4, 0.15), Vector2(1.2, 0.25), Vector2(1.25, top * 0.7), Vector2(1.15, top), Vector2(0.9, top + 0.45), Vector2(0.45, top + 0.75), Vector2(0.3, top + 1.0), Vector2(0.3, top + 1.5), Vector2(0.42, top + 1.6), Vector2(0, top + 1.6)]), 28)
		for ring: float in [0.3, top * 0.5, top]:
			b.lathe(Mats.steel(), Builder.at(side * 10.4, ring, z), PackedVector2Array([Vector2(1.2, -0.06), Vector2(1.31, -0.05), Vector2(1.31, 0.05), Vector2(1.15, 0.06)]), 28)
		Fantasy.arch(b, Builder.at(side * 10.4, 0.45, z + 1.24), 0.9, 1.1, Mats.glowing(Color("ff9d4a"), 2.2), Mats.stone(), 0.12)
	for i in 9:
		_gear(Vector3(-8.0 + i * 2.0, y - 0.21, z + 0.5), 0.13, float(belt["speed"]) * belt["way"] / 0.2, 6)
	for slot in SLOTS:
		var carrier := MeshInstance3D.new()
		carrier.mesh = _shoe()
		carrier.position = Vector3(0, y + 0.06, z)
		carrier.set_meta("belt", belt)
		carrier.set_meta("slot", slot)
		_carriers.append(carrier)
		add_child(carrier)
		var size: float = belt["size"]
		var carry := func() -> Vector3: return Vector3(_belt_x(belt, slot), y + 0.18 + size, z)
		spots.append({"at": carry.call(), "size": size, "mode": "flip", "way": belt["way"], "carry": carry})
		if slot % 3 == 1:
			var what: String = ["bottle", "can", "melon"][extras.size() % 3]
			var item := func() -> Vector3: return Vector3(_belt_x(belt, slot) + 1.0, y + 0.3, z)
			extras.append({"at": item.call(), "what": what, "carry": item})


static func _shoe() -> ArrayMesh:
	var b := Builder.new(4)
	b.box(Mats.steel(), Transform3D.IDENTITY, Vector3(0.6, 0.1, 0.4), Color.WHITE, 0.02)
	b.lathe(Mats.steel(), Builder.turned(Vector3(0, 0, PI * 0.5), Vector3(0, 0.07, 0)), PackedVector2Array([Vector2(0, -0.35), Vector2(0.06, -0.35), Vector2(0.06, 0.35), Vector2(0, 0.35)]), 10)
	return b.mesh()


## A toothed wheel that turns on its own.
func _gear(at: Vector3, radius: float, spin: float, teeth: int) -> void:
	var b := Builder.new(teeth)
	var facing := Builder.turned(Vector3(PI * 0.5, 0, 0), Vector3.ZERO)
	b.lathe(Mats.steel(), facing, PackedVector2Array([Vector2(radius * 0.25, 0.1), Vector2(radius * 0.25, 0.03), Vector2(radius * 0.8, 0.03), Vector2(radius * 0.85, 0.08), Vector2(radius, 0.08), Vector2(radius, -0.08)]), 28)
	b.lathe(Mats.copper(), facing, PackedVector2Array([Vector2(radius * 0.22, 0.12), Vector2(0, 0.12)]), 14)
	if radius > 0.3:
		for i in teeth:
			var angle := TAU * i / teeth
			b.box(Mats.steel(), Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle), sin(angle), 0) * (radius + 0.06)), Vector3(0.18, TAU * radius / teeth * 0.5, 0.15), Color.WHITE, 0.02)
			if i % 2 == 0:
				b.box(Mats.steel(), Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle), sin(angle), 0) * radius * 0.5), Vector3(radius * 0.7, 0.12, 0.05), Color(1.3, 1.3, 1.3), 0.01)
	var node := b.instance()
	node.position = at
	node.set_meta("spin", spin)
	_rollers.append(node)
	add_child(node)


func _big_wheel(b: Builder) -> void:
	for side: float in [-1.0, 1.0]:
		b.tube(Mats.timber(), Transform3D.IDENTITY, Fantasy.bend(Vector3(side * 0.1, WHEEL.y + 0.2, WHEEL.z - 0.5), Vector3(side * 0.6, 3.0, WHEEL.z - 0.5), Vector3(side * 2.6, 0, WHEEL.z - 0.5), 6), [0.2, 0.2, 0.2, 0.22, 0.24, 0.28, 0.34], 10)
	var w := Builder.new(35)
	var facing := Builder.turned(Vector3(PI * 0.5, 0, 0), Vector3.ZERO)
	var r := WHEEL_RADIUS
	w.lathe(Mats.steel(), facing, PackedVector2Array([Vector2(r - 0.1, 0.09), Vector2(r + 0.1, 0.09), Vector2(r + 0.1, -0.09), Vector2(r - 0.1, -0.09), Vector2(r - 0.1, 0.09)]), 64)
	w.lathe(Mats.copper(), facing, PackedVector2Array([Vector2(0.5, -0.15), Vector2(0.5, 0.12), Vector2(0.3, 0.2), Vector2(0, 0.2)]), 28)
	for i in 8:
		var angle := TAU * i / 8.0
		w.box(Mats.timber(), Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle), sin(angle), 0) * r * 0.55), Vector3(r * 0.95, 0.16, 0.1), Color.WHITE, 0.02)
		w.lathe(Mats.steel(), facing * Builder.at(cos(angle) * r, 0, sin(angle) * r), PackedVector2Array([Vector2(0.14, -0.1), Vector2(0.14, 0.2), Vector2(0, 0.2)]), 12)
		# Plates sit in front of the pins and stay upright as the wheel turns.
		var carry := func() -> Vector3:
			var now := angle - clock * WHEEL_SPEED
			return WHEEL + Vector3(cos(now) * r, sin(now) * r, 0.35)
		spots.append({"at": carry.call(), "size": 0.95, "mode": "drop", "carry": carry})
	_wheel = w.instance()
	_wheel.position = WHEEL
	add_child(_wheel)
	_gear(WHEEL + Vector3(-4.6, -3.6, -0.6), 1.3, -0.9, 20)
	_gear(WHEEL + Vector3(4.6, -3.6, -0.6), 1.3, 0.9, 20)


func _pendulum(b: Builder, pivot: Vector3) -> void:
	var rod := Builder.new(36)
	rod.box(Mats.steel(), Builder.at(0, -ARM * 0.5, 0), Vector3(0.09, ARM, 0.09))
	rod.lathe(Mats.steel(), Builder.turned(Vector3(PI * 0.5, 0, 0), Vector3.ZERO), PackedVector2Array([Vector2(0, -0.2), Vector2(0.2, -0.2), Vector2(0.2, 0.2), Vector2(0, 0.2)]), 16)
	rod.lathe(Mats.copper(), Builder.turned(Vector3(PI * 0.5, 0, 0), Vector3(0, -ARM, 0)), PackedVector2Array([Vector2(0.22, -0.08), Vector2(0.22, 0.1), Vector2(0, 0.12)]), 18)
	var node := rod.instance()
	node.position = pivot
	add_child(node)
	var phase := pivot.x * 0.7 + pivot.z
	_pendulums.append({"node": node, "phase": phase})
	var carry := func() -> Vector3:
		var angle := _swing(phase)
		return pivot + Vector3(sin(angle) * ARM, -cos(angle) * ARM, 0.3)
	spots.append({"at": carry.call(), "size": 0.85, "mode": "drop", "carry": carry})
	b.box(Mats.timber(), Builder.at(pivot.x, pivot.y + 0.15, pivot.z), Vector3(2.4, 0.3, 0.4), Color.WHITE, 0.03)
	for side: float in [-1.0, 1.0]:
		b.box(Mats.steel(), Builder.at(pivot.x + side * 0.9, pivot.y + 1.8, pivot.z), Vector3(0.06, 3.2, 0.06))


## Stone walls, curved ribs, and a roof with open skylights that let the sun in.
func _building(b: Builder) -> void:
	b.box(Mats.paving(), Builder.at(0, -0.15, -7.0), Vector3(HALF_WIDTH * 2.0, 0.3, 32.0))
	var boards := Mats.siding(Color("55497a"))
	var stones := Mats.painted_stone(Color("7f9aa0"))
	b.box(stones, Builder.at(0, PEAK * 0.5, BACK - 0.1), Vector3(HALF_WIDTH * 2.0, PEAK, 0.2), Color.WHITE, 0.02, true)
	for side: float in [-1.0, 1.0]:
		b.box(stones, Builder.at(side * HALF_WIDTH, WALL * 0.5, -7.0), Vector3(0.2, WALL, 32.0), Color.WHITE, 0.02, true)
		for i in 4:
			_stained_glass(b, Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * (HALF_WIDTH - 0.14), 3.6, -17.8 + i * 4.4)), 2.0, 4.0, i)
	for x: float in [-9.0, 9.0]:
		_stained_glass(b, Builder.at(x, 5.0, BACK + 0.04), 2.4, 4.0, int(x > 0.0))
	var slope := atan2(PEAK - WALL, HALF_WIDTH)
	var run := Vector2(HALF_WIDTH, PEAK - WALL).length()
	for i in 7:
		var z := BACK + 1.0 + i * 4.4
		for side: float in [-1.0, 1.0]:
			var tilt_side := Basis(Vector3.BACK, -side * slope)
			# Curved ribs, like the inside of a ship turned over.
			var foot := side * (HALF_WIDTH - 0.3)
			b.tube(Mats.timber(), Transform3D.IDENTITY, Fantasy.bend(Vector3(foot, 0, z), Vector3(foot, PEAK - 0.8, z), Vector3(0, PEAK - 0.1, z), 12), [0.36, 0.3, 0.26, 0.24, 0.23, 0.22, 0.22, 0.22, 0.22, 0.22, 0.22, 0.22, 0.24], 10)
			# Panels leave a gap between trusses near the ridge.
			b.box(boards, Transform3D(tilt_side, Vector3(side * HALF_WIDTH * 0.68, lerpf(PEAK, WALL, 0.68) + 0.25, z + 2.2)), Vector3(run * 0.66, 0.12, 4.4), Color(0.7, 0.7, 0.7), 0.02)
			b.box(boards, Transform3D(tilt_side, Vector3(side * HALF_WIDTH * 0.18, lerpf(PEAK, WALL, 0.18) + 0.25, z + 0.9)), Vector3(run * 0.37, 0.12, 1.8), Color(0.7, 0.7, 0.7), 0.02)
	for place: Vector3 in [Vector3(-4.5, 6.6, -9.5), Vector3(4.5, 6.6, -9.5), Vector3(0, 6.4, -1.0)]:
		b.box(Mats.steel(), Builder.at(place.x, place.y + 1.2, place.z), Vector3(0.03, 2.0, 0.03))
		b.lathe(Mats.paint(Color("3f5f58")), Builder.at(place.x, place.y, place.z), PackedVector2Array([Vector2(0.5, 0), Vector2(0.42, 0.12), Vector2(0.12, 0.28), Vector2(0, 0.3)]), 24)
		b.lathe(Mats.glowing(Color("ffd79a"), 3.0), Builder.at(place.x, place.y - 0.02, place.z), PackedVector2Array([Vector2(0, -0.08), Vector2(0.13, 0), Vector2(0, 0.1)]), 14)
		var light := OmniLight3D.new()
		light.position = place + Vector3(0, -0.3, 0)
		light.light_color = Color("ffcf94")
		light.light_energy = 5.0
		light.omni_range = 14.0
		add_child(light)


## A tall pointed window of colored glass with stone bars.
func _stained_glass(b: Builder, at: Transform3D, wide: float, high: float, pick: int) -> void:
	var glass: Color = [Color("8f6fd0"), Color("4fb8a0"), Color("e0b070")][pick % 3]
	Fantasy.arch(b, at, wide, high, Mats.glowing(glass, 1.1), Mats.stone(), 0.16)
	var middle := at * Builder.at(0, high * 0.6, 0.03)
	b.lathe(Mats.glowing(glass.lightened(0.5), 1.5), middle * Builder.turned(Vector3(PI * 0.5, 0, 0), Vector3.ZERO), PackedVector2Array([Vector2(wide * 0.26, 0), Vector2(0, 0.02)]), 20)
	b.tube(Mats.stone(), at, [Vector3(0, 0, 0.04), Vector3(0, high * 0.6 - wide * 0.27, 0.04)], [0.06, 0.06], 6)
	for y: float in [0.16, 0.32]:
		b.tube(Mats.stone(), at, [Vector3(-wide * 0.5, high * y, 0.04), Vector3(wide * 0.5, high * y, 0.04)], [0.05, 0.05], 6)
	var ring: Array[Vector3] = []
	var radii: Array[float] = []
	for i in 17:
		ring.append(Vector3(cos(TAU * i / 16.0) * wide * 0.27, high * 0.6 + sin(TAU * i / 16.0) * wide * 0.27, 0.05))
		radii.append(0.06)
	b.tube(Mats.stone(), at, ring, radii, 6)


func _clutter(b: Builder) -> void:
	for x: float in [-6.8, -5.7, 6.2]:
		Props.barrel(b, Builder.at(x, 0, -4.6 + absf(x) * 0.1))
	Props.stump(b, Vector3(4.6, 0, -4.4), 0.55, 1.0)
	Fantasy.cauldron(b, Vector3(-3.4, 0, -4.6), 0.5)
	Fantasy.cauldron(b, Vector3(7.5, 0, -4.4), 0.6)
	extras.append({"at": Vector3(-6.8, 0.91 + 0.27, -3.92), "what": "bottle"})
	extras.append({"at": Vector3(6.2, 0.91 + 0.25, -3.98), "what": "melon"})
	extras.append({"at": Vector3(4.6, 1.22, -4.4), "what": "can"})
