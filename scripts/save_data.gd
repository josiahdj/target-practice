extends RefCounted
## The best scores and settings, and the file they are kept in.

const PATH := "user://settings.cfg"
const OLD_SAVE := "Dusk Range/settings.cfg"  # beside our folder, from before the rename
## Where scores were saved when there were only three levels.
const OLD_SCORE_KEYS := {"Dusk Range": "level1", "Harbor Street": "level2", "Long Ridge": "level3"}

var best_scores := []  # one per level, in the order of the titles
var high_quality := true

var _titles: Array


## Scores are saved under level titles, so pass every level's title.
func _init(titles: Array) -> void:
	_titles = titles
	best_scores.resize(titles.size())
	best_scores.fill(0)


func load_file(path := PATH, old_path := OS.get_user_data_dir().get_base_dir().path_join(OLD_SAVE)) -> void:
	var file := ConfigFile.new()
	if file.load(path if FileAccess.file_exists(path) else old_path) == OK:
		for i in _titles.size():
			var title: String = _titles[i]
			var old: int = file.get_value("scores", OLD_SCORE_KEYS.get(title, ""), 0) if OLD_SCORE_KEYS.has(title) else 0
			best_scores[i] = file.get_value("scores", title.to_snake_case(), old)
		high_quality = file.get_value("graphics", "high", high_quality)


func save_file() -> void:
	var file := ConfigFile.new()
	for i in _titles.size():
		file.set_value("scores", _titles[i].to_snake_case(), best_scores[i])
	file.set_value("graphics", "high", high_quality)
	if file.save(PATH) != OK:
		push_warning("Could not save the best scores and settings.")


## Keeps the score if it beats the level's best, and says whether it did.
func record(level_index: int, score: int) -> bool:
	if score <= best_scores[level_index]:
		return false
	best_scores[level_index] = score
	return true
