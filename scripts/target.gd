extends Node3D
## One target or bonus item. Targets appear, wait, and remove themselves.

## Everything round is worth shooting. The only square thing is the no-shoot panel.
enum Kind { STANDARD, GOLD, FLYER, NO_SHOOT, BONUS }

const Mats := preload("res://scripts/materials.gd")
const Builder := preload("res://scripts/mesh_builder.gd")
const Props := preload("res://scripts/props.gd")

const RISE_TIME := 0.25
const BONUS_RADIUS := {"bottle": 0.27, "can": 0.26, "melon": 0.32, "lantern": 0.32}
const BONUS_COLOR := {"bottle": Color("4fa86c"), "can": Color("39b0a5"), "melon": Color("e2483f"), "lantern": Color("ffb45e")}

static var _meshes := {}

var kind: int = Kind.STANDARD
var radius := 0.8
var lifetime := 2.5
var age := 0.0
var alive := true
var velocity := Vector3.ZERO
var start := Vector3.ZERO
var moving := Vector3.ZERO  # how it moved in the last frame, in meters per second
var mode := "rise"
var what := ""
var gravity := 0.0

## The level's own record of this place. Levels with machinery or water keep
## changing its "at", and the target follows.
var _place := {}
var _hinge := Node3D.new()
var _model := MeshInstance3D.new()
var _fall := 0.0


## Puts a target at one of a level's spots.
func setup(new_kind: int, spot: Dictionary, size_scale: float, seconds: float) -> void:
	kind = new_kind
	mode = spot["mode"]
	radius = spot["size"] * size_scale
	lifetime = seconds
	_place = spot
	start = spot["at"]
	position = start


## "from", "velocity", "seconds" and "size", plus "gravity" for a lobbed clay.
func setup_flyer(path: Dictionary) -> void:
	kind = Kind.FLYER
	mode = "lob" if path.has("gravity") else "fly"
	radius = path["size"]
	velocity = path["velocity"]
	gravity = path.get("gravity", 0.0)
	lifetime = path["seconds"]
	start = path["from"]
	position = start


func setup_bonus(item: Dictionary) -> void:
	kind = Kind.BONUS
	mode = "still"
	what = item["what"]
	radius = BONUS_RADIUS[what] * item.get("scale", 1.0)
	lifetime = INF
	_place = item
	start = item["at"]
	position = start
	if what == "lantern":
		var light := OmniLight3D.new()
		light.light_color = Color("ffb061")
		light.light_energy = 3.2
		light.omni_range = 6.5
		light.position.z = 0.35
		add_child(light)


func _ready() -> void:
	add_child(_hinge)
	_hinge.add_child(_model)
	var key := what if kind == Kind.BONUS else str(kind)
	if not _meshes.has(key):
		_meshes[key] = Props.bonus(what) if kind == Kind.BONUS else _build()
	_model.mesh = _meshes[key]
	_model.scale = Vector3.ONE * (radius / BONUS_RADIUS[what] if kind == Kind.BONUS else radius)
	if mode == "flip":
		_hinge.position.y = -radius
		_model.position.y = radius
	elif mode == "drop":
		_hinge.position.y = radius
		_model.position.y = -radius
	elif mode == "swing":
		_hinge.position.x = signf(start.x) * radius
		_model.position.x = -_hinge.position.x
	_pose()


func _process(delta: float) -> void:
	if not alive:
		_fall += delta
		if kind == Kind.BONUS:
			queue_free()
		elif mode == "flip" or mode == "drop":
			position = _place["at"]
			_hinge.rotation.x = -minf(_fall * 7.0, PI * 0.5)
		else:
			_hinge.rotation.x = -minf(_fall * 8.0, PI * 0.5)
			position.y -= delta * (1.0 + _fall * 16.0)
		if _fall > 0.5:
			queue_free()
		return
	age += delta
	if age >= lifetime:
		alive = false
		queue_free()
		return
	var before := position
	_pose()
	moving = (position - before) / maxf(delta, 0.001)


func _pose() -> void:
	if not _place.is_empty():
		start = _place["at"]
		position = start
	match mode:
		"lob":
			position = start + velocity * age + Vector3.DOWN * gravity * age * age * 0.5
			_hinge.scale = Vector3.ONE * maxf(raised(), 0.01)
		"fly":
			position = start + velocity * age + Vector3(0, sin(age * 2.2) * radius * 0.5, 0)
			_hinge.scale = Vector3.ONE * maxf(raised(), 0.01)
		"rise":
			position.y = start.y - (1.0 - raised()) * radius * 2.7
		"flip", "drop":
			_hinge.rotation.x = -(1.0 - raised()) * PI * 0.5
		"swing":
			_hinge.rotation.y = signf(start.x) * (1.0 - raised()) * PI * 0.5


## 0.0 is out of sight, 1.0 is fully up.
func raised() -> float:
	if mode == "still":
		return 1.0
	var up := clampf(age / RISE_TIME, 0.0, 1.0)
	var down := clampf((lifetime - age) / RISE_TIME, 0.0, 1.0)
	return smoothstep(0.0, 1.0, minf(up, down))


func can_be_hit() -> bool:
	return alive and raised() > 0.55


## Distance from center where the ray crosses this target's face, as a fraction
## of its radius. Returns INF when the ray never reaches it.
func hit_offset(origin: Vector3, direction: Vector3) -> float:
	if direction.z >= -0.0001:
		return INF
	var distance := (global_position.z - origin.z) / direction.z
	if distance <= 0.0:
		return INF
	var point := origin + direction * distance
	return Vector2(point.x - global_position.x, point.y - global_position.y).length() / radius


func knock_down() -> void:
	alive = false


## Builds a target one meter in radius, facing +Z.
func _build() -> ArrayMesh:
	var b := Builder.new(kind + 1)
	match kind:
		Kind.STANDARD:
			_bullseye(b, Color("c9241b"), Color("efeade"))
		Kind.GOLD:
			_bullseye(b, Color("f2b705"), Color("1b1d22"))
		Kind.FLYER:
			_bullseye(b, Color("f26a0a"), Color("1b1d22"))
			for side: float in [-1.0, 1.0]:
				b.box(Mats.steel(), Builder.at(side * 1.25, 0, -0.06), Vector3(0.5, 0.12, 0.06))
		Kind.NO_SHOOT:
			b.box(Mats.paint(Color("efeade")), Transform3D.IDENTITY, Vector3(1.8, 1.8, 0.07), Color.WHITE, 0.02)
			b.box(Mats.paint(Color("1b57b0")), Builder.at(0, 0, 0.02), Vector3(1.66, 1.66, 0.07), Color.WHITE, 0.01)
			for turn: float in [-1.0, 1.0]:
				b.box(Mats.paint(Color("efeade")), Builder.turned(Vector3(0, 0, turn * PI * 0.25), Vector3(0, 0, 0.05)), Vector3(1.75, 0.27, 0.05), Color.WHITE, 0.01)
	if mode == "rise" or kind == Kind.STANDARD:
		b.box(Mats.steel(), Builder.at(0, -1.25, -0.08), Vector3(0.14, 1.3, 0.06))
	return b.mesh()


## The color bands match the scoring bands in scoring.gd.
func _bullseye(b: Builder, main: Color, band: Color) -> void:
	var facing := Builder.turned(Vector3(PI * 0.5, 0, 0), Vector3.ZERO)
	b.lathe(Mats.steel(), facing, PackedVector2Array([Vector2(0, -0.06), Vector2(1.0, -0.06), Vector2(1.05, -0.03), Vector2(1.05, 0.04), Vector2(1.02, 0.07), Vector2(0.98, 0.05)]), 48)
	b.lathe(Mats.paint(main), facing, PackedVector2Array([Vector2(0.98, 0.05), Vector2(0.62, 0.05)]), 48)
	b.lathe(Mats.paint(band), facing, PackedVector2Array([Vector2(0.62, 0.05), Vector2(0.3, 0.05)]), 48)
	b.lathe(Mats.paint(main), facing, PackedVector2Array([Vector2(0.3, 0.05), Vector2(0, 0.05)]), 48)
	for i in 4:
		var angle := PI * 0.25 + PI * 0.5 * i
		b.lathe(Mats.steel(), facing * Builder.at(cos(angle) * 0.9, 0.05, sin(angle) * 0.9), PackedVector2Array([Vector2(0.04, 0), Vector2(0.035, 0.02), Vector2(0, 0.025)]), 8)
