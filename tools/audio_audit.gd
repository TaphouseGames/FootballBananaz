class_name AudioAudit
extends Node3D
## Developer tool, not part of the game: listen to every line the players say,
## each beside the model of who says it, and mark what you hear. A line is
## approved, or asked for again with a note on what is wrong with it; a player
## can be asked a whole new voice. What is marked is kept in
## resources/audio_audit.json, which is what a re-recording works from (see
## docs/player_lines.md, "The audit").
##
## Run by itself (F6), or tools\audio_audit.bat [player=<id>] [report].
## User args after "--":
##   player=<id>   opens on that player
##   report        prints what is asked for again and quits
##   shot=<png>    saves a picture of the tool and quits
##
## A mark remembers which recording it was made on (the start of the file's
## MD5). Once the file is another take, the line is to be heard again by
## itself: nothing has to be reset by hand after a re-recording.

const LEAGUE_PATH: String = "res://resources/league.tres"
const PA_PATH: String = "res://resources/pa_lines.json"
const PA_DIR: String = "res://assets/audio/pa/en"
## The line that is the player's name as the stadium's announcer says it.
const NAME_LINE: String = "pa_name"

## What a line is: not marked, fine, to be recorded again, or marked on a take
## that has been replaced since.
const TODO: String = "todo"
const APPROVED: String = "approved"
const REDO: String = "redo"
const NEW_TAKE: String = "new"

## The moments in the order they are listed: the quarterback's first, then
## what anyone says, the grunts last.
const MOMENTS: PackedStringArray = [
	"cadence", "hut", "call", "silly", "motion", "chatter", "taunt", "tackle", "big",
	"takeaway", "got_it", "beat", "throw", "score", "cheer", "ouch", "oof",
]
const FILTERS: PackedStringArray = ["All lines", "Still to hear", "Asked for again"]

const LEFT_WIDTH: float = 270.0
const RIGHT_WIDTH: float = 480.0
const BACK_COLOR: Color = Color(0.16, 0.18, 0.22)
const ROW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.04)
const PICKED_COLOR: Color = Color(0.25, 0.34, 0.5)
const STATE_COLORS: Dictionary[String, Color] = {
	TODO: Color(0.45, 0.47, 0.5),
	APPROVED: Color(0.35, 0.8, 0.4),
	REDO: Color(1.0, 0.6, 0.2),
	NEW_TAKE: Color(0.4, 0.7, 1.0),
}
const STATE_NAMES: Dictionary[String, String] = {TODO: "", APPROVED: "OK", REDO: "REDO", NEW_TAKE: "NEW TAKE"}
const ORBIT_PER_PIXEL: float = 0.008
## How long after the last mark the file is written, and the pause between two
## lines when all are played.
const SAVE_DELAY: float = 0.6
const PLAY_ALL_GAP: float = 0.35
const KEYS: String = """Up / Down   line
Space       play / stop
A           approve, on to the next
R           ask for it again (note)
Enter       leave the note
P           play all from here
V           ask for a new voice
, .         player before / after
Tab         body / face
F           field sound on / off
Ctrl+S      save
F1          these keys
drag        turn     wheel  zoom"""


## One line of the player who is shown, as it stands in the list.
class Row:
	var line: String
	var panel: PanelContainer
	var box: StyleBoxFlat
	var play: Button
	var words: Label
	var state: Label
	var ok: Button
	var redo: Button
	var note: LineEdit


## Where the marks are kept. The check sets a file under user:// before the
## tool is in the tree.
var review_path: String = "res://resources/audio_audit.json"
## [{name, color, players: [{id, name, number, position, look}]}], in the
## league's order.
var teams: Array[Dictionary] = []
## The marks, by player id: {"voice_change": {note, voice_id, at},
## "lines": {<line id>: {status, take, note}}}.
var review: Dictionary = {}

var _pa_lines: Dictionary = {}
var _takes: Dictionary[String, String] = {}
var _team: int = 0
var _player: int = 0
var _rows: Array[Row] = []
var _line: int = -1
var _playing: int = -1
var _play_all: bool = false
var _filter: int = 0
var _dirty: bool = false
var _face: bool = false
var _shot: String = ""

var _camera: Camera3D
var _yaw: float = 0.35
var _pitch: float = 0.08
var _distance: float = 4.0
var _aim: Vector3 = Vector3(0.0, 0.9, 0.0)
var _model: PlayerModel
var _voice: AudioStreamPlayer
var _save_timer: Timer
var _gap_timer: Timer

var _team_pick: OptionButton
var _player_list: ItemList
var _totals: Label
var _status: Label
var _keys: Label
var _name_label: Label
var _voice_label: Label
var _voice_box: CheckBox
var _voice_note: LineEdit
var _voice_done: Button
var _scroll: ScrollContainer
var _line_column: VBoxContainer
var _field_box: CheckBox


func _ready() -> void:
	_collect()
	_load_review()
	for arg: String in OS.get_cmdline_user_args():
		if arg == "report":
			print(report())
			get_tree().quit()
			return
		if arg.begins_with("player="):
			_find_player(arg.trim_prefix("player="))
		elif arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	get_tree().auto_accept_quit = false
	AudioDirector.make_buses(Tuning.new())

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	add_child(sun)
	var sky: Environment = Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = BACK_COLOR
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color.WHITE
	sky.ambient_light_energy = 0.6
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	_camera = Camera3D.new()
	_camera.fov = 35.0
	_camera.near = 0.01
	add_child(_camera)
	_camera.make_current()
	# The sun comes from where the camera is, so the face is never in the dark.
	sun.reparent(_camera)
	sun.rotation_degrees = Vector3(-15.0, 20.0, 0.0)

	_model = ModelStage.model()
	add_child(_model)
	_voice = AudioStreamPlayer.new()
	_voice.finished.connect(_on_finished)
	add_child(_voice)
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY
	_save_timer.timeout.connect(save)
	add_child(_save_timer)
	_gap_timer = Timer.new()
	_gap_timer.one_shot = true
	_gap_timer.wait_time = PLAY_ALL_GAP
	_gap_timer.timeout.connect(_play_next)
	add_child(_gap_timer)

	_build_panels()
	if teams.is_empty():
		_status.text = "No players with lines found."
		return
	_fill_teams()
	_show_player()
	if _shot != "":
		_save_shot()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
		get_tree().quit()


# --- The players and their lines ---------------------------------------------

## The league's teams and those of their players who have lines.
func _collect() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PA_PATH))
	if parsed is Dictionary and (parsed as Dictionary).get("lines") is Dictionary:
		_pa_lines = parsed["lines"]
	var league: League = load(LEAGUE_PATH) as League
	if league == null:
		return
	var table: Dictionary = PlayerLines.players()
	for team: TeamData in league.teams:
		if team == null or team.roster == null:
			continue
		var players: Array[Dictionary] = []
		for ratings: PlayerRatings in team.roster.players:
			if ratings.look == null or not table.has(ratings.look.person):
				continue
			players.append({
				"id": ratings.look.person, "name": ratings.display_name, "number": ratings.number,
				"position": ratings.position, "look": ratings.look,
			})
		if not players.is_empty():
			teams.append({"name": team.team_name, "color": team.team_color, "players": players})


func _find_player(id: String) -> void:
	for t: int in teams.size():
		var players: Array[Dictionary] = teams[t]["players"]
		for p: int in players.size():
			if players[p]["id"] == id:
				_team = t
				_player = p
				return
	push_warning("audio audit: no player '%s'" % id)


## The ids of every line of player `id`, by moment in the order of MOMENTS,
## with the announcer's saying of the name last.
func lines_of(id: String) -> PackedStringArray:
	var entry: Dictionary = PlayerLines.players().get(id, {})
	var ids: Array = (entry.get("lines", {}) as Dictionary).keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _line_rank(a) < _line_rank(b))
	var lines: PackedStringArray = PackedStringArray(ids)
	if _pa_lines.has("name_%s_1" % id):
		lines.append(NAME_LINE)
	return lines


static func moment_of(line: String) -> String:
	return line.left(line.rfind("_")) if line.contains("_") else line


func _line_rank(line: String) -> int:
	var moment: int = MOMENTS.find(moment_of(line))
	return (moment if moment >= 0 else MOMENTS.size()) * 1000 + int(line.get_slice("_", line.get_slice_count("_") - 1))


## The recording of a line.
func path_of(id: String, line: String) -> String:
	if line == NAME_LINE:
		return PA_DIR.path_join("name_%s_1.ogg" % id)
	return AudioDirector.PLAYERS_DIR.path_join(AudioDirector.LINE_LANGUAGE).path_join(id).path_join(line + ".ogg")


## The words of a line.
func words_of(id: String, line: String) -> String:
	if line == NAME_LINE:
		return (_pa_lines.get("name_%s_1" % id, {}) as Dictionary).get("en", "")
	return PlayerLines.text(id, line)


## Which take the recording of a line is: the start of the file's MD5, "" when
## there is no recording.
func take_of(id: String, line: String) -> String:
	var path: String = path_of(id, line)
	if not _takes.has(path):
		_takes[path] = FileAccess.get_md5(path).left(12) if FileAccess.file_exists(path) else ""
	return _takes[path]


# --- The marks -----------------------------------------------------------------

func _load_review() -> void:
	review = {}
	if not FileAccess.file_exists(review_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(review_path))
	if parsed is Dictionary and (parsed as Dictionary).get("players") is Dictionary:
		review = parsed["players"]
	else:
		push_warning("audio audit: %s could not be read" % review_path)


func _mark(id: String, line: String) -> Dictionary:
	var lines: Dictionary = (review.get(id, {}) as Dictionary).get("lines", {})
	return lines.get(line, {})


func _set_mark(id: String, line: String, mark: Dictionary) -> void:
	if not review.has(id):
		review[id] = {}
	var entry: Dictionary = review[id]
	if not entry.has("lines"):
		entry["lines"] = {}
	var lines: Dictionary = entry["lines"]
	if mark.is_empty():
		lines.erase(line)
	else:
		lines[line] = mark
	_touch()


func _touch() -> void:
	_dirty = true
	if _save_timer != null and _save_timer.is_inside_tree():
		_save_timer.start()


## TODO, APPROVED, REDO, or NEW_TAKE for a line marked on a recording that has
## been replaced since.
func state_of(id: String, line: String) -> String:
	var mark: Dictionary = _mark(id, line)
	var status: String = mark.get("status", "")
	if status != APPROVED and status != REDO:
		return TODO
	return status if mark.get("take", "") == take_of(id, line) else NEW_TAKE


## The note on a line, "" if it has none.
func note_of(id: String, line: String) -> String:
	return _mark(id, line).get("note", "")


## The line is fine as it is. Its note, if it had one, is done with.
func approve(id: String, line: String) -> void:
	_set_mark(id, line, {"status": APPROVED, "take": take_of(id, line)})


## The line is to be recorded again; `note` says what is wrong with it.
func flag(id: String, line: String, note: String = "") -> void:
	var mark: Dictionary = {"status": REDO, "take": take_of(id, line)}
	if note.strip_edges() != "":
		mark["note"] = note
	_set_mark(id, line, mark)


## The line is as if never marked.
func clear(id: String, line: String) -> void:
	_set_mark(id, line, {})


func voice_of(id: String) -> Dictionary:
	return (PlayerLines.players().get(id, {}) as Dictionary).get("voice", {})


## Asks for another voice for the player altogether (`on`), `note` saying what
## it should be like, or takes the asking back.
func request_voice(id: String, on: bool, note: String = "") -> void:
	if not review.has(id):
		review[id] = {}
	var entry: Dictionary = review[id]
	if not on:
		entry.erase("voice_change")
	else:
		var change: Dictionary = {"voice_id": voice_of(id).get("id", ""), "at": Time.get_date_string_from_system()}
		if note.strip_edges() != "":
			change["note"] = note
		entry["voice_change"] = change
	_touch()


## "asked" while another voice is asked for, "done" once the table has another
## voice than the one it was asked about, "" otherwise.
func voice_state(id: String) -> String:
	var change: Dictionary = (review.get(id, {}) as Dictionary).get("voice_change", {})
	if change.is_empty():
		return ""
	return "asked" if change.get("voice_id", "") == voice_of(id).get("id", "") else "done"


func voice_note(id: String) -> String:
	return ((review.get(id, {}) as Dictionary).get("voice_change", {}) as Dictionary).get("note", "")


## How many of a player's lines are in each state, and "total".
func counts(id: String) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {TODO: 0, APPROVED: 0, REDO: 0, NEW_TAKE: 0, "total": 0}
	for line: String in lines_of(id):
		found[state_of(id, line)] += 1
		found["total"] += 1
	return found


## Writes the marks, only what is marked. True if the file is as the marks are.
func save() -> bool:
	if _save_timer != null:
		_save_timer.stop()
	if not _dirty:
		return true
	var players: Dictionary = {}
	for id: String in review:
		var entry: Dictionary = review[id]
		var kept: Dictionary = {}
		if not (entry.get("lines", {}) as Dictionary).is_empty():
			kept["lines"] = entry["lines"]
		if entry.has("voice_change"):
			kept["voice_change"] = entry["voice_change"]
		if not kept.is_empty():
			players[id] = kept
	var out: Dictionary = {
		"_about": "What was heard in tools/audio_audit.tscn: per player the lines approved or to be recorded again (with a note) and a voice asked to be changed. 'take' is the start of the MD5 of the recording the mark was made on. Written by the tool; see docs/player_lines.md.",
		"players": players,
	}
	var path: String = ProjectSettings.globalize_path(review_path) if review_path.begins_with("res://") else review_path
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_say("Could not write %s" % review_path)
		return false
	file.store_string(JSON.stringify(out, "\t", true) + "\n")
	file.close()
	_dirty = false
	_say("Saved.")
	return true


## What is open, as text: the voices asked to be changed, then every line to be
## recorded again with its words and its note.
func report() -> String:
	var voices: PackedStringArray = PackedStringArray()
	var redos: PackedStringArray = PackedStringArray()
	var approved: int = 0
	var total: int = 0
	var fresh: int = 0
	for team: Dictionary in teams:
		var players: Array[Dictionary] = team["players"]
		for player: Dictionary in players:
			var id: String = player["id"]
			var asked: bool = voice_state(id) == "asked"
			if asked:
				voices.append("%s (%s): %s" % [id, voice_of(id).get("name", "?"), voice_note(id) if voice_note(id) != "" else "(no note)"])
			for line: String in lines_of(id):
				total += 1
				match state_of(id, line):
					APPROVED:
						approved += 1
					NEW_TAKE:
						fresh += 1
					REDO:
						var note: String = note_of(id, line)
						var file_line: String = "name_%s_1 (announcer)" % id if line == NAME_LINE else line
						redos.append("%s %s \"%s\" - %s%s" % [
							id, file_line, words_of(id, line), note if note != "" else "(no note)",
							"  [whole voice to change]" if asked and line != NAME_LINE else "",
						])
	var text: PackedStringArray = PackedStringArray()
	text.append("Audio audit: %d of %d lines approved, %d to record again, %d new takes not heard yet." % [approved, total, redos.size(), fresh])
	text.append("")
	text.append("Voices to change (%d):" % voices.size())
	for voice: String in voices:
		text.append("  " + voice)
	text.append("")
	text.append("Lines to record again (%d):" % redos.size())
	for redo: String in redos:
		text.append("  " + redo)
	return "\n".join(text)


# --- The panels ----------------------------------------------------------------

func _build_panels() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)

	# Left: who.
	var left: VBoxContainer = _panel(layer, Control.PRESET_LEFT_WIDE, LEFT_WIDTH)
	_team_pick = OptionButton.new()
	_team_pick.focus_mode = Control.FOCUS_NONE
	_team_pick.item_selected.connect(_on_team_picked)
	left.add_child(_team_pick)
	_player_list = ItemList.new()
	_player_list.focus_mode = Control.FOCUS_NONE
	_player_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_player_list.add_theme_font_size_override(&"font_size", 13)
	_player_list.item_selected.connect(_on_player_picked)
	left.add_child(_player_list)
	left.add_child(_heading("Show"))
	var filter: OptionButton = OptionButton.new()
	filter.focus_mode = Control.FOCUS_NONE
	for name_of: String in FILTERS:
		filter.add_item(name_of)
	filter.item_selected.connect(_on_filter_picked)
	left.add_child(filter)
	left.add_child(_heading("View (Tab)"))
	var views: HBoxContainer = HBoxContainer.new()
	left.add_child(views)
	views.add_child(_button("Body", _set_face.bind(false)))
	views.add_child(_button("Face", _set_face.bind(true)))
	left.add_child(_heading("The league"))
	_totals = Label.new()
	_totals.add_theme_font_size_override(&"font_size", 13)
	left.add_child(_totals)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(LEFT_WIDTH - 20.0, 44.0)
	_status.add_theme_font_size_override(&"font_size", 13)
	_status.add_theme_color_override(&"font_color", Color(0.75, 0.77, 0.8))
	left.add_child(_status)

	# Right: what he or she says.
	var right: VBoxContainer = _panel(layer, Control.PRESET_RIGHT_WIDE, RIGHT_WIDTH)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override(&"font_size", 22)
	right.add_child(_name_label)
	_voice_label = Label.new()
	_voice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_voice_label.custom_minimum_size.x = RIGHT_WIDTH - 20.0
	_voice_label.add_theme_font_size_override(&"font_size", 13)
	_voice_label.add_theme_color_override(&"font_color", Color(0.75, 0.77, 0.8))
	right.add_child(_voice_label)
	_voice_box = CheckBox.new()
	_voice_box.text = "Ask for a whole new voice (V)"
	_voice_box.focus_mode = Control.FOCUS_NONE
	_voice_box.toggled.connect(_on_voice_toggled)
	right.add_child(_voice_box)
	_voice_note = LineEdit.new()
	_voice_note.placeholder_text = "What should the new voice be like?"
	_voice_note.text_changed.connect(_on_voice_note_changed)
	_leave_on_enter(_voice_note)
	right.add_child(_voice_note)
	_voice_done = _button("", _on_voice_done_pressed)
	_voice_done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_voice_done.add_theme_color_override(&"font_color", STATE_COLORS[NEW_TAKE])
	right.add_child(_voice_done)
	right.add_child(HSeparator.new())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_scroll)
	_line_column = VBoxContainer.new()
	_line_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line_column.add_theme_constant_override(&"separation", 3)
	var small: Theme = Theme.new()
	small.default_font_size = 14
	_line_column.theme = small
	_scroll.add_child(_line_column)
	var foot: HBoxContainer = HBoxContainer.new()
	right.add_child(foot)
	foot.add_child(_button("Play all (P)", _start_play_all))
	foot.add_child(_button("Approve all not flagged", _approve_all))
	_field_box = CheckBox.new()
	_field_box.text = "Field sound (F)"
	_field_box.tooltip_text = "On: as in a match, through the game's Field bus (the announcer's through the loudspeakers). Off: the file as recorded."
	_field_box.button_pressed = true
	_field_box.focus_mode = Control.FOCUS_NONE
	foot.add_child(_field_box)

	# The keys, in the corner of the view beside the lines.
	_keys = Label.new()
	_keys.text = KEYS
	_keys.add_theme_font_size_override(&"font_size", 10)
	_keys.add_theme_color_override(&"font_color", Color(0.7, 0.72, 0.76))
	_keys.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_keys.add_theme_constant_override(&"outline_size", 3)
	var mono: SystemFont = SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New"])
	_keys.add_theme_font_override(&"font", mono)
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_keys)
	_keys.position = Vector2(LEFT_WIDTH + 12.0, 10.0)


func _panel(layer: CanvasLayer, preset: Control.LayoutPreset, width: float) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = width
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	if preset == Control.PRESET_RIGHT_WIDE:
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		panel.offset_left = -width
		panel.offset_right = 0.0
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	margin.add_child(column)
	return column


func _heading(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 12)
	label.add_theme_color_override(&"font_color", Color(0.75, 0.77, 0.8))
	return label


func _button(text: String, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(pressed)
	return button


## Enter and Escape leave a field, so the keys are the tool's again.
func _leave_on_enter(field: LineEdit) -> void:
	field.text_submitted.connect(func(_text: String) -> void: field.release_focus())
	field.gui_input.connect(func(event: InputEvent) -> void:
		var key: InputEventKey = event as InputEventKey
		if key != null and key.pressed and key.keycode == KEY_ESCAPE:
			field.release_focus())


func _say(text: String) -> void:
	if _status != null:
		_status.text = text


func _fill_teams() -> void:
	_team_pick.clear()
	for team: Dictionary in teams:
		_team_pick.add_item(team["name"])
	_team_pick.select(_team)
	_fill_players()


func _fill_players() -> void:
	_player_list.clear()
	var players: Array[Dictionary] = teams[_team]["players"]
	for player: Dictionary in players:
		_player_list.add_item("")
	_player_list.select(_player)
	_player_list.ensure_current_is_visible()
	_refresh_counts()


## The players' tallies in the list and the league's below it.
func _refresh_counts() -> void:
	var league: Dictionary[String, int] = {TODO: 0, APPROVED: 0, REDO: 0, NEW_TAKE: 0, "total": 0}
	var voices: int = 0
	for t: int in teams.size():
		var players: Array[Dictionary] = teams[t]["players"]
		for p: int in players.size():
			var id: String = players[p]["id"]
			var found: Dictionary[String, int] = counts(id)
			for key: String in found:
				league[key] += found[key]
			var asked: bool = voice_state(id) == "asked"
			if asked:
				voices += 1
			if t != _team:
				continue
			_player_list.set_item_text(p, "%2d %s  %d/%d%s" % [
				players[p]["number"], players[p]["name"], found[APPROVED], found["total"], " VOICE" if asked else "",
			])
			var color: Color = Color(0.9, 0.9, 0.9)
			if asked or found[REDO] > 0:
				color = STATE_COLORS[REDO]
			elif found[APPROVED] == found["total"]:
				color = STATE_COLORS[APPROVED]
			elif found[NEW_TAKE] > 0:
				color = STATE_COLORS[NEW_TAKE]
			_player_list.set_item_custom_fg_color(p, color)
	_totals.text = "%d of %d lines approved\n%d to record again\n%d new takes to hear\n%d voices to change" % [
		league[APPROVED], league["total"], league[REDO], league[NEW_TAKE], voices,
	]


func _on_team_picked(team: int) -> void:
	_team = team
	_player = 0
	_fill_players()
	_show_player()


func _on_player_picked(player: int) -> void:
	_player = player
	_show_player()


func _step_player(by: int) -> void:
	var players: Array[Dictionary] = teams[_team]["players"]
	_player = posmod(_player + by, players.size())
	_player_list.select(_player)
	_player_list.ensure_current_is_visible()
	_show_player()


func _on_filter_picked(filter: int) -> void:
	_filter = filter
	_fill_lines()


## Shows team `team`'s player `player` (their places in `teams`).
func select(team: int, player: int) -> void:
	_team = team
	_player = player
	_team_pick.select(team)
	_fill_players()
	_show_player()


func _id() -> String:
	return teams[_team]["players"][_player]["id"]


# --- The player ------------------------------------------------------------------

func _show_player() -> void:
	_stop()
	var player: Dictionary = teams[_team]["players"][_player]
	var look: PlayerLook = player["look"]
	_model.show_look(look, teams[_team]["color"], player["number"], player["name"], false)
	_frame()
	_name_label.text = "%s   #%d %s" % [player["name"], player["number"], player["position"]]
	var voice: Dictionary = voice_of(player["id"])
	_voice_label.text = "Voice: %s (%s)\nDelivery: %s" % [voice.get("name", "?"), voice.get("accent", "?"), voice.get("delivery", "")]
	_refresh_voice()
	_fill_lines()
	_say("")


func _refresh_voice() -> void:
	var id: String = _id()
	var state: String = voice_state(id)
	_voice_box.set_pressed_no_signal(state == "asked")
	if not _voice_note.has_focus():
		_voice_note.text = voice_note(id) if state == "asked" else ""
	_voice_done.visible = state == "done"
	if state == "done":
		_voice_done.text = "The voice has been replaced since you asked (\"%s\"). Click to put this away." % voice_note(id)


func _on_voice_toggled(on: bool) -> void:
	request_voice(_id(), on, _voice_note.text)
	_refresh_voice()
	_refresh_rows()
	_refresh_counts()


func _on_voice_note_changed(text: String) -> void:
	request_voice(_id(), text.strip_edges() != "" or _voice_box.button_pressed, text)
	_refresh_voice()
	_refresh_rows()
	_refresh_counts()


func _on_voice_done_pressed() -> void:
	request_voice(_id(), false)
	_refresh_voice()
	_refresh_counts()


func _set_face(face: bool) -> void:
	_face = face
	_frame()


## Puts the camera on the whole player, or on the face.
func _frame() -> void:
	var look: PlayerLook = teams[_team]["players"][_player]["look"]
	var tall: float = look.height_m()
	if _face:
		_aim = Vector3(0.0, _model.head_height(), 0.0)
		_distance = 1.3
	else:
		_aim = Vector3(0.0, tall * 0.52, 0.0)
		_distance = tall * 2.1


# --- The lines -------------------------------------------------------------------

## The lines of the player shown that the filter lets through, a heading over
## each moment's.
func _fill_lines() -> void:
	_stop()
	for child: Node in _line_column.get_children():
		_line_column.remove_child(child)
		child.queue_free()
	_rows.clear()
	_line = -1
	var id: String = _id()
	var moment: String = ""
	for line: String in lines_of(id):
		var state: String = state_of(id, line)
		if _filter == 1 and state != TODO and state != NEW_TAKE:
			continue
		if _filter == 2 and state != REDO:
			continue
		var its_moment: String = "the announcer says" if line == NAME_LINE else moment_of(line)
		if its_moment != moment:
			moment = its_moment
			_line_column.add_child(_heading(moment.to_upper().replace("_", " ")))
		_add_row(id, line)
	if _rows.is_empty():
		_line_column.add_child(_heading("Nothing here with this filter."))
		return
	_pick(0)


func _add_row(id: String, line: String) -> void:
	var row: Row = Row.new()
	var index: int = _rows.size()
	row.line = line
	row.panel = PanelContainer.new()
	row.box = StyleBoxFlat.new()
	row.box.bg_color = ROW_COLOR
	row.box.border_width_left = 5
	row.box.set_content_margin_all(4.0)
	row.box.content_margin_left = 8.0
	row.panel.add_theme_stylebox_override(&"panel", row.box)
	row.panel.gui_input.connect(_on_row_input.bind(index))
	_line_column.add_child(row.panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.panel.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)

	row.play = _button("Play", _toggle_play.bind(index))
	row.play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.play.custom_minimum_size.x = 48.0
	top.add_child(row.play)
	row.words = Label.new()
	row.words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.words.custom_minimum_size.x = 150.0
	var number: String = "" if line == NAME_LINE else line.get_slice("_", line.get_slice_count("_") - 1) + ".  "
	row.words.text = number + words_of(id, line)
	top.add_child(row.words)
	row.state = Label.new()
	row.state.add_theme_font_size_override(&"font_size", 11)
	top.add_child(row.state)
	row.ok = Button.new()
	row.ok.text = "OK"
	row.redo = Button.new()
	row.redo.text = "Redo"
	for button: Button in [row.ok, row.redo]:
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		top.add_child(button)
	row.ok.toggled.connect(_on_ok_toggled.bind(index))
	row.redo.toggled.connect(_on_redo_toggled.bind(index))

	row.note = LineEdit.new()
	row.note.placeholder_text = "What is wrong with it? (a note asks for it again)"
	row.note.text = note_of(id, line)
	row.note.text_changed.connect(_on_note_changed.bind(index))
	row.note.focus_entered.connect(_pick.bind(index))
	_leave_on_enter(row.note)
	column.add_child(row.note)
	_rows.append(row)
	_refresh_row(index)


func _refresh_rows() -> void:
	for i: int in _rows.size():
		_refresh_row(i)


func _refresh_row(index: int) -> void:
	var row: Row = _rows[index]
	var id: String = _id()
	var state: String = state_of(id, row.line)
	var recorded: bool = take_of(id, row.line) != ""
	row.box.bg_color = PICKED_COLOR if index == _line else ROW_COLOR
	row.box.border_color = STATE_COLORS[state]
	row.state.text = STATE_NAMES[state] if recorded else "NO FILE"
	row.state.add_theme_color_override(&"font_color", STATE_COLORS[state])
	row.ok.set_pressed_no_signal(state == APPROVED)
	row.redo.set_pressed_no_signal(state == REDO)
	row.play.disabled = not recorded
	row.play.text = "Stop" if index == _playing else "Play"
	row.note.visible = index == _line or row.note.text != "" or row.note.has_focus()
	# A voice that is going anyway: its lines are greyed, the announcer's is not.
	row.words.modulate.a = 0.5 if voice_state(id) == "asked" and row.line != NAME_LINE else 1.0


func _pick(index: int) -> void:
	if index < 0 or index >= _rows.size() or index == _line:
		return
	var before: int = _line
	_line = index
	if before >= 0 and before < _rows.size():
		_refresh_row(before)
	_refresh_row(index)
	_show_row.call_deferred(index)


func _show_row(index: int) -> void:
	if index < _rows.size() and is_instance_valid(_rows[index].panel):
		_scroll.ensure_control_visible(_rows[index].panel)


func _on_row_input(event: InputEvent, index: int) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().gui_release_focus()
		_pick(index)
		if button.double_click:
			_play(index)


func _on_ok_toggled(on: bool, index: int) -> void:
	var row: Row = _rows[index]
	if on:
		approve(_id(), row.line)
		row.note.text = ""
	else:
		clear(_id(), row.line)
	_pick(index)
	_refresh_row(index)
	_refresh_counts()


func _on_redo_toggled(on: bool, index: int) -> void:
	var row: Row = _rows[index]
	if on:
		flag(_id(), row.line, row.note.text)
	else:
		clear(_id(), row.line)
		row.note.text = ""
	_pick(index)
	_refresh_row(index)
	_refresh_counts()


func _on_note_changed(text: String, index: int) -> void:
	var row: Row = _rows[index]
	# A note asks for the line again; taking the note away leaves it asked for.
	if text.strip_edges() != "" or state_of(_id(), row.line) != TODO:
		flag(_id(), row.line, text)
	_refresh_row(index)
	_refresh_counts()


## Approves the line that is picked and plays the next one.
func _approve_and_go() -> void:
	if _line < 0:
		return
	var index: int = _line
	approve(_id(), _rows[index].line)
	_rows[index].note.text = ""
	_refresh_row(index)
	_refresh_counts()
	_play_all = false
	if index + 1 < _rows.size():
		_play(index + 1)
	else:
		_stop()
		_say("That was this player's last line.")


## Asks for the line that is picked again and puts the cursor in its note.
func _redo_and_note() -> void:
	if _line < 0:
		return
	var row: Row = _rows[_line]
	flag(_id(), row.line, row.note.text)
	_refresh_row(_line)
	_refresh_counts()
	row.note.visible = true
	row.note.grab_focus()
	row.note.caret_column = row.note.text.length()


func _approve_all() -> void:
	for i: int in _rows.size():
		if state_of(_id(), _rows[i].line) != REDO and take_of(_id(), _rows[i].line) != "":
			approve(_id(), _rows[i].line)
	_refresh_rows()
	_refresh_counts()


# --- The sound -------------------------------------------------------------------

func _toggle_play(index: int) -> void:
	if _playing == index:
		_stop()
	else:
		_play_all = false
		_play(index)


func _play(index: int) -> void:
	if index < 0 or index >= _rows.size():
		return
	_gap_timer.stop()
	_voice.stop()
	var was: int = _playing
	_playing = -1
	if was >= 0 and was < _rows.size():
		_refresh_row(was)
	_pick(index)
	var id: String = _id()
	var line: String = _rows[index].line
	var path: String = path_of(id, line)
	var stream: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream == null:
		_say("No recording: %s" % path)
		if _play_all:
			_gap_timer.start()
		return
	_voice.stream = stream
	if not _field_box.button_pressed:
		_voice.bus = &"Master"
	else:
		_voice.bus = AudioDirector.BUS_PA if line == NAME_LINE else AudioDirector.BUS_FIELD
	_voice.play()
	_playing = index
	_refresh_row(index)
	_say("%s  (%.1f s)" % ["the announcer" if line == NAME_LINE else line, stream.get_length()])


func _stop() -> void:
	_play_all = false
	if _gap_timer != null:
		_gap_timer.stop()
	if _voice != null:
		_voice.stop()
	var was: int = _playing
	_playing = -1
	if was >= 0 and was < _rows.size():
		_refresh_row(was)


func _start_play_all() -> void:
	if _rows.is_empty():
		return
	_play(maxi(_line, 0))
	_play_all = true


func _on_finished() -> void:
	var was: int = _playing
	_playing = -1
	if was >= 0 and was < _rows.size():
		_refresh_row(was)
	if _play_all:
		_gap_timer.start()


func _play_next() -> void:
	if not _play_all:
		return
	if _line + 1 < _rows.size():
		_play(_line + 1)
	else:
		_play_all = false


# --- The view and the keys ---------------------------------------------------------

func _process(_delta: float) -> void:
	if _camera == null:
		return
	# Whoever is talking shows it.
	var motion: ModelMotion = ModelStage.motion_of(_model)
	if motion != null:
		motion.cheering = _playing >= 0 and _playing < _rows.size() and _rows[_playing].line != NAME_LINE
	var away: Vector3 = Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	# The player stands in the middle of the view between the panels, not of the window.
	var view: Vector2 = get_viewport().get_visible_rect().size
	var shift: float = (LEFT_WIDTH - RIGHT_WIDTH) * 0.5
	var aside: Vector3 = Vector3(cos(_yaw), 0.0, -sin(_yaw)) * (shift / view.y * _distance * tan(deg_to_rad(_camera.fov) * 0.5) * 2.0)
	_camera.look_at_from_position(_aim - aside + away * _distance, _aim - aside)


func _unhandled_input(event: InputEvent) -> void:
	if _camera == null or teams.is_empty():
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if motion.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) != 0:
			_yaw -= motion.relative.x * ORBIT_PER_PIXEL
			_pitch = clampf(_pitch + motion.relative.y * ORBIT_PER_PIXEL, -1.4, 1.4)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if not button.pressed:
			return
		match button.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				get_viewport().gui_release_focus()
			MOUSE_BUTTON_WHEEL_UP:
				_distance = maxf(_distance * 0.9, 0.5)
			MOUSE_BUTTON_WHEEL_DOWN:
				_distance = minf(_distance / 0.9, 12.0)
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.ctrl_pressed or key.meta_pressed:
		if key.keycode == KEY_S and not key.echo:
			_dirty = true
			save()
		return
	match key.keycode:
		KEY_UP:
			_pick(maxi(_line - 1, 0))
		KEY_DOWN:
			_pick(mini(_line + 1, _rows.size() - 1))
	if key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			if _playing >= 0:
				_stop()
			else:
				_play_all = false
				_play(_line)
		KEY_A:
			_approve_and_go()
		KEY_R:
			_redo_and_note()
		KEY_P:
			_start_play_all()
		KEY_V:
			_voice_box.button_pressed = true
			_voice_note.grab_focus()
		KEY_F:
			_field_box.button_pressed = not _field_box.button_pressed
		KEY_TAB:
			_set_face(not _face)
		KEY_F1:
			_keys.visible = not _keys.visible
		KEY_COMMA:
			_step_player(-1)
		KEY_PERIOD:
			_step_player(1)
	get_viewport().set_input_as_handled()


func _save_shot() -> void:
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot)
	get_tree().quit()
