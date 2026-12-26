extends "res://scripts/levels/level.gd"
## Shoot House: four walled castle courtyards. The shooter holds in
## each one, then moves up. Far more panels here must not be shot.

const TITLE := "Shoot House"
const BLURB := "Room by room. Look first."

const ROOMS := 4
const ROOM_SECONDS := 15.0
const HOLD := 10.8           # seconds spent in place before moving up
const LENGTH := 11.0
const FRONT := 4.0           # where the first room starts
const HALF_WIDTH := 6.2
const HIGH := 3.1
const DOORS := [-2.4, 2.6, -1.2, 0.0]  # where each room's exit is


func _init() -> void:
	random.seed = 77
	tip = "Blue squares are everywhere. Look before you shoot."
	flyer_share = 0.0
	wait_scale = 0.72
	no_shoot_from = 5.0
	no_shoot_share = 0.27
	max_no_shoots = 3
	quiet_seconds = 14
	scope_fov = 28.0
	add_sky({
		"top": Color("2464a8"), "horizon": Color("a9cde4"), "cloud_light": Color("fff4e2"), "cloud_dark": Color("8296ad"), "cover": 0.54,
		"sun": Vector3(-46, 34, 0), "sun_color": Color("ffe2b4"), "sun_energy": 1.9, "ambient": 0.45, "exposure": 0.85,
		"fog_color": Color("9dbdd0"), "fog": 0.0015,
	})
	var b := Builder.new(78)
	var end := FRONT - ROOMS * LENGTH
	b.box(Mats.paving(), Builder.at(0, -0.15, (FRONT + end) * 0.5), Vector3(HALF_WIDTH * 2.0 + 0.4, 0.3, FRONT - end + 6.0))
	for room in ROOMS:
		_wall = Mats.painted_stone(PAINT[room % PAINT.size()])
		_room(b, room)
		# Round towers stand outside the corners of each room.
		for side: float in [-1.0, 1.0]:
			Fantasy.tower(b, Vector3(side * (HALF_WIDTH + 1.7), -0.3, _start_of(room + 1) - 0.6), 1.3, 5.2 + (room % 2) * 1.2, [Fantasy.VIOLET, Fantasy.TEAL][(room + int(side > 0.0)) % 2], 1)
	add_child(b.instance())
	add_model(Fantasy.castle(87), Vector3(0, -1, -112), 1.1)
	add_model(Fantasy.old_tree(88, Color("5f8f2e")), Vector3(-15, -0.2, -13), 0.95, 0.4)
	add_model(Fantasy.old_tree(89, Color("6f9a34")), Vector3(15.5, -0.2, -27), 1.0, 1.7)
	add_island(90, Vector3(-46, 46, -110), 10.0, true, Color("7da03a"))
	add_island(91, Vector3(48, 54, -130), 9.0, false, Color("9a5f9c"))
	add_child(Nature.terrain(func(_x: float, _z: float) -> float: return -0.2, Rect2(-90, -130, 180, 150), Vector2i(30, 30), func(_x: float, _z: float) -> float: return 0.4))
	var trees: Array[Vector3] = []
	for i in 90:
		var z := random.randf_range(-110.0, -4.0)
		var x := (random.randf_range(15.0, 50.0)) * (1.0 if i % 2 == 0 else -1.0)
		if z < -52.0:
			x *= random.randf()
			if absf(x) < -z * 0.24:
				continue  # keep the castle in view
		trees.append(Vector3(x, -0.2, z))
	add_pines(trees)


## One wall color per room. Keep clear of target red, gold and no-shoot blue.
const PAINT: Array[Color] = [Color("2a6e68"), Color("4c733c"), Color("6a4674"), Color("2a6e68")]
var _wall: Material


func _start_of(room: int) -> float:
	return FRONT - room * LENGTH


## The room the shooter is standing in, and how far through moving up they are.
func _progress(elapsed: float) -> Vector2:
	var room := clampi(int(elapsed / ROOM_SECONDS), 0, ROOMS - 1)
	var into := elapsed - room * ROOM_SECONDS
	return Vector2(room, clampf((into - HOLD) / (ROOM_SECONDS - HOLD), 0.0, 1.0) if room < ROOMS - 1 else 0.0)


func eye(elapsed: float) -> Vector3:
	var now := _progress(elapsed)
	var room := int(now.x)
	var from_x: float = 0.0 if room == 0 else DOORS[room - 1] * 0.55
	var creep := minf(elapsed - room * ROOM_SECONDS, HOLD) * 0.09
	var here := Vector3(from_x, 1.75, _start_of(room) - 1.0 - creep)
	if now.y <= 0.0:
		return here
	var door := Vector3(DOORS[room], 1.75, _start_of(room + 1) + 1.5)
	var next := Vector3(DOORS[room] * 0.55, 1.75, _start_of(room + 1) - 1.0)
	var bob := Vector3(0, absf(sin(now.y * PI * 5.0)) * 0.035, 0)
	# Line up with the door first, then go through it.
	if now.y < 0.7:
		var t := smoothstep(0.0, 1.0, now.y / 0.7)
		return Vector3(lerpf(here.x, door.x, minf(1.0, t * 1.5)), here.y, lerpf(here.z, door.z, t)) + bob
	return door.lerp(next, smoothstep(0.0, 1.0, (now.y - 0.7) / 0.3)) + bob


func tilt(_elapsed: float) -> Vector2:
	return Vector2(2.0, 0)


## Only the current room, and only while the shooter is holding in it.
func usable(spot: Dictionary, from: Vector3) -> bool:
	var ahead: float = from.z - _start_of(spot["room"])
	return ahead < -0.9 and ahead > -2.02


func _plate(room: int, x: float, y: float, z: float, size: float, mode: String) -> void:
	spots.append({"at": Vector3(x, y, _start_of(room) - z), "size": size, "mode": mode, "room": room})


func _room(b: Builder, room: int) -> void:
	var start := _start_of(room)
	var back := start - LENGTH
	for side: float in [-1.0, 1.0]:
		_side_wall(b, side * HALF_WIDTH, start, back)
		# Plates swing out from brackets on the side walls.
		_plate(room, side * 4.75, 2.25, 7.6 + side * 0.5, 0.6, "swing")
		b.box(Mats.steel(), Builder.at(side * 5.6, 2.95, start - 7.6 - side * 0.5), Vector3(1.4, 0.06, 0.06))
	var door: float = DOORS[room]
	var windows: Array[float] = []
	for x: float in [-4.7, -2.6, 0.2, 2.4, 4.7]:
		if absf(x - door) > 1.75:
			windows.append(x)
	if room == ROOMS - 1:
		windows = [-4.4, -1.5, 1.5, 4.4]
	_partition(b, back, door if room < ROOMS - 1 else INF, windows)
	for x in windows:
		_plate(room, x, 1.92, LENGTH + 0.35, 0.56, "rise")
	var x := -4.8
	while x < 5.0:
		if absf(x - door) > 1.0:
			_plate(room, x, HIGH + 0.62, LENGTH + 0.35, 0.62, "rise")
		x += 2.4

	# Cover in the middle of the room, clear of the way to the door.
	for place: float in [-3.6, 0.1, 3.7]:
		if absf(place - door) < 1.7:
			continue
		var z := start - 6.9
		match (room + int(place > 0.0)) % 3:
			0:
				Fantasy.stone_wall(b, Vector3(place, 0, z), 1.9, -0.1, 0.9, Color("4d7a2a"))
			1:
				for i in 3:
					Props.stump(b, Vector3(place - 0.8 + i * 0.8, 0, z), 0.42, 0.93)
			2:
				for i in 3:
					Props.barrel(b, Builder.at(place - 0.72 + i * 0.72, 0, z))
		_plate(room, place, 1.62, 7.65, 0.58, "rise")
		var top := 1.0 if (room + int(place > 0.0)) % 3 == 0 else 0.93
		var what: String = ["bottle", "can", "melon"][extras.size() % 3]
		extras.append({"at": Vector3(place + 0.72, top + {"bottle": 0.27, "can": 0.2, "melon": 0.25}[what] * 0.75, z), "what": what, "scale": 0.75})


## A solid stretch of stone wall.
func _sheet(b: Builder, x: float, y: float, z: float, wide: float, high: float) -> void:
	b.box(_wall, Builder.at(x, y, z), Vector3(wide, high, 0.3), Color.WHITE, 0.002, true)


## Castle walls with battlements, round pillars and ivy.
func _side_wall(b: Builder, x: float, start: float, back: float) -> void:
	var side := signf(x)
	b.box(_wall, Builder.at(x + side * 0.15, HIGH * 0.5, (start + back) * 0.5), Vector3(0.3, HIGH, LENGTH), Color.WHITE, 0.002, true)
	for i in 8:
		var z := start - (i + 0.5) * LENGTH / 8.0
		b.box(Mats.stone(), Builder.at(x + side * 0.15, HIGH + 0.3, z), Vector3(0.45, 0.65, 0.8), Color(0.95, 1.1, 1.1), 0.12)
	for i in 3:
		var foot := Vector3(x, -0.1, start - 1.8 - i * 3.7)
		b.tube(Mats.stone(), Transform3D.IDENTITY, [foot, foot + Vector3(0, 0.3, 0), foot + Vector3(0, HIGH * 0.6, 0), foot + Vector3(0, HIGH - 0.1, 0), foot + Vector3(0, HIGH + 0.1, 0)], [0.42, 0.28, 0.24, 0.26, 0.42], 14, Color(0.95, 1.1, 1.1))
		var drop := random.randf_range(0.7, 1.3)
		Fantasy.foliage(b, Vector3(x - side * 0.1, HIGH - drop * 0.6, foot.z - 1.7), Vector3(0.12, drop, random.randf_range(0.4, 0.8)), 55, Color("4d7a2a"), 0.2)


func _partition(b: Builder, z: float, door: float, windows: Array[float]) -> void:
	# Cut the wall into columns: solid, window or doorway.
	var openings: Array[Dictionary] = []
	for x in windows:
		openings.append({"x": x, "half": 0.78, "low": 1.22, "high": 2.62})
	if door != INF:
		openings.append({"x": door, "half": 0.85, "low": 0.0, "high": 2.75})
	openings.sort_custom(func(one: Dictionary, two: Dictionary) -> bool: return one["x"] < two["x"])
	var at := -HALF_WIDTH
	for opening in openings + [{"x": HALF_WIDTH, "half": 0.0}]:
		var left: float = opening["x"] - opening["half"]
		if left - at > 0.02:
			_sheet(b, (at + left) * 0.5, HIGH * 0.5, z, left - at, HIGH)
		if opening["half"] > 0.0:
			var wide: float = opening["half"] * 2.0
			var low: float = opening["low"]
			var high: float = opening["high"]
			_sheet(b, opening["x"], (high + HIGH) * 0.5, z, wide, HIGH - high)
			if low > 0.0:
				_sheet(b, opening["x"], low * 0.5, z, wide, low)
			Fantasy.rounded_hole(b, Vector3(opening["x"], low, z + 0.14), wide, high - low, _wall, low > 0.0)
		at = opening["x"] + opening["half"]
	var x := -HALF_WIDTH
	while x < HALF_WIDTH - 0.1:
		var long := minf(random.randf_range(0.8, 1.3), HALF_WIDTH - x)
		b.box(Mats.stone(), Builder.at(x + long * 0.5, HIGH + 0.04, z), Vector3(long - 0.03, 0.18, 0.5), Color(0.95, 1.1, 1.1), 0.06)
		x += long
	if door != INF:
		var sign := Label3D.new()
		sign.text = "ROOM %d" % (int((FRONT - z) / LENGTH) + 1)
		sign.font_size = 96
		sign.pixel_size = 0.0028
		sign.modulate = Color("fff0cf")
		sign.outline_size = 18
		sign.outline_modulate = Color("1b2026")
		sign.position = Vector3(door, 2.93, z + 0.27)
		add_child(sign)
