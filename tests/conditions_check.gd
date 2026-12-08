extends SceneTree
## Check of the time of day (Conditions): what a match rolls, that a game of
## the season always gets the same, how the clock moves on and goes round
## midnight, and how much of a night it is at each hour.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/conditions_check.gd

var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_check_clock()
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


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("conditions_check PASSED")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: ", failure)
	quit(1)
