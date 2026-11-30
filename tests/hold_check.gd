extends SceneTree
## Headless check of how the ball sits in a player's hands and how far his arms
## go into his own body, for every whole character of every roster and every
## way of holding the ball (tests/hold_states.gd), plus how much the feet slide
## at a walk, a run and a sprint. Everything is in metres.
##
##   jump   the furthest the ball moves against his body in one tick
##   slip   the furthest it moves in one tick against the hand it moves least
##          against: 0 for a ball that stays in a hand, whatever the arm does
##   palm   the furthest the ball's middle gets from the nearer palm
##   thru   the nearest it gets to a palm (a ball is 0.12 thick from its middle:
##          much less and the hand is inside it)
##   body   the deepest the ball is in his trunk
##   arms   the deepest an arm is in his trunk
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/hold_check.gd
## Optional user args after "--":
##   player=<text>  only players whose name contains the text
##   state=<text>   only states whose name contains the text
##   each           print a line per player and state, not only the worst
##   report         print the numbers and pass whatever they are

const HoldStates: GDScript = preload("res://tests/hold_states.gd")
const TICK: float = 1.0 / 60.0
## Half the ball's width at its middle, and near its ends.
const BALL_MID: float = 0.12
const BALL_END: float = 0.085
const BALL_END_AT: float = 0.11
## The most each number may be, per state ("*" for any state not named).
const LIMITS: Dictionary[String, Dictionary] = {
	"slip": {"*": 0.15},
	"body": {"*": 0.2},
	"arms": {"*": 0.08},
	# The feet on the turf: a walk is too slow for its steps to be told apart well.
	"slide": {"*": 0.12, "walk": 0.4},
}

var _player_filter: String = ""
var _state_filter: String = ""
var _each: bool = false
var _report: bool = false
var _game: Game
var _failures: PackedStringArray = PackedStringArray()


var _steps: float = 0.0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("player="):
			_player_filter = arg.trim_prefix("player=").to_lower()
		elif arg.begins_with("state="):
			_state_filter = arg.trim_prefix("state=").to_lower()
		elif arg == "each":
			_each = true
		elif arg == "report":
			_report = true
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	root.add_child(_game)
	_run()


func _run() -> void:
	await create_timer(0.6).timeout
	var subject: Player = _game.home.players[3]
	var states: RefCounted = HoldStates.new(_game, subject)
	var people: Array[PlayerRatings] = []
	for team: TeamData in _game.league.teams:
		if team.roster == null:
			continue
		for ratings: PlayerRatings in team.roster.players:
			if ratings.look == null or ratings.look.person_id() == "":
				continue
			if _player_filter != "" and not ratings.display_name.to_lower().contains(_player_filter):
				continue
			people.append(ratings)
	if people.is_empty():
		print("FAIL: no whole characters to check")
		quit(1)
		return
	print("%d players" % people.size())

	# Per state and number: the worst value, whose it was, and the sum.
	var worst: Dictionary[String, Dictionary] = {}
	var slides: Dictionary[String, Array] = {}
	for ratings: PlayerRatings in people:
		states.dress(ratings)
		var who: String = ratings.display_name
		for state: String in HoldStates.STATES:
			if _state_filter != "" and not state.contains(_state_filter):
				continue
			var got: Dictionary[String, float] = _measure(states, state)
			if _each:
				print("  %-18s %-14s jump %.3f  slip %.3f  palm %.3f  thru %.3f  body %.3f  arms %.3f" % [who, state, got["jump"], got["slip"], got["palm"], got["thru"], got["body"], got["arms"]])
			var row: Dictionary = worst.get_or_add(state, {})
			for key: String in got:
				var value: float = got[key]
				# For "thru" the smallest is the worst.
				var cell: Array = row.get_or_add(key, [value, who, 0.0])
				if (key == "thru" and value < float(cell[0])) or (key != "thru" and value > float(cell[0])):
					cell[0] = value
					cell[1] = who
				cell[2] = float(cell[2]) + value
		if _state_filter == "":
			for gait: String in ["walk", "run", "sprint"]:
				var slide: float = _slide(states, gait)
				var cell: Array = slides.get_or_add(gait, [slide, who, 0.0, 0.0])
				cell[3] = float(cell[3]) + _steps
				if slide > float(cell[0]):
					cell[0] = slide
					cell[1] = who
				cell[2] = float(cell[2]) + slide

	print("\nstate          number  worst  (who)                  average")
	for state: String in worst:
		for key: String in ["jump", "slip", "palm", "thru", "body", "arms"]:
			var cell: Array = worst[state][key]
			print("%-14s %-6s  %.3f  %-22s %.3f" % [state, key, cell[0], "(%s)" % cell[1], float(cell[2]) / float(people.size())])
			_judge(key, state, cell[0], cell[1])
	if not slides.is_empty():
		print("\nfeet sliding, as a share of the ground covered")
		for gait: String in slides:
			var cell: Array = slides[gait]
			print("%-14s slide   %.3f  %-22s %.3f   %.1f steps a second" % [gait, cell[0], "(%s)" % cell[1], float(cell[2]) / float(people.size()), float(cell[3]) / float(people.size())])
			_judge("slide", gait, cell[0], cell[1])

	if _failures.is_empty() or _report:
		print("HOLD CHECK PASSED" if _failures.is_empty() else "HOLD CHECK: %d over the limit (report only)" % _failures.size())
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("HOLD CHECK FAILED")
	quit(0 if _failures.is_empty() or _report else 1)


func _judge(key: String, state: String, value: float, who: String) -> void:
	if not LIMITS.has(key):
		return
	var limits: Dictionary = LIMITS[key]
	var limit: float = limits.get(state, limits["*"])
	if value > limit:
		_failures.append("%s in '%s' is %.3f for %s (limit %.3f)" % [key, state, value, who, limit])


func _measure(states: RefCounted, state: String) -> Dictionary[String, float]:
	var subject: Player = states.subject
	var animator: PlayerAnimator = subject.animator
	var ball: Ball = states.ball
	var got: Dictionary[String, float] = {"jump": 0.0, "slip": 0.0, "palm": 0.0, "thru": INF, "body": 0.0, "arms": 0.0}
	states.begin(state)
	var before: Vector3 = _in_body(animator, ball.global_position)
	var in_hands: PackedVector3Array = _in_hands(animator, ball.global_position)
	while states.step():
		var at: Vector3 = ball.global_position
		var now_in_hands: PackedVector3Array = _in_hands(animator, at)
		got["slip"] = maxf(got["slip"], minf(now_in_hands[0].distance_to(in_hands[0]), now_in_hands[1].distance_to(in_hands[1])))
		in_hands = now_in_hands
		var local: Vector3 = _in_body(animator, at)
		got["jump"] = maxf(got["jump"], local.distance_to(before) * animator.skeleton.global_basis.get_scale().x)
		before = local
		var palms: PackedVector3Array = animator.palms()
		var near: float = minf(at.distance_to(palms[0]), at.distance_to(palms[1]))
		got["palm"] = maxf(got["palm"], near)
		got["thru"] = minf(got["thru"], near)
		var axis: Vector3 = ball.visual.global_basis.x.normalized()
		var depth: float = animator.trunk_depth(at, BALL_MID)
		depth = maxf(depth, animator.trunk_depth(at + axis * BALL_END_AT, BALL_END))
		depth = maxf(depth, animator.trunk_depth(at - axis * BALL_END_AT, BALL_END))
		got["body"] = maxf(got["body"], depth)
		got["arms"] = maxf(got["arms"], animator.arm_depth())
	return got


## A place in the world as each of his hands sees it (left, right), in metres.
func _in_hands(animator: PlayerAnimator, point: Vector3) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	for frame: Transform3D in animator.hand_frames():
		result.append(frame.orthonormalized().affine_inverse() * point)
	return result


## A place in the world, in the space of his skeleton.
func _in_body(animator: PlayerAnimator, point: Vector3) -> Vector3:
	return animator.skeleton.global_transform.affine_inverse() * point


## How far a foot moves over the turf while it is on it, as a share of the
## ground he covers: 0 for feet that are planted while they bear his weight.
## Also sets `_steps`, how many steps a second he took.
func _slide(states: RefCounted, gait: String) -> float:
	var subject: Player = states.subject
	var animator: PlayerAnimator = subject.animator
	var skeleton: Skeleton3D = animator.skeleton
	states.begin("carry")
	states.ball.place_on_ground(Vector3(0.0, 0.0, 30.0))
	subject.has_ball = false
	subject.move_input = Vector3.RIGHT * (0.38 if gait == "walk" else 1.0)
	subject.wants_turbo = gait == "sprint"
	for i: int in 50:
		subject.integrate(TICK)
	var feet: Array[int] = [animator._bone[PlayerAnimator.B.FOOT_L], animator._bone[PlayerAnimator.B.FOOT_R]]
	var start: Vector3 = subject.position
	var track: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var floor_y: float = INF
	for i: int in 120:
		subject.integrate(TICK)
		for side: int in 2:
			var at: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(feet[side]).origin
			track[side].append(at)
			floor_y = minf(floor_y, at.y)
	# A foot is on the turf while its ankle is as low as an ankle gets.
	var slid: float = 0.0
	var landings: int = 0
	for side: int in 2:
		for i: int in range(1, track[side].size()):
			var at: Vector3 = track[side][i]
			var was: Vector3 = track[side][i - 1]
			var down: bool = at.y < floor_y + 0.02
			var was_down: bool = was.y < floor_y + 0.02
			if down and was_down:
				slid += Vector2(at.x - was.x, at.z - was.z).length()
			elif down:
				landings += 1
	_steps = float(landings) / (120.0 * TICK)
	return slid / maxf(subject.position.distance_to(start), 0.01)
