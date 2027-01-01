extends RefCounted
## The best scores and settings, and the file they are kept in.

const PATH := "user://settings.cfg"
const OLD_SAVE := "Dusk Range/settings.cfg"  # beside our folder, from before the rename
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
## Where each setting is kept in the file: section and key.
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

var _titles: Array


## Scores are saved under level titles, so pass every level's title.
func _init(titles: Array) -> void:
	_titles = titles
	best_scores.resize(titles.size())
	best_scores.fill(0)
	reset_settings()


## Graphics and full screen start differently on a Steam Deck and a Linux PC.
func reset_settings() -> void:
	volume = 100
	high_quality = OS.get_environment("SteamDeck") != "1"
	fullscreen = OS.has_feature("linux")
	stick_speed = 100
	aim_assist = "Normal"
	crosshair_size = "Normal"
	crosshair_color = "Lime"


func reset_scores() -> void:
	best_scores.fill(0)


## Moves a setting along its choices, wrapping around at either end.
func change(setting: String, by: int) -> void:
	var choices: Array = CHOICES[setting]
	set(setting, choices[posmod(choices.find(get(setting)) + by, choices.size())])


func load_file(from := path, old_path := OS.get_user_data_dir().get_base_dir().path_join(OLD_SAVE)) -> void:
	var file := ConfigFile.new()
	if file.load(from if FileAccess.file_exists(from) else old_path) == OK:
		for i in _titles.size():
			var title: String = _titles[i]
			var old: int = file.get_value("scores", OLD_SCORE_KEYS.get(title, ""), 0) if OLD_SCORE_KEYS.has(title) else 0
			best_scores[i] = file.get_value("scores", title.to_snake_case(), old)
		for setting: String in KEYS:
			var value: Variant = file.get_value(KEYS[setting][0], KEYS[setting][1], get(setting))
			# A value from a hand-edited or newer file is ignored.
			if value in CHOICES[setting]:
				set(setting, value)


func save_file() -> void:
	var file := ConfigFile.new()
	for i in _titles.size():
		file.set_value("scores", _titles[i].to_snake_case(), best_scores[i])
	for setting: String in KEYS:
		file.set_value(KEYS[setting][0], KEYS[setting][1], get(setting))
	if file.save(path) != OK:
		push_warning("Could not save the best scores and settings.")


## Keeps the score if it beats the level's best, and says whether it did.
func record(level_index: int, score: int) -> bool:
	if score <= best_scores[level_index]:
		return false
	best_scores[level_index] = score
	return true
