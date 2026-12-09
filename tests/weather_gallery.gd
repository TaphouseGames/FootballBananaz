extends SceneTree
## Pictures of every weather a match can have, at one or several hours of the
## day: a clear dry field, a clear sky after rain, rain that has just started
## and rain an hour old, a squall of hail, snow that has just started and snow
## an hour old. Each from the game's camera, from high over the field and from
## low down by the players. Needs a window (no --headless).
##
## Run:  godot --path . --script res://tests/weather_gallery.gd -- out=<folder> [times=13,21] [quality=low|medium|high] [only=<text>]
## The pictures are named <weather>_<HH>h_<view>.png.

const SIZE: Vector2i = Vector2i(1280, 720)
## Each weather: its name, then what Conditions.set_weather is given, in turn.
const CASES: Array[Array] = [
	["clear_dry"],
	["clear_after_rain", [Conditions.Kind.RAIN, 1.0, 40.0], [Conditions.Kind.CLEAR, 0.0, 3.0]],
	["rain_fresh", [Conditions.Kind.RAIN, 0.8, 1.0]],
	["rain_hour", [Conditions.Kind.RAIN, 1.0, 60.0]],
	["hail_squall", [Conditions.Kind.RAIN, 0.6, 10.0], [Conditions.Kind.HAIL, 1.0, 1.0]],
	["snow_fresh", [Conditions.Kind.SNOW, 0.8, 4.0]],
	["snow_hour", [Conditions.Kind.SNOW, 1.0, 60.0]],
]

var _out_dir: String = "user://weather_gallery"
var _only: String = ""
var _times: PackedFloat32Array = [13.0]
var _game: Game


func _initialize() -> void:
	Settings.use(Settings.Quality.HIGH)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		elif arg.begins_with("quality="):
			Settings.use(maxi(Settings.QUALITY_NAMES.find(arg.trim_prefix("quality=").to_upper()), 0) as Settings.Quality)
		elif arg.begins_with("times="):
			_times = PackedFloat32Array()
			for hour: String in arg.trim_prefix("times=").split(","):
				_times.append(hour.to_float())
	# A debug run opens full screen whatever --resolution says.
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(SIZE)
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	_game.tuning = _game.tuning.duplicate() as Tuning
	_game.tuning.audio_enabled = false
	var start: Conditions = Conditions.at(_times[0], true)
	# The same puddles in every run.
	start.seed = 5
	Game.start_conditions = start
	root.add_child(_game)
	_run()


func _run() -> void:
	var t: Tuning = _game.tuning
	await _wait(2.0)
	_game.hud.visible = false
	var pc: PlayController = _game.play_controller
	_game.start_drive(_game.home, 50.0)
	pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	await _wait(0.3)
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	_game.ball.process_mode = Node.PROCESS_MODE_DISABLED
	var dir: float = float(_game.home.attack_dir)
	_game.field.set_markers(50.0, 50.0 + 11.0 * dir, true)
	var at: Vector3 = Vector3(50.0, 0.0, 0.0)
	var weather: Conditions = _game.conditions
	for hour: float in _times:
		weather.time = hour
		for case: Array in CASES:
			if _only != "" and not String(case[0]).contains(_only):
				continue
			weather.dry()
			for i: int in range(1, case.size()):
				weather.set_weather(case[i][0], case[i][1], case[i][2])
			_game.light()
			await _wait(2.5)
			var name: String = "%s_%02dh" % [case[0], int(hour)]
			await _shoot(name + "_wide", at + Vector3(-t.camera_distance * dir, t.camera_height, 0.0), at + Vector3(t.camera_look_ahead * dir, 0.0, 0.0), t.camera_fov)
			await _shoot(name + "_high", Vector3(50.0, 62.0, 34.0), Vector3(50.0, 0.0, 2.0), 50.0)
			await _shoot(name + "_low", at + Vector3(-7.0 * dir, 1.7, 5.0), at + Vector3(1.0 * dir, 1.0, 0.0), 40.0)
			# The sky over the far stand.
			await _shoot(name + "_sky", Vector3(50.0, 1.7, 20.0), Vector3(50.0, 30.0, -40.0), 70.0)
			if weather.snow > 0.5:
				# Breath in the cold, from close by and from the game's camera.
				for frame: int in 3:
					await _wait(0.5)
					# Everybody breathes out together, a moment before the picture.
					for player: Player in pc.players:
						_game.field.fx.breath(player.head_position(), player.facing)
					await _wait(0.12 + 0.3 * float(frame))
					await _shoot("%s_breath%d" % [name, frame], at + Vector3(-4.0 * dir, 1.5, 3.5), at + Vector3(0.0, 1.3, 0.0), 35.0)
				for player: Player in pc.players:
					_game.field.fx.breath(player.head_position(), player.facing)
				await _wait(0.3)
				await _shoot("%s_breath_game" % name, at + Vector3(-13.0 * dir, 9.0, 0.0), at + Vector3(2.0 * dir, 0.5, 0.0), 45.0)
				# A lot of blood on deep snow, from the game's camera and close by.
				for burst: int in 14:
					_game.field.fx.blood_burst(Vector3(44.0 + float(burst % 7) * 2.0, 0.0, -4.0 + float(burst / 7) * 5.0), Vector3.RIGHT.rotated(Vector3.UP, float(burst)), 30, true)
				await _wait(1.5)
				_game.field.fx.settle()
				for frame: int in 2:
					await _shoot("%s_bloodsnow%d" % [name, frame], at + Vector3(-t.camera_distance * dir, t.camera_height, 0.0), at + Vector3(t.camera_look_ahead * dir, 0.0, 0.0), t.camera_fov)
				await _shoot(name + "_bloodsnow_near", Vector3(50.0, 2.5, 9.0), Vector3(50.0, 0.0, 0.0), 40.0)
			if weather.puddles > 0.3:
				# The mud of a soaked field on the kits.
				for player: Player in pc.players:
					if player.stains == null:
						continue
					# Half a game's falls, and a sheet of puddle water.
					player.stains.age_to(0.5)
					player.stains.splash_mud(0.0, 1.0, 1.0)
					player.stains.update(1.0)
				await _wait(0.8)
				await _shoot(name + "_mud", at + Vector3(-7.0 * dir, 1.7, 5.0), at + Vector3(1.0 * dir, 1.0, 0.0), 40.0)
				await _shoot(name + "_mud_front", at + Vector3(5.0 * dir, 1.5, 3.0), at + Vector3(-1.0 * dir, 0.9, 0.0), 40.0)
				# Blood on the grass and in the deepest puddle, a step and a
				# slide through it, from close by.
				var pool: Vector3 = weather.puddle_shapes()[0]
				for shape: Vector3 in weather.puddle_shapes():
					if shape.z > pool.z:
						pool = shape
				var water: Vector3 = Vector3(pool.x, 0.0, pool.y)
				var fx: FieldFx = _game.field.fx
				# Somebody standing in it, from the game's camera and from low:
				# the puddle shows them.
				var stood: Vector3 = pc.players[0].position
				pc.players[0].position = water + Vector3(0.0, 0.0, -pool.z * 0.4)
				await _shoot(name + "_mirror_high", water + Vector3(-t.camera_distance * dir * 0.6, t.camera_height * 0.6, 0.0), water, t.camera_fov)
				await _shoot(name + "_mirror_low", water + Vector3(0.0, 1.6, pool.z + 6.0), water + Vector3(0.0, 0.8, 0.0), 45.0)
				pc.players[0].position = stood
				fx.blood_burst(water + Vector3(-0.7, 0.0, 0.6), Vector3.RIGHT, 14, true)
				fx.blood_burst(water + Vector3(-0.7, 0.0, pool.z + 2.0), Vector3.RIGHT, 14, true)
				await _wait(1.5)
				fx.settle()
				await _shoot(name + "_blood", water + Vector3(0.0, 5.0, pool.z + 8.0), water + Vector3(0.0, 0.0, pool.z * 0.5), 40.0)
				# (Away from the camera, so the sheets go to its left and right.)
				fx.slide_mark(water + Vector3(0.0, 0.0, 0.4), Vector3.FORWARD, 8.0, null)
				_game.camera_rig.shot(water + Vector3(0.0, 3.0, pool.z + 7.0), water, true)
				for moment: int in 3:
					await _wait(0.2)
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(_out_dir.path_join("%s_slide%d.png" % [name, moment]))
	print("WEATHER GALLERY DONE: ", _out_dir)
	_game.free()
	_game = null
	quit(0)


func _shoot(shot_name: String, eye: Vector3, aim: Vector3, fov: float) -> void:
	_game.camera_rig.shot(eye, aim, true)
	_game.camera_rig.camera.fov = fov
	await _wait(0.6)
	_game.camera_rig.shot(eye, aim, true)
	_game.camera_rig.camera.fov = fov
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out_dir.path_join(shot_name + ".png"))


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
