extends SceneTree
## Headless check of what a game leaves behind: the dirt and blood on the
## players' kits (PlayerStains), and the marks and blood on the turf (FieldFx).
##
## A player knocked down gets dirt on the side he lands on and not on the other;
## it only ever gets more, and the single marks on him stay within their number.
## Blood sprayed next to two players is on both, and on nobody with blood
## turned off. Drops still in the air are on the turf at once when the teams
## line up; and no number of cleat prints pushes out a scuff.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/stain_check.gd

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
	_check_fall()
	_check_many_falls()
	_check_blood()
	_check_settle()
	_check_layers()
	_finish()


# --- The cases ---------------------------------------------------------------------

func _check_fall() -> void:
	var player: Player = _stage()
	_expect(player.stains != null, "a player on the field has no stains")
	if player.stains == null:
		return
	_expect(_dirt(player, true) + _dirt(player, false) == 0.0, "a player starts the game dirty")
	_put(player, Vector3(50.0, 0.0, 0.0))
	player.knock_down(Vector3(8.0, 0.0, 0.0), 1.1, PlayerFall.Kind.HIGH)
	var on_back: bool = player.fall.on_back
	for i: int in 50:
		player.integrate(DT)
	print("one fall:     on his %s, back %.2f, front %.2f, %d marks" % ["back" if on_back else "front", _dirt(player, true), _dirt(player, false), player.stains.spot_count()])
	_expect(_dirt(player, on_back) > 0.0, "a fall left no dirt on the side he landed on")
	_expect(_dirt(player, not on_back) == 0.0, "a fall left dirt on the side that was up")
	_expect(player.stains.spot_count() >= 1, "a fall left no mark")


func _check_many_falls() -> void:
	var player: Player = _stage()
	if player.stains == null:
		return
	var last: float = 0.0
	for fall: int in 40:
		_put(player, Vector3(50.0, 0.0, 0.0))
		player.knock_down(Vector3(8.0 if fall % 2 == 0 else -8.0, 0.0, 3.0), 1.1, [PlayerFall.Kind.HIGH, PlayerFall.Kind.LOW, PlayerFall.Kind.WRAP][fall % 3] as PlayerFall.Kind)
		for i: int in 80:
			player.integrate(DT)
		var total: float = _dirt(player, true) + _dirt(player, false)
		_expect(total >= last, "dirt came off: %.2f after %.2f" % [total, last])
		last = total
		_expect(player.stains.spot_count() <= PlayerStains.SPOTS, "%d marks on a player, room for %d" % [player.stains.spot_count(), PlayerStains.SPOTS])
	var knees: Vector3 = player.stains.worn(PlayerStains.Zone.KNEES)
	var seat: Vector3 = player.stains.worn(PlayerStains.Zone.SEAT)
	print("40 falls:     knees soil %.2f grass %.2f, seat soil %.2f grass %.2f, %d marks" % [knees.x, knees.y, seat.x, seat.y, player.stains.spot_count()])
	_expect(knees.y > 0.5 and seat.y > 0.5, "after 40 falls he is not dirty: knees %.2f, seat %.2f" % [knees.y, seat.y])


func _check_blood() -> void:
	_stage()
	var hit: Player = _game.away.players[0]
	var hitter: Player = _game.home.players[0]
	var far: Player = _game.away.players[1]
	if hit.stains == null or hitter.stains == null or far.stains == null:
		return
	var at: Vector3 = Vector3(50.0, 0.0, 0.0)
	_put(hit, at)
	_put(hitter, at + Vector3(-0.8, 0.0, 0.0))
	_put(far, at + Vector3(0.0, 0.0, 12.0))
	var before: Vector3i = Vector3i(hit.stains.blood_spots(), hitter.stains.blood_spots(), far.stains.blood_spots())
	_tuning.blood_enabled = false
	_game.field.fx.blood_burst(at, Vector3.RIGHT, _tuning.blood_drops_tackle, true)
	_expect(hit.stains.blood_spots() == before.x and hitter.stains.blood_spots() == before.y, "blood on a kit with blood turned off")
	_expect(_game.field.fx.drops_in_flight() == 0, "blood in the air with blood turned off")
	_tuning.blood_enabled = true
	_game.field.fx.blood_burst(at, Vector3.RIGHT, _tuning.blood_drops_tackle, true)
	print("blood:        %d marks on the man hit, %d on the hitter, %d on a man 12 yd off" % [hit.stains.blood_spots() - before.x, hitter.stains.blood_spots() - before.y, far.stains.blood_spots() - before.z])
	_expect(hit.stains.blood_spots() > before.x, "no blood on the man who was hit")
	_expect(hitter.stains.blood_spots() > before.y, "no blood on the man who hit him")
	_expect(far.stains.blood_spots() == before.z, "blood on a man 12 yd away")


func _check_settle() -> void:
	var fx: FieldFx = _game.field.fx
	fx.settle()
	var before: int = fx.mark_counts().z
	fx.blood_burst(Vector3(30.0, 0.0, 5.0), Vector3.RIGHT, _tuning.blood_drops_tackle, true)
	_expect(fx.drops_in_flight() == _tuning.blood_drops_tackle, "%d drops in the air from a tackle, not %d" % [fx.drops_in_flight(), _tuning.blood_drops_tackle])
	_expect(fx.mark_counts().z == before + 1, "a tackle's pool is not on the turf at once")
	fx.settle()
	print("settle:       %d splats from a tackle of %d drops" % [fx.mark_counts().z - before, _tuning.blood_drops_tackle])
	_expect(fx.drops_in_flight() == 0, "drops still in the air after settle()")
	_expect(fx.mark_counts().z == before + _tuning.blood_drops_tackle + 1, "settle() left %d splats, not one a drop and the pool" % (fx.mark_counts().z - before))
	# The teams lining up settles it too.
	fx.blood_burst(Vector3(30.0, 0.0, 5.0), Vector3.RIGHT, 8, false)
	_pc.process_mode = Node.PROCESS_MODE_INHERIT
	_pc.line_up_kickoff()
	_pc.process_mode = Node.PROCESS_MODE_DISABLED
	_expect(fx.drops_in_flight() == 0, "drops still in the air as the teams line up for a kickoff")
	# Dust and stars are out of the picture too, and nothing new is thrown up.
	fx.dust_puff(Vector3(30.0, 0.0, 5.0), Vector3.RIGHT, 1.0)
	fx.daze_impact(Vector3(32.0, 0.0, 5.0), Vector3.RIGHT, 6.0)
	_expect(fx.dust_showing() == 3, "%d bursts showing from a puff and a daze, not 3" % fx.dust_showing())
	fx.settle()
	_expect(fx.dust_showing() == 0, "%d bursts of dust still showing after settle()" % fx.dust_showing())
	fx.dust_puff(Vector3(30.0, 0.0, 5.0), Vector3.RIGHT, 1.0)
	_pc.process_mode = Node.PROCESS_MODE_INHERIT
	_pc.line_up_kickoff()
	_pc.process_mode = Node.PROCESS_MODE_DISABLED
	_expect(fx.dust_showing() == 0, "dust still showing as the teams line up for a kickoff")


func _check_layers() -> void:
	var fx: FieldFx = _game.field.fx
	fx._mark(Vector3(20.0, 0.0, 0.0), Vector3.RIGHT, 1.5, 1.0, FieldFx.DIRT_COLOR, 1.0)
	var before: Vector3i = fx.mark_counts()
	for i: int in 10000:
		fx._mark(Vector3(20.0 + float(i % 100) * 0.3, 0.0, float(i / 100) * 0.3 - 15.0), Vector3.RIGHT, 0.38, 0.18, FieldFx.PRINT_COLOR, 0.0)
	var after: Vector3i = fx.mark_counts()
	print("layers:       %d prints, %d scuffs, %d splats; room for %d, %d, %d" % [after.x, after.y, after.z, _tuning.max_footprints, _tuning.max_scuffs, _tuning.max_blood_splats])
	_expect(after.x == before.x + 10000, "10000 cleat prints left %d" % (after.x - before.x))
	_expect(after.y == before.y, "cleat prints changed the scuffs: %d, then %d" % [before.y, after.y])
	_expect(_tuning.max_footprints >= 30000 and _tuning.max_blood_splats >= 4000, "too little room for a whole game's marks")


# --- Helpers -----------------------------------------------------------------------

## How much grass is on the parts he lands on when he falls on his back, or
## on his front.
func _dirt(player: Player, back: bool) -> float:
	var zones: Array[PlayerStains.Zone] = [PlayerStains.Zone.CHEST, PlayerStains.Zone.KNEES, PlayerStains.Zone.THIGHS, PlayerStains.Zone.SHINS]
	if back:
		zones = [PlayerStains.Zone.BACK, PlayerStains.Zone.SEAT]
	var total: float = 0.0
	for zone: PlayerStains.Zone in zones:
		total += player.stains.worn(zone).y
	return total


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
	player.frozen = false
	player.fall.reset()


func _expect(ok: bool, what: String) -> void:
	if not ok and not _failures.has(what):
		_failures.append(what)


func _finish() -> void:
	physics_frame.disconnect(_tick)
	if _failures.is_empty():
		print("stain_check PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("stain_check FAILED")
		quit(1)
