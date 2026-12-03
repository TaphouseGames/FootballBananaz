extends SceneTree
## Headless check of possession after a catch. A pass that has been caught is
## only the catcher's once he has held it for a moment or run a couple of steps
## with it (Tuning.possession_time, possession_run). Brought down before that
## he cannot fumble: the ball is knocked out as a pass that is still in the air
## (incomplete when it lands) or he holds on to it. After that a hit can make
## him fumble as before. The same goes for a defender who has picked it off.
##
## Each case lines a pass play up, snaps it, puts everybody else out of the way,
## and then makes the catch and the tackle by hand.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/possession_check.gd

enum Case { BROKEN_UP, HELD, FUMBLE_BY_TIME, FUMBLE_BY_RUN, PICK_BROKEN_UP }

const CASE_NAMES: Array[String] = ["hit at the catch", "held on", "hit after a moment", "hit after two steps", "pick knocked out"]

var _game: Game
var _pc: PlayController
var _index: int = -1
var _case: Case = Case.BROKEN_UP
var _team: Team
var _receiver: Player
var _defender: Player
## The case is waiting for the pass that was knocked out to come down.
var _falling: bool = false
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	root.add_child(_game)
	physics_frame.connect(_tick)


func _tick() -> void:
	if _game == null or not _game.is_node_ready():
		return
	if _pc == null:
		_pc = _game.play_controller
		var tuning: Tuning = _game.tuning
		# Nobody comes down with a ball that is knocked out, and a hit on a man
		# who has possession always knocks it loose.
		tuning.tip_catch_chance = 0.0
		tuning.tip_intercept_chance = 0.0
		tuning.fumble_chance_low = 100.0
		tuning.fumble_chance_high = 100.0
		_next()
		return
	if not _falling:
		return
	if not _pc.ball_dead:
		if _pc.live_time > 6.0:
			_fail("the ball that was knocked out never came down")
			_next()
		return
	print("%-20s %-5s  %s" % [CASE_NAMES[_case], _team.team_name, _pc.result_text()])
	_expect(_pc.result == PlayController.Result.INCOMPLETE, "ruled %s, not incomplete" % _pc.result_text())
	_expect(_pc.final_team == _pc.offense, "the ball did not stay with the offense")
	_next()


func _next() -> void:
	_falling = false
	_index += 1
	if _index >= Case.size() * 2:
		_finish()
		return
	@warning_ignore("integer_division")
	_case = (_index / 2) as Case
	_team = _game.home if _index % 2 == 0 else _game.away
	var tuning: Tuning = _game.tuning
	var dir: float = float(_team.attack_dir)
	_game.start_drive(_team, tuning.yard_to_x(_team.attack_dir, 30.0))
	var play: OffensePlay = _game.offense_playbook.plays[0]
	for candidate: OffensePlay in _game.offense_playbook.plays:
		if not candidate.is_run:
			play = candidate
			break
	_pc.line_up(play, _game.defense_playbook.plays[0])
	_pc.snap()
	_pc.state_machine.transition(&"Live")

	_receiver = _pc.eligible[0]
	_defender = _pc.defense.players[0]
	for player: Player in _pc.players:
		player.frozen = true
		if player != _receiver and player != _defender:
			player.position = Vector3(tuning.field_length * 0.5 - dir * 30.0, 0.0, float(player.index) * 2.0 - 30.0)
	var spot: Vector3 = Vector3(tuning.field_length * 0.5, 0.0, 0.0)
	_receiver.position = spot
	_receiver.velocity = Vector3.ZERO
	_defender.position = spot + Vector3(dir, 0.0, 0.0)
	_defender.velocity = Vector3.ZERO
	_pc.passer = _pc.qb
	_pc.ball.thrower = _pc.qb
	_pc.ball.position = spot + Vector3(0.0, 1.4, 0.0)
	_pc.live_time = 1.0

	var fumbles: int = _game.get_stat(&"fumbles")
	var completions: int = _game.get_stat(&"completions")
	var interceptions: int = _game.get_stat(&"interceptions")
	var hit: Vector3 = Vector3(-dir, 0.0, 0.0)
	match _case:
		Case.BROKEN_UP:
			tuning.catch_breakup_chance = 100.0
			# The stadium announcer has nothing else to say and always names who caught it.
			tuning.pa_catch_chance = 1.0
			_game.audio._pa_queue = []
			_game.audio._pa_waiting = []
			_pc._complete_pass(_receiver)
			_expect(_pc.pass_completed() and _pc.catcher == _receiver, "the catch was not counted to begin with")
			var named: bool = _game.audio._pa_queue.size() == 2
			_game.audio._quip_pending = &"color_catch"
			_pc.live_time += 0.1
			_pc._check_carrier()
			_pc._finish_tackle(_receiver, hit, PlayerFall.Kind.HIGH, _defender, true)
			_expect_knocked_out()
			# No catch, so nobody goes on about one.
			print("%-20s %-5s  the catch was %s by the stadium announcer" % [CASE_NAMES[_case], _team.team_name, "being named" if named else "not named"])
			_expect(_game.audio._quip_pending != &"color_catch", "Tony still has his say on the catch")
			_expect(_game.audio._pa_queue.is_empty() or _game.audio._pa_queue_key != &"by_catch", "the stadium announcer still says who caught it")
			_expect(not _pc.pass_completed() and _pc.catcher == null, "the catch still counts")
			_expect(_game.get_stat(&"completions") == completions, "the completion was not taken back")
			_expect(_game.get_stat(&"fumbles") == fumbles, "it was counted as a fumble")
			_falling = true
		Case.HELD:
			tuning.catch_breakup_chance = 0.0
			_pc._complete_pass(_receiver)
			_pc.live_time += 0.1
			_pc._check_carrier()
			_pc._finish_tackle(_receiver, hit, PlayerFall.Kind.HIGH, _defender, true)
			print("%-20s %-5s  %s" % [CASE_NAMES[_case], _team.team_name, _pc.result_text()])
			_expect(_pc.ball_dead and _pc.result == PlayController.Result.TACKLED, "he held on and was not ruled tackled")
			_expect(_pc.ball.carrier == _receiver and _pc.catcher == _receiver, "he held on and the catch does not count")
			_expect(_pc.fumbler == null and _game.get_stat(&"fumbles") == fumbles, "a hit at the catch was a fumble")
			_next()
		Case.FUMBLE_BY_TIME:
			tuning.catch_breakup_chance = 100.0
			_pc._complete_pass(_receiver)
			_pc.live_time += tuning.possession_time + 0.05
			_pc._check_carrier()
			_pc._finish_tackle(_receiver, hit, PlayerFall.Kind.HIGH, _defender, true)
			_expect_fumble()
			_next()
		Case.FUMBLE_BY_RUN:
			tuning.catch_breakup_chance = 100.0
			_pc._complete_pass(_receiver)
			# On his feet and running: a yard a tick, in no time at all.
			_receiver.frozen = false
			for step: int in ceili(tuning.possession_run) + 1:
				_receiver.position.x += dir
				_pc._check_carrier()
			_pc._finish_tackle(_receiver, hit, PlayerFall.Kind.HIGH, _defender, true)
			_expect_fumble()
			_next()
		Case.PICK_BROKEN_UP:
			tuning.catch_breakup_chance = 100.0
			_pc._intercept(_defender)
			_expect(_pc.interceptor == _defender, "the pick was not counted to begin with")
			_pc.live_time += 0.1
			_pc._check_carrier()
			_expect(_game._camera_facing() == float(_pc.defense.attack_dir), "the camera did not go behind the man who picked it off")
			_pc._finish_tackle(_defender, -hit, PlayerFall.Kind.HIGH, _receiver, true)
			_expect_knocked_out()
			_expect(_pc.interceptor == null, "the pick still counts")
			_expect(_pc.taunter != _defender, "the man who dropped the pick may still taunt")
			# No pick, so nobody calls one, and the camera is behind the offense again.
			_expect(_game._camera_facing() == dir, "the camera stayed behind the defense")
			_expect(not _game.audio._announcer_queue.has(&"announcer_interception"), "Jim still calls the interception")
			_expect(_game.audio._quip_pending != &"color_interception", "Tony still has his say on the interception")
			var audio: AudioDirector = _game.audio
			var pa_pick: bool = (audio._pa_queue_key == AudioDirector.PA_PICK and not audio._pa_queue.is_empty()) or (audio._pa_waiting_key == AudioDirector.PA_PICK and not audio._pa_waiting.is_empty())
			_expect(not pa_pick, "the stadium announcer still says who intercepted it (%s, %s)" % [audio._pa_queue_key, audio._pa_waiting_key])
			_expect(_game.audio._announcer_queue.has(&"announcer_near_pick"), "Jim does not call the pick that got away")
			_expect(_game.get_stat(&"interceptions") == interceptions, "the interception was not taken back")
			_expect(_game.get_stat(&"fumbles") == fumbles, "it was counted as a fumble")
			_falling = true


func _expect_knocked_out() -> void:
	_expect(not _pc.ball_dead, "the play ended with the hit")
	_expect(_pc.phase == PlayController.Phase.TIPPED, "the ball is not a pass in the air again")
	_expect(_pc.ball.carrier == null, "he still has the ball")
	_expect(_pc.fumbler == null, "he is down as having fumbled")


func _expect_fumble() -> void:
	print("%-20s %-5s  %s" % [CASE_NAMES[_case], _team.team_name, "fumble" if _pc.fumbler == _receiver else "no fumble"])
	_expect(_pc.phase == PlayController.Phase.LOOSE and _pc.fumbler == _receiver, "with possession, the hit did not make him fumble")
	_expect(_pc.pass_completed() and _pc.catcher == _receiver, "the catch no longer counts")


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_fail(what)


func _fail(what: String) -> void:
	_failures.append("%s, %s: %s" % [CASE_NAMES[_case], _team.team_name, what])


func _finish() -> void:
	physics_frame.disconnect(_tick)
	if _failures.is_empty():
		print("POSSESSION CHECK PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			printerr("POSSESSION CHECK FAILED: %s" % failure)
		quit(1)
