extends SceneTree
## Pictures of blood on the turf (FieldFx, blood_splat.gdshader): a few tackles'
## worth sprayed round the ball before the first snap, seen by the game's own
## camera and from three nearer ones. Needs a window (no --headless).
##
## Run:  godot --path . --script res://tests/blood_gallery.gd -- out=<folder>

var _out_dir: String = "user://blood_gallery"
var _game: Game


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	root.add_child(_game)
	_run()


func _run() -> void:
	await create_timer(1.0).timeout
	var fx: FieldFx = _game.field.fx
	var tuning: Tuning = _game.tuning
	var ball: Vector3 = _game.ball.global_position
	var focus: Vector3 = Vector3(ball.x, 0.0, 6.0)
	# Clear of the players, so nothing stands on it.
	fx.blood_burst(focus, Vector3.RIGHT, tuning.blood_drops_tackle, true)
	fx.blood_burst(focus + Vector3(-3.0, 0.0, 2.0), Vector3(-0.6, 0.0, 0.8).normalized(), tuning.blood_drops_tackle, true)
	fx.blood_burst(focus + Vector3(3.5, 0.0, -1.5), Vector3.BACK, tuning.blood_drops_knockdown, false)
	fx.settle()
	await _shot("1_game_camera")
	var camera: Camera3D = Camera3D.new()
	camera.fov = 45.0
	root.add_child(camera)
	camera.make_current()
	await _view(camera, focus + Vector3(0.0, 11.0, 13.0), focus, "2_above")
	await _view(camera, focus + Vector3(-1.0, 4.0, 5.0), focus, "3_near")
	await _view(camera, focus + Vector3(0.6, 1.5, 2.0), focus + Vector3(0.6, 0.0, 0.0), "4_close")
	print("blood gallery saved to ", ProjectSettings.globalize_path(_out_dir))
	quit(0)


func _view(camera: Camera3D, eye: Vector3, target: Vector3, label: String) -> void:
	camera.look_at_from_position(eye, target, Vector3.UP)
	camera.reset_physics_interpolation()
	await _shot(label)


func _shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(_out_dir.path_join(label + ".png"))
	print("saved ", label)
