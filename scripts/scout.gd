class_name Scout
extends RefCounted
## What a defense remembers about the offense it is facing: which plays it has
## called lately, who the ball went to and whether the quarterback kept it.
## PlayController asks at the line-up and adjusts the coverage, so the same play
## run the same way gets harder each time, and leaves something else open.

## Plays remembered per offense.
const MEMORY: int = 6
## Calls of one play within MEMORY that make it fully recognised (one call is
## never recognised).
const FULL_READ: int = 4
## Yards per call that make a repeated play worth stopping. One that gains less
## gets less attention.
const GOOD_GAIN: float = 8.0
## Scrambles within MEMORY that make a spy certain, and the yards a scramble
## must gain to count.
const SPY_SCRAMBLES: int = 3
const SCRAMBLE_GAIN: float = 2.0

## Deep passes within MEMORY that make a defense fully wary of the deep ball,
## when they gain GOOD_GAIN yards a throw or more. Ones that gain nothing still
## count for DEEP_MISS of that: he will hit one sooner or later.
const DEEP_PASSES: float = 3.0
const DEEP_MISS: float = 0.35
## A roster's taste for the deep ball (Roster.call_bias) from which a defense
## starts to worry, and at which it is fully wary before a pass is thrown.
const DEEP_BIAS_FROM: float = 1.1
const DEEP_BIAS_FULL: float = 1.8

## Per offensive team: its last plays, newest last. Each entry is
## { play: OffensePlay, target: int, scrambled: bool, gain: float, deep: bool }.
var _log: Dictionary[Team, Array] = {}


## Called at the whistle. `target` is the receiver thrown to (his place in the
## play's order of receivers), or -1 if there was no pass. `deep`: the pass was
## thrown a long way downfield, caught or not.
func record(team: Team, play: OffensePlay, target: int, scrambled: bool, gain: float, deep: bool = false) -> void:
	var log: Array = _log.get(team, [])
	log.append({"play": play, "target": target, "scrambled": scrambled, "gain": gain, "deep": deep})
	while log.size() > MEMORY:
		log.pop_front()
	_log[team] = log


## How well the defense knows `play` by now: 0 = never or once seen, 1 = seen
## again and again, and gaining yards.
func recognition(team: Team, play: OffensePlay) -> float:
	var seen: int = 0
	var gain: float = 0.0
	for entry: Dictionary in _log.get(team, []):
		if entry["play"] == play:
			seen += 1
			gain += float(entry["gain"])
	if seen < 2:
		return 0.0
	var working: float = clampf(gain / float(seen) / GOOD_GAIN, 0.4, 1.0)
	return clampf(float(seen - 1) / float(FULL_READ - 1), 0.0, 1.0) * working


## The receiver `play` keeps going to: thrown to at least twice and on more
## than half of its passes. -1 if the ball is spread around.
func favourite(team: Team, play: OffensePlay) -> int:
	var counts: Dictionary[int, int] = {}
	var passes: int = 0
	for entry: Dictionary in _log.get(team, []):
		var target: int = entry["target"]
		if entry["play"] == play and target >= 0:
			passes += 1
			counts[target] = counts.get(target, 0) + 1
	for target: int in counts:
		if counts[target] >= 2 and counts[target] * 2 > passes:
			return target
	return -1


## How much the quarterback's legs worry the defense (0..1): the share of a
## spy-worthy number of scrambles it has seen lately.
func scramble_threat(team: Team) -> float:
	var scrambles: int = 0
	for entry: Dictionary in _log.get(team, []):
		if entry["scrambled"] and float(entry["gain"]) >= SCRAMBLE_GAIN:
			scrambles += 1
	return clampf(float(scrambles) / float(SPY_SCRAMBLES), 0.0, 1.0)


## How much the deep ball worries the defense (0..1), from what this offense
## has done lately: every deep pass counts, one that gained a lot the most.
func deep_habit(team: Team) -> float:
	var worry: float = 0.0
	for entry: Dictionary in _log.get(team, []):
		if entry.get("deep", false):
			worry += clampf(float(entry["gain"]) / GOOD_GAIN, DEEP_MISS, 1.0)
	return clampf(worry / DEEP_PASSES, 0.0, 1.0)


## How much the deep ball worries a defense facing `team` (0..1): what its
## roster is built for or what it keeps doing, whichever is more.
func deep_threat(team: Team) -> float:
	var built: float = clampf(inverse_lerp(DEEP_BIAS_FROM, DEEP_BIAS_FULL, team.call_bias[OffensePlay.Category.DEEP]), 0.0, 1.0)
	return maxf(built, deep_habit(team))
