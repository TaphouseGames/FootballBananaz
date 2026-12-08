extends SceneTree
## Pictures of what a move throws up (FieldFx.pop and _watch): one player put
## through each move on the grass, and the ones that raise dust again on the
## worn strip and in an end zone, each caught a moment after it starts. Needs a
## window (no --headless).
##
## Run:  godot --path . --resolution 900x600 --script res://tests/move_fx_gallery.gd -- out=<folder> [only=<text>]

const DT: float = 1.0 / 60.0
const GROUNDS: Dictionary[String, Vector3] = {
	"grass": Vector3(72.0, 0.0, 18.0),
	"strip": Vector3(74.0, 0.0, 0.5),
	"endzone": Vector3(-5.0, 0.0, 12.0),
}
## Everything is shown on the grass; these on the other two as well.
const EVERYWHERE: Array[String] = ["land", "spin", "dive_land", "score", "pancake", "flash", "launch", "fireworks", "smoke", "try", "tubes"]
const SHOTS: Array[String] = [
	"jump", "land", "spin", "juke", "cut", "dive", "dive_land", "stiff_arm", "shove", "turbo", "burst", "body",
	"catch", "pick", "hurdle", "pancake", "hit", "break", "scuffle", "score", "kick", "bounce", "flash", "launch", "fireworks", "smoke", "try", "tubes",
]

var _out_dir: String = "user://move_fx_gallery"
var _only: String = ""
var _game: Game
var _pc: PlayController
var _fx: FieldFx
var _camera: Camera3D


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	root.add_child(_game)
	_run()


func _run() -> void:
	await create_timer(1.0).timeout
	_pc = _game.play_controller
	_fx = _game.field.fx
	var player: Player = _stage()
	_camera = Camera3D.new()
	_camera.fov = 40.0
	root.add_child(_camera)
	_camera.make_current()
	for shot: String in SHOTS:
		for ground: String in GROUNDS:
			if ground != "grass" and not EVERYWHERE.has(shot):
				continue
			var label: String = "%s_%s" % [shot, ground]
			if _only != "" and not label.contains(_only):
				continue
			await _show(player, shot, GROUNDS[ground], label)
	print("move fx gallery saved to ", ProjectSettings.globalize_path(_out_dir))
	quit(0)


## `player` does `shot` at `spot`, running along +x, and the picture is taken a
## moment after what it throws up starts.
func _show(player: Player, shot: String, spot: Vector3, label: String) -> void:
	_fx.settle()
	_put(player, spot)
	player.move_input = Vector3.RIGHT
	for i: int in 30:
		_step(player)
	player.has_ball = false
	player.wants_turbo = false
	var wait: int = 7
	var tubes: bool = false
	var wide: bool = false
	match shot:
		"jump":
			player.start_jump()
		"land":
			player.start_jump()
			await _steps_until(player, Player.State.NORMAL)
		"spin":
			player.start_spin(1.0)
			wait = 10
		"juke":
			player.start_spin(-1.0, true)
		"cut":
			player.move_input = Vector3.BACK
			await _steps(player, 9)
		"dive":
			player.start_dive(Vector3.RIGHT)
		"dive_land":
			player.start_dive(Vector3.RIGHT)
			await _steps_until(player, Player.State.DOWN)
		"stiff_arm":
			player.start_stiff_arm(1.0)
			wait = 4
		"shove":
			player.start_shove(Vector3.RIGHT)
			wait = 4
		"turbo":
			player.has_ball = true
			player.wants_turbo = true
			player.turbo = 1.0
			wait = 40
		"burst":
			player.has_ball = true
			player.burst_timer = _game.tuning.hole_burst_time
			wait = 12
		"body":
			player.knock_down(Vector3(8.0, 0.0, 0.0), 1.1, PlayerFall.Kind.HIGH)
			var before: int = _fx.fired.get(&"body", 0)
			for i: int in 90:
				await _steps(player, 1)
				if _fx.fired.get(&"body", 0) > before:
					break
		"hurdle":
			_fx.pop(&"hurdle", player.position + Vector3(0.0, 0.5, 0.0), Vector3.RIGHT, 1.0, null)
			wait = 4
		"flash", "launch", "fireworks", "smoke", "try", "tubes":
			# A touchdown (or a try that is good) seen from far enough off for the
			# whole end zone: the flash, the shells climbing, the first volley
			# burst with the second on its way, and the smoke left at the end.
			_fx.pop(&"score", player.position, Vector3.ZERO, 0.6 if shot == "try" else 1.0, player.team)
			wide = true
			tubes = shot == "tubes"
			# By the clock, not by frames: a big window draws fewer of them.
			var after: Dictionary[String, int] = {"flash": 150, "launch": 420, "fireworks": 1250, "smoke": 3300, "try": 1900, "tubes": 330}
			var until: int = Time.get_ticks_msec() + after[shot]
			while Time.get_ticks_msec() < until:
				await _steps(player, 1)
			wait = 0
		"catch", "pick":
			_fx.pop(StringName(shot), player.position + Vector3(0.3, 1.5, 0.0), Vector3.ZERO, 1.0, player.team)
		_:
			_fx.pop(StringName(shot), player.position + Vector3(0.8, 0.0, 0.0), Vector3.RIGHT, 1.0, player.team)
	await _steps(player, wait)
	var at: Vector3 = Vector3(player.position.x, 0.0, player.position.z)
	_camera.look_at_from_position(at + Vector3(-0.5, 3.4, 6.0), at + Vector3(0.0, 0.6, 0.0), Vector3.UP)
	if wide:
		var middle: Vector3 = Vector3(at.x, 0.0, 0.0)
		_camera.look_at_from_position(middle + Vector3(34.0 * signf(50.0 - at.x), 16.0, 30.0), middle + Vector3(0.0, 6.0, 0.0), Vector3.UP)
	if tubes:
		# Close on the middle tube of the wall behind this end zone.
		var far: bool = at.x > 50.0
		var wall: float = _game.tuning.end_zone_depth + _game.tuning.wall_gap
		var foot: Vector3 = Vector3(_game.tuning.field_length + wall if far else -wall, Stadium.WALL_HEIGHT, 0.0)
		_camera.look_at_from_position(foot + Vector3(-4.5 if far else 4.5, 1.6, 3.2), foot + Vector3(0.0, 0.7, 0.6), Vector3.UP)
	_camera.reset_physics_interpolation()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out_dir.path_join(label + ".png"))
	print("saved ", label)
	player.has_ball = false
	player.wants_turbo = false


func _steps(player: Player, count: int) -> void:
	for i: int in count:
		_step(player)
		await process_frame


func _steps_until(player: Player, state: Player.State) -> void:
	for i: int in 240:
		_step(player)
		await process_frame
		if player.state == state:
			return


func _step(player: Player) -> void:
	player.integrate(DT)
	_fx.track(_pc.players)


## A play snapped and stopped, so nobody moves but by hand.
func _stage() -> Player:
	var team: Team = _game.home
	var tuning: Tuning = _game.tuning
	_pc.process_mode = Node.PROCESS_MODE_INHERIT
	_game.conversion = false
	_game.half = 1
	_game.clock = 100.0
	_game.start_drive(team, tuning.yard_to_x(team.attack_dir, 40.0))
	var play: OffensePlay = null
	for candidate: OffensePlay in _game.offense_playbook.plays:
		if not candidate.is_run and not candidate.play_action and not candidate.flea_flicker:
			play = candidate
			break
	_pc.line_up(play, _game.defense_playbook.plays[0])
	_pc.snap()
	_pc.state_machine.transition(&"Live")
	_pc.process_mode = Node.PROCESS_MODE_DISABLED
	return _game.away.players[0]


func _put(player: Player, spot: Vector3) -> void:
	player.position = spot
	player.velocity = Vector3.ZERO
	player.move_input = Vector3.ZERO
	player.facing = Vector3.RIGHT
	player.state = Player.State.NORMAL
	player.state_timer = 0.0
	player.move_cooldown = 0.0
	player.jump_cooldown = 0.0
	player.burst_timer = 0.0
	player.turbo = 1.0
	player.frozen = false
	player.fall.reset()
	player.reset_physics_interpolation()
	# Being put somewhere is not a move.
	_fx.track(_pc.players)
	_fx.track(_pc.players)
