extends RefCounted
## All the scoring rules. Change these numbers to change how the game feels.

const HITS_PER_MULTIPLIER := 5
const MAX_MULTIPLIER := 8
const NO_SHOOT_PENALTY := 100
const BONUS_POINTS := {"bottle": 40, "can": 30, "melon": 30, "lantern": 60}

var score := 0
var streak := 0
var best_streak := 0
var shots := 0
var hits := 0


## offset is 0.0 at dead center and 1.0 at the target's edge.
static func target_points(offset: float) -> int:
	if offset <= 0.3:
		return 50
	if offset <= 0.62:
		return 25
	return 10


func multiplier() -> int:
	return mini(1 + streak / HITS_PER_MULTIPLIER, MAX_MULTIPLIER)


func register_hit(base_points: int) -> int:
	shots += 1
	hits += 1
	streak += 1
	best_streak = maxi(best_streak, streak)
	var gained := base_points * multiplier()
	score += gained
	return gained


func register_miss() -> void:
	shots += 1
	streak = 0


func register_no_shoot() -> void:
	shots += 1
	streak = 0
	score = maxi(0, score - NO_SHOOT_PENALTY)


func accuracy() -> int:
	return 0 if shots == 0 else roundi(100.0 * hits / shots)
