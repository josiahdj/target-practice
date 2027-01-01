extends RefCounted
## A column of large buttons. It can be pointed at and shot, or stepped through
## with the D-pad or arrow keys. hud.gd draws it.

const BUTTON := Vector2(380, 76)
const GAP := 18.0
const FIRST := -10.0  # top of the first button, from the middle of the screen

var labels: Array[String] = []
var selected := 0

var _actions: Array[Callable] = []


## Each entry is a label and what choosing it does. The first starts selected.
func _init(entries: Array) -> void:
	for entry: Array in entries:
		labels.append(entry[0])
		_actions.append(entry[1])


func rect(index: int, screen: Vector2) -> Rect2:
	var at := Vector2((screen.x - BUTTON.x) * 0.5, screen.y * 0.5 + FIRST + index * (BUTTON.y + GAP))
	return Rect2(at, BUTTON)


## Which button is at this point, or -1.
func item_at(point: Vector2, screen: Vector2) -> int:
	for i in labels.size():
		if rect(i, screen).has_point(point):
			return i
	return -1


## Selects the button being pointed at. Pointing elsewhere changes nothing.
func point_at(point: Vector2, screen: Vector2) -> void:
	var index := item_at(point, screen)
	if index >= 0:
		selected = index


func step(by: int) -> void:
	selected = posmod(selected + by, labels.size())


func choose(index: int) -> void:
	if index >= 0:
		_actions[index].call()
