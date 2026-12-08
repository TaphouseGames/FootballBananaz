extends SceneTree
## Headless check of what a move throws up for a moment (FieldFx): each move of
## a player shows its effect once, the things PlayController tells of show
## theirs, the dust takes the colour of the ground it comes off, all of it is
## out of the picture when the teams line up, and none of it shows with
## Tuning.move_fx_enabled off.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/move_fx_check.gd

const DT: float = 1.0 / 60.0
const SPOT: Vector3 = Vector3(50.0, 0.0, 20.0)

var _game: Game
var _pc: PlayController
var _tuning: Tuning
var _fx: FieldFx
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
	_fx = _game.field.fx
	_check_moves()
	_check_running()
	_check_fall()
	_check_pops()
	_check_ground()
	_check_off()
	_finish()


# --- The cases ---------------------------------------------------------------------

func _check_moves() -> void:
	var player: Player = _stage()

	_run(player, Vector3.RIGHT, 20)
	_fx.fired.clear()
	_expect(player.start_jump(), "he could not jump")
	_until_normal(player)
	_expect_fired({&"jump": 1, &"land": 1}, "a jump")

	_run(player, Vector3.RIGHT, 20)
	_fx.fired.clear()
	_expect(player.start_spin(1.0), "he could not spin")
	_until_normal(player)
	_expect_fired({&"spin": 1}, "a spin")

	_run(player, Vector3.RIGHT, 20)
	_fx.fired.clear()
	_expect(player.start_spin(-1.0, true), "he could not juke")
	_until_normal(player)
	_expect_fired({&"juke": 1}, "a juke")

	_run(player, Vector3.RIGHT, 20)
	_fx.fired.clear()
	_expect(player.start_stiff_arm(1.0), "he could not stiff-arm")
	_until_normal(player)
	_expect_fired({&"stiff_arm": 1}, "a stiff arm")

	_run(player, Vector3.RIGHT, 20)
	_fx.fired.clear()
	player.start_shove(Vector3.RIGHT)
	_until_normal(player)
	_expect_fired({&"shove": 1}, "a shove")

	_run(player, Vector3.RIGHT, 20)
	_fx.fired.clear()
	player.start_dive(Vector3.RIGHT)
	_expect(player.state == Player.State.DIVING, "he could not dive")
	for i: int in 240:
		_step(player)
		if player.state == Player.State.NORMAL:
			break
	_expect(_count(&"dive") == 1 and _count(&"dive_land") == 1, "a dive showed %s" % str(_fx.fired))
	print("moves:        each showed once; %d bursts and rings in the picture" % _fx.dust_showing())
	_expect(_fx.dust_showing() > 0, "nothing in the picture after six moves")
	_fx.settle()
	_expect(_fx.dust_showing() == 0, "%d still showing after settle()" % _fx.dust_showing())


func _check_running() -> void:
	var player: Player = _stage()
	# Straight, without turbo: nothing.
	_run(player, Vector3.RIGHT, 10)
	_fx.fired.clear()
	_run_on(player, Vector3.RIGHT, 90)
	_expect(_fx.fired.is_empty(), "running straight showed %s" % str(_fx.fired))

	# A cut across.
	_run_on(player, Vector3.BACK, 30)
	print("running:      %d puffs from one cut" % _count(&"cut"))
	_expect(_count(&"cut") == 1, "one cut showed %d puffs" % _count(&"cut"))

	# On turbo with the ball: a trail. Without it and nobody's own: none.
	_run(player, Vector3.RIGHT, 10)
	_fx.fired.clear()
	player.wants_turbo = true
	player.turbo = 1.0
	_run_on(player, Vector3.RIGHT, 60)
	_expect(_count(&"turbo") == 0, "a turbo trail behind a player without the ball")
	player.has_ball = true
	player.turbo = 1.0
	_run_on(player, Vector3.RIGHT, 60)
	print("              %d wisps in a second of turbo" % _count(&"turbo"))
	_expect(_count(&"turbo") >= 3, "%d wisps in a second of turbo with the ball" % _count(&"turbo"))
	_tuning.turbo_trail_enabled = false
	_fx.fired.clear()
	player.turbo = 1.0
	_run_on(player, Vector3.RIGHT, 60)
	_expect(_count(&"turbo") == 0, "a turbo trail with the trail turned off")
	_tuning.turbo_trail_enabled = true
	player.wants_turbo = false

	# The burst through the hole.
	_run(player, Vector3.RIGHT, 10)
	player.has_ball = true
	_fx.fired.clear()
	player.burst_timer = _tuning.hole_burst_time
	_run_on(player, Vector3.RIGHT, 30)
	_expect(_count(&"burst") == 1, "a burst through the hole showed %d times" % _count(&"burst"))
	player.has_ball = false
	player.burst_timer = 0.0


func _check_fall() -> void:
	var player: Player = _stage()
	_put(player, SPOT)
	_fx.fired.clear()
	player.knock_down(Vector3(8.0, 0.0, 0.0), 1.1, PlayerFall.Kind.HIGH)
	for i: int in 80:
		_step(player)
	print("fall:         %d puffs as the body landed" % _count(&"body"))
	_expect(_count(&"body") >= 1, "a body hitting the turf threw nothing up")


func _check_pops() -> void:
	_stage()
	_fx.settle()
	_fx.fired.clear()
	var kinds: Array[StringName] = [&"catch", &"pick", &"hurdle", &"pancake", &"hit", &"break", &"scuffle", &"score", &"kick", &"bounce"]
	for kind: StringName in kinds:
		var before: int = _fx.dust_showing()
		_fx.pop(kind, SPOT + Vector3(0.0, 1.2, 0.0), Vector3.RIGHT, 1.0, _game.home)
		_expect(_count(kind) == 1, "pop(%s) was not counted" % kind)
		_expect(_fx.dust_showing() > before, "pop(%s) put nothing in the picture" % kind)
	_expect(NetEvents.ALLOWED[NetEvents.Part.FX].has(&"pop"), "pop() may not be told to a person's machine")
	# A touchdown lights its end zone up and loads the tubes on the wall behind
	# it; a try that is good loads fewer volleys. Each shell is heard leaving
	# and heard bursting.
	_expect(_fx.shells_waiting() == FieldFx.TUBES * FieldFx.VOLLEYS, "%d shells waiting after a touchdown" % _fx.shells_waiting())
	_fx.pop(&"score", SPOT, Vector3.ZERO, 0.6, _game.home)
	var shells: int = FieldFx.TUBES * FieldFx.TRY_VOLLEYS
	_expect(_fx.shells_waiting() == shells, "%d shells waiting after a try" % _fx.shells_waiting())
	var heard: Dictionary[StringName, int] = {}
	var listen: Callable = func(sound: StringName, _volume: float) -> void: heard[sound] = heard.get(sound, 0) + 1
	_fx.sounded.connect(listen)
	for i: int in 40:
		_fx._run_celebration(0.1)
	_fx.sounded.disconnect(listen)
	_expect(_fx.shells_waiting() == 0, "%d shells never burst" % _fx.shells_waiting())
	_expect(heard.get(&"firework_launch", 0) == shells, "%d launches heard" % heard.get(&"firework_launch", 0))
	_expect(heard.get(&"firework_burst", 0) + heard.get(&"firework_pop", 0) == shells, "the bursts were not all heard")
	for sound: StringName in [&"firework_launch", &"firework_burst", &"firework_pop"]:
		_expect(_game.audio.has_sound(sound), "no recording of %s" % sound)
	# More at once than there are of each: the oldest are used again.
	for i: int in 60:
		_fx.pop(&"score", SPOT, Vector3.ZERO, 1.0, _game.away)
	print("pops:         %d bursts and rings showing after 60 touchdowns at once" % _fx.dust_showing())
	_fx.settle()
	_expect(_fx.dust_showing() == 0, "%d still showing after settle()" % _fx.dust_showing())
	_expect(_fx.shells_waiting() == 0, "fireworks still to come after settle()")
	# The teams lining up clears them too.
	_fx.pop(&"score", SPOT, Vector3.ZERO, 1.0, _game.home)
	_pc.process_mode = Node.PROCESS_MODE_INHERIT
	_pc.line_up_kickoff()
	_pc.process_mode = Node.PROCESS_MODE_DISABLED
	_expect(_fx.dust_showing() == 0, "a touchdown's dust still showing as the teams line up")


func _check_ground() -> void:
	var grass: Color = _fx.ground_tint(Vector3(50.0, 0.0, 20.0))
	var strip: Color = _fx.ground_tint(Vector3(50.0, 0.0, 0.0))
	var left: Color = _fx.ground_tint(Vector3(-5.0, 0.0, 0.0))
	var right: Color = _fx.ground_tint(Vector3(_tuning.field_length + 5.0, 0.0, 0.0))
	print("ground:       grass %s, strip %s, end zones %s and %s" % [grass.to_html(false), strip.to_html(false), left.to_html(false), right.to_html(false)])
	_expect(grass.is_equal_approx(FieldFx.DUST_COLOR), "the dust off the grass is not the plain dust")
	_expect(strip.is_equal_approx(FieldFx.STRIP_DUST_COLOR), "the dust off the worn strip is not the strip's")
	_expect(not left.is_equal_approx(grass) and not right.is_equal_approx(grass), "end-zone dust is the colour of the grass's")
	_expect(not left.is_equal_approx(right), "the two end zones throw up the same dust")


func _check_off() -> void:
	var player: Player = _stage()
	_tuning.move_fx_enabled = false
	_fx.settle()
	_run(player, Vector3.RIGHT, 20)
	_fx.fired.clear()
	player.start_jump()
	_until_normal(player)
	_fx.pop(&"hit", SPOT, Vector3.RIGHT, 1.0, null)
	_expect(_fx.fired.is_empty() and _fx.dust_showing() == 0, "with move effects off: %s, %d showing" % [str(_fx.fired), _fx.dust_showing()])
	# What was there before still works.
	_fx.dust_puff(SPOT, Vector3.RIGHT, 1.0)
	_expect(_fx.dust_showing() == 1, "the dust puff of a planted foot is gone with move effects off")
	_tuning.move_fx_enabled = true


# --- Helpers -----------------------------------------------------------------------

func _count(kind: StringName) -> int:
	return _fx.fired.get(kind, 0)


## Exactly `wanted` and nothing else has been shown.
func _expect_fired(wanted: Dictionary, what: String) -> void:
	var same: bool = _fx.fired.size() == wanted.size()
	for kind: StringName in wanted:
		same = same and _count(kind) == wanted[kind]
	_expect(same, "%s showed %s, not %s" % [what, str(_fx.fired), str(wanted)])


## A play snapped and stopped, so nobody moves but by hand.
func _stage() -> Player:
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
	return _game.away.players[0]


func _put(player: Player, spot: Vector3) -> void:
	player.position = spot
	player.velocity = Vector3.ZERO
	player.move_input = Vector3.ZERO
	player.state = Player.State.NORMAL
	player.state_timer = 0.0
	player.move_cooldown = 0.0
	player.jump_cooldown = 0.0
	player.turbo = 1.0
	player.frozen = false
	player.fall.reset()
	# Being put somewhere is not a move.
	_fx.track(_pc.players)
	_fx.track(_pc.players)


## From a stand at SPOT, `ticks` of running along `dir`.
func _run(player: Player, dir: Vector3, ticks: int) -> void:
	_put(player, SPOT)
	_run_on(player, dir, ticks)


func _run_on(player: Player, dir: Vector3, ticks: int) -> void:
	player.move_input = dir
	for i: int in ticks:
		_step(player)


func _step(player: Player) -> void:
	player.integrate(DT)
	_fx.track(_pc.players)


func _until_normal(player: Player) -> void:
	for i: int in 240:
		_step(player)
		if player.state == Player.State.NORMAL:
			return
	_expect(false, "he never got back on his feet")


func _expect(ok: bool, what: String) -> void:
	if not ok and not _failures.has(what):
		_failures.append(what)


func _finish() -> void:
	physics_frame.disconnect(_tick)
	if _failures.is_empty():
		print("move_fx_check PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("move_fx_check FAILED")
		quit(1)
