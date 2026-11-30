extends SceneTree
## Headless check of the players' own lines (resources/player_lines.json,
## assets/audio/players, AudioDirector.player_say) and their taunts.
##  - The table: every character has an entry, a voice and taunts that exist,
##    and a quarterback has every one of the quarterback's kinds of line.
##  - The recordings: a file is a line of the table, and a player who has any
##    recordings has all of theirs. Says how many players are recorded.
##  - A CPU-vs-CPU game: players say lines, somebody taunts, and no line is
##    asked for that has no file.
## (Headless runs on the dummy audio driver: this checks the wiring, not the mix.)
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/player_lines_check.gd
## Optional user args after "--":
##   table     only the table and the recordings, no game (seconds)

const SPEED: float = 8.0
const STUCK_FRAMES: int = 600
const QB_KINDS: Array[String] = ["cadence", "hut", "call", "silly", "motion"]
const LANGUAGE: String = "en"

var _game: Game
var _state: StringName = &""
var _state_frames: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _recorded: int = 0


func _initialize() -> void:
	_check_table()
	if OS.get_cmdline_user_args().has("table"):
		_verdict()
		return
	Game.base_time_scale = SPEED
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = roundi(60.0 * SPEED)
	Engine.max_physics_steps_per_frame = roundi(SPEED)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	# Every chance there is, so one game is enough to hear each kind of moment.
	_game.tuning.player_line_chance = 2.0
	_game.tuning.taunt_chance = 1.0
	_game.tuning.chatter_chance = 0.5
	root.add_child(_game)


func _process(_delta: float) -> bool:
	if _game == null:
		return true
	var now: StringName = _game.play_controller.state_machine.current_name()
	if now != _state:
		_state = now
		_state_frames = 0
	_state_frames += 1
	if _state_frames > STUCK_FRAMES:
		_failures.append("stuck in state '%s'" % _state)
		return _report()
	if _state == &"GameOver":
		return _report()
	return false


func _moment(line: String) -> String:
	return line.substr(0, line.rfind("_"))


func _check_table() -> void:
	var players: Dictionary = PlayerLines.players()
	if players.is_empty():
		_failures.append("the table is empty or could not be read")
		return
	for id: String in PlayerParts.PEOPLE:
		if not players.has(id):
			_failures.append("%s has no entry in the table" % id)
	var voices: Dictionary[String, String] = {}
	for id: String in players:
		var entry: Dictionary = players[id]
		if not PlayerParts.PEOPLE.has(id):
			_failures.append("%s is in the table but is no character" % id)
		var voice: String = (entry.get("voice", {}) as Dictionary).get("id", "")
		if voice == "":
			_failures.append("%s has no voice" % id)
		elif voices.has(voice):
			_failures.append("%s and %s have the same voice" % [id, voices[voice]])
		voices[voice] = id
		var taunts: Array = entry.get("taunts", [])
		if taunts.is_empty():
			_failures.append("%s has no taunt" % id)
		for taunt: Variant in taunts:
			if not PlayerAnimator.TAUNTS.has(StringName(str(taunt))):
				_failures.append("%s: '%s' is no taunt" % [id, taunt])
		var lines: Dictionary = entry.get("lines", {})
		var kinds: Dictionary[String, bool] = {}
		for line: String in lines:
			kinds[_moment(line)] = true
			if not line.substr(line.rfind("_") + 1).is_valid_int():
				_failures.append("%s: line '%s' does not end in a number" % [id, line])
			if str((lines[line] as Dictionary).get(LANGUAGE, "")) == "":
				_failures.append("%s: line '%s' has no words" % [id, line])
		if not kinds.has("taunt"):
			_failures.append("%s has no line to taunt with" % id)
		if not kinds.has("oof"):
			_failures.append("%s has no oof for being knocked down in the middle of a line" % id)
		if kinds.has("cadence"):
			for kind: String in QB_KINDS:
				if not kinds.has(kind):
					_failures.append("quarterback %s has no '%s' line" % [id, kind])
		# The recordings of this player: all of them, or none yet.
		var folder: String = AudioDirector.PLAYERS_DIR.path_join(LANGUAGE).path_join(id)
		var found: Dictionary[String, bool] = {}
		if DirAccess.dir_exists_absolute(folder):
			for file: String in DirAccess.get_files_at(folder):
				var path: String = file.trim_suffix(".import")
				if path.get_extension() in ["ogg", "wav", "mp3"]:
					found[path.get_basename()] = true
		for line: String in found:
			if not lines.has(line):
				_failures.append("%s: recording '%s' is no line of the table" % [id, line])
		if not found.is_empty():
			_recorded += 1
			for line: String in lines:
				if not found.has(line):
					_failures.append("%s: line '%s' is not recorded" % [id, line])
	print("Players in the table: %d.  Recorded in '%s': %d." % [players.size(), LANGUAGE, _recorded])


func _report() -> bool:
	var audio: AudioDirector = _game.audio
	var said: int = 0
	for moment: StringName in audio.line_counts:
		said += audio.line_counts[moment]
	print("Lines said, by moment: %s" % str(audio.line_counts))
	print("Asked for (before chance and whoever was talking): %s" % str(audio.line_asks))
	print("Lines cut off by a knock-down: %d" % audio.interrupted)
	print("Taunts: %d.  Quarterback: cadence %d, hut %d" % [
		_game.get_stat(&"taunts"), audio.play_counts.get(AudioDirector.QB_CADENCE, 0), audio.play_counts.get(AudioDirector.QB_HUT, 0)])
	if _recorded > 0:
		if said == 0:
			_failures.append("nobody said a line all game")
		if _game.get_stat(&"taunts") == 0:
			_failures.append("nobody taunted all game")
	for sound: StringName in audio.missing:
		_failures.append("asked for '%s', which has no file" % sound)
	_game.free()
	_game = null
	_verdict()
	return true


func _verdict() -> void:
	if _failures.is_empty():
		print("PLAYER LINES CHECK PASSED")
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("PLAYER LINES CHECK FAILED")
	quit(0 if _failures.is_empty() else 1)
