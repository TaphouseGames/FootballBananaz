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
	_match_checked = true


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
