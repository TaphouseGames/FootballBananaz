class_name Conditions
extends RefCounted
## What a match is played in: for now the time of day, which moves on while it
## is played. A match rolls its own; a game of the season always gets the same;
## the dev panel (LookPanel) sets it by hand. MatchLook lights the match by it.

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

## The hour of the day, from 0 up to 24.
var time: float = 13.0
## Hours of the day that go by in a minute of the match (Tuning.day_hours_per_minute).
var hours_per_minute: float = 0.1
## The clock stands still.
var frozen: bool = false


## A match at `hours` o'clock.
static func at(hours: float, stopped: bool = false) -> Conditions:
	var made: Conditions = Conditions.new()
	made.time = fposmod(hours, 24.0)
	made.frozen = stopped
	return made


## A match at any time from morning to night, as `rng` has it.
static func roll(rng: RandomNumberGenerator) -> Conditions:
	return at(minf(rng.randf_range(ROLL_FROM, ROLL_TO), ROLL_TO - 0.001))


## A game of the season: the same however often it is asked (`round` as Season
## counts them, the two teams as places in the league). The final is at night.
static func for_fixture(round: int, home: int, away: int) -> Conditions:
	if round >= Season.FINAL_ROUND:
		return at(FINAL_TIME)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([round, home, away])
	return roll(rng)


## `delta` seconds of the match go by.
func step(delta: float) -> void:
	if frozen:
		return
	time = fposmod(time + delta / 60.0 * hours_per_minute, 24.0)


## How much of a night it is: 0 by day, 1 at night, between the two as the
## evening falls and the morning comes.
func night_amount() -> float:
	if time < 12.0:
		return 1.0 - smoothstep(DAWN_FROM, DAWN_TO, time)
	return smoothstep(DUSK_FROM, DUSK_TO, time)


## Night more than day: "TONIGHT" rather than "TODAY".
func is_night() -> bool:
	return night_amount() > 0.5
