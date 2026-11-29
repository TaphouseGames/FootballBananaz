extends RefCounted
## Puts one player through each way there is of having the ball in his hands, a
## tick at a time, with nothing else in the game moving. Shared by
## hold_check.gd (numbers) and motion_gallery.gd (pictures): load it with
## preload("res://tests/hold_states.gd").
##
##   var states = HoldStates.new(game, player)
##   states.dress(ratings)        # optional: make him somebody else
##   states.begin("stiff_left")
##   while states.step(): ...     # one tick each; false once the move is over

const TICK: float = 1.0 / 60.0
const SPOT: Vector3 = Vector3(60.0, 0.0, 0.0)
## Every way of holding the ball, and how many ticks each is watched for.
const STATES: Dictionary[String, int] = {
	"carry": 70,
	"sprint": 70,
	"secure": 60,
	"stiff_left": 80,
	"stiff_right": 80,
	"spin": 70,
	"pocket": 60,
	"pocket_to_run": 80,
	"pump": 70,
	"fake_handoff": 50,
	"hold_up": 60,
	"down": 80,
	"dive": 70,
}
## Ticks of getting going before a move that is done on the run.
const WARM_UP: int = 40

var game: Game
var pc: PlayController
var subject: Player
var ball: Ball
var state: String = ""
var tick: int = 0
## Ticks before `tick` 0 that the ball was already in his hands: the settling
## into the first pose is not part of the move.
var _fake_play: OffensePlay = OffensePlay.new()


func _init(p_game: Game, p_subject: Player) -> void:
	game = p_game
	pc = game.play_controller
	subject = p_subject
	ball = pc.ball
	pc.set_physics_process(false)
	_fake_play.play_action = true
	_fake_play.handoff_delay = 1.0e6


## Makes the subject the player `ratings` describes: his model, his size.
func dress(ratings: PlayerRatings) -> void:
	subject.ratings = ratings
	var model: PlayerModel = subject.model
	model.show_look(ratings.look_or_default(), subject.team.team_color, ratings.number, ratings.display_name, subject.team.white_kit)
	subject._meshes.clear()
	subject._meshes.append(model.body_mesh)
	subject.animator = PlayerAnimator.new(subject, model.skeleton)
	subject.animator.set_body(model.trunk_rings(), model.forearm_radius(), model.thigh_radius())


## Starts `name` (a key of STATES) from a standing start at SPOT, facing +X.
## Returns once he is in the pose the move starts from.
func begin(name: String) -> void:
	state = name
	tick = 0
	subject.reset_for_play(SPOT, Vector3.RIGHT)
	subject.frozen = false
	subject.velocity = Vector3.ZERO
	subject.move_input = Vector3.ZERO
	subject.look_dir = Vector3.ZERO
	subject.wants_turbo = false
	subject.turbo = 1.0
	pc.ball_dead = false
	pc.result = PlayController.Result.NONE
	pc.phase = PlayController.Phase.RUN
	pc.qb = null
	pc.runner = null
	pc.scorer = null
	pc.final_team = null
	pc.celebrant = null
	pc.gain_dance = false
	pc.off_play = null
	pc.live_time = 0.0
	ball.give_to(subject)
	match name:
		"carry", "secure", "stiff_left", "stiff_right", "spin", "down", "dive":
			_run(1.0, false)
		"sprint":
			_run(1.0, true)
		"pocket", "pocket_to_run", "pump":
			pc.qb = subject
			pc.phase = PlayController.Phase.POCKET
		"fake_handoff":
			pc.qb = subject
			pc.phase = PlayController.Phase.POCKET
			pc.off_play = _fake_play
		"hold_up":
			_run(1.0, false)
	for i: int in WARM_UP:
		_advance()


## One tick of the move. False when it is over.
func step() -> bool:
	if tick >= int(STATES[state]):
		return false
	match state:
		"secure":
			if tick == 5:
				subject.start_secure()
		"stiff_left":
			if tick == 5:
				subject.start_stiff_arm(1.0)
		"stiff_right":
			if tick == 5:
				subject.start_stiff_arm(-1.0)
		"spin":
			if tick == 5:
				subject.start_spin(1.0)
		"pocket_to_run":
			if tick == 10:
				_run(1.0, true)
		"pump":
			if tick == 10:
				subject.pump_timer = subject.tuning.pump_time
		"hold_up":
			if tick == 5:
				# He has scored: he slows up and holds it over his head.
				subject.move_input = Vector3.ZERO
				pc.ball_dead = true
				pc.result = PlayController.Result.TOUCHDOWN
				pc.final_team = subject.team
				pc.scorer = subject
		"down":
			if tick == 5:
				subject.move_input = Vector3.ZERO
				subject.knock_down(Vector3.LEFT * 8.0, 1.1, PlayerFall.Kind.HIGH)
		"dive":
			if tick == 5:
				subject.start_dive(Vector3.RIGHT)
	_advance()
	tick += 1
	return true


func _run(share: float, turbo: bool) -> void:
	subject.move_input = Vector3.RIGHT * share
	subject.wants_turbo = turbo


## The player and then the ball, as in a live play.
func _advance() -> void:
	subject.integrate(TICK)
	ball.integrate(TICK)
