extends SceneTree
## Pictures of how the match is lit and finished (light, shadows, glow, the
## shade where bodies meet the turf, the markers), by day or by night and at
## one level of GRAPHICS: a play lined up at midfield seen in the game's two
## views, from low down close to the players, at their feet, in the red zone,
## the other way and across at a stand, then a pass in the air and a touchdown's
## fireworks. Needs a window (no --headless), since headless does not render.
##
## Run:  godot --path . --script res://tests/light_gallery.gd -- out=<folder> [quality=low|medium|high] [time=<hour>] [night] [only=<text>] [home=<team>] [away=<team>]
## The pictures are named <shot>_<hour>h_<quality>.png; `night` is short for time=22.

const SIZE: Vector2i = Vector2i(1280, 720)

var _out_dir: String = "user://light_gallery"
var _only: String = ""
## The hour of the day the pictures are taken at.
var _time: float = 13.0
var _game: Game
var _teams: PackedStringArray = ["", ""]


func _initialize() -> void:
	Settings.use(Settings.Quality.MEDIUM)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		elif arg.begins_with("quality="):
			Settings.use(maxi(Settings.QUALITY_NAMES.find(arg.trim_prefix("quality=").to_upper()), 0) as Settings.Quality)
		elif arg == "night":
			_time = 22.0
		elif arg.begins_with("time="):
			_time = arg.trim_prefix("time=").to_float()
		elif arg.begins_with("home="):
			_teams[0] = arg.trim_prefix("home=")
		elif arg.begins_with("away="):
			_teams[1] = arg.trim_prefix("away=")
	# A debug run opens full screen whatever --resolution says.
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(SIZE)
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.tuning = _game.tuning.duplicate() as Tuning
	_game.tuning.audio_enabled = false
	Game.start_conditions = Conditions.at(_time, true)
	for side: int in 2:
		for i: int in _game.league.teams.size():
			if _game.league.teams[i].short_name.to_lower() == _teams[side].to_lower():
				Game.team_picks[side] = i
	root.add_child(_game)
	_run()


func _run() -> void:
	var t: Tuning = _game.tuning
	await _wait(2.0)
	_game.hud.visible = false
	# A play lined up at midfield and stopped there, with both lines showing.
	var pc: PlayController = _game.play_controller
	_game.start_drive(_game.home, 50.0)
	pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	await _wait(0.3)
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	_game.ball.process_mode = Node.PROCESS_MODE_DISABLED
	var dir: float = float(_game.home.attack_dir)
	_game.field.set_markers(50.0, 50.0 + 11.0 * dir, true)
	var wide_eye: Vector3 = Vector3(-t.camera_distance * dir, t.camera_height, 0.0)
	var wide_aim: Vector3 = Vector3(t.camera_look_ahead * dir, 0.0, 0.0)
	var close_eye: Vector3 = Vector3(-t.camera_close_distance * dir, t.camera_close_height, 0.0)
	var close_aim: Vector3 = Vector3(t.camera_close_look_ahead * dir, 0.0, 0.0)
	var at: Vector3 = Vector3(50.0, 0.0, 0.0)
	await _shoot("wide", at + wide_eye, at + wide_aim, t.camera_fov)
	await _shoot("close", at + close_eye, at + close_aim, t.camera_close_fov)
	await _shoot("low", at + Vector3(-7.0 * dir, 1.7, 5.0), at + Vector3(1.0 * dir, 1.0, 0.0), 40.0)
	await _shoot("feet", at + Vector3(-4.0 * dir, 0.7, 2.5), at + Vector3(0.0, 0.35, 0.0), 40.0)
	await _shoot("across", Vector3(50.0, t.camera_height, t.camera_distance), Vector3(50.0, 0.0, -t.camera_look_ahead), t.camera_fov)
	# The same play by the goal line, where the end zone's paint is under it.
	pc.process_mode = Node.PROCESS_MODE_INHERIT
	var goal: float = t.field_length * 0.5 + (t.field_length * 0.5 - 6.0) * dir
	_game.start_drive(_game.home, goal)
	pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	await _wait(0.3)
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	_game.field.set_markers(goal, goal, false)
	at = Vector3(goal, 0.0, 0.0)
	await _shoot("red_zone", at + wide_eye, at + wide_aim, t.camera_fov)
	await _shoot("red_zone_close", at + close_eye, at + close_aim, t.camera_close_fov)
	# A pass on its way, for the streak behind the ball.
	if _only == "" or "pass".contains(_only):
		pc.process_mode = Node.PROCESS_MODE_INHERIT
		_game.ball.process_mode = Node.PROCESS_MODE_INHERIT
		_game.start_drive(_game.home, 50.0)
		var bomb: OffensePlay = _game.offense_playbook.plays[0]
		for play: OffensePlay in _game.offense_playbook.plays:
			if play.play_name.to_lower().contains("da bomb"):
				bomb = play
		pc.line_up(bomb, _game.defense_playbook.plays[0])
		pc.snap()
		pc.state_machine.transition(&"Live")
		# The defense stands still, so the pass gets away.
		for player: Player in pc.defense.players:
			player.frozen = true
		await _wait(1.0)
		if not pc.eligible.is_empty() and _game.ball.state == Ball.State.HELD:
			pc.throw_ball(pc.eligible[0], 0.5)
		await _wait(0.5)
		var ball_at: Vector3 = _game.ball.position
		pc.process_mode = Node.PROCESS_MODE_DISABLED
		_game.ball.process_mode = Node.PROCESS_MODE_DISABLED
		await _shoot("pass", Vector3(50.0, 0.0, ball_at.z * 0.85) + wide_eye, Vector3(50.0, 0.0, ball_at.z * 0.85) + wide_aim, t.camera_fov, 0.0)
		await _shoot("pass_near", ball_at + Vector3(-5.0 * dir, 1.5, 4.0), ball_at, 40.0, 0.0)
	# The advertising boards behind the far end zone, and given over to a touchdown.
	if _only == "" or _only.begins_with("ads") or "ads".contains(_only):
		var back: Vector3 = Vector3(t.field_length + t.end_zone_depth, 0.0, 0.0)
		await _shoot("ads", back + Vector3(-5.0, 2.2, 3.0), back + Vector3(8.0, 1.1, -3.0), 55.0, 0.0)
		var boards: ShaderMaterial = (_game.field.stadium.get_node(^"Boards/Screens") as MeshInstance3D).material_override as ShaderMaterial
		boards.set_shader_parameter(&"takeover", 1.0)
		boards.set_shader_parameter(&"takeover_color", _game.home.team_color)
		await _shoot("ads_touchdown", back + Vector3(-22.0, 9.0, 0.0), back + Vector3(6.0, 1.0, 0.0), 55.0, 0.0)
		boards.set_shader_parameter(&"takeover", 0.0)
	# A headline over the game, and a player flashing as at a catch.
	if _only == "" or "banner".contains(_only):
		_game.hud.visible = true
		_game.hud.show_banner("30 SECOND WARNING", "%s 14  -  7 %s      0:28 LEFT" % [_game.home.short_name, _game.away.short_name])
		await _wait(0.5)
		await _shoot("banner", Vector3(t.field_length * 0.5 - 18.0, 14.0, 0.0), Vector3(t.field_length * 0.5 + 6.0, 0.0, 0.0), 50.0, 0.0)
		_game.hud.show_banner("KICKOFF", "%s to receive" % _game.home.team_name)
		await _wait(0.5)
		await _shoot("banner_kickoff", Vector3(t.field_length * 0.5 - 18.0, 14.0, 0.0), Vector3(t.field_length * 0.5 + 6.0, 0.0, 0.0), 50.0, 0.0)
		_game.hud.show_banner("OVERTIME!", "")
		await _wait(0.5)
		await _shoot("banner_overtime", Vector3(t.field_length * 0.5 - 18.0, 14.0, 0.0), Vector3(t.field_length * 0.5 + 6.0, 0.0, 0.0), 50.0, 0.0)
		_game.hud.hide_banner()
		_game.hud.visible = false
	if _only == "" or "flash".contains(_only):
		var who: Player = _game.human.controlled
		_game.tuning.flash_time = 600.0
		who.flash(Color.WHITE, 0.7)
		await _shoot("flash", who.position + Vector3(-2.6, 1.6, 2.0), who.position + Vector3(0.0, 0.9, 0.0), 50.0, 0.2)
		_game.tuning.flash_time = 0.4
		who.flash(Color.WHITE, 0.0)
	# The dev panel for the look (F4 in a debug build).
	if _only != "" and "look_panel".contains(_only):
		var press: InputEventKey = InputEventKey.new()
		press.keycode = LookPanel.TOGGLE_KEY
		press.pressed = true
		Input.parse_input_event(press)
		await _wait(0.3)
		for child: Node in _game.get_children():
			var panel: LookPanel = child as LookPanel
			if panel == null:
				continue
			for tab: String in ["LOOK", "TIME", "WEATHER", "FEEL"]:
				panel.show_tab(tab)
				await _wait(0.2)
				await _shoot("look_panel_" + tab.to_lower(), Vector3(t.field_length * 0.5 - 18.0, 14.0, 0.0), Vector3(t.field_length * 0.5 + 6.0, 0.0, 0.0), 50.0, 0.0)
	# A touchdown's fireworks over the far end zone.
	if _only == "" or "fireworks".contains(_only):
		var end: Vector3 = Vector3(t.field_length + t.end_zone_depth * 0.5, 0.0, 0.0)
		_game.field.fx.pop(&"score", end, Vector3.ZERO, 1.0, _game.home)
		await _wait(1.3)
		await _shoot("fireworks", end + Vector3(-34.0, 16.0, 30.0), end + Vector3(0.0, 6.0, 0.0), 50.0, 0.0)
	print("LIGHT GALLERY DONE: ", _out_dir)
	_game.free()
	_game = null
	quit(0)


func _shoot(shot_name: String, eye: Vector3, aim: Vector3, fov: float, settle: float = 0.3) -> void:
	if _only != "" and not shot_name.contains(_only):
		return
	_game.camera_rig.shot(eye, aim, true)
	_game.camera_rig.camera.fov = fov
	if settle > 0.0:
		await _wait(settle)
	_game.camera_rig.shot(eye, aim, true)
	_game.camera_rig.camera.fov = fov
	await RenderingServer.frame_post_draw
	var file: String = "%s_%s_%s.png" % [shot_name, ("%04.1fh" % _time), Settings.QUALITY_NAMES[Settings.quality].to_lower()]
	root.get_texture().get_image().save_png(_out_dir.path_join(file))


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
