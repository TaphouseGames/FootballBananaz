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
	_expect(await _check_feet(), "the check of the feet did not get to its end")
	_expect(await _check_ball(), "the check of the ball did not get to its end")
	_expect(await _check_cpu(), "the check of the CPU did not get to its end")
	_expect(await _check_panel(), "the check of the panel did not get to its end")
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
	_expect(is_equal_approx(snow.slip_chance(false), 0.15) and is_equal_approx(snow.slip_chance(true), 0.04), "on deep snow a move slips %.2f, a cut %.2f" % [snow.slip_chance(false), snow.slip_chance(true)])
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
	_expect(ball.ball_wet > 0.45 and ball.ball_wet <= 0.5, "a ball in a puddle got %.2f wet" % ball.ball_wet)
	_expect(ball.catch_factor() < 1.0 and ball.catch_factor() > 0.9, "a wet ball under a clear sky: %.2f of a catch" % ball.catch_factor())
	ball.dry()
	_expect(ball.ball_wet == 0.0, "dried, the ball is still wet")
	# Snow wets it only a little, however long it falls.
	var cold: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.SNOW, 1.0, 0.0)
	for i: int in 600:
		cold.step(1.0)
	_expect(is_equal_approx(cold.ball_wet, Conditions.SNOW_WETS_BALL), "ten minutes of the hardest snow left the ball %.2f wet" % cold.ball_wet)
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
	_expect(pc.lateral_risk(receiver, pc.qb) > pitch_clear * 1.5, "a soaked ball is pitched as safely as a dry one")
	game.free()
	return true


## Running, stopping, sliding and slipping over, one player stepped by hand.
func _check_feet() -> bool:
	var game: Game = await _match()
	var pc: PlayController = game.play_controller
	game.start_drive(game.home, 50.0)
	pc.line_up(game.offense_playbook.plays[0], game.defense_playbook.plays[0])
	await _frames(5)
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	var runner: Player = pc.eligible[0]
	var weather: Conditions = game.conditions
	for other: Player in pc.offense.players + pc.defense.players:
		if other != runner:
			other.position = Vector3(50.0, 0.0, 200.0)

	var dive_dry: float = _dive(runner)
	var stop_dry: float = _stop(runner)
	_expect(is_equal_approx(runner.slide_distance(8.0), 64.0 / (2.0 * game.tuning.knockdown_friction)), "a body at 8 yards a second slides %.2f on a dry field" % runner.slide_distance(8.0))
	weather.set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	var dive_snow: float = _dive(runner)
	var stop_snow: float = _stop(runner)
	_expect(dive_snow > dive_dry * 1.4, "a dive goes %.1f yards on deep snow, %.1f on a dry field" % [dive_snow, dive_dry])
	_expect(stop_snow > stop_dry * 1.4, "a runner stops in %.2f yards on deep snow, %.2f on a dry field" % [stop_snow, stop_dry])
	_expect(is_equal_approx(runner.slide_distance(8.0), 64.0 / (2.0 * game.tuning.knockdown_friction * 0.5)), "a body at 8 yards a second slides %.2f on deep snow" % runner.slide_distance(8.0))

	# A flooded field: the same dive goes farther for the puddle in its way.
	weather.dry()
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 60.0)
	var shapes: Array[Vector3] = weather.puddle_shapes()
	var from: Vector3 = Vector3(shapes[0].x - 6.0, 0.0, shapes[0].y) if not shapes.is_empty() else Vector3(20.0, 0.0, 0.0)
	var dive_puddle: float = _dive(runner, from)
	weather.puddles = 0.0
	var dive_wet: float = _dive(runner, from)
	_expect(dive_puddle > dive_wet + 0.3, "a dive through a puddle goes %.2f yards, the same on wet turf %.2f" % [dive_puddle, dive_wet])
	_expect(dive_wet > dive_dry and dive_wet < dive_snow, "a dive on wet turf goes %.1f yards: dry %.1f, snow %.1f" % [dive_wet, dive_dry, dive_snow])

	# Slipping over: on slippery ground, at speed, in a live play, and never
	# otherwise.
	WeatherFeel.values["slip_move"] = 1.0
	WeatherFeel.values["slip_cut"] = 1.0
	weather.set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	_expect(pc.ball_dead, "lined up, the ball is live")
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	runner.move_input = Vector3.LEFT
	runner.integrate(1.0 / 60.0)
	_expect(runner.state == Player.State.NORMAL, "a hard cut before the snap on deep snow left him %s" % Player.State.keys()[runner.state])
	pc.ball_dead = false
	# A man told to walk is not going fast, though it is all the speed he has.
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.ai_speed_scale = 0.3
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	runner.move_input = Vector3.LEFT
	runner.integrate(1.0 / 60.0)
	_expect(runner.state == Player.State.NORMAL, "a man walking who turns round on deep snow was left %s" % Player.State.keys()[runner.state])
	runner.ai_speed_scale = 1.0
	# A client working out its own player ahead of the server does not decide it.
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	runner.move_input = Vector3.LEFT
	runner._predicting = true
	runner.integrate(1.0 / 60.0)
	runner._predicting = false
	_expect(runner.state == Player.State.NORMAL, "a predicted tick on deep snow slipped him over")
	weather.dry()
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	runner.start_spin(1.0)
	_expect(runner.state == Player.State.SPINNING, "a spin on a dry field ended as %s" % Player.State.keys()[runner.state])
	weather.set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.velocity = Vector3.RIGHT * runner.max_speed() * 0.3
	runner.start_spin(1.0)
	_expect(runner.state == Player.State.SPINNING, "a spin at a walk on snow ended as %s" % Player.State.keys()[runner.state])
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	var slips_before: int = game.field.fx.fired.get(&"slip", 0)
	# (The person's own player, so that it is his pad's to feel.)
	game.human.team = runner.team
	game.human.controlled = runner
	runner.start_spin(1.0)
	_expect(runner.state == Player.State.DOWN, "a spin at speed on deep snow, sure to slip, ended as %s" % Player.State.keys()[runner.state])
	_expect(game.field.fx.fired.get(&"slip", 0) == slips_before + 1, "a slip threw nothing up")
	_expect(game.rumble.play_counts.get(&"slip", 0) >= 1, "a slip did not rumble")
	# A hard cut: running one way at speed, wanting the other.
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	runner.move_input = Vector3.LEFT
	runner.integrate(1.0 / 60.0)
	_expect(runner.state == Player.State.DOWN, "a hard cut at speed on deep snow, sure to slip, left him %s" % Player.State.keys()[runner.state])
	weather.dry()
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	runner.move_input = Vector3.LEFT
	runner.integrate(1.0 / 60.0)
	_expect(runner.state == Player.State.NORMAL, "a hard cut on a dry field left him %s" % Player.State.keys()[runner.state])
	WeatherFeel.load_values()

	# Hail beats the wind out of a player.
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.turbo = 0.0
	for i: int in 60:
		runner.integrate(1.0 / 60.0)
	var back_clear: float = runner.turbo
	weather.set_weather(Conditions.Kind.HAIL, 1.0, 0.0)
	_ready_to_run(runner, Vector3(20.0, 0.0, 0.0))
	runner.turbo = 0.0
	for i: int in 60:
		runner.integrate(1.0 / 60.0)
	_expect(runner.turbo < back_clear * 0.7 and runner.turbo > 0.0, "a second of rest gives back %.3f in hail, %.3f on a clear day" % [runner.turbo, back_clear])
	game.free()
	return true


func _ready_to_run(runner: Player, at: Vector3) -> void:
	runner.state = Player.State.NORMAL
	runner.frozen = false
	runner.position = at
	runner.velocity = Vector3.ZERO
	runner.move_input = Vector3.ZERO
	runner.wants_turbo = false
	runner.move_cooldown = 0.0
	runner.dive_get_up_timer = 0.0
	runner._cut_slip_armed = true
	runner.turbo = 1.0


## Yards a free dive carries him, flight and slide.
func _dive(runner: Player, from: Vector3 = Vector3(20.0, 0.0, 0.0)) -> float:
	_ready_to_run(runner, from)
	runner.start_dive(Vector3.RIGHT, -1.0, true)
	for i: int in 600:
		runner.integrate(1.0 / 60.0)
		if runner.state == Player.State.DOWN and runner.velocity.length() < 0.01:
			break
	return runner.position.x - from.x


## Yards he needs to stop from his top speed once the stick is let go.
func _stop(runner: Player) -> float:
	var from: Vector3 = Vector3(20.0, 0.0, 0.0)
	_ready_to_run(runner, from)
	runner.velocity = Vector3.RIGHT * runner.max_speed()
	for i: int in 600:
		runner.integrate(1.0 / 60.0)
		if runner.velocity.length() < 0.01:
			break
	return runner.position.x - from.x


## A loose ball: dead in a puddle and the wetter for it, wild on hailstones.
func _check_ball() -> bool:
	var game: Game = await _match()
	var pc: PlayController = game.play_controller
	game.start_drive(game.home, 50.0)
	pc.line_up(game.offense_playbook.plays[0], game.defense_playbook.plays[0])
	await _frames(5)
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	var weather: Conditions = game.conditions
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 60.0)
	weather.set_weather(Conditions.Kind.CLEAR, 0.0, 0.0)
	weather.ball_wet = 0.0
	var shapes: Array[Vector3] = weather.puddle_shapes()
	_expect(not shapes.is_empty(), "the match's field has no puddle after an hour of rain")
	if shapes.is_empty():
		game.free()
		return true
	var middle: Vector3 = Vector3(shapes[0].x, 0.0, shapes[0].y)
	var splashes: int = game.field.fx.fired.get(&"splash", 0)
	var in_puddle: Vector2 = _drop(game, middle)
	_expect(weather.ball_wet > 0.4, "a ball dropped in a puddle is %.2f wet" % weather.ball_wet)
	# (_drop lets it fall twelve times.)
	_expect(game.field.fx.fired.get(&"splash", 0) == splashes + 12, "twelve balls in a puddle splashed %d times" % (game.field.fx.fired.get(&"splash", 0) - splashes))
	# From high up it still splashes once, and is wetter once.
	weather.ball_wet = 0.0
	splashes = game.field.fx.fired.get(&"splash", 0)
	game.ball.position = middle + Vector3(0.0, 14.0, 0.0)
	game.ball.spike(Vector3(0.0, -15.0, 0.0))
	for tick: int in 300:
		game.ball.integrate(1.0 / 60.0)
	_expect(game.field.fx.fired.get(&"splash", 0) == splashes + 1 and is_equal_approx(weather.ball_wet, WeatherFeel.get_value("puddle_wets")), "a ball thrown down into a puddle splashed %d times and is %.2f wet" % [game.field.fx.fired.get(&"splash", 0) - splashes, weather.ball_wet])
	weather.puddles = 0.0
	weather.ball_wet = 0.0
	var beside: Vector2 = _drop(game, middle)
	_expect(weather.ball_wet == 0.0, "a ball dropped on wet turf got %.2f wet at once" % weather.ball_wet)
	_expect(in_puddle.x < beside.x * 0.6, "a ball comes %.2f yards up out of a puddle, %.2f off the turf" % [in_puddle.x, beside.x])
	_expect(in_puddle.y < beside.y, "a ball goes %.2f yards on from a puddle, %.2f from the turf" % [in_puddle.y, beside.y])

	# Hail: the same ball goes off at wider angles.
	weather.dry()
	var turn_clear: float = _turns(game, 200)
	weather.set_weather(Conditions.Kind.HAIL, 1.0, 1.0)
	var turn_hail: float = _turns(game, 200)
	_expect(turn_hail > turn_clear * 1.3, "a bounce turns %.2f on average in hail, %.2f on a clear day" % [turn_hail, turn_clear])
	game.free()
	return true


## A fumble let fall at `spot`: how high its first bounce comes, and how far
## from the spot it lies in the end (x: height, y: distance; the least over a
## few, the bounce being by chance).
func _drop(game: Game, spot: Vector3) -> Vector2:
	var best: Vector2 = Vector2(INF, INF)
	for i: int in 12:
		var ball: Ball = game.ball
		ball.position = spot + Vector3(0.0, 3.0, 0.0)
		ball.fumble(Vector3(0.5, 0.0, 0.0))
		var landed: bool = false
		var high: float = 0.0
		for tick: int in 600:
			ball.integrate(1.0 / 60.0)
			if ball.grounded:
				landed = true
			if landed:
				high = maxf(high, ball.position.y)
			if landed and ball.loose_velocity().length() < 0.01:
				break
		best.x = minf(best.x, high)
		best.y = minf(best.y, Vector2(ball.position.x - spot.x, ball.position.z - spot.z).length())
	return best


## The average turn, in radians, a fumble's first bounce gives it.
func _turns(game: Game, count: int) -> float:
	var sum: float = 0.0
	for i: int in count:
		var ball: Ball = game.ball
		ball.position = Vector3(30.0, 2.0, 0.0)
		ball.fumble(Vector3(6.0, 0.0, 0.0))
		for tick: int in 120:
			ball.integrate(1.0 / 60.0)
			if ball.grounded:
				break
		var after: Vector3 = ball.loose_velocity()
		sum += absf(Vector2(after.x, after.z).angle())
	return sum / float(count)


## The CPU knows what the field is like: how far a body slides, what to call.
func _check_cpu() -> bool:
	var game: Game = await _match()
	var pc: PlayController = game.play_controller
	game.start_drive(game.home, 50.0)
	pc.line_up(game.offense_playbook.plays[0], game.defense_playbook.plays[0])
	await _frames(5)
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	var weather: Conditions = game.conditions
	var diver: Player = pc.defense.players[0]
	var victim: Player = pc.eligible[0]
	victim.position = Vector3(40.0, 0.0, 0.0)
	victim.state = Player.State.DOWN
	victim.state_timer = 5.0
	victim.velocity = Vector3(8.0, 0.0, 0.0)
	pc.pile_target = victim
	diver.position = Vector3(30.0, 0.0, 0.0)
	var spot_dry: float = pc.pile_spot().x
	var speed_dry: float = pc.pile_dive_speed(6.0, diver)
	var runs_dry: int = _runs_called(game, 600)
	weather.set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	_expect(is_equal_approx(pc.pile_spot().x - 40.0, (spot_dry - 40.0) * 2.0), "a man sliding at 8 is expected %.2f yards on in deep snow, %.2f on a dry field" % [pc.pile_spot().x - 40.0, spot_dry - 40.0])
	_expect(pc.pile_dive_speed(6.0, diver) < speed_dry - 0.5, "a dive to end six yards off leaves at %.2f in deep snow, %.2f on a dry field" % [pc.pile_dive_speed(6.0, diver), speed_dry])
	var runs_snow: int = _runs_called(game, 600)
	_expect(runs_snow > runs_dry + 40, "of 600 calls %d are runs in deep snow, %d on a clear day" % [runs_snow, runs_dry])
	weather.dry()
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 5.0)
	weather.set_weather(Conditions.Kind.HAIL, 1.0, 2.0)
	var deep_storm: int = _runs_called(game, 600, OffensePlay.Category.DEEP)
	weather.dry()
	_expect(deep_storm < _runs_called(game, 600, OffensePlay.Category.DEEP) - 30, "the CPU throws deep as often in a hailstorm (%d of 600)" % deep_storm)
	game.free()
	return true


## How many of `count` calls on first and ten at midfield are of `category`.
func _runs_called(game: Game, count: int, category: OffensePlay.Category = OffensePlay.Category.RUN) -> int:
	var found: int = 0
	# The same draws each time, so that only the weather differs.
	seed(11)
	for i: int in count:
		if game.play_caller.pick_offense(game.offense_playbook.plays, game).category == category:
			found += 1
	return found


## The dev panel's FEEL tab changes the numbers of the match it is open over.
func _check_panel() -> bool:
	var game: Game = await _match()
	var panel: LookPanel = null
	for child: Node in game.get_children():
		if child is LookPanel:
			panel = child as LookPanel
	if panel == null:
		panel = LookPanel.new()
		panel.setup(game)
		game.add_child(panel)
		await process_frame
	panel.show_tab("FEEL")
	_expect(panel._tabs["FEEL"].visible and not panel._tabs["WEATHER"].visible, "the FEEL tab does not show alone")
	for name: String in WeatherFeel.DEFAULTS:
		_expect(panel._feel_sliders.has(name), "the FEEL tab has no slider for %s" % name)
	game.conditions.set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	panel._feel_sliders["feet_loss"].value = 0.2
	_expect(is_equal_approx(game.conditions.grip_feet(), 0.8), "feet_loss at 0.2 on deep snow leaves a grip of %.2f" % game.conditions.grip_feet())
	panel._on_feel_save()
	WeatherFeel.values["feet_loss"] = 0.7
	panel._on_feel_reload()
	_expect(is_equal_approx(WeatherFeel.get_value("feet_loss"), 0.2) and is_equal_approx(panel._feel_sliders["feet_loss"].value, 0.2), "saved and read again, feet_loss is %.2f and its slider at %.2f" % [WeatherFeel.get_value("feet_loss"), panel._feel_sliders["feet_loss"].value])
	panel._on_feel_defaults()
	_expect(WeatherFeel.get_value("feet_loss") == WeatherFeel.DEFAULTS["feet_loss"], "DEFAULTS left feet_loss at %.2f" % WeatherFeel.get_value("feet_loss"))
	await _frames(2)
	_expect(panel._feel_now.text.contains("grip"), "the FEEL tab does not say what the numbers come to: %s" % panel._feel_now.text)
	# The ball's wetness is on the WEATHER tab, with the ground.
	panel._ground_sliders["ball_wet"].value = 0.6
	_expect(is_equal_approx(game.conditions.ball_wet, 0.6) and game.conditions.held, "the ball's slider at 0.6: ball %.2f" % game.conditions.ball_wet)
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
