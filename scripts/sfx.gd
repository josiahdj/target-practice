extends Node
## Plays the sounds in sounds/, which tools/make_sounds.py creates.

const SOUNDS := {
	"shot": [preload("res://sounds/shot1.wav"), preload("res://sounds/shot2.wav"), preload("res://sounds/shot3.wav")],
	"hit": [preload("res://sounds/hit1.wav"), preload("res://sounds/hit2.wav"), preload("res://sounds/hit3.wav")],
	"bullseye": [preload("res://sounds/bullseye.wav")],
	"gold": [preload("res://sounds/gold.wav")],
	"miss": [preload("res://sounds/miss.wav")],
	"wrong": [preload("res://sounds/wrong.wav")],
	"glass": [preload("res://sounds/glass.wav")],
	"can": [preload("res://sounds/can.wav")],
	"melon": [preload("res://sounds/melon.wav")],
	"tick": [preload("res://sounds/tick.wav")],
	"bell": [preload("res://sounds/bell.wav")],
}
## The shot sits a little behind the hit, because you hear it every time.
const VOLUME_DB := {"shot": -4.0}

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in 16:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound: String, pitch := 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = SOUNDS[sound].pick_random()
	player.volume_db = VOLUME_DB.get(sound, 0.0)
	player.pitch_scale = pitch
	player.play()
