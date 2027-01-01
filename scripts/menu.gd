extends RefCounted
## A column of large buttons. It can be pointed at and shot, or stepped through
## with the D-pad or arrow keys. hud.gd draws it.

var button := Vector2(380, 76)
var gap := 18.0
var top := -10.0  # top of the first button, from the middle of the screen
var headings := {}  # button index to the heading written above it
var heading_space := 38.0
var labels: Array[String] = []
var selected := 0

var _actions: Array[Callable] = []
var _steps: Array[Callable] = []


## Each entry is a label and what choosing it does. An entry holding a value has
## a third part, which left and right call with -1 or 1. The first starts selected.
func _init(entries: Array) -> void:
	for entry: Array in entries:
		labels.append(entry[0])
		_actions.append(entry[1])
		_steps.append(entry[2] if entry.size() > 2 else Callable())


func rect(index: int, screen: Vector2) -> Rect2:
	var at := Vector2((screen.x - button.x) * 0.5, screen.y * 0.5 + top + index * (button.y + gap))
	for under: int in headings:
		if under <= index:
			at.y += heading_space
	return Rect2(at, button)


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


## Steps the value of the selected button, if it has one.
func adjust(by: int) -> void:
	if _steps[selected].is_valid():
		_steps[selected].call(by)


func choose(index: int) -> void:
	if index >= 0:
		selected = index  # a gun can shoot a button it never moved over
		_actions[index].call()
