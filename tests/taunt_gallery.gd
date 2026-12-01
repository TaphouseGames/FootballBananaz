extends SceneTree
## Screenshots of every taunt (PlayerAnimator.TAUNTS), each at two points of
## its course, on one player standing after a play. Prints how far his arms
## are inside his own body in each. Needs a window (no --headless), since
## headless does not render.
##
## Run:  godot --path . --resolution 700x700 --script res://tests/taunt_gallery.gd -- out=<folder>
## Optional user args after "--":
##   only=<text>     only the taunts whose name has <text> in it
##   player=<n>      which of the home team's players does them (default 1)
##   lean            bent over, as over a man on the ground
##   talk            he is saying something all the while: the speech bubble, and
##                   with only=none his hand going with the words

const AT: Array[float] = [0.3, 0.62]

var _out_dir: String = "user://taunt_gallery"
var _only: String = ""
var _index: int = 1
var _talk: bool = false
var _lean: bool = false
var _game: Game
var _cam: Camera3D
var _player: Player
var _kind: StringName = &""
var _at: float = 0.0
var _worst_overlap: float = 0.0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		elif arg == "lean":
			_lean = true
		elif arg == "talk":
			_talk = true
		elif arg.begins_with("player="):
			_index = arg.trim_prefix("player=").to_int()
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	# The whistle has gone and stays gone, and nobody does anything of their own.
	_game.tuning.late_hit_window = 600.0
	_game.tuning.cheap_shot_chance = 0.0
	_game.tuning.taunt_chance = 0.0
	_game.tuning.player_line_chance = 0.0
	root.add_child(_game)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	root.add_child(_cam)
	physics_frame.connect(_hold)
	_run()


## Keeps the taunt where the picture wants it: its timer runs down otherwise.
func _hold() -> void:
	if _player != null and _kind != &"":
		_player.animator.taunt_pick(_kind, _at, _lean)
	if _player != null and _talk:
		_player.animator.talk(1.0)


func _run() -> void:
	await _wait(0.5)
	var pc: PlayController = _game.play_controller
	var team: Team = _game.home
	_game.conversion = false
	_game.start_drive(team, _game.tuning.yard_to_x(team.attack_dir, 50.0))
	pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	pc.snap()
	pc.state_machine.transition(&"Live")
	await physics_frame
	await physics_frame
	pc.end_play(PlayController.Result.TACKLED, pc.los_x)
	pc.state_machine.transition(&"Dead")
	_player = team.players[clampi(_index, 0, team.players.size() - 1)]
	# Out on his own, so nobody walks into the picture.
	_player.position = Vector3(pc.los_x, 0.0, 14.0)
	await _wait(1.2)
	if _talk and _only == "none":
		await _wait(0.6)
		await _close("talk_a")
		await _wait(0.23)
		await _close("talk_b")
	for kind: StringName in PlayerAnimator.TAUNTS:
		if _only != "" and not String(kind).contains(_only):
			continue
		_kind = kind
		for i: int in AT.size():
			_at = AT[i]
			await _wait(0.5)
			await _close("%s_%s" % [kind, "ab"[i]])
	print("deepest: arms %.3f into a body  %s" % [_worst_overlap, "ok" if _worst_overlap < 0.02 else "CLIPPING"])
	quit(0)


func _close(label: String) -> void:
	var side: Vector3 = Vector3(-_player.facing.z, 0.0, _player.facing.x)
	for other: Player in _game.play_controller.players:
		other.visible = other == _player
	var overlap: float = _player.animator.arm_overlap()
	_worst_overlap = maxf(_worst_overlap, overlap)
	print("%s: arms %.3f into his body" % [label, overlap])
	paused = true
	# Further back when he is talking, so the bubble over his head is in the picture.
	var back: float = 6.0 if _talk else 3.2
	_cam.look_at_from_position(_player.position + _player.facing * back + side * 1.2 + Vector3(0.0, 1.8, 0.0), _player.position + Vector3(0.0, 1.6 if _talk else 1.2, 0.0), Vector3.UP)
	_cam.reset_physics_interpolation()
	_cam.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	# The middle of the picture, small: he is all there is to see.
	var side_px: int = mini(image.get_width(), image.get_height())
	@warning_ignore("integer_division")
	image = image.get_region(Rect2i((image.get_width() - side_px) / 2, 0, side_px, side_px))
	image.resize(480, 480)
	image.save_png(_out_dir.path_join(label + ".png"))
	paused = false
	for other: Player in _game.play_controller.players:
		other.visible = true


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
