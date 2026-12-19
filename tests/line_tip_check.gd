extends SceneTree
## Headless check of a pass batted at the line: the ball is stopped by what it
## runs into of a defender as he is posed (PlayController._check_line_tip,
## PlayerAnimator.ball_blockers), and by nothing else.
##
## The play is lined up and snapped, then stopped; each case puts one defender
## by the quarterback, throws, and steps that defender and the ball by hand.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/line_tip_check.gd [-- trace]

const DT: float = 1.0 / 60.0

var _game: Game
var _pc: PlayController
var _tuning: Tuning
var _done: bool = false
var _trace: bool = false
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_trace = OS.get_cmdline_user_args().has("trace")
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	root.add_child(_game)
	physics_frame.connect(_tick)


func _tick() -> void:
	if _done or _game == null or not _game.is_node_ready() or _game.play_controller == null:
		return
	_done = true
	_pc = _game.play_controller
	_tuning = _game.tuning
	_check_parts()
	_check_throws()
	_finish()


# --- The cases ---------------------------------------------------------------------

## What a ball can hit of a man standing: hands, arms, head, trunk and legs,
## all of it between the turf and a little over his head, and round his middle.
func _check_parts() -> void:
	_stage()
	var defender: Player = _pc.defense.players[0]
	_put(defender, Vector3(60.0, 0.0, 0.0))
	for i: int in 20:
		defender.integrate(DT)
	var parts: Array[Array] = defender.animator.ball_blockers()
	var top: float = 0.0
	var far: float = 0.0
	for part: Array in parts:
		for end: Vector3 in [part[0], part[1]]:
			top = maxf(top, end.y + float(part[2]))
			far = maxf(far, Vector2(end.x - defender.position.x, end.z - defender.position.z).length() + float(part[2]))
			_expect(end.y > -0.2, "a part of him is %.2f yd under the turf" % -end.y)
		_expect(float(part[2]) > 0.02 and float(part[2]) < 0.6, "a part of him is %.2f yd thick" % float(part[2]))
	var standing: float = defender.animator.head_position().y
	print("standing:     %d parts, the highest %.2f yd up (his neck %.2f), the furthest out %.2f yd" % [parts.size(), top, standing, far])
	_expect(parts.size() >= 12, "only %d parts of him can be hit" % parts.size())
	_expect(top > standing and top < standing + 0.8, "the highest part of a man standing is %.2f yd up, his neck %.2f" % [top, standing])
	_expect(far < 1.3, "a part of a man standing is %.2f yd out from his feet" % far)
	_stage()
	_put(defender, Vector3(60.0, 0.0, 0.0))
	_pc.do_jump(defender)
	var reach: float = 0.0
	for i: int in int(_tuning.jump_time / DT):
		defender.integrate(DT)
		for part: Array in defender.animator.ball_blockers():
			reach = maxf(reach, maxf(part[0].y, part[1].y) + float(part[2]))
	print("jumping:      the highest he gets a part of himself is %.2f yd up" % reach)
	_expect(reach > top + 0.5, "jumping he gets no higher than %.2f yd, standing %.2f" % [reach, top])


## Bullets and lobs at a defender in the lane and beside it, standing and in
## the air: the ball is batted exactly when it runs into him.
func _check_throws() -> void:
	# [name, yards in front of the passer, yards to the side of the lane, jumps, throw power, batted]
	var cases: Array[Array] = [
		["bullet, jumper in the lane", 2.0, 0.0, true, 1.0, true],
		["bullet, man standing in the lane", 1.0, 0.0, false, 1.0, true],
		["lob, jumper close in the lane", 1.5, 0.0, true, 0.0, true],
		["lob, man standing in the lane", 2.6, 0.0, false, 0.0, false],
		["bullet, jumper beside the lane", 2.0, 2.0, true, 1.0, false],
		["bullet, nobody near", 2.0, 8.0, false, 1.0, false],
		["bullet, man standing beside the lane", 2.0, 1.5, false, 1.0, false],
		["lob, man standing far off in the lane", 7.0, 0.0, false, 0.0, false],
	]
	for case: Array in cases:
		var result: Array = _throw_at(case[1], case[2], case[3], case[4])
		var batted: bool = result[0]
		print("%-38s %s%s" % [case[0], "batted" if batted else "not touched", (" by his %s, %.1f yd up, off at %.1f yd/s" % [result[1], result[2], result[3]]) if batted else ""])
		_expect(batted == bool(case[5]), "%s: %s" % [case[0], "batted" if batted else "not touched"])
		if batted:
			_expect(_pc.phase == PlayController.Phase.TIPPED and _pc.ball.state == Ball.State.LOOSE, "%s: the ball is not a tipped one" % case[0])
			_expect(float(result[3]) < float(result[4]), "%s: it came off him faster than it got to him" % case[0])


## Throws to the first receiver with a defender `ahead` yards up the line the
## ball leaves on and `aside` yards off it. Returns [batted, which part, how
## high, its pace after, its pace before].
func _throw_at(ahead: float, aside: float, jumps: bool, power: float) -> Array:
	_stage()
	var qb: Player = _pc.qb
	var receiver: Player = null
	for player: Player in _pc.offense.players:
		if player != qb and not player.brain.route.is_empty():
			receiver = player
			break
	var defender: Player = _pc.defense.players[0]
	# Everybody else well out of it.
	for other: Player in _pc.defense.players:
		if other != defender:
			_put(other, other.position + Vector3(0.0, 0.0, 40.0 if other.position.z >= 0.0 else -40.0))
	var tips: int = _game.get_stat(&"line_tips")
	_pc.throw_ball(receiver, power)
	var line: Vector3 = _pc.ball.target_point - _pc.ball.position
	line.y = 0.0
	line = line.normalized()
	var side: Vector3 = Vector3(-line.z, 0.0, line.x)
	var from: Vector3 = _pc.ball.position
	_put(defender, Vector3(from.x, 0.0, from.z) + line * ahead + side * aside)
	defender.rotation.y = atan2(line.x, -line.z) + PI * 0.5
	if jumps:
		# Off the turf early enough to be at the top as the ball gets there.
		_pc.do_jump(defender)
		for i: int in int(_tuning.jump_time * 0.3 / DT):
			defender.integrate(DT)
	else:
		for i: int in 6:
			defender.integrate(DT)
	var pace: float = _pc.ball.flight_velocity_now().length()
	for i: int in 40:
		defender.integrate(DT)
		_pc.ball.integrate(DT)
		if _trace:
			var top: float = 0.0
			for part: Array in defender.animator.ball_blockers():
				top = maxf(top, maxf(part[0].y, part[1].y))
			print("   tick %2d  ball %.2f yd out, %.2f up   his highest part %.2f up, feet %.2f up" % [i, Vector2(_pc.ball.position.x - from.x, _pc.ball.position.z - from.z).length(), _pc.ball.position.y, top, defender.air_height()])
		_pc._check_line_tip(DT)
		if _game.get_stat(&"line_tips") > tips:
			var at: Vector3 = _pc.ball.position
			return [true, _part_at(defender, at), at.y, _pc.ball._loose_velocity.length(), pace]
	return [false, "", 0.0, 0.0, pace]


## What of `defender` is nearest to `point`.
func _part_at(defender: Player, point: Vector3) -> String:
	var names: PackedStringArray = ["upper arm", "forearm", "hand", "upper arm", "forearm", "hand", "head"]
	var parts: Array[Array] = defender.animator.ball_blockers()
	var best: float = INF
	var pick: int = 0
	for i: int in parts.size():
		var on: Vector3 = Geometry3D.get_closest_point_to_segment(point, parts[i][0], parts[i][1])
		var gap: float = on.distance_to(point) - float(parts[i][2])
		if gap < best:
			best = gap
			pick = i
	if pick < names.size():
		return names[pick]
	return "legs" if pick >= parts.size() - 4 else "body"


# --- Helpers -----------------------------------------------------------------------

func _stage() -> void:
	var team: Team = _game.home
	_pc.process_mode = Node.PROCESS_MODE_INHERIT
	_game.conversion = false
	_game.half = 1
	_game.clock = 100.0
	_game.start_drive(team, _tuning.yard_to_x(team.attack_dir, 40.0))
	var play: OffensePlay = null
	for candidate: OffensePlay in _game.offense_playbook.plays:
		if not candidate.is_run and not candidate.play_action and not candidate.flea_flicker:
			play = candidate
			break
	_pc.line_up(play, _game.defense_playbook.plays[0])
	_pc.snap()
	_pc.state_machine.transition(&"Live")
	_pc.process_mode = Node.PROCESS_MODE_DISABLED


func _put(player: Player, spot: Vector3) -> void:
	player.position = spot
	player.velocity = Vector3.ZERO
	player.move_input = Vector3.ZERO
	player.state = Player.State.NORMAL
	player.state_timer = 0.0
	player.frozen = false
	player.fall.reset()


func _expect(ok: bool, what: String) -> void:
	if not ok and not _failures.has(what):
		_failures.append(what)


func _finish() -> void:
	physics_frame.disconnect(_tick)
	if _failures.is_empty():
		print("line_tip_check PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("line_tip_check FAILED")
		quit(1)
