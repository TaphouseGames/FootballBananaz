extends SceneTree
## Checks the picture of an online match: a server and a second person (with
## random buttons) are started as programs of their own, and this one joins as
## the first person, also with random buttons, and watches what it is shown.
##  - the match starts here and states keep coming, one a tick near enough,
##  - the game here goes through the states of a match (line-up, live, dead),
##  - players and the ball move, and a person's own player is marked as theirs,
##  - things that happen once (falls, resets) are done here too, and sounds,
##    banners, shakes of the gamepad and the markers on the field among them,
##  - the person's own play-select cards come up while plays are picked, and
##    their own play is drawn on the field at the line,
##  - the clock runs.
##
## In real time, so no --fixed-fps. About a minute.
## Run:  godot --headless --path . --script res://tests/net_view_check.gd [-- seconds=40]
## With a window (no --headless) and out=<dir> it saves a picture every few seconds.
## lag=<ms> makes this end's line that much slower each way; nopredict draws the
## person's own player where the server has him. The numbers it prints for the
## person's own player tell what running him ahead of the server does.
## full plays a whole match of 40 seconds on the clock to the final whistle
## (some minutes), halftime report and all.
## touchdown has the server put a carrier over the goal line a few seconds in:
## the picture must go on through the celebration (the mascot joins the players).

const PORT: int = 24741

var _seconds: float = 40.0
var _out: String = ""
var _lag: int = 0
var _predict: bool = true
var _jitter: int = 0
var _loss: float = 0.0
var _touchdown: bool = false
## weather=rain|hail|snow: the server plays in an hour of the hardest of it,
## and it must be that here too.
var _weather: String = ""
## A whole (short) match, to the final whistle.
var _full: bool = false
## Frames with a mascot among the players, and states shown when it first was.
var _mascot_frames: int = 0
var _shown_at_mascot: int = -1
var _shots: int = 0
var _server_pid: int = -1
var _bot_pid: int = -1
var _play: NetPlay
var _started_at: int = -1
var _begun_at: int = 0
var _states_seen: Dictionary[StringName, bool] = {}
var _first_places: PackedVector3Array = PackedVector3Array()
var _moved: int = 0
var _ball_moved: float = 0.0
var _first_ball: Vector3 = Vector3.INF
var _first_clock: float = -1.0
var _own_seen: bool = false
## Ticks in play select with the cards up, and without; ticks with a drawing
## on the field; a picture was saved of the cards.
var _cards_up: int = 0
var _cards_down: int = 0
var _art_up: int = 0
var _cards_shot: bool = false
var _done: bool = false
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("seconds="):
			_seconds = float(arg.trim_prefix("seconds="))
		elif arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("lag="):
			_lag = int(arg.trim_prefix("lag="))
		elif arg.begins_with("jitter="):
			_jitter = int(arg.trim_prefix("jitter="))
		elif arg.begins_with("loss="):
			_loss = float(arg.trim_prefix("loss=")) / 100.0
		elif arg == "nopredict":
			_predict = false
		elif arg == "touchdown":
			_touchdown = true
		elif arg.begins_with("weather="):
			_weather = arg.trim_prefix("weather=")
		elif arg == "full":
			_full = true
			_seconds = 900.0
	var godot: String = OS.get_executable_path()
	var server_args: PackedStringArray = ["--headless", "--path", ".", "res://scenes/server.tscn"]
	var bot_args: PackedStringArray = ["--headless", "--path", ".", "res://scenes/online.tscn"]
	if _out != "":
		# What the other two programs print, beside the pictures.
		server_args.append_array(["--log-file", "%s/server.log" % _out])
		bot_args.append_array(["--log-file", "%s/bot.log" % _out])
	server_args.append_array(["--", "port=%d" % PORT])
	if _touchdown:
		server_args.append("touchdown=400")
	if _weather != "":
		server_args.append("weather=" + _weather)
	if _full:
		server_args.append("length=40")
	bot_args.append_array(["--", "join=127.0.0.1", "port=%d" % PORT, "bot"])
	_server_pid = OS.create_process(godot, server_args)
	_bot_pid = OS.create_process(godot, bot_args)
	_begun_at = Time.get_ticks_msec()
	_play = NetPlay.new()
	_play.port = PORT
	_play.bot = true
	_play.lag_ms = _lag
	_play.jitter_ms = _jitter
	_play.loss = _loss
	_play.predict = _predict
	_play.leave_when_over = false
	root.add_child(_play)


func _process(_delta: float) -> bool:
	if _done:
		return true
	var now: int = Time.get_ticks_msec()
	if _play.game == null:
		if not _play.result.is_empty():
			_fail("no match: %s" % _play.result)
		elif now - _begun_at > 60000:
			_fail("no match after a minute")
		return _done
	if _started_at < 0:
		_started_at = now
	if not _play.result.is_empty():
		if _full:
			_judge((now - _started_at) / 1000.0)
		else:
			_fail("the match ended early: %s" % _play.result)
		return true
	_watch()
	if _out != "" and now - _started_at > 4000 + _shots * 4000:
		_shots += 1
		root.get_texture().get_image().save_png("%s/net_view_%02d_%s.png" % [_out, _shots, _play.game.play_controller.state_machine.current_name()])
	if now - _started_at > _seconds * 1000.0:
		_judge((now - _started_at) / 1000.0)
	return _done


func _watch() -> void:
	var game: Game = _play.game
	var view: NetView = _play.view
	if view == null or view.shown == 0:
		return
	var pc: PlayController = game.play_controller
	_states_seen[pc.state_machine.current_name()] = true
	if pc.mascot_team() != null:
		_mascot_frames += 1
		if _shown_at_mascot < 0:
			_shown_at_mascot = view.shown
	if _first_places.is_empty():
		for player: Player in pc.players:
			_first_places.append(player.position)
		_first_ball = game.ball.position
		_first_clock = game.clock
	_moved = 0
	for i: int in mini(pc.players.size(), _first_places.size()):
		if pc.players[i].position.distance_to(_first_places[i]) > 3.0:
			_moved += 1
	_ball_moved = maxf(_ball_moved, game.ball.position.distance_to(_first_ball))
	if pc.state_machine.current_name() == &"PlaySelect":
		if game.hud.play_select.visible and not game.hud._play_panels[0].cards.is_empty():
			_cards_up += 1
			if _out != "" and not _cards_shot and _cards_up > 20:
				_cards_shot = true
				root.get_texture().get_image().save_png("%s/net_view_cards.png" % _out)
		else:
			_cards_down += 1
	if game.play_art.triangles > 0:
		_art_up += 1
	var mine: Player = game.human.controlled
	if mine != null and mine.control_ring.visible and mine.team == game.human.team:
		_own_seen = true


func _judge(seconds: float) -> void:
	var game: Game = _play.game
	var view: NetView = _play.view
	var names: Array = _states_seen.keys()
	# The hour and the weather are the server's: this end's only follow.
	var weather: Conditions = game.conditions
	print("conditions here: %.2f o'clock, %s at %.2f, wet %.2f, puddles %.2f, snow %.2f, ball %.2f, seed %d" % [weather.time, Conditions.KIND_NAMES[weather.kind], weather.strength, weather.wetness, weather.puddles, weather.snow, weather.ball_wet, weather.seed])
	if not (weather.frozen and weather.held):
		_fail("this end's hour and weather are its own, not the server's")
	if _weather != "" and (Conditions.KIND_NAMES[weather.kind] != _weather or weather.amount(weather.kind) < 0.9 or weather.wetness + weather.snow + weather.hail_cover < 0.5):
		_fail("the server plays in %s, this end shows %s" % [_weather, Conditions.KIND_NAMES[weather.kind]])
	print("this end: %.0f frames a second, states received %d, refused %d" % [Engine.get_frames_per_second(), view.received, view.refused])
	var traffic: PackedInt64Array = _play.client.traffic()
	print("the line: %.1f kB a second in, %.1f out (%.2f and %.2f Mbit/s)" % [traffic[1] / seconds / 1000.0, traffic[0] / seconds / 1000.0, traffic[1] * 8.0 / seconds / 1e6, traffic[0] * 8.0 / seconds / 1e6])
	print("states shown %d in %.0f s (%.0f a second), held %d, stepped over %d; things done once %d" % [view.shown, seconds, view.shown / seconds, view.held, view.skipped, view.replayed])
	print("states of the match seen: %s; players moved %d of %d; ball moved %.1f yd; clock %.1f -> %.1f" % [names, _moved, game.play_controller.players.size(), _ball_moved, _first_clock, game.clock])
	# Saving a picture holds this program up for a moment each time.
	if view.shown < seconds * (20.0 if _out != "" else 45.0):
		_failures.append("only %d states were shown in %.0f seconds" % [view.shown, seconds])
	if not _states_seen.has(&"Live") or not _states_seen.has(&"PreSnap"):
		_failures.append("the match here never got to the line and a live ball: %s" % [names])
	if _moved < 8:
		_failures.append("only %d players moved" % _moved)
	if _ball_moved < 5.0:
		_failures.append("the ball moved %.1f yd" % _ball_moved)
	if _full:
		print("whole match: over after %.0f s with %s; halftime seen %s, game over seen %s" % [seconds, _play.result, _states_seen.has(&"Halftime"), _states_seen.has(&"GameOver")])
		if _play.result.get("reason") != "final":
			_failures.append("the match did not get to its end: %s" % _play.result)
		if not _states_seen.has(&"Halftime"):
			_failures.append("halftime was never shown here")
	if _touchdown:
		print("touchdown: Scored seen %s, score %d - %d, a mascot among the players on %d frames, %d states shown since it came on" % [_states_seen.has(&"Scored"), game.home.score, game.away.score, _mascot_frames, view.shown - _shown_at_mascot if _shown_at_mascot >= 0 else 0])
		if not _states_seen.has(&"Scored") or game.home.score + game.away.score <= 0:
			_failures.append("no touchdown was shown here")
		if _mascot_frames <= 0:
			_failures.append("the mascot never joined the players here")
		elif view.shown - _shown_at_mascot < 200:
			_failures.append("only %d states were shown after the mascot came on" % (view.shown - _shown_at_mascot))
	if view.refused > 0:
		_failures.append("%d states were not what a state should be" % view.refused)
	var by_part: PackedStringArray = PackedStringArray()
	for part: int in NetEvents.Part.values():
		by_part.append("%s %d" % [NetEvents.Part.keys()[part], view.replayed_on.get(part, 0)])
	print("done once, by part: %s; two states a tick %d times" % [", ".join(by_part), view.caught_up])
	# Nothing is decided at this end: every cloud here is one the server sent.
	print("farts shown here: %d (decided here: %d)" % [game.field.fx.fired.get(&"fart", 0), game.farts.total])
	if game.farts.total > 0:
		_fail("%d farts were decided at this end" % game.farts.total)
	for part: int in [NetEvents.Part.PLAYER, NetEvents.Part.AUDIO, NetEvents.Part.HUD, NetEvents.Part.RUMBLE, NetEvents.Part.FIELD]:
		if view.replayed_on.get(part, 0) <= 0:
			_failures.append("nothing was done here on %s" % NetEvents.Part.keys()[part])
	print("play select: cards up on %d frames, not up on %d; a drawing on the field on %d" % [_cards_up, _cards_down, _art_up])
	# Saving a picture holds this program up, and the cards come late after that.
	if _out == "" and (_cards_up < 30 or _cards_up < _cards_down):
		_failures.append("the cards were up on %d frames of play select and not on %d" % [_cards_up, _cards_down])
	if _art_up <= 0:
		_failures.append("no play was ever drawn on the field")
	if view.predicted > 0:
		print("own player: run ahead of the server on %d ticks, %.2f yd ahead on average; moved %.3f yd by the server's word on average, %.2f at the most" % [view.predicted, view.lead_sum / view.predicted, view.correction_sum / view.predicted, view.correction_max])
		print("own player: %d moves started at the press, %d landings; %d things from the server not done twice" % [view.moves_started, view.landings, view.swallowed])
		print("own player: %d passes let go at the press, %d touchdowns called here (%d of them not the server's); play-select: %d shown at the press; everybody ran on with no new state on %d ticks" % [view.throws_started, view.scores_called, view.scores_wrong, view.cards.shown_ahead, view.coasted])
		print("own player: the server %.1f ticks behind the buttons on average, a different number from the tick before on %d ticks" % [float(view.behind_sum) / view.predicted, view.behind_changes])
	if _predict and view.predicted < 100:
		_failures.append("the person's own player was run ahead of the server on %d ticks only" % view.predicted)
	if not _own_seen:
		_failures.append("the person's own player was never marked as theirs")
	if game.clock >= _first_clock:
		_failures.append("the clock did not run")
	_end()


func _fail(text: String) -> void:
	_failures.append(text)
	_end()


func _end() -> void:
	_done = true
	for pid: int in [_bot_pid, _server_pid]:
		if pid > 0:
			OS.kill(pid)
	if _failures.is_empty():
		print("NET VIEW CHECK PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			printerr("NET VIEW CHECK FAILED: %s" % failure)
		quit(1)
