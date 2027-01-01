extends Control
## Draws the crosshair, score, combo meter, popups and menu screens.

const CREAM := Color("fff0cf")
const INK := Color("14181f")
const CORAL := Color("ff7355")
const LIME := Color("b6ff2e")
const SKY := Color("8fc1ff")
const GOLD := Color("ffc531")
const CARDS_PER_ROW := 4
## The crosshair settings. No white or blue, which mean "on a target" and
## "don't shoot".
const CROSSHAIR_COLORS := {"Lime": LIME, "Yellow": Color("ffe81f"), "Pink": Color("ff4fd8"), "Aqua": Color("1fffd0")}
const CROSSHAIR_SCALES := {"Small": 0.7, "Normal": 1.0, "Large": 1.35, "Huge": 1.75}

var game: Node  # main.gd
var _popups: Array[Dictionary] = []
var _kick := 0.0
var _notice := ""
var _notice_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, delta * 6.0)
	_notice_left = maxf(0.0, _notice_left - delta)
	for popup in _popups:
		popup["age"] += delta
	_popups = _popups.filter(func(popup: Dictionary) -> bool: return popup["age"] < 0.8)
	queue_redraw()


func kick() -> void:
	_kick = 1.0


func popup(text: String, at: Vector2, color: Color) -> void:
	_popups.append({"text": text, "at": at, "color": color, "age": 0.0})


func clear_popups() -> void:
	_popups.clear()
	_notice_left = 0.0


func show_notice(text: String, seconds: float) -> void:
	_notice = text
	_notice_left = seconds


func _draw() -> void:
	match game.state:
		game.State.TITLE:
			_title_screen()
			_menu()
		game.State.LEVEL_SELECT:
			_level_screen()
		game.State.CONFIRM_QUIT:
			_panel("QUIT THE GAME?", [])
			_menu()
		game.State.SETTINGS:
			_settings_screen()
		game.State.CONFIRM_RESET:
			_panel("ARE YOU SURE?", ["This cannot be undone."])
			_menu()
		game.State.COUNTDOWN:
			_playing_hud()
			_centered(str(ceili(game.countdown)), size.y * 0.5, 130, CREAM)
			_centered(game.level.tip, size.y * 0.5 + 62, 30, CREAM)
		game.State.PLAYING:
			_playing_hud()
		game.State.PAUSED:
			_panel("PAUSED", [])
			_menu()
			_centered("G or X: graphics high or fast", size.y - 30, 22, CREAM)
		game.State.RESULTS:
			var rules: RefCounted = game.rules
			_panel("NEW BEST!" if game.new_best else "TIME!", [
				"Score  %d" % rules.score,
				"Accuracy  %d%%" % rules.accuracy(),
				"Longest streak  %d" % rules.best_streak,
				"Best score  %d" % game.saved.best_scores[game.level_index],
			])
			if game.results_ready():
				_menu()
	# The settings fill the screen, and show their own values.
	if _notice_left > 0.0 and game.state != game.State.SETTINGS:
		# Below the buttons while a menu is up, so it does not cover the heading.
		_centered(_notice, 160 if game.menu == null else size.y - 70, 36, CREAM)


func _playing_hud() -> void:
	var rules: RefCounted = game.rules
	if game.level.mark_targets:
		_markers()
	if game.scoped:
		_scope()
	_pause_button()
	_plate(Rect2(24, 22, 236, 82))
	_text("SCORE", Vector2(42, 48), 17, CREAM)
	_text(str(rules.score), Vector2(42, 90), 38, CREAM)

	var seconds := ceili(game.time_left)
	_plate(Rect2(size.x * 0.5 - 62, 22, 124, 82))
	_centered(str(seconds), 82, 54, CORAL if seconds <= 10 else CREAM)

	var left := size.x - 260.0
	_plate(Rect2(left, 22, 236, 82))
	_text("x%d" % rules.multiplier(), Vector2(left + 18, 80), 48, GOLD)
	var filled: int = rules.streak % rules.HITS_PER_MULTIPLIER
	if rules.multiplier() == rules.MAX_MULTIPLIER:
		filled = rules.HITS_PER_MULTIPLIER
	for i in rules.HITS_PER_MULTIPLIER:
		draw_circle(Vector2(left + 108 + i * 25, 63), 8, GOLD if i < filled else Color(CREAM, 0.22))

	for item in _popups:
		var age: float = item["age"]
		var color: Color = item["color"]
		_text(item["text"], item["at"] + Vector2(22, -22 - age * 55), 30, Color(color, 1.0 - age / 0.8))
	if not game.scoped:
		_crosshair(game.crosshair)


## A magnified circle around the aim point, with a thin reticle and range ticks.
func _scope() -> void:
	var at: Vector2 = game.crosshair
	var hole: float = size.y * game.Lens.RADIUS
	var circle := PackedVector2Array()
	var picture := PackedVector2Array()
	for i in 96:
		var out := Vector2.from_angle(TAU * i / 96.0)
		circle.append(at + out * hole)
		picture.append(Vector2(0.5, 0.5) + out * 0.5)
	draw_colored_polygon(circle, Color.WHITE, picture, game.lens.get_texture())
	for i in 6:
		draw_arc(at, hole - i * 4.0, 0, TAU, 96, Color(0, 0, 0, 0.4 - i * 0.065), 5.0, true)
	draw_arc(at, hole + 5.0, 0, TAU, 96, Color.BLACK, 12.0, true)
	var line := Color(0.03, 0.03, 0.03, 0.9)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(at + direction * 14.0, at + direction * hole, line, 2.0, true)
		draw_line(at + direction * hole * 0.6, at + direction * hole, line, 7.0, true)
		for i in range(1, 4):
			var tick := at + direction * (14.0 + i * 30.0)
			var across := direction.orthogonal() * 6.0
			draw_line(tick - across, tick + across, line, 2.0, true)
	var color := _aim_color()
	if game.over_no_shoot:
		_text("DON'T SHOOT", at + Vector2(-72, 76), 24, SKY)
	var scale_by: float = CROSSHAIR_SCALES[game.saved.crosshair_size]
	draw_circle(at, 5.0 * scale_by + _kick * 3.0, INK)
	draw_circle(at, 3.2 * scale_by + _kick * 3.0, color)


## Small pointers above distant targets that have just appeared.
func _markers() -> void:
	for target in game.targets.get_children():
		if not target.can_be_hit() or target.what != "" or target.age > 2.5:
			continue
		var above: Vector3 = target.global_position + Vector3.UP * target.radius * 1.5
		var at: Vector2 = game.camera.unproject_position(above) - Vector2(0, 8)
		var fade := clampf((2.5 - target.age) * 2.0, 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([at, at + Vector2(-13, -20), at + Vector2(13, -20)]), Color(INK, fade))
		draw_colored_polygon(PackedVector2Array([at - Vector2(0, 5), at + Vector2(-8, -17), at + Vector2(8, -17)]), Color(GOLD, fade))


## The chosen color, unless what is under the crosshair overrides it.
func _aim_color() -> Color:
	if game.over_target:
		return Color.WHITE
	if game.over_no_shoot:
		return SKY
	return CROSSHAIR_COLORS[game.saved.crosshair_color]


func _crosshair(at: Vector2) -> void:
	_reticle(at, _aim_color(), _kick)
	if game.over_no_shoot:
		_text("DON'T SHOOT", at + Vector2(-72, 76), 24, SKY)


## The crosshair itself, at the chosen size.
func _reticle(at: Vector2, color: Color, kick_by := 0.0) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * CROSSHAIR_SCALES[game.saved.crosshair_size])
	var ring := 27.0 + kick_by * 12.0
	draw_arc(Vector2.ZERO, ring, 0, TAU, 48, INK, 9, true)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(direction * (ring - 13), direction * (ring + 17), INK, 10)
		draw_line(direction * (ring - 11), direction * (ring + 15), color, 5)
	draw_arc(Vector2.ZERO, ring, 0, TAU, 48, color, 4.5, true)
	draw_circle(Vector2.ZERO, 6, INK)
	draw_circle(Vector2.ZERO, 4, color)
	draw_set_transform(Vector2.ZERO)


func _settings_screen() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.62))
	_centered("SETTINGS", size.y * 0.5 - 312, 60, GOLD)
	_menu()
	# A sample beside the crosshair rows.
	var row: Rect2 = game.menu.rect(3, size)
	var at := Vector2(row.end.x + 120, row.end.y)
	_plate(Rect2(at - Vector2(90, 90), Vector2(180, 180)))
	_reticle(at, CROSSHAIR_COLORS[game.saved.crosshair_color])
	_centered("Click to change, or use left and right", size.y - 18, 24, CREAM)


func _title_screen() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.35))
	var middle := size * 0.5
	_centered("TARGET PRACTICE", 118, 76, CREAM)
	draw_rect(Rect2(0, 156, size.x, 190), Color(INK, 0.55))
	_round_icon(Vector2(middle.x - 400, 232), Color("d8281e"), Color("f7f4ec"), "10 / 25 / 50")
	_round_icon(Vector2(middle.x - 230, 232), Color("ff7a00"), Color("1b1d22"), "75, moving")
	_round_icon(Vector2(middle.x - 60, 232), Color("ffc400"), Color("1b1d22"), "200, quick")
	_text("Bottles, cans", Vector2(middle.x + 50, 212), 22, CREAM)
	_text("and melons: 30-40", Vector2(middle.x + 50, 240), 22, CREAM)
	_text("Lanterns: 60", Vector2(middle.x + 50, 274), 22, CREAM)
	var at := Vector2(middle.x + 380, 232)
	draw_rect(Rect2(at - Vector2(50, 50), Vector2(100, 100)), Color("f7f4ec"))
	draw_rect(Rect2(at - Vector2(45, 45), Vector2(90, 90)), Color("1f5fbf"))
	draw_line(at + Vector2(-34, -34), at + Vector2(34, 34), Color("f7f4ec"), 14)
	draw_line(at + Vector2(-34, 34), at + Vector2(34, -34), Color("f7f4ec"), 14)
	_label("DON'T SHOOT", at + Vector2(0, 84), 22)


func _level_screen() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.35))
	_centered("CHOOSE A LEVEL", 118, 60, CREAM)
	var back := back_rect()
	var pointed: bool = back.has_point(game.crosshair)
	_plate(back)
	_label("Back", back.get_center() + Vector2(0, 11), 30)
	if pointed:
		draw_rect(back, GOLD, false, 4.0)
	for i in game.LEVELS.size():
		var card := card_rect(i)
		var chosen: bool = i == game.level_index
		draw_rect(card, Color(INK, 0.85 if chosen else 0.6))
		draw_rect(card, GOLD if chosen else Color(CREAM, 0.3), false, 4.0 if chosen else 1.5)
		var center := card.get_center().x
		_label("%d.  %s" % [i + 1, game.LEVELS[i].TITLE], Vector2(center, card.position.y + 36), 26)
		_label(game.LEVELS[i].BLURB, Vector2(center, card.position.y + 65), 19)
		_label("Best  %d" % game.saved.best_scores[i],Vector2(center, card.position.y + 94), 19)
	_centered("Click a level, or use the arrows or D-pad, then A", size.y - 36, 26, GOLD)


func card_rect(index: int) -> Rect2:
	var card := Vector2(284, 110)
	var gap := 16.0
	var column := index % CARDS_PER_ROW
	var row := index / CARDS_PER_ROW
	var left := size.x * 0.5 + (column - CARDS_PER_ROW * 0.5) * (card.x + gap) + gap * 0.5
	return Rect2(Vector2(left, size.y - 320 + row * (card.y + gap)), card)


## Which level card is at this point, or -1.
func card_at(point: Vector2) -> int:
	for i in game.LEVELS.size():
		if card_rect(i).has_point(point):
			return i
	return -1


func _round_icon(at: Vector2, main: Color, band: Color, label: String) -> void:
	draw_circle(at, 53, Color("15171b"))
	draw_circle(at, 50, main)
	draw_circle(at, 31, band)
	draw_circle(at, 15, main)
	_label(label, at + Vector2(0, 84), 22)


func _label(text: String, at: Vector2, font_size: int) -> void:
	var width := get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(text, at - Vector2(width * 0.5, 0), font_size, CREAM)


## Where to shoot to leave the level screen.
func back_rect() -> Rect2:
	return Rect2(24, 22, 180, 70)


## Where to shoot to pause, for a gun with no pause button.
func pause_rect() -> Rect2:
	return Rect2(size - Vector2(108, 108), Vector2(84, 84))


func _pause_button() -> void:
	var rect := pause_rect()
	var pointed: bool = rect.has_point(game.crosshair)
	_plate(rect)
	for x: float in [24.0, 48.0]:
		draw_rect(Rect2(rect.position + Vector2(x, 24), Vector2(12, 40)), GOLD if pointed else CREAM)


## Darkens the scene and writes the heading above where the menu goes.
func _panel(title: String, lines: Array) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.62))
	var y := size.y * 0.5 - 230.0
	_centered(title, y, 72, GOLD)
	y += 60
	for line: String in lines:
		_centered(line, y, 25, CREAM)
		y += 40


func _menu() -> void:
	var menu: RefCounted = game.menu
	for i in menu.labels.size():
		var rect: Rect2 = menu.rect(i, size)
		var chosen: bool = i == menu.selected
		if menu.headings.has(i):
			_centered(menu.headings[i], rect.position.y - 10, 24, GOLD)
		draw_rect(rect, Color(GOLD, 0.95) if chosen else Color(INK, 0.85))
		draw_rect(rect, CREAM if chosen else Color(CREAM, 0.45), false, 4.0 if chosen else 2.0)
		var font_size := 38 if rect.size.y >= 76 else 28
		_centered(menu.labels[i], rect.get_center().y + font_size * 0.34, font_size, CREAM)


func _plate(rect: Rect2) -> void:
	draw_rect(rect, Color(INK, 0.78))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), GOLD)


func _text(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(INK, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _centered(text: String, y: float, font_size: int, color: Color) -> void:
	var width := get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(text, Vector2((size.x - width) * 0.5, y), font_size, color)
