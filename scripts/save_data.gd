extends RefCounted
## The players, their best scores and settings, and the file they are kept in.
## `best_scores` and the aiming settings are always the current player's.

const VERSION := 2  # of the file's layout
const PATH := "user://save.cfg"
## Where earlier versions of the game saved. These are read once and left alone,
## so an older build still finds its scores.
const OLD_SAVE := "Dusk Range/settings.cfg"  # beside our folder, from before the rename
const UNVERSIONED_SAVE := "user://settings.cfg"
## Where scores were saved when there were only three levels.
const OLD_SCORE_KEYS := {"Dusk Range": "level1", "Harbor Street": "level2", "Long Ridge": "level3"}

## What each setting can be, in the order the settings screen steps through them.
const CHOICES := {
	"volume": [0, 25, 50, 75, 100],
	"high_quality": [false, true],
	"fullscreen": [false, true],
	"stick_speed": [60, 80, 100, 125, 150],
	"aim_assist": ["Off", "Low", "Normal", "High"],
	"crosshair_size": ["Small", "Normal", "Large", "Huge"],
	"crosshair_color": ["Lime", "Yellow", "Pink", "Aqua"],
}
## Settings that each player has their own of. The rest are shared.
const PERSONAL: Array[String] = ["stick_speed", "aim_assist", "crosshair_size", "crosshair_color"]
## Where the shared settings are kept in the file: section and key. Files from
## before there were players kept the personal ones this way too.
const KEYS := {
	"volume": ["sound", "effects"],
	"high_quality": ["graphics", "high"],
	"fullscreen": ["graphics", "fullscreen"],
	"stick_speed": ["aim", "stick_speed"],
	"aim_assist": ["aim", "assist"],
	"crosshair_size": ["crosshair", "size"],
	"crosshair_color": ["crosshair", "color"],
}

var best_scores := []  # one per level, in the order of the titles
var volume := 100  # of the sound effects, in percent
var high_quality := true
var fullscreen := false
var stick_speed := 100  # in percent
var aim_assist := "Normal"
var crosshair_size := "Normal"
var crosshair_color := "Lime"
var path := PATH  # the tests save elsewhere

## Each is {"name", "scores": {level key: score}, and the PERSONAL settings}.
## There is always at least one. An empty name means nobody has claimed it yet.
var players: Array[Dictionary] = []
var player := 0  # whose turn it is, as an index into players

var _titles: Array
var _found_version := VERSION  # of the file that was loaded
var _loaded_from := ""


## Scores are saved under level titles, so pass every level's title.
func _init(titles: Array) -> void:
	_titles = titles
	best_scores.resize(titles.size())
	_clear()


## Resets the shared settings and the current player's own. Graphics and full
## screen start differently on a Steam Deck and a Linux PC.
func reset_settings() -> void:
	volume = 100
	high_quality = OS.get_environment("SteamDeck") != "1"
	fullscreen = OS.has_feature("linux")
	stick_speed = 100
	aim_assist = "Normal"
	crosshair_size = "Normal"
	crosshair_color = "Lime"


## Clears the current player's scores.
func reset_scores() -> void:
	best_scores.fill(0)


## Adds a player and switches to them. The first one named takes over the
## unclaimed player, along with any scores saved before there were players.
func add_player(player_name: String) -> void:
	_store_player()
	if players.size() == 1 and players[0]["name"] == "":
		players[0]["name"] = player_name
		_show_player(0)
		return
	players.append(_new_player(player_name))
	_show_player(players.size() - 1)


func select_player(index: int) -> void:
	_store_player()
	_show_player(index)


## Moves a setting along its choices, wrapping around at either end.
func change(setting: String, by: int) -> void:
	var choices: Array = CHOICES[setting]
	set(setting, choices[posmod(choices.find(get(setting)) + by, choices.size())])


## Reads the save, or its backup if the save is damaged. Failing both, takes
## over the file of an earlier version of the game, the first of `older` found.
func load_file(from := path, older := _older_paths()) -> void:
	_clear()
	for candidate: String in [from, _backup(from)]:
		var file := _read(candidate)
		if file:
			_loaded_from = candidate
			_load_current(file)
			return
	for candidate: String in older:
		var file := ConfigFile.new()
		if FileAccess.file_exists(candidate) and file.load(candidate) == OK:
			_load_unversioned(file)
			return


func save_file() -> void:
	if _found_version > VERSION and not _may_save_over(_found_version):
		return
	_found_version = VERSION  # from here on the file is ours
	_store_player()
	var file := ConfigFile.new()
	file.set_value("save", "version", VERSION)
	file.set_value("save", "player", player)
	for setting: String in KEYS:
		if setting not in PERSONAL:
			file.set_value(KEYS[setting][0], KEYS[setting][1], get(setting))
	for i in players.size():
		for key: String in players[i]:
			file.set_value("player%d" % i, key, players[i][key])
	# Write beside the save and swap it in, so that a crash or power cut while
	# writing leaves the last save whole.
	var fresh := path + ".new"
	if file.save(fresh) != OK:
		push_warning("Could not save the best scores and settings.")
		return
	# A damaged save must not replace a good backup.
	if _read(path):
		DirAccess.copy_absolute(path, _backup(path))
	if DirAccess.rename_absolute(fresh, path) != OK:
		push_warning("Could not save the best scores and settings.")


## Keeps the score if it beats the level's best, and says whether it did.
func record(level_index: int, score: int) -> bool:
	if score <= best_scores[level_index]:
		return false
	best_scores[level_index] = score
	return true


## The save on disk comes from a newer version of the game (a higher `version`
## than ours), which may hold things we don't understand and would drop. Keeps a
## copy of the file that was loaded, and returns whether that worked.
func _may_save_over(version: int) -> bool:
	if DirAccess.copy_absolute(_loaded_from, "%s.v%d" % [path, version]) == OK:
		return true
	push_warning("Not saving: could not keep a copy of the newer save.")
	return false


func _backup(of: String) -> String:
	return of + ".bak"


func _older_paths() -> Array:
	return [UNVERSIONED_SAVE, OS.get_user_data_dir().get_base_dir().path_join(OLD_SAVE)]


## The file at this path, or null if it is missing or damaged.
func _read(from: String) -> ConfigFile:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(from) or file.load(from) != OK:
		return null
	# An emptied file loads without complaint, so look for the version too.
	return file if file.has_section_key("save", "version") else null


func _load_current(file: ConfigFile) -> void:
	_found_version = file.get_value("save", "version")
	for setting: String in KEYS:
		if setting not in PERSONAL:
			_take(setting, file.get_value(KEYS[setting][0], KEYS[setting][1], get(setting)))
	players.clear()
	while file.has_section("player%d" % players.size()):
		var section := "player%d" % players.size()
		var loaded := _new_player("")
		for key: String in file.get_section_keys(section):
			loaded[key] = file.get_value(section, key)
		players.append(loaded)
	if players.is_empty():
		players.append(_new_player(""))
	_show_player(clampi(file.get_value("save", "player", 0), 0, players.size() - 1))


## A file from before there were players: everything goes to the first one.
func _load_unversioned(file: ConfigFile) -> void:
	for i in _titles.size():
		var title: String = _titles[i]
		var old: int = file.get_value("scores", OLD_SCORE_KEYS.get(title, ""), 0) if OLD_SCORE_KEYS.has(title) else 0
		best_scores[i] = file.get_value("scores", title.to_snake_case(), old)
	for setting: String in KEYS:
		_take(setting, file.get_value(KEYS[setting][0], KEYS[setting][1], get(setting)))
	_store_player()


## Applies a value read from a file. One from a hand-edited or newer file that
## is not among the choices is ignored.
func _take(setting: String, value: Variant) -> void:
	if value in CHOICES[setting]:
		set(setting, value)


func _clear() -> void:
	_found_version = VERSION
	reset_settings()
	players = [_new_player("")]
	_show_player(0)


func _new_player(player_name: String) -> Dictionary:
	return {"name": player_name, "scores": {}, "stick_speed": 100, "aim_assist": "Normal",
		"crosshair_size": "Normal", "crosshair_color": "Lime"}


## Copies the current player's scores and settings back into `players`.
func _store_player() -> void:
	# Merged, so that scores for levels this build does not have are kept.
	for i in _titles.size():
		players[player]["scores"][_titles[i].to_snake_case()] = best_scores[i]
	for setting in PERSONAL:
		players[player][setting] = get(setting)


func _show_player(index: int) -> void:
	player = index
	for i in _titles.size():
		best_scores[i] = players[index]["scores"].get(_titles[i].to_snake_case(), 0)
	var defaults := _new_player("")
	for setting in PERSONAL:
		set(setting, defaults[setting])
		_take(setting, players[index][setting])
