extends SceneTree
## Screenshots of the players breaking wind (FieldFx.fart): every kind at
## three sizes, by a player of each of the two teams, standing and running,
## each a little after it started and again as it hangs. Needs a window (no
## --headless), since headless does not render.
##
## Run:  godot --path . --resolution 900x600 --script res://tests/fart_gallery.gd -- out=<folder>
## Optional user args after "--":
##   only=<text>     only the pictures whose name has <text> in it
##   home=<team>     the two teams, by short name (the cloud takes their colour)
##   away=<team>
##   player=<n>      which of each team's players does it (default 2)

const SIZES: Dictionary[String, float] = {"small": 0.6, "mid": 1.0, "big": 1.6}
## Seconds after it starts that each picture is taken.
const AT: Array[float] = [0.35, 1.3]

var _out_dir: String = "user://fart_gallery"
var _only: String = ""
var _teams: PackedStringArray = PackedStringArray(["", ""])
var _index: int = 2
var _game: Game
var _cam: Camera3D
var _runner: Player
var _shots: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		elif arg.begins_with("home="):
			_teams[0] = arg.trim_prefix("home=")
		elif arg.begins_with("away="):
			_teams[1] = arg.trim_prefix("away=")
		elif arg.begins_with("player="):
			_index = arg.trim_prefix("player=").to_int()
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	for side: int in 2:
		for i: int in _game.league.teams.size():
			if _teams[side] != "" and _game.league.teams[i].short_name.to_lower() == _teams[side].to_lower():
				Game.team_picks[side] = i
	# The whistle has gone and stays gone, nobody does anything of their own,
	# and the only farts are the ones asked for here.
	_game.tuning.late_hit_window = 600.0
	_game.tuning.cheap_shot_chance = 0.0
	_game.tuning.taunt_chance = 0.0
	_game.tuning.player_line_chance = 0.0
	_game.tuning.fart_gap = Vector2(100000.0, 100000.0)
	root.add_child(_game)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	root.add_child(_cam)
	physics_frame.connect(_hold)
	_run()


## Keeps the one who is running at it, along the line of scrimmage.
func _hold() -> void:
	if _runner != null:
		_runner.facing = Vector3(0.0, 0.0, 1.0)
		_runner.position += Vector3(0.0, 0.0, 5.0 / 60.0)


func _run() -> void:
	await _wait(0.5)
	var pc: PlayController = _game.play_controller
	_game.conversion = false
	_game.start_drive(_game.home, _game.tuning.yard_to_x(_game.home.attack_dir, 50.0))
	pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	pc.snap()
	pc.state_machine.transition(&"Live")
	await physics_frame
	await physics_frame
	pc.end_play(PlayController.Result.TACKLED, pc.los_x)
	pc.state_machine.transition(&"Dead")
	await _wait(1.2)
	for team: Team in [_game.home, _game.away]:
		var player: Player = team.players[clampi(_index, 0, team.players.size() - 1)]
		var who: String = team.data.short_name.to_lower() if team.data != null else str(team.name).to_lower()
		for kind: StringName in Farts.KINDS:
			for size_name: String in SIZES:
				for running: bool in [false, true]:
					var label: String = "%s_%s_%s%s" % [who, kind, size_name, "_run" if running else ""]
					if _only != "" and not label.contains(_only):
						continue
					# Running only shows something new for the ones that keep coming.
					if running and kind != &"rip" and kind != &"stutter" and kind != &"toot":
						continue
					await _shoot(player, kind, SIZES[size_name], running, label)
	print("fart_gallery: %d pictures in %s" % [_shots, _out_dir])
	quit(0)


func _shoot(player: Player, kind: StringName, size: float, running: bool, label: String) -> void:
	var pc: PlayController = _game.play_controller
	_game.field.fx.settle()
	for other: Player in pc.players:
		other.visible = other == player
	# Out on his own, side on to the camera, his back to the left of the picture.
	player.position = Vector3(pc.los_x, 0.0, 12.0)
	player.velocity = Vector3.ZERO
	player.facing = Vector3(0.0, 0.0, 1.0)
	await _wait(0.3)
	_runner = player if running else null
	_game.farts.let_rip(player, kind, size)
	var waited: float = 0.0
	for i: int in AT.size():
		await _wait(AT[i] - waited)
		waited = AT[i]
		await _snap(player, "%s_%s" % [label, "ab"[i]])
	_runner = null
	for other: Player in pc.players:
		other.visible = true


func _snap(player: Player, label: String) -> void:
	paused = true
	var middle: Vector3 = player.position + Vector3(0.0, 1.1, -1.6)
	_cam.look_at_from_position(middle + Vector3(7.0, 1.4, 0.0), middle, Vector3.UP)
	_cam.reset_physics_interpolation()
	_cam.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.resize(600, int(600.0 * float(image.get_height()) / float(image.get_width())))
	image.save_png(_out_dir.path_join(label + ".png"))
	_shots += 1
	paused = false


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
