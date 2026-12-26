extends SceneTree
## Saves a clean picture of the first level: no targets, no score display.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.demo = true
	game.high_quality = true
	game.set_process(false)
	game.show_level(0)
	game.start_round()
	game.hud.visible = false
	for frame in 40:
		game.level.advance(0.016)
		game._update_camera(1.0)
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
