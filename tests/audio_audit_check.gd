extends SceneTree
## Checks the audio audit (tools/audio_audit.tscn): every player and every line
## is listed with words and a recording, a line approved, a line asked for
## again with a note and a voice asked to be changed are written and read back,
## a mark made on another take counts as a new take, and the report names what
## is open. Marks go to a file under user://, never to resources/.
##
## Run:  godot --headless --path . --script res://tests/audio_audit_check.gd

const REVIEW_PATH: String = "user://audio_audit_check.json"

var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	if FileAccess.file_exists(REVIEW_PATH):
		DirAccess.remove_absolute(REVIEW_PATH)
	_run()


func _open() -> AudioAudit:
	var scene: PackedScene = load("res://tools/audio_audit.tscn")
	var audit: AudioAudit = scene.instantiate() as AudioAudit
	audit.review_path = REVIEW_PATH
	root.add_child(audit)
	return audit


func _run() -> void:
	var audit: AudioAudit = _open()
	await process_frame
	await process_frame

	# Everybody and everything they say.
	var players: int = 0
	var lines: int = 0
	var names: int = 0
	for team: Dictionary in audit.teams:
		var roster: Array[Dictionary] = team["players"]
		for player: Dictionary in roster:
			players += 1
			var id: String = player["id"]
			for line: String in audit.lines_of(id):
				if line == AudioAudit.NAME_LINE:
					names += 1
				else:
					lines += 1
				_expect(audit.words_of(id, line) != "", "%s %s has no words" % [id, line])
				_expect(audit.take_of(id, line) != "", "%s %s has no recording" % [id, line])
				_expect(ResourceLoader.exists(audit.path_of(id, line)), "%s %s is not imported" % [id, line])
				_expect(audit.state_of(id, line) == AudioAudit.TODO, "%s %s is marked before anyone marked it" % [id, line])
	var table: Dictionary = PlayerLines.players()
	var table_lines: int = 0
	for id: String in table:
		table_lines += (table[id]["lines"] as Dictionary).size()
	_expect(audit.teams.size() == 6, "%d teams, not 6" % audit.teams.size())
	_expect(players == table.size(), "%d players listed, %d in the table" % [players, table.size()])
	_expect(lines == table_lines, "%d lines listed, %d in the table" % [lines, table_lines])
	_expect(names == players, "%d announced names for %d players" % [names, players])
	print("listed: %d teams, %d players, %d lines, %d names" % [audit.teams.size(), players, lines, names])

	# The screen follows the player.
	audit.select(1, 2)
	await process_frame
	var id: String = audit.teams[1]["players"][2]["id"]
	var its_lines: PackedStringArray = audit.lines_of(id)
	_expect(audit._rows.size() == its_lines.size(), "%d rows for %d lines" % [audit._rows.size(), its_lines.size()])
	_expect(audit._name_label.text.contains(audit.teams[1]["players"][2]["name"]), "the name shown is '%s'" % audit._name_label.text)
	_expect(audit._model.look == audit.teams[1]["players"][2]["look"], "the model is not the player's")

	# Marks, through the controls.
	var fine: String = its_lines[0]
	var again: String = its_lines[1]
	audit._rows[0].ok.button_pressed = true
	audit._rows[1].note.text = "too long, just the grunt"
	audit._rows[1].note.text_changed.emit("too long, just the grunt")
	audit._voice_note.text = "older and gruffer"
	audit._voice_note.text_changed.emit("older and gruffer")
	_expect(audit.state_of(id, fine) == AudioAudit.APPROVED, "the OK button did not approve the line")
	_expect(audit.state_of(id, again) == AudioAudit.REDO, "a note did not ask for the line again")
	_expect(audit.voice_state(id) == "asked", "a note on the voice did not ask for a new one")
	_expect(audit._voice_box.button_pressed, "the voice box is not ticked")
	var found: Dictionary[String, int] = audit.counts(id)
	_expect(found[AudioAudit.APPROVED] == 1 and found[AudioAudit.REDO] == 1, "the tallies are %s" % str(found))
	_expect(audit._player_list.get_item_text(2).contains("1/%d" % its_lines.size()) and audit._player_list.get_item_text(2).contains("VOICE"),
		"the list shows '%s'" % audit._player_list.get_item_text(2))

	# The A key approves and goes on.
	audit._pick(2)
	audit._approve_and_go()
	_expect(audit.state_of(id, its_lines[2]) == AudioAudit.APPROVED, "A did not approve the line picked")
	_expect(audit._line == 3, "A went on to line %d, not 3" % audit._line)
	audit._stop()

	var report: String = audit.report()
	_expect(report.contains("%s %s" % [id, again]) and report.contains("too long, just the grunt"), "the report does not name the line asked for again")
	_expect(report.contains("older and gruffer"), "the report does not name the voice to change")
	_expect(not report.contains("%s %s " % [id, fine]), "the report names a line that is approved")
	print(report)

	# Written, and read back by a tool opened anew.
	_expect(audit.save(), "the marks could not be written")
	_expect(not FileAccess.file_exists("res://resources/audio_audit_check.json"), "wrote into resources/")
	audit.free()
	audit = _open()
	await process_frame
	_expect(audit.state_of(id, fine) == AudioAudit.APPROVED, "the approval was not read back")
	_expect(audit.state_of(id, again) == AudioAudit.REDO and audit.note_of(id, again) == "too long, just the grunt", "the note was not read back")
	_expect(audit.voice_state(id) == "asked" and audit.voice_note(id) == "older and gruffer", "the voice asked for was not read back")

	# A mark made on another take, and a voice replaced since it was asked about.
	audit.review[id]["lines"][fine]["take"] = "0123456789ab"
	audit.review[id]["voice_change"]["voice_id"] = "some other voice"
	_expect(audit.state_of(id, fine) == AudioAudit.NEW_TAKE, "a line re-recorded since it was approved still counts as approved")
	_expect(audit.voice_state(id) == "done", "a voice replaced since still counts as asked for")
	_expect(not audit.report().contains("older and gruffer"), "the report still asks for a voice that was replaced")

	# Taking marks back leaves nothing in the file.
	audit.clear(id, fine)
	audit.clear(id, again)
	audit.clear(id, its_lines[2])
	audit.request_voice(id, false)
	audit.save()
	var written: Variant = JSON.parse_string(FileAccess.get_file_as_string(REVIEW_PATH))
	_expect(written is Dictionary and (written["players"] as Dictionary).is_empty(), "marks taken back are still in the file")
	audit.free()
	DirAccess.remove_absolute(REVIEW_PATH)

	if _failures.is_empty():
		print("audio_audit_check PASSED")
	else:
		for failure: String in _failures:
			printerr("FAIL: " + failure)
		print("audio_audit_check FAILED (%d)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
