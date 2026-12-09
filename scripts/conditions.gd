class_name Conditions
extends RefCounted
## What a match is played in: the time of day, which moves on while it is
## played, and the weather: what falls, what lies on the ground from what fell
## before, and the one change that may come. A match rolls its own; a game of
## the season always gets the same; the dev panel (LookPanel) sets it by hand.
## MatchLook lights the match by it, the turf and WeatherFx show it.

## What can fall.
## The weather has turned to `to` (a Kind): what was to come has come.
signal turned(to: int)
## Lightning: `near` from 0 (far off, the thunder late and faint) to 1 (right
## over the stadium).
signal struck(near: float)

enum Kind { CLEAR, RAIN, HAIL, SNOW }
const KIND_NAMES: PackedStringArray = ["clear", "rain", "hail", "snow"]

## The earliest and the latest a match starts, in hours of the day.
const ROLL_FROM: float = 7.0
const ROLL_TO: float = 23.0
## When the season's final is played: under the lights.
const FINAL_TIME: float = 21.0
## Between these hours the evening turns into night, and the night into morning.
const DUSK_FROM: float = 19.0
const DUSK_TO: float = 20.5
const DAWN_FROM: float = 5.5
const DAWN_TO: float = 7.0

## Of a hundred matches, how many start clear, in rain and in snow; the rest
## start in a squall of hail.
const START_CLEAR: float = 0.5
const START_RAIN: float = 0.28
const START_SNOW: float = 0.16
## How hard it falls, at the least, and how long it has, at the most (minutes).
const LEAST_STRENGTH: float = 0.3
const MOST_AGE: float = 90.0
## A clear match this often comes after rain or snow that ended up to so many
## minutes ago.
const AFTERMATH: float = 0.3
const AFTERMATH_AGO: Vector2 = Vector2(2.0, 30.0)
## This share of matches that do not start in hail see the weather change, so
## many seconds in. (One that starts in hail always sees it pass.)
const CHANGE_SHARE: float = 0.3
const CHANGE_AT: Vector2 = Vector2(45.0, 600.0)
## After a change another follows this often, so many seconds later: a match
## with two is rare, one with three a story to tell.
const MORE_SHARE: float = 0.15
const MORE_AFTER: Vector2 = Vector2(90.0, 400.0)
## This share of those changes waits for halftime, and comes in as the teams
## come back out. Such a change's second is AT_HALF, or later by its place in
## a squall, until halftime() gives it its real one.
const HALF_SHARE: float = 0.35
const AT_HALF: float = 1.0e9
## Seconds over which the day moves on at halftime.
const HALFTIME_OVER: float = 4.0
## How long a squall of hail lasts, in seconds, and how soon one a match
## starts in is over.
const SQUALL: Vector2 = Vector2(50.0, 90.0)
const SQUALL_LEFT: Vector2 = Vector2(20.0, 70.0)
## Seconds for what falls to come in in full, or to stop.
const DRIFT: float = 20.0
## Seconds of the hardest rain, hail and snow to wet the ground through.
const WET_BY_RAIN: float = 60.0
const WET_BY_HAIL: float = 90.0
const WET_BY_SNOW: float = 600.0
## Seconds for a wet field to dry once nothing falls, and how wet it stays
## for the puddles on it and under snow.
const DRY_IN: float = 600.0
const WET_OF_PUDDLES: float = 0.5
const WET_UNDER_SNOW: float = 0.25
## Puddles gather once the ground is this wet: seconds of the hardest rain
## and hail to flood the field, and for the puddles to go.
const PUDDLES_FROM: float = 0.6
const PUDDLES_BY_RAIN: float = 600.0
const PUDDLES_BY_HAIL: float = 900.0
const PUDDLES_DRY_IN: float = 1500.0
## Seconds of the hardest snow to cover the field, of the hardest rain to wash
## it off, and of clear sky to melt it.
const SNOW_IN: float = 900.0
const SNOW_WASHED_IN: float = 120.0
const SNOW_MELTS_IN: float = 3000.0
## Seconds of the hardest hail to cover the field, and for it to melt.
const HAIL_IN: float = 45.0
const HAIL_MELTS_IN: float = 120.0
## The puddles: how many places there are for one, the most that show, and
## their radius in yards (least, most). They show one after the other as the
## field floods, the last at PUDDLES_LAST, each taking PUDDLE_GROWS to its size.
const PUDDLE_PLACES: int = 14
const MAX_PUDDLES: int = 16
const PUDDLE_RADIUS: Vector2 = Vector2(1.5, 4.0)
const PUDDLES_LAST: float = 0.7
const PUDDLE_GROWS: float = 0.3
## Rain this hard and harder brings lightning; seconds between two strikes in
## the hardest storm (longer in a lesser one).
const STORM_FROM: float = 0.6
const STRIKE_GAP: Vector2 = Vector2(8.0, 22.0)
## What describe() calls heavy, and light.
const HEAVY_FROM: float = 0.8
const LIGHT_UNDER: float = 0.5
## How wet the hardest snow makes the ball.
const SNOW_WETS_BALL: float = 0.3

## The hour of the day, from 0 up to 24.
var time: float = 13.0
## Hours of the day that go by in a minute of the match (Tuning.day_hours_per_minute).
var hours_per_minute: float = 0.1
## The clock stands still.
var frozen: bool = false

## What falls, or is coming in, and how hard once it is in (0 to 1).
var kind: Kind = Kind.CLEAR
var strength: float = 0.0
## The ground, each from 0 to 1: how wet, how flooded, how deep in snow, how
## thick with hailstones.
var wetness: float = 0.0
var puddles: float = 0.0
var snow: float = 0.0
var hail_cover: float = 0.0
## How wet the ball is, from 0 to 1: it soaks while rain or hail falls and in
## a puddle (wet_ball), and dries in about a minute.
var ball_wet: float = 0.0
var _strike_in: float = 6.0
var _bolts: RandomNumberGenerator
## Where the puddles lie comes from this.
var seed: int = 0
## Still to come, soonest first, each [the second of `elapsed` it starts at,
## the Kind, its strength]. Mostly none or one change (a squall of hail and
## its passing are two entries); now and then more.
var changes: Array[Array] = []
## Seconds of the match gone by.
var elapsed: float = 0.0
## The weather stands still (the dev panel has hold of it).
var held: bool = false
## How far what shows has moved since somebody set this to 0 (Game.light).
var stale: float = 0.0

## Hours the clock has still to run ahead (halftime), and how many a second.
var _ahead: float = 0.0
var _ahead_rate: float = 0.0
## Per Kind: how hard it falls this moment.
var _amounts: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
## Every place for a puddle: (x, z, its radius at its largest).
var _puddle_places: Array[Vector3] = []


## A match at `hours` o'clock.
static func at(hours: float, stopped: bool = false) -> Conditions:
	var made: Conditions = Conditions.new()
	made.time = fposmod(hours, 24.0)
	made.frozen = stopped
	return made


## A match at any time from morning to night, as `rng` has it.
static func roll(rng: RandomNumberGenerator) -> Conditions:
	var made: Conditions = at(minf(rng.randf_range(ROLL_FROM, ROLL_TO), ROLL_TO - 0.001))
	made.roll_weather(rng)
	return made


## A game of the season: the same however often it is asked (`round` as Season
## counts them, the two teams as places in the league). The final is at night.
static func for_fixture(round: int, home: int, away: int) -> Conditions:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([round, home, away])
	if round >= Season.FINAL_ROUND:
		var final: Conditions = at(FINAL_TIME)
		final.roll_weather(rng)
		return final
	return roll(rng)


## `delta` seconds of the match go by.
func step(delta: float) -> void:
	if not frozen:
		var ahead: float = minf(_ahead, _ahead_rate * delta)
		_ahead -= ahead
		time = fposmod(time + delta / 60.0 * hours_per_minute + ahead, 24.0)
	if held:
		return
	elapsed += delta
	while not changes.is_empty() and float(changes[0][0]) <= elapsed:
		var next: Array = changes.pop_front()
		kind = next[1] as Kind
		strength = clampf(float(next[2]), 0.0, 1.0)
		turned.emit(kind)
	var before: float = _shown()
	var moved: float = 0.0
	for of: int in _amounts.size():
		var target: float = strength if of == kind and of != Kind.CLEAR else 0.0
		var now: float = move_toward(_amounts[of], target, delta / DRIFT)
		moved += absf(now - _amounts[of])
		_amounts[of] = now
	_settle(delta)
	stale += moved + absf(_shown() - before)
	# Lightning, the more often the harder the storm.
	var storming: float = storm()
	if storming > 0.0:
		_strike_in -= delta * storming
		if _strike_in <= 0.0:
			strike_now()


## A new weather, as `rng` has it: what falls and how hard, how long it has
## (the ground shows it), and whether it will change. Half the matches start
## clear, some of those on a field still wet.
func roll_weather(rng: RandomNumberGenerator) -> void:
	seed = int(rng.randi())
	changes = []
	elapsed = 0.0
	ball_wet = 0.0
	wetness = 0.0
	puddles = 0.0
	snow = 0.0
	hail_cover = 0.0
	var pick: float = rng.randf()
	var hard: float = rng.randf_range(LEAST_STRENGTH, 1.0)
	var age: float = rng.randf_range(0.0, MOST_AGE)
	if pick < START_CLEAR:
		_fall(Kind.CLEAR, 0.0)
		if rng.randf() < AFTERMATH:
			_fall(Kind.RAIN if rng.randf() < 0.7 else Kind.SNOW, hard)
			_age(age)
			_fall(Kind.CLEAR, 0.0)
			_age(rng.randf_range(AFTERMATH_AGO.x, AFTERMATH_AGO.y))
	elif pick < START_CLEAR + START_RAIN:
		_fall(Kind.RAIN, hard)
		_age(age)
	elif pick < START_CLEAR + START_RAIN + START_SNOW:
		_fall(Kind.SNOW, hard)
		_age(age)
	else:
		# A squall under way: it broke over a clear day or over rain, and it
		# will pass back to that.
		var after: Kind = Kind.RAIN if rng.randf() < 0.5 else Kind.CLEAR
		if after == Kind.RAIN:
			_fall(Kind.RAIN, hard)
			_age(age * 0.5)
		_fall(Kind.HAIL, rng.randf_range(0.6, 1.0))
		_age(rng.randf_range(0.2, 1.0))
		changes = [[rng.randf_range(SQUALL_LEFT.x, SQUALL_LEFT.y), after, hard if after == Kind.RAIN else 0.0]]
	if kind != Kind.HAIL and rng.randf() < CHANGE_SHARE:
		var at: float = rng.randf_range(CHANGE_AT.x, CHANGE_AT.y)
		_plan_change(rng, AT_HALF if rng.randf() < HALF_SHARE else at)
	if kind == Kind.CLEAR:
		# The sky has cleared, but the ball has been on the wet field.
		ball_wet = maxf(ball_wet, wetness * 0.5)
	while not changes.is_empty() and rng.randf() < MORE_SHARE:
		_plan_change(rng, float(changes[-1][0]) + rng.randf_range(MORE_AFTER.x, MORE_AFTER.y))


## This weather from now on, in full at once, as it is after `minutes` of it.
## What lies on the ground from before stays, and no change is to come.
func set_weather(to: Kind, hard: float, minutes: float) -> Conditions:
	changes = []
	_fall(to, hard)
	_age(minutes)
	stale += 1.0
	return self


## The half is over and the teams go in: `hours` of the day go by while they
## are, over a few seconds so that the sun is seen to move, and a change of
## the weather that waited for halftime starts. (A stopped clock stays.)
func halftime(hours: float) -> void:
	if not frozen:
		_ahead += hours
		_ahead_rate = _ahead / HALFTIME_OVER
	if not changes.is_empty() and float(changes[0][0]) >= AT_HALF:
		var early: float = float(changes[0][0]) - elapsed
		for change: Array in changes:
			change[0] = float(change[0]) - early


## A clear sky over a dry field, and no change to come.
func dry() -> void:
	ball_wet = 0.0
	wetness = 0.0
	puddles = 0.0
	snow = 0.0
	hail_cover = 0.0
	set_weather(Kind.CLEAR, 0.0, 0.0)


## The change that is to come, now. With none to come, one is made up.
func change_now() -> void:
	if changes.is_empty():
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([seed, elapsed])
		_plan_change(rng, elapsed)
	var early: float = float(changes[0][0]) - elapsed
	for change: Array in changes:
		change[0] = float(change[0]) - early
	step(0.0)


## How hard `of` falls this moment, from 0 to 1.
func amount(of: Kind) -> float:
	return _amounts[of]


## How overcast it is, from 0 under a clear sky to 1 in the worst of it.
func gloom() -> float:
	var most: float = maxf(_amounts[Kind.RAIN], maxf(_amounts[Kind.HAIL], _amounts[Kind.SNOW]))
	return smoothstep(0.0, 0.25, most) * (0.6 + 0.4 * most)


## How wet the players are, from 0 to 1: as wet as what falls (snow only damp).
func soak() -> float:
	return clampf(maxf(_amounts[Kind.RAIN], maxf(_amounts[Kind.HAIL] * 0.7, _amounts[Kind.SNOW] * 0.25)), 0.0, 1.0)


## How much snow lies on the players' heads and shoulders, from 0 to 1.
func frost() -> float:
	return clampf(_amounts[Kind.SNOW], 0.0, 1.0)


## How cold it is, from 0 to 1: breath shows in it. Cold while snow or hail
## falls or lies.
func cold() -> float:
	return clampf(maxf(maxf(_amounts[Kind.SNOW], snow), maxf(_amounts[Kind.HAIL], hail_cover)), 0.0, 1.0)


## How much of a thunderstorm it is, from 0 to 1: rain from STORM_FROM up, and
## any hail.
func storm() -> float:
	return clampf(maxf(inverse_lerp(STORM_FROM, 1.0, _amounts[Kind.RAIN]), _amounts[Kind.HAIL]), 0.0, 1.0)


## Lightning strikes now (and the next waits its time).
func strike_now() -> void:
	if _bolts == null:
		_bolts = RandomNumberGenerator.new()
		_bolts.seed = hash([seed, 77])
	_strike_in = _bolts.randf_range(STRIKE_GAP.x, STRIKE_GAP.y)
	struck.emit(_bolts.randf())


## The weather in a word or two, for the intro card: "HEAVY RAIN", "LIGHT
## SNOW", "HAIL", "CLEAR, WET FIELD".
func describe() -> String:
	if kind != Kind.CLEAR:
		var what: String = KIND_NAMES[kind].to_upper()
		if kind == Kind.HAIL:
			return what
		if strength >= HEAVY_FROM:
			return "HEAVY " + what
		return "LIGHT " + what if strength < LIGHT_UNDER else what
	if snow > 0.3:
		return "CLEAR, SNOW ON THE FIELD"
	if wetness > 0.3:
		return "CLEAR, WET FIELD"
	return "CLEAR"


## `hours` of the day as people say them: 19.5 is "7:30 PM".
static func clock_text(hours: float) -> String:
	var minutes: int = int(round(fposmod(hours, 24.0) * 60.0)) % 1440
	var hour: int = (minutes / 60) % 12
	return "%d:%02d %s" % [12 if hour == 0 else hour, minutes % 60, "AM" if minutes < 720 else "PM"]


## Floats in what net_pack() makes.
const NET_FLOATS: int = 12


## The hour, the weather, the ground and the ball as an online match's server
## sends them with every state: [time, kind, strength, wetness, puddles, snow,
## hail_cover, ball_wet, and how much falls of each kind]. (The puddles' places
## come of `seed`, which goes once, at the start.)
func net_pack() -> PackedFloat32Array:
	var sent: PackedFloat32Array = PackedFloat32Array([time, float(kind), strength, wetness, puddles, snow, hail_cover, ball_wet])
	sent.append_array(_amounts)
	return sent


## Whether `sent` can be what net_pack() made.
static func net_fits(sent: Variant) -> bool:
	if typeof(sent) != TYPE_PACKED_FLOAT32_ARRAY or (sent as PackedFloat32Array).size() != NET_FLOATS:
		return false
	var values: PackedFloat32Array = sent
	for value: float in values:
		if not is_finite(value):
			return false
	return values[0] >= 0.0 and values[0] <= 24.0 and int(values[1]) >= 0 and int(values[1]) < KIND_NAMES.size()


## The server's hour and weather (net_pack(), checked with net_fits()) put on
## this one, which only follows. What the match is drawn by has moved by as
## much as `stale` grows.
func net_apply(sent: PackedFloat32Array) -> void:
	var before: float = _shown() + gloom()
	time = fposmod(sent[0], 24.0)
	kind = int(sent[1]) as Kind
	strength = clampf(sent[2], 0.0, 1.0)
	wetness = clampf(sent[3], 0.0, 1.0)
	puddles = clampf(sent[4], 0.0, 1.0)
	snow = clampf(sent[5], 0.0, 1.0)
	hail_cover = clampf(sent[6], 0.0, 1.0)
	ball_wet = clampf(sent[7], 0.0, 1.0)
	var moved: float = 0.0
	for of: int in _amounts.size():
		var now: float = clampf(sent[8 + of], 0.0, 1.0)
		moved += absf(now - _amounts[of])
		_amounts[of] = now
	stale += moved + absf(_shown() + gloom() - before)


## The conditions of an online match on a machine that is not its server: as
## the server sent them at the start, and from then on moved only by what it
## sends (net_apply), never by themselves.
static func from_net(p_seed: int, sent: PackedFloat32Array) -> Conditions:
	var conditions: Conditions = Conditions.new()
	conditions.seed = p_seed
	conditions.frozen = true
	conditions.held = true
	conditions.net_apply(sent)
	conditions.stale = 0.0
	return conditions


## How slippery the ground is, from 0 on a dry field to 1 under deep snow.
func slick() -> float:
	return clampf(maxf(snow * WeatherFeel.get_value("snow_slick"), maxf(wetness * WeatherFeel.get_value("wet_slick"), hail_cover * WeatherFeel.get_value("hail_slick"))), 0.0, 1.0)


## What is left of a runner's acceleration and of his stopping (1 on a dry field).
func grip_feet() -> float:
	return 1.0 - WeatherFeel.get_value("feet_loss") * slick()


## What is left of what slows a body sliding on the turf at `position`: less
## on slippery ground, and less again in a puddle.
func grip_ground(position: Vector3) -> float:
	return (1.0 - WeatherFeel.get_value("ground_loss") * slick()) * (1.0 - WeatherFeel.get_value("puddle_slide") * puddle_at(position))


## What is left of a runner's top speed at `position`: a puddle and deep snow
## take a little.
func speed_factor(position: Vector3) -> float:
	return (1.0 - WeatherFeel.get_value("puddle_slow") * puddle_at(position)) * (1.0 - WeatherFeel.get_value("snow_slow") * snow)


## What is left of the chance of a catch: what falls and a wet ball each take
## a share, together never more than the cap.
func catch_factor() -> float:
	var off: float = _amounts[Kind.RAIN] * WeatherFeel.get_value("catch_rain") + _amounts[Kind.HAIL] * WeatherFeel.get_value("catch_hail") + _amounts[Kind.SNOW] * WeatherFeel.get_value("catch_snow") + ball_wet * WeatherFeel.get_value("catch_wet_ball")
	return 1.0 - minf(off, WeatherFeel.get_value("catch_cap"))


## Times the chance of a fumble (1 on a clear day with a dry ball).
func fumble_factor() -> float:
	return 1.0 + ball_wet * WeatherFeel.get_value("fumble_wet_ball") + _amounts[Kind.HAIL] * WeatherFeel.get_value("fumble_hail") + _amounts[Kind.SNOW] * WeatherFeel.get_value("fumble_cold")


## The chance that a player going fast slips over: at a hard `cut`, or at a
## spin or a juke.
func slip_chance(cut: bool) -> float:
	return slick() * WeatherFeel.get_value("slip_cut" if cut else "slip_move")


## What is left of how fast stamina comes back: hail beats it out of a player.
func refill_factor() -> float:
	return 1.0 - WeatherFeel.get_value("hail_refill") * _amounts[Kind.HAIL]


## Times how wildly a loose ball bounces: off hailstones, anywhere.
func bounce_wildness() -> float:
	return 1.0 + WeatherFeel.get_value("hail_bounce") * maxf(_amounts[Kind.HAIL], hail_cover)


## Yards a throw strays for the ball being wet.
func spray() -> float:
	return ball_wet * WeatherFeel.get_value("wet_spray")


## How bad it is out there, from 0 to 1, for a CPU deciding what to call.
func severity() -> float:
	var cap: float = WeatherFeel.get_value("catch_cap")
	var hands: float = (1.0 - catch_factor()) / cap if cap > 0.0 else 0.0
	return clampf(maxf(hands, slick()), 0.0, 1.0)


## The ball has been in the water: `by` wetter.
func wet_ball(by: float) -> void:
	ball_wet = clampf(ball_wet + by, 0.0, 1.0)


## Chooses the places for the puddles on a field `length` long and `width`
## wide with end zones `end_zone` deep: the same for the same `seed`.
func lay_puddles(length: float, width: float, end_zone: float) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed
	_puddle_places = []
	for i: int in PUDDLE_PLACES:
		var radius: float = rng.randf_range(PUDDLE_RADIUS.x, PUDDLE_RADIUS.y)
		var x: float = rng.randf_range(-end_zone + radius * 0.5, length + end_zone - radius * 0.5)
		var z: float = rng.randf_range(-width * 0.5 + radius * 0.5, width * 0.5 - radius * 0.5)
		_puddle_places.append(Vector3(x, z, radius))


## The puddles that show now, each (x, z, its radius now): none on a field
## that is not flooded, more and wider ones the more it is.
func puddle_shapes() -> Array[Vector3]:
	var shapes: Array[Vector3] = []
	for i: int in mini(_puddle_places.size(), MAX_PUDDLES):
		var grown: float = clampf((puddles - PUDDLES_LAST * float(i) / float(PUDDLE_PLACES)) / PUDDLE_GROWS, 0.0, 1.0)
		if grown <= 0.0:
			continue
		var place: Vector3 = _puddle_places[i]
		shapes.append(Vector3(place.x, place.y, place.z * grown))
	return shapes


## How deep in a puddle `position` on the field is: 0 out of all of them, up
## to 1 at a puddle's middle.
func puddle_at(position: Vector3) -> float:
	var deepest: float = 0.0
	if puddles <= 0.0:
		return deepest
	for shape: Vector3 in puddle_shapes():
		var out: float = Vector2(position.x - shape.x, position.z - shape.y).length() / shape.z
		deepest = maxf(deepest, 1.0 - out * out)
	return deepest


## `to` falls from now on, `hard`, in full at once.
func _fall(to: Kind, hard: float) -> void:
	kind = to
	strength = 0.0 if to == Kind.CLEAR else clampf(hard, 0.0, 1.0)
	for of: int in _amounts.size():
		_amounts[of] = strength if of == to else 0.0


## `minutes` of the weather as it is go by on the ground.
func _age(minutes: float) -> void:
	var left: float = minutes * 60.0
	while left > 0.0:
		_settle(minf(left, 5.0))
		left -= 5.0


## The ground takes `delta` seconds of what falls, and gives up what does not.
func _settle(delta: float) -> void:
	var rain: float = _amounts[Kind.RAIN]
	var hail: float = _amounts[Kind.HAIL]
	var flakes: float = _amounts[Kind.SNOW]
	snow = clampf(snow + (flakes / SNOW_IN - rain / SNOW_WASHED_IN) * delta, 0.0, 1.0)
	hail_cover = clampf(hail_cover + (hail / HAIL_IN - 1.0 / HAIL_MELTS_IN) * delta, 0.0, 1.0)
	if rain + hail > 0.0:
		if wetness > PUDDLES_FROM:
			puddles = minf(puddles + (rain / PUDDLES_BY_RAIN + hail / PUDDLES_BY_HAIL) * delta, 1.0)
	else:
		puddles = maxf(puddles - delta / PUDDLES_DRY_IN, 0.0)
	if rain + hail + flakes > 0.0:
		wetness = minf(wetness + (rain / WET_BY_RAIN + hail / WET_BY_HAIL + flakes / WET_BY_SNOW) * delta, 1.0)
	else:
		snow = maxf(snow - delta / SNOW_MELTS_IN, 0.0)
		wetness = maxf(wetness - delta / DRY_IN, 0.0)
	# The ball gets as wet as what falls is wet (snow only a little), and no
	# wetter; above that it dries, as it does under a clear sky.
	var soaking: float = minf(rain + hail + flakes * SNOW_WETS_BALL, 1.0)
	if ball_wet < soaking:
		ball_wet = minf(ball_wet + soaking / WeatherFeel.get_value("ball_wets_in") * delta, soaking)
	else:
		ball_wet = maxf(ball_wet - delta / WeatherFeel.get_value("ball_dries_in"), soaking)
	var least: float = maxf(puddles * WET_OF_PUDDLES, WET_UNDER_SNOW if snow > 0.0 else 0.0)
	wetness = maxf(wetness, minf(least, 1.0))


## One more change of the weather, `at` seconds into the match, as `rng` has
## it: to what goes with what falls by then. A squall of hail comes and passes.
func _plan_change(rng: RandomNumberGenerator, at: float) -> void:
	var from: Kind = kind if changes.is_empty() else changes[-1][1] as Kind
	var from_strength: float = strength if changes.is_empty() else float(changes[-1][2])
	var pick: float = rng.randf()
	var hard: float = rng.randf_range(LEAST_STRENGTH, 1.0)
	var squall: bool = false
	match from:
		Kind.CLEAR:
			if pick < 0.6:
				changes.append([at, Kind.RAIN, hard])
			elif pick < 0.85:
				changes.append([at, Kind.SNOW, hard])
			else:
				squall = true
		Kind.RAIN:
			if pick < 0.7:
				changes.append([at, Kind.CLEAR, 0.0])
			else:
				squall = true
		_:
			changes.append([at, Kind.CLEAR, 0.0])
	if squall:
		changes.append([at, Kind.HAIL, rng.randf_range(0.6, 1.0)])
		changes.append([at + rng.randf_range(SQUALL.x, SQUALL.y), from, from_strength])


## One number for all that shows on the ground.
func _shown() -> float:
	return wetness + puddles + snow + hail_cover


## How much of a night it is: 0 by day, 1 at night, between the two as the
## evening falls and the morning comes.
func night_amount() -> float:
	if time < 12.0:
		return 1.0 - smoothstep(DAWN_FROM, DAWN_TO, time)
	return smoothstep(DUSK_FROM, DUSK_TO, time)


## Night more than day: "TONIGHT" rather than "TODAY".
func is_night() -> bool:
	return night_amount() > 0.5
