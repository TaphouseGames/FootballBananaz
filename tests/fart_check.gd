extends SceneTree
## Headless check of the players breaking wind (Farts, FieldFx.fart): every
## kind shows its cloud once and asks for its sound and the rumble, the long
## ones keep coming and then stop, the same roll gives the same cloud, the
## green and each team's colour can be told apart, the one who did it and
## whoever stands in it say their lines when they should, they come by
## themselves about as often as Tuning.fart_gap says, and not at all switched
## off, on a client or with nobody in the picture.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/fart_check.gd

const DT: float = 1.0 / 60.0
const SPOT: Vector3 = Vector3(50.0, 0.0, 20.0)

var _game: Game
var _pc: PlayController
var _tuning: Tuning
var _fx: FieldFx
var _farts: Farts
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
	_farts = _game.farts
	_stage()
	# Driven by hand from here on, and none comes by itself until the timer's turn.
	_farts.process_mode = Node.PROCESS_MODE_DISABLED
	_farts._wait = 1000000.0
	_check_kinds()
	_check_roll()
	_check_tints()
	_check_words()
	_check_silent()
	_check_mascot()
	_check_maybe()
	_check_timer()
	_check_net()
	_finish()


# --- The cases ---------------------------------------------------------------------

func _check_kinds() -> void:
	var player: Player = _game.away.players[0]
	_put(player, SPOT)
	_quiet()
	for kind: StringName in Farts.KINDS:
		_fx.settle()
		_fx.fired.clear()
		_game.audio.play_counts.clear()
		_farts.let_rip(player, kind, 1.4)
		var sound: StringName = StringName("fart_%s" % kind)
		_expect(_fx.fired.get(&"fart", 0) == 1 and _fx.fired.get(sound, 0) == 1, "a %s showed %s" % [kind, str(_fx.fired)])
		_expect(_game.audio.play_counts.get(sound, 0) == 1, "a %s asked for the sounds %s" % [kind, str(_game.audio.play_counts)])
		_expect(_game.audio.has_sound(sound), "there is no sound %s" % sound)
		_expect(_farts.last_kind == kind and _farts.last_player == player and is_equal_approx(_farts.last_size, 1.4), "a %s was noted as %s" % [kind, _farts.last_kind])
		var long: bool = kind == &"rip" or kind == &"stutter"
		_expect((_fx.farts_running() == 1) == long, "a %s left %d still coming" % [kind, _fx.farts_running()])
		if long:
			# It follows whoever it belongs to.
			player.position += Vector3(2.0, 0.0, 0.0)
			for i: int in 180:
				_fx._process(DT)
			_expect(_fx.farts_running() == 0, "a %s never stopped" % kind)
			_expect(int(_fx.last_fart.get("puffs", 0)) == 0, "the note of the last one was changed afterwards")
		_expect(_fx.dust_showing() > 0, "a %s left nothing in the picture" % kind)
	print("kinds:        %s each showed once, with its sound and the rumble" % str(Farts.KINDS))
	_fx.settle()
	_expect(_fx.dust_showing() == 0 and _fx.farts_running() == 0, "%d still showing after settle()" % _fx.dust_showing())
	_expect(_farts.total == Farts.KINDS.size() and _game.get_stat(&"farts") == Farts.KINDS.size(), "%d were counted" % _farts.total)

	# The kind and the size left to the body: a kind there is, within its sizes.
	for i: int in 200:
		_farts.let_rip(_game.home.players[i % _game.home.players.size()])
		_expect(Farts.KINDS.has(_farts.last_kind), "no such kind as %s" % _farts.last_kind)
		_expect(_farts.last_size >= 0.3 and _farts.last_size <= 2.0, "one of size %.2f" % _farts.last_size)
	_expect(_farts.count.size() == Farts.KINDS.size(), "200 at random were only of the kinds %s" % str(_farts.count))
	print("at random:    %s" % str(_farts.count))
	_fx.settle()


func _check_roll() -> void:
	var player: Player = _game.away.players[0]
	_fx.fart(player, &"rip", 1.3, 12345)
	var first: Dictionary = _fx.last_fart.duplicate()
	_fx.settle()
	_fx.fart(player, &"rip", 1.3, 12345)
	_expect(_fx.last_fart == first, "the same roll gave another cloud")
	_fx.settle()
	_fx.fart(player, &"rip", 1.3, 54321)
	_expect(_fx.last_fart != first, "another roll gave the same cloud")
	_fx.settle()
	# Where it comes from: at their back at about the hips, and pointing away
	# from the way they face, whoever of either team it is; little of it in
	# the team's colour, and the biggest not many times the smallest.
	for one: Player in _game.home.players + _game.away.players:
		if one.is_down() or not one.visible:
			continue
		var flat: Vector3 = Vector3(one.facing.x, 0.0, one.facing.z).normalized()
		var seat: Vector3 = one.seat_position() - one.global_position
		_expect(one.seat_out().dot(flat) < -0.3, "%s: the seat points %s, facing %s" % [one.name, str(one.seat_out()), str(flat)])
		_expect(seat.dot(flat) < 0.15 and seat.y > 0.3 and seat.y < 1.4 and Vector2(seat.x, seat.z).length() < 0.6, "%s: the seat is at %s of them" % [one.name, str(seat)])
	_expect(float(first["share"]) <= 0.25, "%.2f of a cloud is in the team's colour" % float(first["share"]))
	_expect(FieldFx.fart_girth(2.0) < FieldFx.fart_girth(0.35) * 2.2, "the biggest cloud is too many times the smallest")


func _check_tints() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at("res://resources/teams"):
		var data: TeamData = load("res://resources/teams".path_join(file.trim_suffix(".remap"))) as TeamData
		if data == null:
			continue
		for lean: float in [0.0, 0.5, 1.0]:
			var tints: Array[Color] = FieldFx.fart_tints(data.team_color, lean)
			var apart: float = Vector3(tints[0].r - tints[1].r, tints[0].g - tints[1].g, tints[0].b - tints[1].b).length()
			_expect(apart > 0.3, "%s: the green and the team's colour are %.2f apart" % [file, apart])
			_expect(tints[0].g > tints[0].r and tints[0].g > tints[0].b * 2.0, "%s: the green is not green (%s)" % [file, str(tints[0])])
			if lean == 0.5:
				lines.append("%s %.2f" % [file.get_basename(), apart])
	print("colours:      green against the team's, apart by %s" % ", ".join(lines))


func _check_words() -> void:
	var player: Player = _game.away.players[0]
	var mate: Player = _game.away.players[1]
	_put(player, SPOT)
	_put(mate, SPOT + Vector3(1.5, 0.0, 0.0))
	# Nobody near but the one mate.
	for other: Player in _pc.players:
		if other != player and other != mate:
			_put(other, SPOT + Vector3(-30.0, 0.0, 0.0))
	_expect(_farts.bystander(player, player.position) == mate, "the one standing next to them was not found")
	mate.state = Player.State.DOWN
	_expect(_farts.bystander(player, player.position) == null, "somebody lying down was asked")
	mate.state = Player.State.NORMAL

	# Always owns up, nobody else speaks.
	_tuning.fart_line_chance = 100.0
	_tuning.fart_whiff_chance = 0.0
	_asks_after(player, &"toot", 0.8)
	_expect(_asked(&"fart") == 1 and _asked(&"whiff") == 0, "an owned one was spoken of %s" % str(_game.audio.line_asks))
	# Never owns up, somebody else always speaks.
	_tuning.fart_line_chance = 0.0
	_tuning.fart_whiff_chance = 1.0
	_asks_after(player, &"toot", 0.8)
	_expect(_asked(&"fart") == 0 and _asked(&"whiff") == 1, "one nobody owned was spoken of %s" % str(_game.audio.line_asks))
	# Nobody says anything.
	_tuning.fart_whiff_chance = 0.0
	_asks_after(player, &"toot", 0.8)
	_expect(_game.audio.line_asks.is_empty(), "one to keep quiet about was spoken of %s" % str(_game.audio.line_asks))
	# Nobody near enough to smell it.
	_tuning.fart_whiff_chance = 1.0
	_put(mate, SPOT + Vector3(_tuning.fart_reach + 1.0, 0.0, 0.0))
	_asks_after(player, &"toot", 0.8)
	_expect(_game.audio.line_asks.is_empty(), "somebody out of reach spoke of it")
	_put(mate, SPOT + Vector3(1.5, 0.0, 0.0))

	# Everybody in the table has the lines and a number for how often.
	var missing: PackedStringArray = PackedStringArray()
	var table: Dictionary = PlayerLines.players()
	for id: String in table:
		var entry: Dictionary = table[id]
		var lines: Dictionary = entry.get("lines", {})
		if not entry.has("fart_says") or not lines.has("fart_1") or not lines.has("fart_2") or not lines.has("whiff_1"):
			missing.append(id)
	_expect(missing.is_empty(), "no fart lines for %s" % ", ".join(missing))
	var unrecorded: PackedStringArray = PackedStringArray()
	for id: String in table:
		for moment: StringName in [&"fart", &"whiff"]:
			if not _game.audio.has_sound(_game.audio.line_sound(id, moment)):
				unrecorded.append("%s %s" % [id, moment])
	_expect(unrecorded.is_empty(), "%d lines are not recorded: %s" % [unrecorded.size(), ", ".join(unrecorded.slice(0, 6))])
	print("words:        the owner's, a bystander's, neither, nobody in reach; %d players in the table, %d lines to record" % [table.size(), unrecorded.size()])
	_tuning.fart_line_chance = 1.0
	_tuning.fart_whiff_chance = 0.35


func _check_silent() -> void:
	var player: Player = _game.away.players[0]
	_tuning.fart_line_chance = 0.0
	var whiffs: int = 0
	for i: int in 40:
		_asks_after(player, &"silent", 1.5, 5.0)
		whiffs += _asked(&"whiff")
		_expect(_asked(&"fart") == 0, "the owner of a silent one spoke with fart_line_chance at 0")
	print("silent:       %d of 40 were remarked on by the one standing in it" % whiffs)
	_expect(whiffs >= 26 and whiffs <= 40, "%d of 40 silent ones were remarked on" % whiffs)
	_tuning.fart_line_chance = 1.0


func _check_mascot() -> void:
	var mascot: Mascot = _game.away.mascot
	if mascot == null:
		_expect(false, "the away team has no mascot")
		return
	_put(mascot, SPOT)
	mascot.visible = true
	_tuning.fart_line_chance = 100.0
	_tuning.fart_whiff_chance = 0.0
	_fx.fired.clear()
	_asks_after(mascot, &"rip", 1.6)
	_expect(_fx.fired.get(&"fart", 0) == 1, "the mascot's showed %s" % str(_fx.fired))
	_expect(_asked(&"fart") == 0, "the mascot spoke: %s" % str(_game.audio.line_asks))
	_expect(is_equal_approx(Farts.bulk(mascot), 1.0), "a mascot is no big one")
	mascot.visible = false
	_fx.fired.clear()
	_farts.let_rip(mascot, &"toot", 1.0)
	_expect(_fx.fired.is_empty(), "somebody out of the picture showed %s" % str(_fx.fired))
	_tuning.fart_line_chance = 1.0
	_tuning.fart_whiff_chance = 0.35
	_fx.settle()
	print("mascot:       breaks wind, says nothing")


func _check_maybe() -> void:
	var player: Player = _game.away.players[0]
	_wait(3.0)
	var before: int = _farts.total
	_farts.maybe(player, 0.0)
	_expect(_farts.total == before, "a chance of 0 came off")
	_farts.maybe(player, 1.0)
	_expect(_farts.total == before + 1, "a chance of 1 did not come off")
	_farts.maybe(player, 1.0)
	_expect(_farts.total == before + 1, "two came on top of each other")
	_wait(3.0)
	_farts.maybe(player, 1.0, 1.0)
	_expect(_farts.total == before + 1, "one for later came at once")
	_wait(0.5)
	_expect(_farts.total == before + 1, "one for later came early")
	_wait(1.0)
	_expect(_farts.total == before + 2, "one for later never came")
	_fx.settle()
	print("maybe:        by its chance, one at a time, and later when asked")


func _check_timer() -> void:
	_quiet()
	_tuning.fart_gap = Vector2(14.0, 38.0)
	_farts._wait = 20.0
	var before: int = _farts.total
	_wait(1200.0)
	var came: int = _farts.total - before
	print("by itself:    %d in 20 minutes of a live play (%s between them)" % [came, str(_tuning.fart_gap)])
	_expect(came >= 30 and came <= 90, "%d came in 20 minutes" % came)

	before = _farts.total
	_tuning.farts_enabled = false
	_wait(300.0)
	_farts.let_rip(_game.away.players[0], &"toot", 1.0)
	_farts.maybe(_game.away.players[0], 1.0)
	_expect(_farts.total == before, "%d came switched off" % (_farts.total - before))
	_fx.fired.clear()
	_fx.fart(_game.away.players[0], &"toot", 1.0, 1)
	_expect(_fx.fired.is_empty(), "a cloud showed switched off")
	_tuning.farts_enabled = true

	Game.net_mode = Game.NetMode.CLIENT
	_wait(300.0)
	_farts.let_rip(_game.away.players[0], &"toot", 1.0)
	_expect(_farts.total == before, "%d were decided on a client" % (_farts.total - before))
	Game.net_mode = Game.NetMode.OFFLINE

	for player: Player in _pc.players:
		player.visible = false
	_wait(300.0)
	_expect(_farts.total == before, "%d came with nobody in the picture" % (_farts.total - before))
	for player: Player in _game.home.players + _game.away.players:
		player.visible = true

	for state: StringName in [&"PlaySelect", &"Halftime", &"GameOver"]:
		_expect(not Farts.STATES.has(state), "they come during %s" % state)
	_pc.state_machine.transition(&"PlaySelect")
	_wait(300.0)
	_expect(_farts.total == before, "%d came during play select" % (_farts.total - before))
	print("not:          switched off, on a client, with nobody to do it, in play select")


func _check_net() -> void:
	_expect((NetEvents.ALLOWED[NetEvents.Part.FX] as Array).has(&"fart"), "a client may not be shown one")
	_expect(Rumble.PRESETS.has(&"fart"), "there is no rumble for one")
	_farts._wait = 1000000.0
	# What a server notes of one for the people watching: the cloud, the jolt
	# and the rumble (the sound and the lines go as every sound does).
	_pc.state_machine.transition(&"Live")
	var player: Player = _game.away.players[0]
	NetEvents.game = _game
	NetEvents.recording = true
	NetEvents.take(1)
	_farts.let_rip(player, &"toot", 1.0)
	var noted: Array = NetEvents.take(1)[0]
	NetEvents.recording = false
	var seen: PackedStringArray = PackedStringArray()
	for note: Array in noted:
		seen.append("%d/%s" % [note[1], note[2]])
	for wanted: String in ["%d/fart" % NetEvents.Part.FX, "%d/jolt" % NetEvents.Part.ANIMATOR, "%d/play_mine" % NetEvents.Part.RUMBLE]:
		_expect(seen.has(wanted), "a server did not note %s of one, only %s" % [wanted, ", ".join(seen)])
	for note: Array in noted:
		_expect((NetEvents.ALLOWED[note[1]] as Array).has(note[2]), "a client may not run %s" % str(note[2]))
	# And a client shown it.
	_fx.settle()
	_fx.fired.clear()
	for note: Array in noted:
		if note[1] == NetEvents.Part.FX:
			NetEvents.replay(_game, note)
	_expect(_fx.fired.get(&"fart", 0) == 1 and _fx.fired.get(&"fart_toot", 0) == 1, "a client shown one saw %s" % str(_fx.fired))
	print("online:       a server notes %s, and a client shows it" % ", ".join(seen))


# --- Helpers -----------------------------------------------------------------------

## A play under way with everybody in the picture, and the game standing still.
func _stage() -> void:
	var team: Team = _game.home
	_pc.process_mode = Node.PROCESS_MODE_INHERIT
	_game.conversion = false
	_game.half = 1
	_game.clock = 100.0
	_game.start_drive(team, _tuning.yard_to_x(team.attack_dir, 40.0))
	_pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	_pc.snap()
	_pc.state_machine.transition(&"Live")
	_pc.process_mode = Node.PROCESS_MODE_DISABLED


func _put(player: Player, spot: Vector3) -> void:
	player.position = spot
	player.velocity = Vector3.ZERO


## Nothing is said and the booth is not asked: only what a case switches on.
func _quiet() -> void:
	_tuning.fart_line_chance = 0.0
	_tuning.fart_whiff_chance = 0.0
	_tuning.fart_booth_chance = 0.0


## `player` lets one go and `seconds` pass: what was asked to be said is in
## the audio's `line_asks` afterwards.
func _asks_after(player: Player, kind: StringName, size: float, seconds: float = 4.0) -> void:
	_farts.hush()
	_game.audio.line_asks.clear()
	_farts.let_rip(player, kind, size)
	_wait(seconds, false)
	_fx.settle()


func _asked(moment: StringName) -> int:
	return _game.audio.line_asks.get(moment, 0)


## `seconds` go by for the farts (and for the clouds, unless `clouds` is off).
func _wait(seconds: float, clouds: bool = true) -> void:
	for i: int in int(seconds / DT):
		_farts._physics_process(DT)
		if clouds and i % 4 == 0:
			_fx._process(DT * 4.0)


func _expect(ok: bool, what: String) -> void:
	if not ok and not _failures.has(what):
		_failures.append(what)


func _finish() -> void:
	physics_frame.disconnect(_tick)
	if _failures.is_empty():
		print("fart_check PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("fart_check FAILED")
		quit(1)
