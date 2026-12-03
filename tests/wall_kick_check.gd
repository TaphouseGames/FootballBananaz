extends SceneTree
## Headless check of the kick off the wall: a carrier in the air from a jump
## next to the wall who presses jump again plants a foot on it and flies back
## infield, from the height his jump had him at, the way he was running along
## the wall, and cannot steer until he lands. On his feet next to it, leaning
## at it, one press does both. Away from the wall, leaning away from it,
## without the ball or inside the cooldown it is not on. It never flattens
## him, it costs stamina, tacklers slide off him while it lasts, and a CPU
## carrier does it with a tackler closing on him at the wall.
##
## The play is lined up and snapped, then stopped, and each case moves the one
## player by hand, so that nobody else gets in the way.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/wall_kick_check.gd

const DT: float = 1.0 / 60.0

var _game: Game
var _pc: PlayController
var _tuning: Tuning
var _done: bool = false
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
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
	_check_when()
	_check_launch()
	_check_in_the_air()
	_check_every_wall()
	_check_stamina()
	_check_tackle()
	_check_cpu()
	_finish()


# --- The cases ---------------------------------------------------------------------

## Only with the ball, next to the wall, leaning at it, and not twice running.
func _check_when() -> void:
	var player: Player = _carrier()
	var at_wall: Vector3 = Vector3(0.0, 0.0, 1.0)
	_put(player, Vector3(50.0, 0.0, _near_side()))
	_expect(player.can_wall_kick(at_wall), "next to the wall, leaning at it, he cannot kick off it")
	_expect(not player.can_wall_kick(-at_wall), "he can kick off the wall leaning away from it")
	_expect(not player.can_wall_kick(Vector3(1.0, 0.0, 0.0)), "he can kick off the wall leaning along it")
	_expect(not player.can_wall_kick(Vector3.ZERO), "he can kick off the wall with the stick at rest")
	_put(player, Vector3(50.0, 0.0, _near_side() - _tuning.wall_kick_range - 0.5))
	_expect(not player.can_wall_kick(at_wall), "he can kick off the wall from %.1f yd away" % (_tuning.wall_kick_range + 0.5 + _tuning.wall_standoff))
	_put(player, Vector3(50.0, 0.0, 0.0))
	_expect(not player.can_wall_kick(at_wall), "he can kick off the wall in the middle of the field")
	_put(player, Vector3(50.0, 0.0, _near_side()))
	player.has_ball = false
	_expect(not player.can_wall_kick(at_wall), "a man without the ball can kick off the wall")
	player.has_ball = true
	var before: int = _game.get_stat(&"wall_kicks")
	_pc.do_wall_kick(player, at_wall)
	_expect(player.state == Player.State.WALL_KICK, "the kick off the wall did not start")
	_expect(_game.get_stat(&"wall_kicks") == before + 1, "the kick off the wall was not counted")
	for i: int in roundi(_tuning.wall_kick_time * 60.0) + 2:
		player.integrate(DT)
	_expect(player.state == Player.State.NORMAL, "he is not back in his run %.2f s after it" % _tuning.wall_kick_time)
	_put(player, Vector3(50.0, 0.0, _near_side()), false)
	_expect(player.move_cooldown > 0.0 and not player.can_wall_kick(at_wall), "he can kick off the wall again at once")
	_expect(not player.start_spin(1.0), "he can spin right after a kick off the wall")
	# A jump where the kick is not on is still a jump.
	_put(player, Vector3(50.0, 0.0, 0.0))
	_pc.do_wall_kick(player, at_wall)
	_expect(player.state == Player.State.NORMAL, "a kick off the wall started in the middle of the field")


## He comes off it infield and upfield, faster than he ran, and cannot steer.
func _check_launch() -> void:
	var player: Player = _carrier()
	var side: float = _near_side()
	var ticks: int = roundi(_tuning.wall_kick_time * 60.0)
	# One who only runs along the wall, leaning into it.
	_put(player, Vector3(50.0, 0.0, side))
	var top: float = player.max_speed()
	player.velocity = Vector3(top, 0.0, 0.0)
	player.move_input = Vector3(1.0, 0.0, 0.6).normalized()
	for i: int in ticks:
		player.integrate(DT)
	var ran: Vector3 = player.position - Vector3(50.0, 0.0, side)
	# And one who kicks off it.
	_put(player, Vector3(50.0, 0.0, side))
	player.velocity = Vector3(top, 0.0, 0.0)
	var lean: Vector3 = Vector3(1.0, 0.0, 0.6).normalized()
	_expect(player.start_wall_kick(lean), "running along the wall and leaning into it he cannot kick off it")
	var pace: Vector3 = player.velocity
	var want: float = deg_to_rad(_tuning.wall_kick_angle)
	_expect(absf(pace.length() - top * _tuning.wall_kick_speed_scale) < 0.01, "he leaves the wall at %.2f yd/s, should be %.2f" % [pace.length(), top * _tuning.wall_kick_speed_scale])
	_expect(absf(atan2(-pace.z, pace.x) - want) < 0.01, "he leaves the wall at %.0f degrees, should be %.0f" % [rad_to_deg(atan2(-pace.z, pace.x)), _tuning.wall_kick_angle])
	_expect(player.move_side < 0.0, "with the wall on his right it is not his right foot on it")
	# Stick hard back at the wall: it does nothing until the move is over.
	player.move_input = Vector3(0.0, 0.0, 1.0)
	var splats: int = 0
	var deepest: float = -100.0
	for i: int in ticks - 1:
		player.integrate(DT)
		splats += int(player.wall_hit > 0.0)
		deepest = maxf(deepest, _depth(player))
		_expect(player.state == Player.State.WALL_KICK, "the kick off the wall ended after %d ticks, should last %d" % [i + 1, ticks])
		_expect(player.velocity.is_equal_approx(pace), "he was steered in the middle of the kick off the wall")
	player.integrate(DT)
	var kicked: Vector3 = player.position - Vector3(50.0, 0.0, side)
	print("off the wall: %.2f yd upfield and %.2f infield in %.2f s (running: %.2f and %.2f)" % [kicked.x, -kicked.z, _tuning.wall_kick_time, ran.x, -ran.z])
	_expect(-kicked.z > 1.5, "the kick took him only %.2f yd infield" % -kicked.z)
	_expect(kicked.x > 1.5, "the kick took him only %.2f yd upfield" % kicked.x)
	_expect(kicked.length() > ran.length(), "he got no further kicking off the wall than running along it")
	_expect(splats == 0 and not player.is_down(), "the kick off the wall flattened him against it")
	_expect(deepest <= 0.0, "kicking off the wall he was %.2f yd into it" % deepest)
	_expect(_pc.ball.carrier == player, "he lost the ball kicking off the wall")
	# With turbo on he comes off it no slower than he went in.
	_put(player, Vector3(50.0, 0.0, side))
	var sprint: float = top * _tuning.turbo_speed_multiplier
	player.velocity = Vector3(sprint, 0.0, 0.0)
	player.start_wall_kick(lean)
	_expect(player.velocity.length() >= sprint * _tuning.wall_kick_speed_scale - 0.01, "sprinting in at %.2f he left the wall at %.2f" % [sprint, player.velocity.length()])


## Out of a jump he leaves the wall as high as the jump had him, stays in the
## air all the way, and comes down as the move ends.
func _check_in_the_air() -> void:
	var player: Player = _carrier()
	var side: float = _near_side()
	var at_wall: Vector3 = Vector3(0.0, 0.0, 1.0)
	# In the air the second press is enough, unless he leans away from the wall.
	_put(player, Vector3(50.0, 0.0, side))
	_expect(player.start_jump(), "he cannot jump next to the wall")
	_expect(player.can_wall_kick(Vector3.ZERO), "in the air next to the wall, stick at rest, he cannot kick off it")
	_expect(player.can_wall_kick(Vector3(1.0, 0.0, 0.0)), "in the air next to the wall, leaning along it, he cannot kick off it")
	_expect(player.can_wall_kick(at_wall), "in the air next to the wall, leaning at it, he cannot kick off it")
	_expect(not player.can_wall_kick(-at_wall), "in the air he can kick off the wall leaning away from it")
	_put(player, Vector3(50.0, 0.0, 0.0))
	player.jump_cooldown = 0.0
	player.start_jump()
	_expect(not player.can_wall_kick(at_wall), "in the air in the middle of the field he can kick off a wall")
	# A jump at the wall, and the kick at the top of it.
	_put(player, Vector3(50.0, 0.0, side - 1.5))
	player.jump_cooldown = 0.0
	player.turbo = 1.0
	player.velocity = Vector3(3.0, 0.0, 5.0)
	player.start_jump()
	var up_ticks: int = roundi(_tuning.jump_time * 30.0)
	for i: int in up_ticks:
		player.integrate(DT)
	var top: float = player.air_height()
	_expect(player.state == Player.State.JUMPING and top > 0.5, "half way through his jump he is %.2f yd up" % top)
	_pc.do_wall_kick(player, at_wall)
	_expect(player.state == Player.State.WALL_KICK, "at the top of a jump at the wall the second press did not kick off it")
	_expect(is_equal_approx(player.wall_kick_from, top) and absf(player.air_height() - top) < 0.01, "he left the wall %.2f yd up, the jump had him at %.2f" % [player.air_height(), top])
	_expect(player.velocity.z < -1.0 and player.velocity.x > 1.0, "out of a jump the kick does not take him infield and on up the field")
	var ticks: int = roundi(_tuning.wall_kick_time * 60.0)
	var highest: float = 0.0
	var lowest: float = 100.0
	var body_up: float = 0.0
	var from: Vector3 = player.position
	for i: int in ticks - 1:
		player.integrate(DT)
		highest = maxf(highest, player.air_height())
		body_up = maxf(body_up, player.body.position.y)
		if i < ticks * 3 / 4:
			lowest = minf(lowest, player.air_height())
		_expect(player.state == Player.State.WALL_KICK and player.wall_hit <= 0.0, "he did not stay in the air off the wall")
	var last: float = player.air_height()
	player.integrate(DT)
	if player.state == Player.State.WALL_KICK:
		# The timer is counted down in floats: the last tick may be one late.
		player.integrate(DT)
	var flown: Vector3 = player.position - from
	print("out of a jump: off the wall %.2f yd up, %.2f at the highest, %.2f infield and %.2f upfield in %.2f s" % [top, highest, -flown.z, flown.x, _tuning.wall_kick_time])
	_expect(highest >= top, "he never got higher than where he left the wall")
	_expect(lowest > 0.3, "three quarters of the way he is only %.2f yd up" % lowest)
	_expect(highest > _tuning.hurdle_clear_height, "off the wall he is never high enough to clear a dive")
	_expect(last < 0.25, "a tick before he lands he is still %.2f yd up" % last)
	_expect(player.state == Player.State.NORMAL and player.air_height() == 0.0, "he is not back on the turf when the move ends")
	_expect(player.jump_cooldown > 0.0, "he can jump again the moment he lands")
	_expect(-flown.z > 3.0, "the flight took him only %.2f yd infield" % -flown.z)
	_expect(body_up > PlayerFall.STAND_HEIGHT + top * 0.8, "he is not drawn in the air: his body got to %.2f" % body_up)
	# From his feet it is a flight too, only lower.
	_put(player, Vector3(50.0, 0.0, side))
	player.turbo = 1.0
	player.start_wall_kick(at_wall)
	_expect(player.wall_kick_from == 0.0, "from his feet he leaves the wall %.2f yd up" % player.wall_kick_from)
	highest = 0.0
	for i: int in ticks - 1:
		player.integrate(DT)
		highest = maxf(highest, player.air_height())
	_expect(absf(highest - _tuning.wall_kick_height) < 0.02, "from his feet he gets %.2f yd up, should be %.2f" % [highest, _tuning.wall_kick_height])


## Off every wall it goes infield, and the way he was running along it.
func _check_every_wall() -> void:
	var player: Player = _carrier()
	var side: float = _near_side()
	var end: float = _tuning.field_length + _tuning.end_zone_depth + _tuning.wall_gap - _tuning.wall_standoff - 0.1
	var spots: Array[Vector3] = [
		Vector3(50.0, 0.0, side), Vector3(50.0, 0.0, -side),
		Vector3(end, 0.0, 4.0), Vector3(end - _tuning.field_length - 2.0 * _tuning.end_zone_depth - 2.0 * (_tuning.wall_gap - _tuning.wall_standoff - 0.1), 0.0, -4.0),
		Vector3(end - 0.4, 0.0, side - 0.4),
	]
	for spot: Vector3 in spots:
		var normal: Vector3 = Stadium.wall_normal(_tuning, spot.x, spot.z)
		var along: Vector3 = Vector3.UP.cross(normal)
		for way: float in [1.0, -1.0]:
			_put(player, spot)
			var gap: float = -Stadium.wall_distance(_tuning, spot.x, spot.z)
			player.velocity = along * way * 5.0
			var where: String = "at (%.0f, %.0f) running %s" % [spot.x, spot.z, "one way" if way > 0.0 else "the other"]
			if not player.start_wall_kick(-normal):
				_expect(false, "%s, %.2f yd from the wall, he cannot kick off it" % [where, gap])
				continue
			_expect(player.velocity.dot(normal) > 1.0, "%s the kick does not take him infield" % where)
			_expect(player.velocity.dot(along * way) > 1.0, "%s the kick turns him back the way he came" % where)
			var foot_out: Vector3 = Vector3.UP.cross(player.facing) * player.move_side
			_expect(foot_out.dot(normal) < 0.0, "%s the foot on the wall is the one away from it" % where)
		# Standing square to it he goes the way his team attacks, where the wall lets him.
		_put(player, spot)
		# (In a corner, infield is back up the field.)
		if player.start_wall_kick(-normal) and absf(normal.x) < 0.1:
			_expect(player.velocity.x * float(player.team.attack_dir) > 0.0, "at (%.0f, %.0f) from a stand the kick takes him backward" % [spot.x, spot.z])


## It is paid for like the other moves, and is weaker on an empty meter.
func _check_stamina() -> void:
	var player: Player = _carrier()
	var lean: Vector3 = Vector3(0.0, 0.0, 1.0)
	_put(player, Vector3(50.0, 0.0, _near_side()))
	player.turbo = 1.0
	player.start_wall_kick(lean)
	var full: float = player.velocity.length()
	_expect(player.turbo < 1.0 and is_equal_approx(player.turbo, 1.0 - player.stamina_cost(_tuning.wall_kick_stamina_cost)), "a kick off the wall left %.2f of the meter" % player.turbo)
	_expect(is_equal_approx(player.wall_kick_strength, 1.0), "paid for in full it is %.2f strong" % player.wall_kick_strength)
	_put(player, Vector3(50.0, 0.0, _near_side()))
	player.turbo = 0.0
	_expect(player.start_wall_kick(lean), "with an empty meter he cannot kick off the wall at all")
	var spent: float = player.velocity.length()
	print("stamina:      off the wall at %.2f yd/s on a full meter, %.2f on an empty one" % [full, spent])
	_expect(is_equal_approx(player.wall_kick_strength, _tuning.move_min_strength), "on an empty meter it is %.2f strong, should be %.2f" % [player.wall_kick_strength, _tuning.move_min_strength])
	_expect(spent < full and spent >= player.max_speed() - 0.01, "on an empty meter he leaves the wall at %.2f (full %.2f)" % [spent, full])
	player.turbo = 1.0
	player.turbo_locked = false


## Tacklers slide off him while it lasts, as far as the tuning says.
func _check_tackle() -> void:
	var player: Player = _carrier()
	var tackler: Player = _pc.offense.players[1] if player.team != _pc.offense else _pc.defense.players[1]
	var low: float = _tuning.wall_kick_tackle_scale_low
	var high: float = _tuning.wall_kick_tackle_scale_high
	_expect(low < 1.0 and high < low, "the kick off the wall takes nothing off the tackle (x%.2f to x%.2f)" % [low, high])
	# With the scale at nothing, no tackle on him sticks.
	_tuning.wall_kick_tackle_scale_low = 0.0
	_tuning.wall_kick_tackle_scale_high = 0.0
	var before: int = _game.get_stat(&"wall_kick_escapes")
	var tries: int = 20
	for i: int in tries:
		_put(player, Vector3(50.0, 0.0, _near_side()))
		# Paid for in full every time: short of stamina it takes less off the tackle.
		player.turbo = 1.0
		player.turbo_locked = false
		player.start_wall_kick(Vector3(0.0, 0.0, 1.0))
		_put(tackler, player.position + Vector3(0.8, 0.0, -0.3))
		tackler.tackle_cooldown = 0.0
		_pc._attempt_tackle(tackler, player, false)
		_expect(player.state == Player.State.WALL_KICK and not _pc.ball_dead, "a tackle stuck on a carrier coming off the wall")
		if _pc.ball_dead:
			break
	var escapes: int = _game.get_stat(&"wall_kick_escapes") - before
	print("tackles:      %d of %d slid off him" % [escapes, tries])
	_expect(escapes == tries, "%d of %d tackles slid off, with the scale at nothing" % [escapes, tries])
	_tuning.wall_kick_tackle_scale_low = low
	_tuning.wall_kick_tackle_scale_high = high


## A CPU carrier a few yards from the wall with a tackler closing on him from
## infield makes for it, jumps at it and kicks off it out of the jump. With
## nobody near, the wall far off, or the man behind him, he does not.
func _check_cpu() -> void:
	var player: Player = _carrier()
	var tackler: Player = _pc.offense.players[1] if player.team != _pc.offense else _pc.defense.players[1]
	var brain: PlayerBrain = player.brain
	var chance: float = _tuning.ai_edge_wall_kick_chance
	_tuning.ai_edge_wall_kick_chance = 1.0
	var forward: Vector3 = Vector3(float(player.team.attack_dir), 0.0, 0.0)
	var edge: float = _pc.cpu_edge(player)
	var start: Vector3 = Vector3(50.0, 0.0, _near_side() - 3.0)
	var infield: Vector3 = forward * 2.0 + Vector3(0.0, 0.0, -3.0)
	# Nobody near, the wall too far off, the man behind him: no.
	_set_up_cpu(player, tackler, start, infield.normalized() * (_tuning.ai_edge_wall_kick_range + 1.0), forward)
	_expect(not brain._plans_wall_kick(_pc, tackler, _tuning.ai_edge_wall_kick_range + 1.0), "a CPU carrier made for the wall with nobody near")
	_set_up_cpu(player, tackler, Vector3(50.0, 0.0, 0.0), infield, forward)
	_expect(not brain._plans_wall_kick(_pc, tackler, infield.length()), "a CPU carrier made for a wall he is nowhere near")
	_set_up_cpu(player, tackler, start, forward * -3.0 + Vector3(0.0, 0.0, 0.5), forward)
	_expect(not brain._plans_wall_kick(_pc, tackler, 3.0), "a CPU carrier made for the wall with the man behind him")
	# A man closing from infield: he makes for the wall, jumps and kicks off it.
	_set_up_cpu(player, tackler, start, infield, forward)
	var planned: bool = brain._plans_wall_kick(_pc, tackler, infield.length())
	if edge <= 0.0:
		_expect(not planned, "a CPU carrier with no edge made for the wall")
		_tuning.ai_edge_wall_kick_chance = chance
		return
	_expect(planned, "a CPU carrier at edge %.2f did not make for the wall with a man closing from infield" % edge)
	var jumped_at: int = -1
	var kicked_at: int = -1
	var kick_height: float = 0.0
	var kick_pace: Vector3 = Vector3.ZERO
	var splats: int = 0
	for i: int in 180:
		brain._delta = DT
		if brain._wall_plan == PlayerBrain.WallPlan.JUMP:
			brain._wall_kick_from_jump(_pc)
		elif brain._wall_plan == PlayerBrain.WallPlan.RUN and player.can_act():
			brain._carry(_pc)
		player.integrate(DT)
		splats += int(player.wall_hit > 0.0)
		if jumped_at < 0 and player.state == Player.State.JUMPING:
			jumped_at = i
		if kicked_at < 0 and player.state == Player.State.WALL_KICK:
			kicked_at = i
			kick_height = player.wall_kick_from
			kick_pace = player.velocity
		if kicked_at >= 0 and player.state == Player.State.NORMAL:
			break
	print("CPU carrier:  edge %.2f, jumped after %.2f s, kicked off the wall after %.2f s, %.2f yd up" % [edge, float(jumped_at) * DT, float(kicked_at) * DT, kick_height])
	_expect(jumped_at >= 0, "the CPU carrier who made for the wall never jumped at it")
	_expect(kicked_at > jumped_at, "the CPU carrier who jumped at the wall never kicked off it")
	_expect(kick_height > 0.4, "the CPU carrier kicked off the wall only %.2f yd up" % kick_height)
	_expect(kick_pace.dot(forward) > 1.0 and kick_pace.z < -1.0, "the CPU carrier's kick did not take him infield and on up the field")
	_expect(splats == 0 and not player.is_down(), "the CPU carrier was flattened against the wall")
	_expect(brain._wall_plan == PlayerBrain.WallPlan.NONE, "the CPU carrier is still making for the wall after his kick")
	_tuning.ai_edge_wall_kick_chance = chance


## The carrier at `spot` running up the field, the tackler `offset` from him
## and coming at him, and the carrier's mind not made up about the wall.
func _set_up_cpu(player: Player, tackler: Player, spot: Vector3, offset: Vector3, forward: Vector3) -> void:
	_put(player, spot)
	player.velocity = forward * player.max_speed()
	player.turbo = 1.0
	player.turbo_locked = false
	player.jump_cooldown = 0.0
	player.brain._wall_kick_timer = 0.0
	player.brain._wall_plan = PlayerBrain.WallPlan.NONE
	_put(tackler, spot + offset)
	tackler.velocity = -offset.normalized() * 3.0


# --- Helpers -----------------------------------------------------------------------

## As close to the +z wall as a man on his feet gets.
func _near_side() -> float:
	return _tuning.half_width() + _tuning.wall_gap - _tuning.wall_standoff - 0.1


## A play lined up, snapped and stopped, with the ball in the hands of a player
## to move by hand.
func _carrier() -> Player:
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
	var player: Player = _pc.qb
	_pc.ball.give_to(player)
	_pc.phase = PlayController.Phase.RUN
	return player


func _put(player: Player, spot: Vector3, rested: bool = true) -> void:
	player.position = spot
	player.velocity = Vector3.ZERO
	player.move_input = Vector3.ZERO
	player.state = Player.State.NORMAL
	player.state_timer = 0.0
	player.frozen = false
	player.fall.reset()
	if rested:
		player.move_cooldown = 0.0


## How far the deepest part of him is into the wall, in yards: every bone
## below the top of it. 0 or less when all of him is on the field side.
func _depth(player: Player) -> float:
	var skeleton: Skeleton3D = player.animator.skeleton
	var deepest: float = -100.0
	for i: int in skeleton.get_bone_count():
		var at: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(i).origin
		if at.y < Stadium.WALL_HEIGHT:
			deepest = maxf(deepest, Stadium.wall_distance(_tuning, at.x, at.z))
	return deepest


func _expect(ok: bool, what: String) -> void:
	if not ok and not _failures.has(what):
		_failures.append(what)


func _finish() -> void:
	physics_frame.disconnect(_tick)
	if _failures.is_empty():
		print("wall_kick_check PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("wall_kick_check FAILED")
		quit(1)
