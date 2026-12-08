extends SceneTree
## Check of the main menu and the team select behind EXHIBITION: the four
## buttons are there with Season chosen, Options brings up the options screen
## (a line changes, back writes it down and returns to the buttons), Start brings
## up the team select, (B) goes back, the D-pad slides the controller from side
## to side, up and down change the team on the controller's side without ever
## showing the other side's, and (A) on a team loads the match with the person
## on that team and the two teams picked.
## With `out=<file>` (and a window, so no --headless) it saves a picture of the
## menu and one of the team select (`<file>_select.png`).
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/menu_check.gd

## Long enough for the booth's send-off (Tuning.menu_voice_go_wait) and the fade.
const WAIT_FRAMES: int = 360
## Frames between one press and the look at what it did.
const STEP_FRAMES: int = 12

var _menu: MainMenu
var _frame: int = 0
var _step: int = 0
var _pressed_at: int = -1
var _out: String = ""
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
	# No season of the person's own gets in the way, or is touched.
	Season.save_path = "user://menu_check_season.cfg"
	Season.clear()
	# Nor the person's own settings.
	Settings.save_path = "user://menu_check_settings.cfg"
	DirAccess.remove_absolute(Settings.save_path)
	Settings.read()
	var scene: PackedScene = load("res://scenes/main_menu.tscn")
	_menu = scene.instantiate() as MainMenu
	root.add_child(_menu)
	current_scene = _menu
	process_frame.connect(_tick)


func _tick() -> void:
	_frame += 1
	if _pressed_at >= 0:
		_wait_for_match()
		return
	if _frame < 20 or _frame % STEP_FRAMES != 0:
		return
	_step += 1
	match _step:
		1:
			_save("")
			for button: Button in [_menu.season_button, _menu.start_button, _menu.options_button, _menu.exit_button]:
				if button == null or not button.is_visible_in_tree():
					_failures.append("a button is missing")
			if not _menu.season_button.has_focus():
				_failures.append("SEASON does not have the focus")
			if _menu.season_button.text != "SEASON" or _menu.start_button.text != "EXHIBITION":
				_failures.append("the first two buttons read %s and %s" % [_menu.season_button.text, _menu.start_button.text])
			_expect_title()
			_menu.options_button.pressed.emit()
			if current_scene != _menu or (_menu.team_select != null and _menu.team_select.visible):
				_failures.append("OPTIONS left the menu")
			if _menu.options_screen == null or not _menu.options_screen.is_open:
				_failures.append("OPTIONS did not bring up the options screen")
			else:
				var before: Settings.Quality = Settings.quality
				_menu.options_screen.change(1)
				if Settings.quality == before:
					_failures.append("changing GRAPHICS on the options screen changed nothing")
				_menu.options_screen.closed.emit()
				if _menu.options_screen.is_open:
					_failures.append("back did not close the options screen")
				var kept: Settings.Quality = Settings.quality
				Settings.read()
				if Settings.quality != kept:
					_failures.append("the options screen did not write the setting down")
			# The real thing: (A) on the gamepad with EXHIBITION in focus.
			_menu.start_button.grab_focus()
			_press(JOY_BUTTON_A)
		2:
			_expect_select(0, "after EXHIBITION")
			_expect_ratings("after EXHIBITION")
			_expect_mascots("after EXHIBITION")
			_expect_better_defense("GRAPEZ", "BERRIEZ")
			if _menu.start_button.is_visible_in_tree():
				_failures.append("the buttons are still up behind the team select")
			_press(JOY_BUTTON_A)
		3:
			_expect_select(0, "after (A) in the middle")
			_press(JOY_BUTTON_B)
		4:
			if _menu.team_select.visible:
				_failures.append("(B) did not close the team select")
			if not _menu.start_button.has_focus():
				_failures.append("EXHIBITION does not have the focus after (B)")
			_press(JOY_BUTTON_A)
		5:
			_expect_select(0, "opened a second time")
			_press(JOY_BUTTON_DPAD_RIGHT)
		6:
			_expect_select(1, "after right")
			_press(JOY_BUTTON_DPAD_LEFT)
		7:
			_expect_select(0, "after right, left")
			_press(JOY_BUTTON_DPAD_LEFT)
		8:
			_expect_select(-1, "after left from the middle")
			_press(JOY_BUTTON_DPAD_LEFT)
		9:
			_expect_select(-1, "after left at the left end")
			_press(JOY_BUTTON_DPAD_RIGHT)
		10:
			_press(JOY_BUTTON_DPAD_RIGHT)
		11:
			_expect_select(1, "after right twice from the left")
			_expect_picks(0, 1, "before any change")
			_press(JOY_BUTTON_DPAD_DOWN)
		12:
			_expect_picks(0, 2, "after down on the right")
			_press(JOY_BUTTON_DPAD_UP)
		13:
			_expect_picks(0, 1, "after down, up on the right")
			# Up from the second team is the first, which the left has: a team can play itself.
			_press(JOY_BUTTON_DPAD_UP)
		14:
			_expect_picks(0, 0, "after up to the team the left side has")
			_press(JOY_BUTTON_DPAD_LEFT)
		15:
			# In the middle there is no team to change.
			_press(JOY_BUTTON_DPAD_DOWN)
		16:
			_expect_picks(0, 0, "after down in the middle")
			_press(JOY_BUTTON_DPAD_LEFT)
		17:
			_press(JOY_BUTTON_DPAD_DOWN)
		18:
			_expect_picks(1, 0, "after down on the left")
			_press(JOY_BUTTON_DPAD_DOWN)
		19:
			_expect_picks(2, 0, "after down twice on the left")
			_expect_ratings("after both sides changed team")
			_expect_mascots("after both sides changed team")
			_press(JOY_BUTTON_DPAD_RIGHT)
		20:
			_press(JOY_BUTTON_DPAD_RIGHT)
		21:
			_expect_select(1, "back on the right")
			_expect_mascots("back on the right")
			_save("_select")
			# The hour is not the person's to choose: the match rolls it.
			if _menu.team_select.has_method(&"toggle_night"):
				_failures.append("the team select still switches between day and night")
			_press(JOY_BUTTON_A)
			_pressed_at = _frame


func _wait_for_match() -> void:
	var loaded: bool = current_scene != null and current_scene.scene_file_path == MainMenu.GAME_SCENE
	if not loaded and _frame - _pressed_at < WAIT_FRAMES:
		return
	if not loaded:
		_failures.append("the team select did not load %s" % MainMenu.GAME_SCENE)
	else:
		var game: Game = current_scene as Game
		if Game.human_side != 1:
			_failures.append("Game.human_side is %d, not 1" % Game.human_side)
		if Game.start_conditions != null:
			_failures.append("the match left its time of day for the next one")
		if game.conditions == null or game.conditions.frozen or game.conditions.time < 7.0 or game.conditions.time >= 23.0:
			_failures.append("the exhibition match did not roll a time of day from morning to night")
		if game.human.team != game.away:
			_failures.append("the person is not on the away team")
		var league: League = game.league
		# The right side went up to the team the left side had at the time.
		var last: TeamData = league.teams[0]
		if game.home.short_name != league.teams[2].short_name or game.away.short_name != last.short_name:
			_failures.append("the match is %s against %s, not the teams picked" % [game.home.short_name, game.away.short_name])
		if game.away.roster != last.roster:
			_failures.append("the away team does not have its own roster")
	if loaded and Game.season_match:
		_failures.append("the exhibition match counts for the season")
	if loaded and (current_scene as Game).audio.story_on:
		_failures.append("the booth tells its story in an exhibition match")
	Game.human_side = -1
	Game.team_picks = PackedInt32Array([-1, -1])
	process_frame.disconnect(_tick)
	for failure: String in _failures:
		print("FAIL: %s" % failure)
	print("menu check %s" % ("PASSED" if _failures.is_empty() else "FAILED"))
	quit(0 if _failures.is_empty() else 1)


## The jumbotron over the far end shows the title and its subtitle in place of
## the score, inside its screen.
func _expect_title() -> void:
	var board: Node3D = _menu.field.stadium.props.get_node_or_null(^"Jumbotrons/Jumbotron0") as Node3D
	if board == null or not board.is_visible_in_tree():
		_failures.append("no jumbotron over the far end")
		return
	var title: Node3D = board.get_node_or_null(^"Title") as Node3D
	var subtitle: Label3D = board.get_node_or_null(^"Subtitle") as Label3D
	if title == null or subtitle == null:
		_failures.append("the jumbotron has no title or no subtitle")
		return
	var words: PackedStringArray = PackedStringArray()
	var left: float = INF
	var right: float = -INF
	for word: Label3D in title.get_children():
		words.append(word.text)
		var half: float = word.font.get_string_size(word.text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, word.font_size).x * word.pixel_size * 0.5
		left = minf(left, word.position.x - half)
		right = maxf(right, word.position.x + half)
	if words != PackedStringArray(["BLUE", "42"]):
		_failures.append("the jumbotron's title reads %s" % [words])
	if subtitle.text != MainMenu.SUBTITLE:
		_failures.append("the jumbotron's subtitle reads '%s'" % subtitle.text)
	var room: Vector2 = ((board.get_node(^"Screen") as MeshInstance3D).mesh as QuadMesh).size
	var wide: float = subtitle.font.get_multiline_string_size(subtitle.text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, subtitle.font_size).x * subtitle.pixel_size
	if right - left > room.x or absf(left + right) > 0.01 or wide > room.x:
		_failures.append("the title (%.1f) or the subtitle (%.1f) is wider than the screen (%.1f), or off its middle" % [right - left, wide, room.x])
	if (board.get_node(^"Score") as Label3D).visible or (board.get_node(^"Flash") as Label3D).visible:
		_failures.append("the score is up on the jumbotron behind the title")


## The team select is up, the menu is still the scene and the controller is at `side`.
func _expect_select(side: int, when: String) -> void:
	var select: TeamSelect = _menu.team_select
	if current_scene != _menu:
		_failures.append("left the menu %s" % when)
	elif select == null or not select.visible:
		_failures.append("the team select is not up %s" % when)
	elif select.side != side:
		_failures.append("the controller is at %d, not %d, %s" % [select.side, side, when])


## The index of the league's last team, where up from the first wraps to.
func _last_team() -> int:
	return _menu.league.teams.size() - 1


## The left side has the league's team `left` and the right side `right`.
func _expect_picks(left: int, right: int, when: String) -> void:
	var select: TeamSelect = _menu.team_select
	if select != null and (select.picks[0] != left or select.picks[1] != right):
		_failures.append("the teams are %d and %d, not %d and %d, %s" % [select.picks[0], select.picks[1], left, right, when])


## Each side has its own team's mascot standing on it, cheering on the side
## the controller is under and idling on the other.
func _expect_mascots(when: String) -> void:
	var select: TeamSelect = _menu.team_select
	if select == null:
		return
	for i: int in 2:
		var team: TeamData = _menu.league.teams[select.picks[i]]
		var mine: bool = select.side == (-1 if i == 0 else 1)
		if select.mascot_names[i] != team.short_name or select._mascot_stands[i].get_child_count() != 1:
			_failures.append("side %d shows the mascot of '%s', not of %s, %s" % [i, select.mascot_names[i], team.short_name, when])
		elif select.mascot_clips[i] != ("cheer" if mine else "idle"):
			_failures.append("the mascot of side %d is in '%s' %s" % [i, select.mascot_clips[i], when])
		if select._mascot_views[i].render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			_failures.append("the mascot of side %d is not being drawn %s" % [i, when])
		# Its players stand beside it, every one of the roster once.
		var cast: PackedStringArray = select.cast_names[i].duplicate()
		var roster: PackedStringArray = PackedStringArray()
		for ratings: PlayerRatings in team.roster.players:
			roster.append(ratings.display_name)
		cast.sort()
		roster.sort()
		if cast != roster or select._cast_stands[i].get_child_count() != roster.size():
			_failures.append("side %d shows the players %s, not those of %s, %s" % [i, cast, team.short_name, when])
		for model: PlayerModel in select._cast_stands[i].get_children():
			if model.white_kit != (i == 0) or model.team_color != team.team_color:
				_failures.append("%s of side %d is in the wrong kit %s" % [model.display_name, i, when])
			if ModelStage.motion_of(model).cheering != mine:
				_failures.append("%s of side %d is %s %s" % [model.display_name, i, "idling" if mine else "cheering", when])


## Each side shows four bars, at what the roster of its team comes to.
func _expect_ratings(when: String) -> void:
	var select: TeamSelect = _menu.team_select
	if select == null:
		return
	for i: int in 2:
		var team: TeamData = _menu.league.teams[select.picks[i]]
		var ratings: Array[Array] = team.roster.team_ratings()
		var bars: Array = select.rating_bars[i]
		if ratings.size() != 4 or bars.size() != 4:
			_failures.append("side %d has %d bars for %d ratings %s" % [i, bars.size(), ratings.size(), when])
			continue
		for row: int in 4:
			var bar: ProgressBar = bars[row]
			var value: int = ratings[row][1]
			if not bar.is_visible_in_tree() or roundi(bar.value) != value or value < 1 or value > 100:
				_failures.append("%s %s shows %d, not %d, %s" % [team.short_name, ratings[row][0], roundi(bar.value), value, when])


## The roster of `better` defends the pass and the run better than `worse`'s.
func _expect_better_defense(better: String, worse: String) -> void:
	var found: Dictionary[String, Array] = {}
	for team: TeamData in _menu.league.teams:
		found[team.short_name] = team.roster.team_ratings()
		print("%s: %s" % [team.short_name, found[team.short_name]])
	if not found.has(better) or not found.has(worse):
		_failures.append("no %s or no %s in the league" % [better, worse])
		return
	for row: int in [2, 3]:
		var high: int = found[better][row][1]
		var low: int = found[worse][row][1]
		if high <= low:
			_failures.append("%s %s is %d, no better than %s at %d" % [better, found[better][row][0], high, worse, low])


func _press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)


func _save(suffix: String) -> void:
	if _out == "":
		return
	var path: String = "%s%s.png" % [_out.get_basename(), suffix]
	root.get_texture().get_image().save_png(path)
	print("saved %s" % path)
