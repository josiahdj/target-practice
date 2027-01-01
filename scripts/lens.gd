extends SubViewport
## The scope: a second camera that renders a magnified circle around the aim
## point, so that zooming never moves what the shooter is pointing at.

const RADIUS := 0.27  # of the screen height

var camera := Camera3D.new()


func _init() -> void:
	# It has no world of its own, so it sees the level in the main window.
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	camera.far = 700.0
	add_child(camera)


## Looks along the aim line. zoom_fov is the level's scope_fov: things in the
## lens look as large as they would if the whole screen had that field of view.
## pixels_per_unit keeps the picture sharp on screens larger than the HUD's size.
func look_along(main: Camera3D, direction: Vector3, zoom_fov: float, screen_height: float, pixels_per_unit: float) -> void:
	var side := ceili(screen_height * RADIUS * 2.0 * pixels_per_unit)
	size = Vector2i(side, side)
	camera.position = main.position
	camera.basis = Basis.looking_at(direction, main.basis.y)
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(zoom_fov) * 0.5) * RADIUS * 2.0))
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


func put_away() -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
