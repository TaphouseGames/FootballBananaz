extends SceneTree
## Headless check of the kick returner under a kickoff: he faces the way he runs
## on his way to the spot, once he is there or it comes down he is turned to face it, whichever
## way he ran to get under it, and once he has it he faces the way he runs again.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/kick_return_check.gd

const KICKS: int = 4
const TIMEOUT_FRAMES: int = 6000

var _game: Game
var _frames: int = 0
var _kicks: int = 0
var _was_air: bool = false
var _judged: bool = false
var _caught_for: int = -1
var _running: int = 0
var _waited: int = 0
var _waited_most: int = 0
var _waited_turned: bool = false
var _ran_turned: bool = false
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	root.add_child(_game)


func _physics_process(_delta: float) -> bool:
	if _game == null or _game.play_controller == null:
		return false
	_frames += 1
	var pc: PlayController = _game.play_controller
	var ball: Ball = pc.ball
	var air: bool = pc.kickoff and pc.phase == PlayController.Phase.AIR and ball.state == Ball.State.FLIGHT
	if air and not _was_air:
		_judged = false
	# On his way to the spot he faces the way he runs.
	if air and ball.flight_time - ball.flight_elapsed > 1.0 and pc.returner != null:
		var runner: Player = pc.returner
		var going: Vector3 = Vector3(runner.velocity.x, 0.0, runner.velocity.z)
		var short: float = Vector2(runner.position.x - ball.target_point.x, runner.position.z - ball.target_point.z).length()
		var to_ball: Vector3 = -Vector3(ball.velocity.x, 0.0, ball.velocity.z).normalized()
		if short < 0.5:
			# At the spot early, he waits for it facing it.
			_waited += 1
			_waited_most = maxi(_waited_most, _waited)
			if _waited > 30 and not _waited_turned and rad_to_deg(to_ball.angle_to(Vector3(runner.facing.x, 0.0, runner.facing.z))) > 25.0:
				_waited_turned = true
				_failures.append("kick %d: waiting at the spot but not facing the ball" % (_kicks + 1))
		else:
			_waited = 0
		if going.length() > 2.0 and short > 2.0:
			_running += 1
			var turned: float = rad_to_deg(going.angle_to(Vector3(runner.facing.x, 0.0, runner.facing.z)))
			if turned > 10.0 and not _ran_turned:
				_ran_turned = true
				_failures.append("kick %d: running to the spot but facing %.0f deg off his run" % [_kicks + 1, turned])
	if air and not _judged and ball.flight_time - ball.flight_elapsed < 0.15:
		_judged = true
		_kicks += 1
		var returner: Player = pc.returner
		var flight: Vector3 = Vector3(ball.velocity.x, 0.0, ball.velocity.z).normalized()
		var facing: Vector3 = Vector3(returner.facing.x, 0.0, returner.facing.z).normalized()
		var off: float = rad_to_deg(facing.angle_to(-flight))
		var away: float = Vector2(returner.position.x - ball.target_point.x, returner.position.z - ball.target_point.z).length()
		print("kick %d: returner %.1f yd from the spot, facing %.0f deg off the ball" % [_kicks, away, off])
		# One who never got there is still running to it, as he should be.
		if away < 3.0 and off > 25.0:
			_failures.append("kick %d: under the ball but facing %.0f deg away from it" % [_kicks, off])
	if _was_air and not air and pc.kickoff:
		_caught_for = 0
	if _caught_for >= 0:
		_caught_for += 1
		if _caught_for == 20:
			_caught_for = -1
			if pc.returner != null and pc.returner.look_dir != Vector3.ZERO and not pc.ball_dead:
				_failures.append("kick %d: still turned to the kick after catching it" % _kicks)
			if _kicks >= KICKS:
				return _report()
			# Straight on to the next kickoff, to the other team.
			_game.kickoff_to = _game.offense.opponent
			pc.state_machine.transition(&"Kickoff")
	_was_air = air
	if _frames > TIMEOUT_FRAMES:
		if _kicks == 0:
			_failures.append("no kickoff came down")
		return _report()
	return false


func _report() -> bool:
	if _failures.is_empty():
		print("KICK RETURN CHECK PASSED (%d kicks, %d ticks on the run, longest wait at the spot %d ticks)" % [_kicks, _running, _waited_most])
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("KICK RETURN CHECK FAILED")
	_game.free()
	_game = null
	quit(0 if _failures.is_empty() else 1)
	return true
