extends SceneTree
## Headless check of what a CPU defense does about the deep ball, and of a CPU
## offense that is built for it:
##   alert     the Applez worry a defense from the first snap, the Bananaz do
##             not, and any team does once it keeps throwing long
##   calls     against a deep team the play caller calls fewer plays with no
##             deep zone
##   safety    a play with no deep zone, lined up against a deep team, mostly
##             has a man dropped back deep; never at the goal line, and never
##             against a team that is no deep threat
##   pursuit   a pursuer level with a loose carrier runs for a point well ahead
##             of him, not at him
##   speed     the side without the ball runs faster: the defense, and the
##             offense once it has to chase a returner
##   shots     a CPU Applez offense calls its shot plays on an ordinary down
##             more than a CPU Bananaz offense does
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/deep_defense_check.gd

const DEEP_TEAM: String = "applez"
const PLAIN_TEAM: String = "bananaz"
const LINE_UPS: int = 200
const CALLS: int = 3000

var _game: Game
var _pc: PlayController
var _deep: Team
var _plain: Team
var _failures: PackedStringArray = PackedStringArray()
var _started: bool = false


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	Game.team_picks[0] = _game.league.find(DEEP_TEAM)
	Game.team_picks[1] = _game.league.find(PLAIN_TEAM)
	root.add_child(_game)
	physics_frame.connect(_tick)


func _tick() -> void:
	if _game == null or not _game.is_node_ready() or _game.play_controller == null or _game.offense == null:
		return
	if _started:
		return
	_started = true
	_pc = _game.play_controller
	_deep = _game.home
	_plain = _game.away
	_game.tuning.audio_enabled = false
	_game.tuning.ai_motion_chance = 0.0
	_check_alert()
	_check_calls()
	_check_safety()
	_check_pursuit()
	_check_speed()
	_check_shots()
	_finish()


func _check_alert() -> void:
	var scout: Scout = _game.scout
	var built: float = scout.deep_threat(_deep)
	var plain: float = scout.deep_threat(_plain)
	print("alert: %s %.2f (deep calls x%.2f), %s %.2f (x%.2f)" % [_deep.short_name, built, _deep.call_bias[2], _plain.short_name, plain, _plain.call_bias[2]])
	_expect(built >= 0.5, "alert: the %s worry a defense only %.2f" % [_deep.short_name, built])
	_expect(plain <= 0.0, "alert: the %s worry a defense %.2f before a pass is thrown" % [_plain.short_name, plain])
	var play: OffensePlay = _game.offense_playbook.plays[0]
	var fresh: Scout = Scout.new()
	for i: int in 3:
		fresh.record(_plain, play, 0, false, 25.0, true)
	_expect(fresh.deep_threat(_plain) >= 0.99, "alert: three long gains leave the defense at %.2f" % fresh.deep_threat(_plain))
	fresh = Scout.new()
	for i: int in 3:
		fresh.record(_plain, play, 0, false, 25.0, false)
	_expect(fresh.deep_threat(_plain) <= 0.0, "alert: three short passes worry the defense")
	fresh = Scout.new()
	for i: int in 3:
		fresh.record(_plain, play, 0, false, 0.0, true)
	var missed: float = fresh.deep_threat(_plain)
	_expect(missed > 0.0 and missed < 0.6, "alert: three deep misses leave the defense at %.2f" % missed)


## Share of a CPU defense's calls that have no deep zone, against each team.
func _check_calls() -> void:
	var plays: Array[DefensePlay] = _game.defense_playbook.plays
	var shares: Array[float] = []
	for with_ball: Team in [_deep, _plain]:
		_put(with_ball, 40.0)
		var bare: int = 0
		for i: int in CALLS:
			if _game.play_caller.pick_defense(plays, _game).deep_zones() == 0:
				bare += 1
		shares.append(float(bare) / float(CALLS))
	print("calls: no deep zone on %.0f%% of calls against the %s, %.0f%% against the %s" % [shares[0] * 100.0, _deep.short_name, shares[1] * 100.0, _plain.short_name])
	_expect(shares[0] < shares[1] * 0.6, "calls: plays with no deep zone are called %.0f%% of the time against the %s and %.0f%% against the %s" % [shares[0] * 100.0, _deep.short_name, shares[1] * 100.0, _plain.short_name])


func _check_safety() -> void:
	var offense: OffensePlay = _offense("verts")
	var bare: Array[DefensePlay] = []
	for play: DefensePlay in _game.defense_playbook.plays:
		if play.deep_zones() == 0 and not play.goal_line:
			bare.append(play)
	_expect(not bare.is_empty(), "safety: no play without a deep zone to try")
	if bare.is_empty():
		return
	var depth: float = _game.tuning.ai_deep_alert_safety_depth
	var dropped: int = 0
	var shallow: int = 0
	var alone: int = 0
	for i: int in LINE_UPS:
		_put(_deep, 30.0)
		_pc.line_up(offense, bare[i % bare.size()])
		var safety: Player = _safety()
		if safety == null:
			continue
		dropped += 1
		if (safety.position.x - _pc.los_x) * _pc.off_dir < depth - 0.5:
			shallow += 1
		# Nobody the offense can throw to has lost his only man for it.
		alone += _uncovered_by_drop(bare[i % bare.size()])
	print("safety: a man dropped back on %d of %d line-ups against the %s" % [dropped, LINE_UPS, _deep.short_name])
	_expect(dropped >= LINE_UPS / 2, "safety: only %d of %d line-ups had a man dropped back" % [dropped, LINE_UPS])
	_expect(shallow == 0, "safety: %d safeties lined up short of %.0f yards" % [shallow, depth])
	_expect(alone == 0, "safety: %d receivers lost their only man to it" % alone)

	dropped = 0
	for i: int in LINE_UPS:
		_put(_plain, 30.0)
		_pc.line_up(offense, bare[i % bare.size()])
		if _safety() != null:
			dropped += 1
	_expect(dropped == 0, "safety: %d men dropped back against the %s" % [dropped, _plain.short_name])

	dropped = 0
	for i: int in LINE_UPS:
		_put(_deep, 95.0)
		_pc.line_up(offense, bare[i % bare.size()])
		if _safety() != null:
			dropped += 1
	_expect(dropped == 0, "safety: %d men dropped back at the goal line" % dropped)


## The defender who has been dropped back as a safety on this line-up, or null.
func _safety() -> Player:
	if not _pc.gambles.has(&"safety"):
		return null
	for defender: Player in _pc.defense.players:
		var job: DefenseAssignment = defender.brain.def_assign
		if job.job == DefenseAssignment.Job.ZONE and job.deep and job.label == "S":
			return defender
	return null


## How many receivers `play` covers man to man have no man on them now.
func _uncovered_by_drop(play: DefensePlay) -> int:
	var covered: Dictionary[Player, bool] = {}
	for defender: Player in _pc.defense.players:
		if defender.brain.def_assign.job == DefenseAssignment.Job.MAN and defender.brain.man_target != null:
			covered[defender.brain.man_target] = true
	var left: int = 0
	var seen: Dictionary[Player, bool] = {}
	for assignment: DefenseAssignment in play.assignments:
		if assignment.job != DefenseAssignment.Job.MAN:
			continue
		var man: Player = _pc.man_target_of(assignment, -1.0 if _pc.def_flipped else 1.0)
		if man != null and not seen.has(man) and not covered.has(man):
			left += 1
		if man != null:
			seen[man] = true
	return left


## A carrier running up the sideline with a pursuer level with him in the
## middle of the field: the pursuer has to head for a point upfield of him.
func _check_pursuit() -> void:
	_put(_deep, 30.0)
	_pc.line_up(_offense("verts"), _game.defense_playbook.plays[0])
	_pc.snap()
	var dir: float = _pc.off_dir
	var carrier: Player = _pc.eligible[0]
	var pursuer: Player = _pc.defense.players[_pc.defense.players.size() - 1]
	for player: Player in _pc.players:
		player.frozen = true
	carrier.frozen = false
	pursuer.frozen = false
	carrier.position = Vector3(_pc.los_x + dir * 15.0, 0.0, 14.0)
	carrier.velocity = Vector3(dir * _game.tuning.run_speed, 0.0, 0.0)
	pursuer.position = Vector3(_pc.los_x + dir * 15.0, 0.0, 0.0)
	pursuer.velocity = Vector3.ZERO
	_pc.ball.give_to(carrier)
	_pc.phase = PlayController.Phase.RUN
	pursuer.brain.call(&"_pursue", _pc, carrier)
	var way: Vector3 = pursuer.move_input
	var upfield: float = way.x * dir
	var across: float = way.z
	print("pursuit: a man level with the carrier heads %.2f upfield for every %.2f across" % [upfield, across])
	# Straight at him would be all across and nothing upfield; the old 1.5 s
	# lead came to about 0.6 upfield for every 1 across.
	_expect(across > 0.0 and upfield > across, "pursuit: the man level with the carrier runs %.2f upfield and %.2f across" % [upfield, across])
	_expect(pursuer.wants_turbo, "pursuit: he does not sprint after a loose carrier")
	_pc.end_play(PlayController.Result.TACKLED, carrier.position.x)


## The side without the ball is the quicker one: the defense, and after a
## turnover the offense that now has to chase.
func _check_speed() -> void:
	_put(_deep, 30.0)
	_pc.line_up(_offense("verts"), _game.defense_playbook.plays[0])
	_pc.snap()
	var edge: float = _game.tuning.defense_speed_scale
	var carry: float = _game.tuning.carrier_speed_scale
	var receiver: Player = _pc.eligible[0]
	var defender: Player = _pc.defense.players[_pc.defense.players.size() - 1]
	var his: float = _speed_share(receiver)
	var theirs: float = _speed_share(defender)
	print("speed: with the offense holding the ball a defender runs x%.3f, a receiver x%.3f" % [theirs, his])
	_expect(edge > 1.0, "speed: the defense has no edge (x%.3f)" % edge)
	_expect(absf(theirs - edge) < 0.001, "speed: a defender runs x%.3f, should be x%.3f" % [theirs, edge])
	_expect(absf(his - 1.0) < 0.001, "speed: a receiver without the ball runs x%.3f" % his)
	_pc.ball.give_to(defender)
	his = _speed_share(receiver)
	theirs = _speed_share(defender)
	print("speed: after a turnover the returner runs x%.3f, the man chasing him x%.3f" % [theirs, his])
	_expect(absf(theirs - carry) < 0.001, "speed: the returner runs x%.3f, should be x%.3f" % [theirs, carry])
	_expect(absf(his - edge) < 0.001, "speed: the man chasing a returner runs x%.3f, should be x%.3f" % [his, edge])
	_pc.end_play(PlayController.Result.TACKLED, defender.position.x)


## A player's top speed over what his rating and his job alone come to.
func _speed_share(player: Player) -> float:
	var tuning: Tuning = _game.tuning
	var plain: float = tuning.run_speed * player.speed_scale * player.ai_speed_scale
	plain *= PlayerRatings.blend(player.ratings.speed, tuning.speed_scale_low, tuning.speed_scale_high)
	return player.max_speed() / plain


## Share of first-and-ten calls that are shot plays, per offense.
func _check_shots() -> void:
	var plays: Array[OffensePlay] = _game.offense_playbook.plays
	var shares: Array[float] = []
	var deep_shares: Array[float] = []
	for with_ball: Team in [_deep, _plain]:
		_put(with_ball, 30.0)
		var shots: int = 0
		var deep: int = 0
		for i: int in CALLS:
			var play: OffensePlay = _game.play_caller.pick_offense(plays, _game)
			if play.shot_play:
				shots += 1
			if play.category == OffensePlay.Category.DEEP:
				deep += 1
		shares.append(float(shots) / float(CALLS))
		deep_shares.append(float(deep) / float(CALLS))
	print("shots: %s %.1f%% shot plays and %.0f%% deep calls on first and ten, %s %.1f%% and %.0f%%" % [_deep.short_name, shares[0] * 100.0, deep_shares[0] * 100.0, _plain.short_name, shares[1] * 100.0, deep_shares[1] * 100.0])
	_expect(shares[0] > shares[1] * 2.0, "shots: the %s call a shot play %.1f%% of the time, the %s %.1f%%" % [_deep.short_name, shares[0] * 100.0, _plain.short_name, shares[1] * 100.0])
	_expect(deep_shares[0] > deep_shares[1], "shots: the %s go deep no more often than the %s" % [_deep.short_name, _plain.short_name])


func _put(with_ball: Team, yard: float) -> void:
	if not _pc.ball_dead:
		_pc.end_play(PlayController.Result.TACKLED, _pc.ball.flat_position().x)
	_game.conversion = false
	_game.half = 1
	_game.clock = _game.tuning.game_length * 0.4
	_deep.score = 0
	_plain.score = 0
	_game.start_drive(with_ball, _game.tuning.yard_to_x(with_ball.attack_dir, yard))


func _offense(text: String) -> OffensePlay:
	for play: OffensePlay in _game.offense_playbook.plays:
		if play.play_name.to_lower().contains(text):
			return play
	return _game.offense_playbook.plays[0]


func _expect(ok: bool, failure: String) -> void:
	if not ok:
		_failures.append(failure)


func _finish() -> void:
	physics_frame.disconnect(_tick)
	for failure: String in _failures:
		print("FAIL: " + failure)
	print("deep_defense_check %s" % ("PASSED" if _failures.is_empty() else "FAILED"))
	quit(0 if _failures.is_empty() else 1)
