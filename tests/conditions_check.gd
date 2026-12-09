extends SceneTree
## Check of the time of day (Conditions): what a match rolls, that a game of
## the season always gets the same, how the clock moves on and goes round
## midnight, and how much of a night it is at each hour.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/conditions_check.gd

const LOOK_PATH: String = "user://conditions_check_look.cfg"

## An error in the middle of the match's check ends it without a word.
var _match_checked: bool = false
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_check_clock()
	_expect(_check_weather(), "the check of the weather did not get to its end")
	_check_look()
	await _check_match()
	_finish()


func _check_clock() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var morning: int = 0
	var evening: int = 0
	for i: int in 2000:
		var rolled: Conditions = Conditions.roll(rng)
		if rolled.time < 7.0 or rolled.time >= 23.0:
			_failures.append("a match rolled %.2f o'clock" % rolled.time)
			break
		morning += int(rolled.time < 12.0)
		evening += int(rolled.time >= 19.0)
	_expect(morning >= 300, "only %d of 2000 matches start before noon" % morning)
	_expect(evening >= 300, "only %d of 2000 matches start from seven in the evening" % evening)

	_expect(Conditions.for_fixture(3, 1, 4).time == Conditions.for_fixture(3, 1, 4).time, "the same game of the season got two times")
	var times: Dictionary[float, bool] = {}
	for round: int in 10:
		times[Conditions.for_fixture(round, 0, 1).time] = true
	_expect(times.size() >= 5, "ten rounds of the season got only %d times of day" % times.size())
	_expect(Conditions.for_fixture(Season.FINAL_ROUND, 0, 1).time == 21.0, "the final is not at nine in the evening")

	var clock: Conditions = Conditions.at(10.0)
	clock.step(60.0)
	_expect(absf(clock.time - 10.1) < 0.0001, "a minute from ten o'clock is %.4f" % clock.time)
	clock = Conditions.at(10.0, true)
	clock.step(60.0)
	_expect(clock.time == 10.0, "a stopped clock moved to %.4f" % clock.time)
	clock = Conditions.at(23.95)
	clock.step(60.0)
	_expect(absf(clock.time - 0.05) < 0.0001, "a minute over midnight is %.4f" % clock.time)

	_expect(Conditions.at(13.0).night_amount() == 0.0, "it is night at one in the afternoon")
	_expect(Conditions.at(22.0).night_amount() == 1.0, "it is not night at ten in the evening")
	_expect(Conditions.at(2.0).night_amount() == 1.0, "it is not night at two in the morning")
	_expect(Conditions.at(7.0).night_amount() == 0.0, "it is still night at seven in the morning")
	var before: float = 0.0
	for hour: float in [19.0, 19.5, 20.0, 20.5]:
		var now: float = Conditions.at(hour).night_amount()
		_expect(now >= before, "the night goes back at %.1f" % hour)
		before = now
	_expect(not Conditions.at(13.0).is_night() and Conditions.at(22.0).is_night(), "is_night is wrong at one or at ten")


## What a match rolls for its weather, how the ground takes it and gives it up,
## how the one change comes in, and where the puddles lie.
func _check_weather() -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var rolls: int = 4000
	var clear: int = 0
	var clear_wet: int = 0
	var bare_snow: int = 0
	var changing: int = 0
	var at_half: int = 0
	var several: int = 0
	var most: int = 0
	var started: Dictionary[int, int] = {}
	for i: int in rolls:
		var rolled: Conditions = Conditions.roll(rng)
		started[rolled.kind] = started.get(rolled.kind, 0) + 1
		if rolled.kind == Conditions.Kind.SNOW and rolled.snow < 0.08:
			bare_snow += 1
		if rolled.kind == Conditions.Kind.CLEAR:
			clear += 1
			clear_wet += int(rolled.wetness > 0.0 or rolled.puddles > 0.0 or rolled.snow > 0.0)
		changing += int(not rolled.changes.is_empty())
		at_half += int(not rolled.changes.is_empty() and float(rolled.changes[0][0]) >= Conditions.AT_HALF)
		if rolled.kind == Conditions.Kind.HAIL and not rolled.changes.is_empty() and float(rolled.changes[0][0]) >= Conditions.AT_HALF:
			_failures.append("a squall a match starts in lasts until halftime")
			break
		# A squall coming and passing is one change.
		var events: int = 0
		for at: int in rolled.changes.size():
			events += int(at == 0 or rolled.changes[at - 1][1] != Conditions.Kind.HAIL)
			if at > 0 and float(rolled.changes[at][0]) <= float(rolled.changes[at - 1][0]):
				_failures.append("a match's changes are out of order: %s" % [rolled.changes])
		several += int(events > 1)
		most = maxi(most, events)
		if rolled.kind == Conditions.Kind.HAIL and rolled.changes.is_empty():
			_failures.append("a match that starts in hail never sees it pass")
			break
		var all: Array[float] = [rolled.strength, rolled.wetness, rolled.puddles, rolled.snow, rolled.hail_cover, rolled.gloom()]
		if all.min() < 0.0 or all.max() > 1.0:
			_failures.append("a rolled match has a value out of 0 to 1: %s" % [all])
			break
	_expect(clear >= rolls * 0.45 and clear <= rolls * 0.55, "%d of %d matches start clear" % [clear, rolls])
	for kind: int in [Conditions.Kind.RAIN, Conditions.Kind.HAIL, Conditions.Kind.SNOW]:
		_expect(started.get(kind, 0) > 0, "no match starts in %s" % Conditions.KIND_NAMES[kind])
	_expect(changing >= rolls * 0.28 and changing <= rolls * 0.42, "%d of %d matches have a change to come" % [changing, rolls])
	_expect(several >= rolls * 0.02 and several <= rolls * 0.09, "%d of %d matches have more than one change to come" % [several, rolls])
	_expect(most >= 2 and most <= 5, "the most changes a match has to come is %d" % most)
	_expect(at_half >= changing * 0.15 and at_half <= changing * 0.5, "%d of %d changes come at halftime" % [at_half, changing])
	_expect(bare_snow == 0, "%d matches start in falling snow with next to none on the ground" % bare_snow)
	# (Puddles under a clear sky only where the rain was seen to stop.)
	_expect(clear_wet == 0, "%d of %d clear matches start on a wet or white field" % [clear_wet, clear])

	var once: Conditions = Conditions.for_fixture(3, 1, 4)
	var again: Conditions = Conditions.for_fixture(3, 1, 4)
	_expect(once.kind == again.kind and once.strength == again.strength and once.wetness == again.wetness and once.snow == again.snow and once.seed == again.seed and once.changes == again.changes, "the same game of the season got two weathers")
	var plain: Conditions = Conditions.at(13.0, true)
	_expect(plain.kind == Conditions.Kind.CLEAR and plain.wetness == 0.0 and plain.puddles == 0.0 and plain.snow == 0.0 and plain.hail_cover == 0.0 and plain.changes.is_empty() and plain.gloom() == 0.0, "a match given only an hour is not clear and dry")

	var wet: Conditions = Conditions.at(13.0).set_weather(Conditions.Kind.RAIN, 1.0, 60.0)
	_expect(wet.wetness > 0.9 and wet.puddles > 0.5 and wet.amount(Conditions.Kind.RAIN) == 1.0, "an hour of heavy rain: wetness %.2f, puddles %.2f, falling %.2f" % [wet.wetness, wet.puddles, wet.amount(Conditions.Kind.RAIN)])
	var fresh: Conditions = Conditions.at(13.0).set_weather(Conditions.Kind.RAIN, 1.0, 0.5)
	_expect(fresh.puddles == 0.0 and fresh.wetness > 0.2 and fresh.wetness < 1.0, "half a minute of heavy rain: wetness %.2f, puddles %.2f" % [fresh.wetness, fresh.puddles])
	_expect(Conditions.at(13.0).set_weather(Conditions.Kind.SNOW, 1.0, 60.0).snow > 0.9, "an hour of heavy snow does not cover the field")
	_expect(Conditions.at(13.0).set_weather(Conditions.Kind.SNOW, 1.0, 2.0).snow < 0.2, "two minutes of snow cover the field")

	# The sky clears: the ground keeps what fell, and dries.
	wet.set_weather(Conditions.Kind.CLEAR, 0.0, 0.0)
	_expect(wet.wetness > 0.9, "the rain stopping dried the field at once")
	for i: int in 20 * 60:
		wet.step(1.0)
	_expect(wet.wetness < 0.3, "twenty clear minutes left the field at %.2f wet" % wet.wetness)
	var stones: Conditions = Conditions.at(13.0)
	stones.hail_cover = 1.0
	for i: int in 3 * 60:
		stones.step(1.0)
	_expect(stones.hail_cover < 0.05, "three minutes on, %.2f of the hail still lies" % stones.hail_cover)

	# The change: nothing until its time, then in over some seconds.
	var turning: Conditions = Conditions.at(13.0)
	turning.changes = [[10.0, Conditions.Kind.RAIN, 0.8]]
	for i: int in 90:
		turning.step(0.1)
	_expect(turning.kind == Conditions.Kind.CLEAR and turning.amount(Conditions.Kind.RAIN) == 0.0, "the rain came before its time")
	for i: int in 20:
		turning.step(0.1)
	_expect(turning.kind == Conditions.Kind.RAIN and turning.amount(Conditions.Kind.RAIN) > 0.0 and turning.amount(Conditions.Kind.RAIN) < 0.2, "a second into the change: %s, falling %.2f" % [Conditions.KIND_NAMES[turning.kind], turning.amount(Conditions.Kind.RAIN)])
	_expect(turning.stale > 0.0, "the change did not make the look stale")
	for i: int in 690:
		turning.step(0.1)
	_expect(absf(turning.amount(Conditions.Kind.RAIN) - 0.8) < 0.01 and turning.changes.is_empty(), "eighty seconds on the rain falls at %.2f" % turning.amount(Conditions.Kind.RAIN))

	# A squall crosses the rain and gives way to it again.
	var squall: Conditions = Conditions.at(13.0).set_weather(Conditions.Kind.RAIN, 0.6, 10.0)
	squall.changes = [[1.0, Conditions.Kind.HAIL, 1.0], [40.0, Conditions.Kind.RAIN, 0.6]]
	for i: int in 50:
		squall.step(0.1)
	_expect(squall.kind == Conditions.Kind.HAIL and squall.amount(Conditions.Kind.RAIN) > 0.0 and squall.amount(Conditions.Kind.HAIL) > 0.0, "the hail and the rain do not cross")
	for i: int in 800:
		squall.step(0.1)
	_expect(squall.kind == Conditions.Kind.RAIN and squall.amount(Conditions.Kind.HAIL) == 0.0 and squall.hail_cover > 0.0, "the squall did not pass and leave its stones")

	var stopped: Conditions = Conditions.at(13.0, true)
	stopped.changes = [[1.0, Conditions.Kind.RAIN, 1.0]]
	stopped.step(5.0)
	stopped.step(5.0)
	_expect(stopped.time == 13.0 and stopped.amount(Conditions.Kind.RAIN) > 0.0, "a stopped clock stopped the weather too")
	var held: Conditions = Conditions.at(13.0).set_weather(Conditions.Kind.RAIN, 1.0, 0.0)
	held.held = true
	held.step(60.0)
	_expect(held.wetness == 0.0 and held.time > 13.0, "held weather moved, or held the clock")
	held.held = false
	held.snow = 0.5
	held.dry()
	_expect(held.kind == Conditions.Kind.CLEAR and held.amount(Conditions.Kind.RAIN) == 0.0 and held.wetness == 0.0 and held.snow == 0.0, "dried, the field is not dry under a clear sky")
	var made: Conditions = Conditions.at(13.0)
	made.change_now()
	_expect(made.kind != Conditions.Kind.CLEAR, "a change asked for on a clear day brought nothing")

	# Halftime: the day moves on while the teams are in, over a few seconds
	# and not at a jump, and a change that waited for it starts.
	var half: Conditions = Conditions.at(10.0)
	half.hours_per_minute = 0.0
	half.changes = [[Conditions.AT_HALF, Conditions.Kind.HAIL, 1.0], [Conditions.AT_HALF + 60.0, Conditions.Kind.CLEAR, 0.0]]
	for i: int in 700:
		half.step(1.0)
	_expect(half.kind == Conditions.Kind.CLEAR and half.time == 10.0, "a change waiting for halftime came without it")
	half.halftime(0.5)
	half.step(1.0)
	_expect(half.time > 10.0 and half.time < 10.4, "a second into halftime it is %.2f o'clock" % half.time)
	_expect(half.kind == Conditions.Kind.HAIL, "the change that waited for halftime did not start at it")
	for i: int in 30:
		half.step(1.0)
	_expect(absf(half.time - 10.5) < 0.0001, "after halftime it is %.3f o'clock, not half past ten" % half.time)
	for i: int in 40:
		half.step(1.0)
	_expect(half.kind == Conditions.Kind.CLEAR, "the squall that came at halftime did not pass a minute later")
	var still: Conditions = Conditions.at(10.0, true)
	still.halftime(0.5)
	still.step(10.0)
	_expect(still.time == 10.0, "halftime moved a stopped clock")

	# The puddles.
	var ground: Conditions = Conditions.at(13.0)
	ground.seed = 11
	ground.lay_puddles(100.0, 53.33, 10.0)
	var other: Conditions = Conditions.at(13.0)
	other.seed = 12
	other.lay_puddles(100.0, 53.33, 10.0)
	var same: Conditions = Conditions.at(13.0)
	same.seed = 11
	same.lay_puddles(100.0, 53.33, 10.0)
	_expect(ground.puddle_shapes().is_empty() and ground.puddle_at(Vector3(50.0, 0.0, 0.0)) == 0.0, "a dry field has puddles")
	ground.puddles = 1.0
	other.puddles = 1.0
	same.puddles = 1.0
	var shapes: Array[Vector3] = ground.puddle_shapes()
	_expect(shapes.size() == 14, "a flooded field has %d puddles" % shapes.size())
	_expect(shapes == same.puddle_shapes(), "the same seed laid other puddles")
	_expect(shapes != other.puddle_shapes(), "another seed laid the same puddles")
	for shape: Vector3 in shapes:
		_expect(shape.x - shape.z * 0.5 >= -10.0 and shape.x + shape.z * 0.5 <= 110.0 and absf(shape.y) + shape.z * 0.5 <= 26.665 and shape.z >= 1.5 and shape.z <= 4.0, "a puddle lies off the field or is the wrong size: %s" % shape)
	if not shapes.is_empty():
		_expect(ground.puddle_at(Vector3(shapes[0].x, 0.0, shapes[0].y)) > 0.9, "the middle of a puddle is not in it")
		_expect(ground.puddle_at(Vector3(shapes[0].x + shapes[0].z + 0.1, 0.0, shapes[0].y)) < 0.9, "past a puddle's edge is as deep as its middle")
	ground.puddles = 0.2
	_expect(ground.puddle_shapes().size() > 0 and ground.puddle_shapes().size() < 14, "a field with few puddles has %d" % ground.puddle_shapes().size())
	return true


func _check_look() -> void:
	var kept: String = MatchLook.file
	MatchLook.file = LOOK_PATH
	DirAccess.remove_absolute(LOOK_PATH)
	MatchLook.load_values()

	var at: Array = MatchLook.blend(13.0)
	_expect(at[0] == 2 and at[1] == 3 and at[2] == 0.0, "one o'clock is not noon itself: %s" % [at])
	at = MatchLook.blend(14.75)
	_expect(at[0] == 2 and at[1] == 3 and absf(at[2] - 0.5) < 0.001, "a quarter to three is not half way from noon to the afternoon: %s" % [at])
	# The night stays the night until the morning comes (Conditions.DAWN_FROM).
	at = MatchLook.blend(2.0)
	_expect(at[0] == 5 and at[1] == 0 and at[2] == 0.0, "two in the morning is not the night itself: %s" % [at])
	at = MatchLook.blend(6.0)
	_expect(at[0] == 5 and at[1] == 0 and absf(at[2] - 0.5) < 0.001, "six in the morning is not half way from the night to the dawn: %s" % [at])
	_expect(MatchLook.color(MatchLook.FOG_COLOR, 1.0) == MatchLook.FOG_COLOR[5], "the air at one in the morning is not the night's")
	_expect(MatchLook.blend(22.0)[0] == 5, "ten in the evening is not the night")

	_expect(MatchLook.value("sun_pitch", 13.0) == 60.0, "the sun at noon stands at %.1f" % MatchLook.value("sun_pitch", 13.0))
	_expect(MatchLook.value("sun_pitch", 22.0) == 76.0, "the light at night stands at %.1f" % MatchLook.value("sun_pitch", 22.0))
	var mean: float = (MatchLook.TUNABLES["sun_energy"][2] + MatchLook.TUNABLES["sun_energy"][3]) * 0.5
	_expect(absf(MatchLook.value("sun_energy", 14.75) - mean) < 0.0001, "between noon and the afternoon the sun is not between the two")
	_expect(MatchLook.color(MatchLook.SUN_COLOR, 13.0) == MatchLook.SUN_COLOR[2], "the sun's colour at noon is not noon's")

	# A file from before there were six moments: a day and a night.
	var old: ConfigFile = ConfigFile.new()
	old.set_value("day", "sun_energy", 1.3)
	old.set_value("night", "sun_energy", 0.5)
	old.save(LOOK_PATH)
	MatchLook.load_values()
	var read: Array = MatchLook.values["sun_energy"]
	_expect(read[1] == 1.3 and read[2] == 1.3 and read[3] == 1.3, "the old day's number did not become the morning's, noon's and the afternoon's: %s" % [read])
	_expect(read[5] == 0.5, "the old night's number did not become the night's")
	_expect(read[0] == MatchLook.TUNABLES["sun_energy"][0] and read[4] == MatchLook.TUNABLES["sun_energy"][4], "an old file changed the dawn or the dusk")

	for moment: int in 6:
		MatchLook.values["exposure"][moment] = 0.5 + 0.1 * moment
	_expect(MatchLook.save_values() == OK, "the look could not be saved")
	MatchLook.load_values()
	for moment: int in 6:
		_expect(absf(MatchLook.values["exposure"][moment] - (0.5 + 0.1 * moment)) < 0.001, "the %s's exposure was not read as written" % MatchLook.MOMENTS[moment])
	_expect(MatchLook.values["sun_energy"][2] == 1.3, "saving lost the noon's sun")

	var wild: ConfigFile = ConfigFile.new()
	wild.set_value("noon", "sun_energy", 99.0)
	wild.set_value("dusk", "sun_energy", "bright")
	wild.save(LOOK_PATH)
	MatchLook.load_values()
	_expect(MatchLook.values["sun_energy"][2] == MatchLook.RANGES["sun_energy"][1], "a number past the most was not held to it")
	_expect(MatchLook.values["sun_energy"][4] == MatchLook.TUNABLES["sun_energy"][4], "nonsense in the file was taken for a number")

	# What the weather does to the look is kept in the same file.
	DirAccess.remove_absolute(LOOK_PATH)
	MatchLook.load_values()
	_expect(MatchLook.weather == MatchLook.WEATHER, "without a file the weather's numbers are not the built-in ones")
	MatchLook.weather["sun_cut"] = 0.33
	_expect(MatchLook.save_values() == OK, "the weather's look could not be saved")
	MatchLook.weather["sun_cut"] = 0.9
	MatchLook.load_values()
	_expect(absf(MatchLook.weather["sun_cut"] - 0.33) < 0.001, "the weather's sun was not read as written")
	_expect(MatchLook.values["sun_energy"][2] == MatchLook.TUNABLES["sun_energy"][2], "saving the weather's look changed noon's")
	wild = ConfigFile.new()
	wild.set_value("weather", "fog_density", 5.0)
	wild.set_value("weather", "sun_cut", "dark")
	wild.save(LOOK_PATH)
	MatchLook.load_values()
	_expect(MatchLook.weather["fog_density"] == MatchLook.WEATHER_RANGES["fog_density"][1], "the weather's fog past the most was not held to it")
	_expect(MatchLook.weather["sun_cut"] == MatchLook.WEATHER["sun_cut"], "nonsense in the file was taken for the weather's sun")

	DirAccess.remove_absolute(LOOK_PATH)
	MatchLook.file = kept
	MatchLook.load_values()


## A match takes the time it was given, moves it on while it is played and
## not while it is paused, and rolls its own when given none.
func _check_match() -> void:
	Settings.use(Settings.Quality.LOW)
	# The tree runs from the first frame on: a match added before it has not started.
	await process_frame
	Game.start_conditions = Conditions.at(19.0)
	var game: Game = await _match()
	_expect(absf(game.conditions.time - 19.0) < 0.01, "a match given seven in the evening starts at %.2f" % game.conditions.time)
	_expect(Game.start_conditions == null, "the match left its time for the next one")
	await _frames(120)
	_expect(game.conditions.time > 19.0, "the clock of day did not move in two seconds of a match")
	paused = true
	var held: float = game.conditions.time
	await _frames(60)
	_expect(game.conditions.time == held, "the clock of day moved while the match was paused")
	paused = false
	game.free()

	# A match nobody gave a time (a check, a gallery) is at one in the afternoon
	# and stays there: only the menu has a match roll.
	game = await _match()
	_expect(game.conditions.time == 13.0 and game.conditions.frozen, "a match given no time is at %.2f, the clock %s" % [game.conditions.time, "stopped" if game.conditions.frozen else "running"])
	var environment: Environment = (game.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	_expect(environment.ambient_light_source == Environment.AMBIENT_SOURCE_SKY, "by day the sky does not light what the sun does not")
	game.free()

	# Through the dusk: the sun goes round and down, and the lamps come on.
	Game.start_conditions = Conditions.at(18.9)
	game = await _match()
	var sun: DirectionalLight3D = game.get_node(^"Sun") as DirectionalLight3D
	var before: Vector3 = sun.rotation
	_expect(game.field.stadium.find_child("Halo", true, false) == null, "the lamps are lit before seven in the evening")
	game.conditions.hours_per_minute = 30.0
	await _frames(90)
	_expect(game.conditions.time > 19.5 and game.conditions.time < 20.0, "a second and a half at thirty hours a minute from 18.9 is %.2f" % game.conditions.time)
	_expect(not sun.rotation.is_equal_approx(before), "the sun did not move through the dusk")
	var dusk_lamp: MeshInstance3D = game.field.stadium.find_child("Halo", true, false) as MeshInstance3D
	_expect(dusk_lamp != null and dusk_lamp.visible, "the lamps did not come on through the dusk")
	environment = (game.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	_expect(environment.ambient_light_sky_contribution < 1.0 and environment.ambient_light_sky_contribution > 0.0, "the sky's light is not on its way out in the dusk")
	game.free()

	# Over midnight: still night, and no jump.
	Game.start_conditions = Conditions.at(23.99)
	game = await _match()
	game.conditions.hours_per_minute = 30.0
	await _frames(120)
	_expect(game.conditions.time < 1.5, "two seconds at thirty hours a minute from midnight is %.2f" % game.conditions.time)
	_expect(game.conditions.night_amount() == 1.0, "it is not night after midnight")
	var lamp: MeshInstance3D = game.field.stadium.find_child("Halo", true, false) as MeshInstance3D
	_expect(lamp != null and lamp.visible, "the towers' lamps are not lit after midnight")
	game.free()
	_expect(await _check_ground(), "the check of the ground did not get to its end")
	_expect(await _check_sky(), "the check of the sky did not get to its end")
	_expect(await _check_halftime(), "the check of the halftime did not get to its end")
	_expect(await _check_falling(), "the check of the falling did not get to its end")
	_expect(await _check_panel(), "the check of the panel did not get to its end")
	_expect(await _check_net(), "the check of the sending did not get to its end")
	_match_checked = true


## The dev panel's WEATHER tab sets the weather of the match it is open over.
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
	panel.show_tab("WEATHER")
	_expect(panel._tabs["WEATHER"].visible and not panel._tabs["LOOK"].visible and not panel._tabs["TIME"].visible, "the WEATHER tab does not show alone")
	panel._on_kind_step(1)
	_expect(game.conditions.kind == Conditions.Kind.RAIN and game.conditions.amount(Conditions.Kind.RAIN) >= 0.6, "one step from clear is %s, falling %.2f" % [Conditions.KIND_NAMES[game.conditions.kind], game.conditions.amount(Conditions.Kind.RAIN)])
	_expect(_global(&"rain") >= 0.6, "the match was not lit again for the panel's rain")
	panel._on_kind_step(-1)
	_expect(game.conditions.kind == Conditions.Kind.CLEAR and game.conditions.amount(Conditions.Kind.RAIN) == 0.0, "a step back is not clear")
	panel._ground_sliders["snow"].value = 1.0
	_expect(game.conditions.snow == 1.0 and game.conditions.held, "the snow slider at 1: snow %.2f, the weather %s" % [game.conditions.snow, "held" if game.conditions.held else "running"])
	_expect(_global(&"snow_cover") == 1.0, "the match was not lit again for the panel's snow")
	panel._weather_sliders["sun_cut"].value = 0.2
	_expect(MatchLook.weather["sun_cut"] == 0.2, "the panel's slider did not set the weather's cut of the sun")
	MatchLook.load_values()
	panel._on_dry()
	_expect(game.conditions.snow == 0.0 and game.conditions.kind == Conditions.Kind.CLEAR, "DRY left snow or weather")
	var waiting: Conditions = Conditions.at(13.0)
	_expect(LookPanel.coming_text(waiting) == "no change to come", "no change to come reads: %s" % LookPanel.coming_text(waiting))
	waiting.changes = [[130.0, Conditions.Kind.HAIL, 1.0], [190.0, Conditions.Kind.CLEAR, 0.0]]
	_expect(LookPanel.coming_text(waiting) == "next: hail in 2:10", "hail in 130 seconds reads: %s" % LookPanel.coming_text(waiting))
	waiting.changes = [[Conditions.AT_HALF, Conditions.Kind.SNOW, 1.0]]
	_expect(LookPanel.coming_text(waiting) == "next: snow at halftime", "snow at halftime reads: %s" % LookPanel.coming_text(waiting))
	game.free()
	return true


## An online match: the server's hour and weather go to the other machines at
## the start and with every state, and theirs only follow.
func _check_net() -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var served: Conditions = Conditions.roll(rng)
	served.set_weather(Conditions.Kind.RAIN, 0.8, 40.0)
	served.ball_wet = 0.4
	served.lay_puddles(100.0, 53.33, 10.0)
	var sent: PackedFloat32Array = served.net_pack()
	_expect(Conditions.net_fits(sent), "what the server packs does not fit")
	_expect(not Conditions.net_fits(PackedFloat32Array([1.0, 2.0])) and not Conditions.net_fits("rain") and not Conditions.net_fits(null), "nonsense fits")
	var wild: PackedFloat32Array = sent.duplicate()
	wild[1] = 9.0
	_expect(not Conditions.net_fits(wild), "a kind of weather there is not fits")
	wild = sent.duplicate()
	wild[3] = NAN
	_expect(not Conditions.net_fits(wild), "a wetness that is no number fits")
	var shown: Conditions = Conditions.from_net(served.seed, sent)
	shown.lay_puddles(100.0, 53.33, 10.0)
	_expect(shown.frozen and shown.held, "a client's weather runs by itself")
	_expect(is_equal_approx(shown.time, served.time) and shown.kind == served.kind and is_equal_approx(shown.strength, served.strength), "the hour or the weather did not come over")
	_expect(is_equal_approx(shown.wetness, served.wetness) and is_equal_approx(shown.puddles, served.puddles) and is_equal_approx(shown.ball_wet, 0.4), "the ground or the ball did not come over")
	for kind: Conditions.Kind in [Conditions.Kind.RAIN, Conditions.Kind.HAIL, Conditions.Kind.SNOW]:
		_expect(is_equal_approx(shown.amount(kind), served.amount(kind)), "what falls of %s did not come over" % Conditions.KIND_NAMES[kind])
	_expect(shown.puddle_shapes() == served.puddle_shapes() and not shown.puddle_shapes().is_empty(), "the puddles are not where the server has them")
	_expect(is_equal_approx(shown.catch_factor(), served.catch_factor()) and is_equal_approx(shown.grip_feet(), served.grip_feet()), "the game is not as hard here as there")
	# It only follows: a minute of its own changes nothing, the next state does.
	for i: int in 60:
		shown.step(1.0)
		served.step(1.0)
	_expect(is_equal_approx(shown.time, sent[0]) and is_equal_approx(shown.ball_wet, 0.4), "a client's weather moved by itself")
	shown.stale = 0.0
	served.snow = 0.5
	shown.net_apply(served.net_pack())
	_expect(is_equal_approx(shown.time, served.time) and is_equal_approx(shown.ball_wet, served.ball_wet) and shown.ball_wet > 0.5, "the next state did not move the client's weather")
	_expect(shown.stale > 0.0, "the client's match is not to be lit again for the new weather")
	shown.stale = 0.0
	shown.net_apply(served.net_pack())
	_expect(shown.stale == 0.0, "the same weather again is a reason to light the match again")

	# With the match's state: packed here, put back here.
	var game: Game = await _match()
	game.conditions.set_weather(Conditions.Kind.SNOW, 1.0, 30.0)
	var state: Array = NetState.pack(game)
	_expect(NetState.fits(game, state), "a state with the weather in it does not fit")
	var snow: float = game.conditions.snow
	game.conditions.dry()
	NetState.unpack(game, state, -1)
	_expect(is_equal_approx(game.conditions.snow, snow) and game.conditions.kind == Conditions.Kind.SNOW, "the state did not bring the snow back")
	(state[4] as Array)[13] = PackedFloat32Array([1.0])
	_expect(not NetState.fits(game, state), "a state with a broken weather fits")
	game.free()
	return true


## What falls is drawn round the place the camera looks at, more of it at a
## higher quality, and the ground's dust takes the colour of what lies on it.
func _check_falling() -> bool:
	var game: Game = await _match()
	var clear_tint: Color = game.field.fx.ground_tint(Vector3(50.0, 0.0, 12.0))
	await _frames(10)
	for kind: Conditions.Kind in [Conditions.Kind.RAIN, Conditions.Kind.HAIL, Conditions.Kind.SNOW]:
		_expect(game.weather_fx.falling(kind) == 0, "%s falls from a clear sky" % Conditions.KIND_NAMES[kind])
	game.conditions.set_weather(Conditions.Kind.RAIN, 1.0, 1.0)
	await _frames(10)
	var low: int = game.weather_fx.falling(Conditions.Kind.RAIN)
	_expect(low > 0 and game.weather_fx.falling(Conditions.Kind.SNOW) == 0 and game.weather_fx.falling(Conditions.Kind.HAIL) == 0, "in heavy rain: %d of rain, %d of snow, %d of hail" % [low, game.weather_fx.falling(Conditions.Kind.SNOW), game.weather_fx.falling(Conditions.Kind.HAIL)])
	# Light rain is less of it.
	game.conditions.set_weather(Conditions.Kind.RAIN, 0.3, 0.0)
	await _frames(10)
	_expect(game.weather_fx.falling(Conditions.Kind.RAIN) > 0 and game.weather_fx.falling(Conditions.Kind.RAIN) < low, "light rain is %d drops to heavy rain's %d" % [game.weather_fx.falling(Conditions.Kind.RAIN), low])
	game.conditions.set_weather(Conditions.Kind.RAIN, 1.0, 0.0)
	# The options change the quality in the middle of a match.
	Settings.use(Settings.Quality.HIGH)
	await _frames(10)
	_expect(game.weather_fx.falling(Conditions.Kind.RAIN) > low * 2, "at HIGH %d drops fall to LOW's %d" % [game.weather_fx.falling(Conditions.Kind.RAIN), low])
	Settings.use(Settings.Quality.LOW)
	# The camera cuts to the other end of the field.
	game.camera_rig.shot(Vector3(92.0, 18.0, 16.0), Vector3(92.0, 0.0, -4.0), true)
	await _frames(2)
	_expect(Vector2(game.weather_fx.centre.x - 92.0, game.weather_fx.centre.z + 4.0).length() < 1.0, "the rain is round %s, the camera looks at (92, -4)" % game.weather_fx.centre)
	game.conditions.set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	await _frames(10)
	_expect(game.weather_fx.falling(Conditions.Kind.SNOW) > 0 and game.weather_fx.falling(Conditions.Kind.RAIN) == 0, "in heavy snow: %d of snow, %d of rain" % [game.weather_fx.falling(Conditions.Kind.SNOW), game.weather_fx.falling(Conditions.Kind.RAIN)])
	# Snow is slow: it is born all through the air, so that a cut or a pan of
	# the camera finds flakes at every height without a long run-up.
	var flakes: CPUParticles3D = game.weather_fx._falls[Conditions.Kind.SNOW][0]
	_expect(flakes.emission_box_extents.y >= WeatherFx.HEIGHT * 0.4, "snow is born in a layer %.1f yards deep" % (flakes.emission_box_extents.y * 2.0))
	_expect(flakes.preprocess <= 1.0, "a cut in snow works out %.1f seconds of snowfall in one frame" % flakes.preprocess)
	_expect(game.weather_fx.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF, "what falls is smoothed between ticks though it is moved every frame")
	var white: Color = game.field.fx.ground_tint(Vector3(50.0, 0.0, 12.0))
	_expect(minf(white.r, minf(white.g, white.b)) > 0.7, "what is kicked up off deep snow is %s" % white)
	game.conditions.dry()
	_expect(game.field.fx.ground_tint(Vector3(50.0, 0.0, 12.0)) == clear_tint, "the dust of a dry field changed colour")
	game.free()
	return true


## The teams go in: when they come out it is later in the day.
func _check_halftime() -> bool:
	Game.start_conditions = Conditions.at(15.0)
	var game: Game = await _match()
	game.tuning.halftime_day_hours = 0.5
	await _frames(30)
	game.play_controller.state_machine.transition(&"Halftime")
	await _frames(420)
	_expect(game.conditions.time > 15.5 and game.conditions.time < 15.6, "seven seconds into halftime from three o'clock it is %.2f" % game.conditions.time)
	game.free()
	return true


## The weather draws the clouds in, dims the sun and thickens the air; a
## clear day is lit as it was before there was any weather.
func _check_sky() -> bool:
	var game: Game = await _match()
	var sun: DirectionalLight3D = game.get_node(^"Sun") as DirectionalLight3D
	var environment: Environment = (game.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	var sky: ShaderMaterial = environment.sky.sky_material as ShaderMaterial
	var clear_sun: float = sun.light_energy
	_expect(is_equal_approx(clear_sun, MatchLook.value("sun_energy", 13.0)), "a clear noon's sun is %.3f, not the look's own %.3f" % [clear_sun, MatchLook.value("sun_energy", 13.0)])
	_expect(is_equal_approx(environment.fog_density, 0.0008), "a clear day's air is %.4f thick" % environment.fog_density)
	_expect(is_equal_approx(sun.shadow_opacity, 1.0), "a clear day's shadows are %.2f deep" % sun.shadow_opacity)
	_expect(environment.fog_light_color.is_equal_approx(MatchLook.FOG_COLOR[2]), "a clear noon's air is not noon's colour")
	_expect(is_equal_approx(float(sky.get_shader_parameter(&"sun_size")), 0.06) and is_equal_approx(float(sky.get_shader_parameter(&"cloud_cover")), 0.65), "a clear noon's sky has another sun or other clouds")
	_expect((sky.get_shader_parameter(&"top_color") as Color).is_equal_approx(MatchLook.SKY[&"top_color"][2]), "a clear noon's sky is not noon's blue")

	game.conditions.set_weather(Conditions.Kind.RAIN, 1.0, 5.0)
	game.light()
	var rain_fog: float = environment.fog_density
	_expect(sun.light_energy < clear_sun * 0.5, "in heavy rain the sun still shines at %.2f of a clear day's" % (sun.light_energy / clear_sun))
	_expect(rain_fog > 0.002 and rain_fog < 0.005, "in heavy rain the air is %.4f thick" % rain_fog)
	_expect(sun.shadow_opacity < 0.5, "in heavy rain the shadows are %.2f deep" % sun.shadow_opacity)
	_expect(absf(float(sky.get_shader_parameter(&"sun_size"))) < 0.001, "in heavy rain the sun shows in the sky")
	_expect(float(sky.get_shader_parameter(&"cloud_cover")) > 0.99, "in heavy rain the sky is not full of cloud")
	var top: Color = sky.get_shader_parameter(&"top_color") as Color
	_expect(top.s < 0.35, "in heavy rain the sky is still blue (%s)" % top)
	_expect(environment.adjustment_saturation < MatchLook.value("saturation", 13.0), "in heavy rain the colours are as strong as ever")

	game.conditions.set_weather(Conditions.Kind.SNOW, 1.0, 5.0)
	game.light()
	_expect(environment.fog_density > rain_fog, "heavy snow hides no more than heavy rain (%.4f)" % environment.fog_density)
	# At night the light is the stadium's own: cloud takes little of it.
	game.conditions.dry()
	game.conditions.time = 22.0
	game.light()
	var night_sun: float = sun.light_energy
	game.conditions.set_weather(Conditions.Kind.RAIN, 1.0, 5.0)
	game.light()
	var night_fill: float = environment.ambient_light_energy
	_expect(night_fill < MatchLook.value("ambient_energy", 22.0), "rain at night takes nothing off the light in the shadows")
	_expect(sun.light_energy > night_sun * 0.75 and sun.light_energy < night_sun, "in heavy rain at night the lamps give %.2f of their light" % (sun.light_energy / night_sun))
	# Snow on the ground throws the lamps' light back: a snowy night is light.
	game.conditions.set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	game.light()
	_expect(environment.ambient_light_energy > MatchLook.value("ambient_energy", 22.0) * 1.3, "a snowy night has %.2f of light in its shadows, a clear one %.2f" % [environment.ambient_light_energy, MatchLook.value("ambient_energy", 22.0)])
	game.free()
	return true


## The ground of a match shows its weather, and goes on showing it as it moves.
func _check_ground() -> bool:
	Game.start_conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 1.0, 60.0)
	var game: Game = await _match()
	_expect(_global(&"wetness") > 0.9, "an hour of rain left the turf %.2f wet" % _global(&"wetness"))
	_expect(_global(&"rain") == 1.0, "the turf is not told it rains")
	_expect(int(game.field.turf_material.get_shader_parameter(&"puddle_count")) >= 8, "an hour of rain left %s puddles on the turf" % game.field.turf_material.get_shader_parameter(&"puddle_count"))
	game.free()

	Game.start_conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	game = await _match()
	_expect(_global(&"snow_cover") > 0.9, "an hour of snow left the turf %.2f white" % _global(&"snow_cover"))
	game.free()

	game = await _match()
	_expect(_global(&"wetness") == 0.0 and _global(&"snow_cover") == 0.0 and _global(&"hail_cover") == 0.0 and _global(&"rain") == 0.0, "a match given no weather is not dry")
	_expect(int(game.field.turf_material.get_shader_parameter(&"puddle_count")) == 0, "a match given no weather has puddles")
	game.free()

	# The weather turns: the match shows it without being asked.
	var turning: Conditions = Conditions.at(13.0, true)
	turning.changes = [[0.5, Conditions.Kind.RAIN, 1.0]]
	Game.start_conditions = turning
	game = await _match()
	await _frames(180)
	_expect(_global(&"rain") > 0.05, "three seconds on, the turf has not heard of the rain (%.3f)" % _global(&"rain"))
	_expect(_global(&"wetness") > 0.0, "three seconds on, the turf is as dry as before")
	game.free()

	Game.start_conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.HAIL, 1.0, 1.0)
	game = await _match()
	_expect(_global(&"hail_cover") > 0.5, "a minute of hail left %.2f of the turf under stones" % _global(&"hail_cover"))
	game.free()
	# The main menu is dry.
	MatchLook.set_shaders(0.0)
	_expect(_global(&"wetness") == 0.0 and _global(&"snow_cover") == 0.0 and _global(&"hail_cover") == 0.0 and _global(&"rain") == 0.0, "the menu's shaders kept the last match's weather")
	return true


## What the shaders were last told for `name` (nothing drawn can be asked).
func _global(name: StringName) -> float:
	return MatchLook.shown.get(name, -1.0)


func _match() -> Game:
	var game: Game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	game.tuning = game.tuning.duplicate() as Tuning
	game.tuning.audio_enabled = false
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
	_expect(_match_checked, "the check of a match did not get to its end")
	if _failures.is_empty():
		print("conditions_check PASSED")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: ", failure)
	quit(1)
