extends SceneTree
## Check of what the weather does to the game (WeatherFeel, and the factors
## Conditions makes of it): the numbers and their file, and what they do to
## hands, feet, bodies, the ball and the CPU in a match.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/weather_feel_check.gd

const FEEL_PATH: String = "user://weather_feel_check.cfg"

var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	var kept: String = WeatherFeel.file
	WeatherFeel.file = FEEL_PATH
	DirAccess.remove_absolute(FEEL_PATH)
	WeatherFeel.load_values()
	_expect(_check_factors(), "the check of the factors did not get to its end")
	_expect(_check_file(), "the check of the file did not get to its end")
	_expect(await _check_hands(), "the check of the hands did not get to its end")
	DirAccess.remove_absolute(FEEL_PATH)
	WeatherFeel.file = kept
	WeatherFeel.load_values()
	_finish()


func _check_factors() -> bool:
	var spot: Vector3 = Vector3(50.0, 0.0, 0.0)
	var clear: Conditions = Conditions.at(13.0, true)
	clear.lay_puddles(100.0, 53.33, 10.0)
	_expect(clear.slick() == 0.0 and clear.grip_feet() == 1.0 and clear.grip_ground(spot) == 1.0 and clear.speed_factor(spot) == 1.0, "a dry field is slippery")
	_expect(clear.catch_factor() == 1.0 and clear.fumble_factor() == 1.0 and clear.refill_factor() == 1.0 and clear.bounce_wildness() == 1.0, "a clear day changes hands, stamina or bounces")
	_expect(clear.slip_chance(false) == 0.0 and clear.slip_chance(true) == 0.0 and clear.spray() == 0.0 and clear.severity() == 0.0, "a clear day has slips, spray or severity")

	var snow: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	snow.lay_puddles(100.0, 53.33, 10.0)
	_expect(is_equal_approx(snow.slick(), 1.0), "deep snow is %.2f slick" % snow.slick())
	_expect(is_equal_approx(snow.grip_feet(), 0.55) and is_equal_approx(snow.grip_ground(spot), 0.5), "on deep snow: feet %.2f, ground %.2f" % [snow.grip_feet(), snow.grip_ground(spot)])
	_expect(is_equal_approx(snow.slip_chance(false), 0.25) and is_equal_approx(snow.slip_chance(true), 0.12), "on deep snow a move slips %.2f, a cut %.2f" % [snow.slip_chance(false), snow.slip_chance(true)])
	_expect(snow.speed_factor(spot) < 1.0 and snow.speed_factor(spot) > 0.9, "deep snow leaves %.2f of the speed" % snow.speed_factor(spot))

	var wet: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 1.0, 60.0)
	wet.lay_puddles(100.0, 53.33, 10.0)
	_expect(wet.slick() > 0.2 and wet.slick() < snow.slick() and wet.grip_feet() > snow.grip_feet() and wet.grip_feet() < 1.0, "a soaked field is %.2f slick" % wet.slick())
	var shapes: Array[Vector3] = wet.puddle_shapes()
	_expect(not shapes.is_empty(), "an hour of rain left no puddle")
	if not shapes.is_empty():
		var middle: Vector3 = Vector3(shapes[0].x, 0.0, shapes[0].y)
		var beside: Vector3 = middle + Vector3(shapes[0].z + 0.6, 0.0, 0.0)
		# (Another puddle may lie beside the first: only the middle is sure.)
		_expect(wet.grip_ground(middle) < wet.grip_ground(Vector3(-200.0, 0.0, 0.0)) and wet.speed_factor(middle) < wet.speed_factor(Vector3(-200.0, 0.0, 0.0)), "a puddle's middle grips and runs like dry land (beside it: %s)" % beside)
	_expect(wet.catch_factor() < 1.0 and wet.fumble_factor() > 1.0 and wet.spray() > 0.0 and wet.severity() > 0.3, "the hardest rain: catch %.2f, fumble %.2f, spray %.2f, severity %.2f" % [wet.catch_factor(), wet.fumble_factor(), wet.spray(), wet.severity()])

	var hail: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.HAIL, 1.0, 1.0)
	_expect(hail.catch_factor() < wet.catch_factor() + 0.001 and is_equal_approx(hail.refill_factor(), 0.6) and hail.bounce_wildness() > 1.5, "the hardest hail: catch %.2f, refill %.2f, bounces %.2f" % [hail.catch_factor(), hail.refill_factor(), hail.bounce_wildness()])

	# The worst of everything still leaves a catch its floor.
	var cap: float = WeatherFeel.get_value("catch_cap")
	var worst: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 1.0, 60.0)
	worst.set_weather(Conditions.Kind.HAIL, 1.0, 2.0)
	worst.ball_wet = 1.0
	_expect(is_equal_approx(worst.catch_factor(), 1.0 - cap), "the worst weather leaves %.2f of a catch, not %.2f" % [worst.catch_factor(), 1.0 - cap])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	for i: int in 2000:
		var rolled: Conditions = Conditions.roll(rng)
		rolled.lay_puddles(100.0, 53.33, 10.0)
		var at: Vector3 = Vector3(rng.randf_range(-10.0, 110.0), 0.0, rng.randf_range(-26.0, 26.0))
		var ok: bool = rolled.catch_factor() >= 1.0 - cap - 0.0001 and rolled.catch_factor() <= 1.0
		ok = ok and rolled.grip_feet() > 0.3 and rolled.grip_feet() <= 1.0 and rolled.grip_ground(at) > 0.1 and rolled.grip_ground(at) <= 1.0
		ok = ok and rolled.speed_factor(at) > 0.6 and rolled.speed_factor(at) <= 1.0 and rolled.fumble_factor() >= 1.0 and rolled.fumble_factor() < 4.0
		ok = ok and rolled.slip_chance(false) >= 0.0 and rolled.slip_chance(false) <= 1.0 and rolled.refill_factor() > 0.3 and rolled.refill_factor() <= 1.0
		ok = ok and rolled.severity() >= 0.0 and rolled.severity() <= 1.0 and rolled.ball_wet >= 0.0 and rolled.ball_wet <= 1.0
		if not ok:
			_failures.append("a rolled match (%s, %.2f) has a factor out of bounds" % [Conditions.KIND_NAMES[rolled.kind], rolled.strength])
			break

	# The ball: wet in half a minute of rain, dry a minute and a half after it.
	var ball: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 1.0, 0.0)
	_expect(ball.ball_wet < 0.2, "the ball is wet before the rain has had time")
	for i: int in 40:
		ball.step(1.0)
	_expect(ball.ball_wet > 0.9, "forty seconds of the hardest rain left the ball %.2f wet" % ball.ball_wet)
	ball.set_weather(Conditions.Kind.CLEAR, 0.0, 0.0)
	for i: int in 90:
		ball.step(1.0)
	_expect(ball.ball_wet < 0.1 and ball.wetness > 0.5, "ninety clear seconds on: the ball %.2f wet, the field %.2f" % [ball.ball_wet, ball.wetness])
	_expect(ball.catch_factor() > 0.99, "a dry ball under a clear sky is hard to catch (%.2f)" % ball.catch_factor())
	ball.wet_ball(0.5)
	_expect(is_equal_approx(ball.ball_wet, 0.5 + 0.0) or ball.ball_wet > 0.45, "a ball in a puddle got %.2f wet" % ball.ball_wet)
	_expect(ball.catch_factor() < 1.0 and ball.catch_factor() > 0.9, "a wet ball under a clear sky: %.2f of a catch" % ball.catch_factor())
	ball.dry()
	_expect(ball.ball_wet == 0.0, "dried, the ball is still wet")
	return true


func _check_file() -> bool:
	for name: String in WeatherFeel.DEFAULTS:
		_expect(WeatherFeel.RANGES.has(name), "%s has no range" % name)
		_expect(WeatherFeel.get_value(name) == WeatherFeel.DEFAULTS[name], "without a file %s is not its default" % name)
	WeatherFeel.values["feet_loss"] = 0.2
	_expect(WeatherFeel.save_values() == OK, "the feel could not be saved")
	WeatherFeel.values["feet_loss"] = 0.9
	WeatherFeel.load_values()
	_expect(is_equal_approx(WeatherFeel.get_value("feet_loss"), 0.2), "feet_loss was not read as written")
	var wild: ConfigFile = ConfigFile.new()
	wild.set_value("feel", "catch_cap", 7.0)
	wild.set_value("feel", "feet_loss", "slippy")
	wild.save(FEEL_PATH)
	WeatherFeel.load_values()
	_expect(WeatherFeel.get_value("catch_cap") == WeatherFeel.RANGES["catch_cap"][1], "a number past the most was not held to it")
	_expect(WeatherFeel.get_value("feet_loss") == WeatherFeel.DEFAULTS["feet_loss"], "nonsense was taken for a number")
	DirAccess.remove_absolute(FEEL_PATH)
	WeatherFeel.load_values()
	return true


## Catching and holding on to the ball, in a match.
func _check_hands() -> bool:
	await process_frame
	var game: Game = await _match()
	var t: Tuning = game.tuning
	_expect(is_equal_approx(t.catch_base_chance, 0.97) and is_equal_approx(t.cover_penalty, 0.85) and is_equal_approx(t.catch_min_chance, 0.18), "coverage is not eased: base %.2f, cover %.2f, floor %.2f" % [t.catch_base_chance, t.cover_penalty, t.catch_min_chance])
	var pc: PlayController = game.play_controller
	game.start_drive(game.home, 50.0)
	pc.line_up(game.offense_playbook.plays[0], game.defense_playbook.plays[0])
	await _frames(5)
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	var receiver: Player = pc.eligible[0]
	game.ball.thrower = pc.qb
	# Nobody near him, and the pass on the spot.
	for defender: Player in pc.defense.players:
		defender.position = receiver.position + Vector3(0.0, 0.0, 60.0)
	pc.pass_miss = 0.0
	var open_clear: float = pc.catch_chance(receiver, receiver.position)
	var hold_clear: float = pc.fumble_chance(receiver, PlayerFall.Kind.HIGH, 0.0)
	var pitch_clear: float = pc.lateral_risk(receiver, pc.qb)
	_expect(open_clear >= 0.8, "an open man catches %.2f of the passes on a clear day" % open_clear)
	game.conditions.set_weather(Conditions.Kind.RAIN, 1.0, 60.0)
	game.conditions.set_weather(Conditions.Kind.HAIL, 1.0, 2.0)
	var cap: float = WeatherFeel.get_value("catch_cap")
	var open_storm: float = pc.catch_chance(receiver, receiver.position)
	_expect(is_equal_approx(open_storm, open_clear * (1.0 - cap)), "an open man catches %.3f in the worst weather, a clear day's %.3f less the cap is %.3f" % [open_storm, open_clear, open_clear * (1.0 - cap)])
	_expect(pc.fumble_chance(receiver, PlayerFall.Kind.HIGH, 0.0) > hold_clear * 1.5, "a soaked ball in hail is fumbled %.3f, a dry one %.3f" % [pc.fumble_chance(receiver, PlayerFall.Kind.HIGH, 0.0), hold_clear])
	_expect(pc.lateral_risk(receiver, pc.qb) > pitch_clear * 1.5 or pitch_clear == 0.0, "a soaked ball is pitched as safely as a dry one")
	game.free()
	return true


func _match() -> Game:
	Settings.use(Settings.Quality.LOW)
	var game: Game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	game.tuning = game.tuning.duplicate() as Tuning
	game.tuning.audio_enabled = false
	game.autoplay = true
	root.add_child(game)
	await process_frame
	return game


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("weather_feel_check PASSED")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: ", failure)
	quit(1)
