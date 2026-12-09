class_name LookPanel
extends CanvasLayer
## A panel for whoever is making the game, never in a released one (Game adds
## it only in a debug build): F4 opens it over a match. What it changes, the
## match shows at once. It has a tab for each thing to try:
##
## LOOK: a slider for each of MatchLook's numbers, for one moment of the day.
## Choosing the moment puts the match's clock on it and stops it there, so
## that what is on the screen is that moment and nothing between two. SAVE
## writes all the numbers, of every moment, to MatchLook.file, which is part
## of the project and so becomes the look of every match; RELOAD goes back to
## what was last saved, DEFAULTS to the numbers in MatchLook.TUNABLES.
##
## TIME: the clock of day (Conditions), how fast it goes, and stopping it.
##
## WEATHER: what falls and how hard, and what lies on the ground. Moving one of
## the ground's sliders holds the weather still, so that it does not undo what
## was set (RUN lets it go again). Under those, the numbers for what the
## weather does to the look (MatchLook.weather), which SAVE keeps as well.

const TOGGLE_KEY: Key = KEY_F4
const WIDTH: float = 420.0
const LABEL_WIDTH: float = 130.0
const NUMBER_WIDTH: float = 56.0
const FONT_SIZE: int = 14
const TAB_ON: Color = Color(1.0, 0.85, 0.3)
const TAB_OFF: Color = Color(0.75, 0.8, 0.9)

var _game: Game
var _panel: PanelContainer
var _column: VBoxContainer
var _title: Label
var _note: Label
var _tab_row: HBoxContainer
## Per tab's name: what it shows, and its button.
var _tabs: Dictionary[String, Control] = {}
var _tab_buttons: Dictionary[String, Button] = {}
## Per name in MatchLook.TUNABLES.
var _sliders: Dictionary[String, HSlider] = {}
var _numbers: Dictionary[String, Label] = {}
## The moment of the day the LOOK tab's sliders are for (as MatchLook.MOMENTS).
var _moment: int = MatchLook.NOON
var _moment_label: Label
var _clock: HSlider
var _clock_number: Label
var _speed: HSlider
var _speed_number: Label
var _freeze: Button
## The WEATHER tab: which kind, how hard, the ground (by Conditions' own names
## for it), and MatchLook.weather's numbers.
const GROUND: PackedStringArray = ["wetness", "puddles", "snow", "hail_cover", "ball_wet"]
## The FEEL tab is long: it scrolls in this much height.
const FEEL_HEIGHT: float = 430.0
var _kind_label: Label
var _strength: HSlider
var _strength_number: Label
var _ground_sliders: Dictionary[String, HSlider] = {}
var _ground_numbers: Dictionary[String, Label] = {}
var _weather_sliders: Dictionary[String, HSlider] = {}
var _weather_numbers: Dictionary[String, Label] = {}
var _hold: Button
## The FEEL tab: per name in WeatherFeel.DEFAULTS, and what they come to now.
var _feel_sliders: Dictionary[String, HSlider] = {}
var _feel_numbers: Dictionary[String, Label] = {}
var _feel_now: Label
var _coming: Label
## Sliders of the WEATHER tab the person has hold of: they do not follow.
var _weather_held: int = 0
## The person has hold of the clock's slider: it does not follow the clock.
var _clock_held: bool = false
## While the sliders are being set from the numbers: not a change to act on.
var _filling: bool = false
var _mouse_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(game: Game) -> void:
	_game = game


func _ready() -> void:
	layer = 90
	# Still there while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_build()
	_panel.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != TOGGLE_KEY:
		return
	_panel.visible = not _panel.visible
	if _panel.visible:
		_mouse_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# The moment the hour is nearest to, without moving the clock.
		var at: Array = MatchLook.blend(_game.conditions.time)
		_moment = at[0] if at[2] < 0.5 else at[1]
		_fill()
	else:
		Input.mouse_mode = _mouse_before
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _panel.visible:
		return
	var time: float = _game.conditions.time
	var at: Array = MatchLook.blend(time)
	var where: String = MatchLook.MOMENTS[at[0]].to_upper() if at[2] < 0.001 else "between %s and %s" % [MatchLook.MOMENTS[at[0]].to_upper(), MatchLook.MOMENTS[at[1]].to_upper()]
	_title.text = "LOOK (dev)  -  %s  (%s)" % [clock_text(time), where]
	if not _clock_held:
		_filling = true
		_clock.value = time
		_filling = false
	_clock_number.text = clock_text(time)
	_freeze.text = "RUN" if _game.conditions.frozen else "FREEZE"
	# The weather moves by itself: the tab follows it.
	var weather: Conditions = _game.conditions
	_kind_label.text = Conditions.KIND_NAMES[weather.kind].to_upper()
	_hold.text = "RUN" if weather.held else "HOLD"
	_coming.text = coming_text(weather)
	if _weather_held == 0:
		_filling = true
		_strength.value = weather.amount(weather.kind) if weather.kind != Conditions.Kind.CLEAR else 0.0
		for name: String in GROUND:
			_ground_sliders[name].value = float(weather.get(name))
			_ground_numbers[name].text = "%.2f" % float(weather.get(name))
		_strength_number.text = "%.2f" % _strength.value
		_filling = false
	if _tabs["FEEL"].visible:
		_show_feel_now()


## Shows the tab called `tab` ("LOOK", "TIME", "WEATHER", "FEEL").
func show_tab(tab: String) -> void:
	for name: String in _tabs:
		_tabs[name].visible = name == tab
		_tab_buttons[name].modulate = TAB_ON if name == tab else TAB_OFF


## What is to come of `weather`, in a line: "next: hail in 2:10".
static func coming_text(weather: Conditions) -> String:
	if weather.changes.is_empty():
		return "no change to come"
	var next: Array = weather.changes[0]
	var what: String = Conditions.KIND_NAMES[next[1]]
	if float(next[0]) >= Conditions.AT_HALF:
		return "next: %s at halftime" % what
	var left: int = maxi(int(round(float(next[0]) - weather.elapsed)), 0)
	return "next: %s in %d:%02d" % [what, left / 60, left % 60]


## `hours` of the day as a clock shows them: 18.5 is 18:30.
static func clock_text(hours: float) -> String:
	var minutes: int = int(round(fposmod(hours, 24.0) * 60.0)) % 1440
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(12.0, 60.0)
	_panel.custom_minimum_size = Vector2(WIDTH, 0.0)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.06, 0.1, 0.9)
	back.set_corner_radius_all(8)
	back.set_content_margin_all(12.0)
	_panel.add_theme_stylebox_override(&"panel", back)
	add_child(_panel)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override(&"separation", 4)
	_panel.add_child(_column)

	_title = Label.new()
	_title.add_theme_font_size_override(&"font_size", 18)
	_column.add_child(_title)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override(&"separation", 6)
	_column.add_child(_tab_row)

	var look: VBoxContainer = _tab("LOOK")
	_moment_label = _choice_row(look, "moment", _on_moment_step)
	for name: String in MatchLook.TUNABLES:
		var range: Array = MatchLook.RANGES[name]
		var made: Array = _slider_row(look, name.replace("_", " "), range[0], range[1], range[2], _on_changed.bind(name))
		_sliders[name] = made[0]
		_numbers[name] = made[1]
	_button_row(look, [["SAVE", _on_save], ["RELOAD", _on_reload], ["DEFAULTS", _on_defaults]])

	var time: VBoxContainer = _tab("TIME")
	var clock: Array = _slider_row(time, "clock", 0.0, 23.95, 0.05, _on_clock)
	_clock = clock[0]
	_clock_number = clock[1]
	_clock.drag_started.connect(func() -> void: _clock_held = true)
	_clock.drag_ended.connect(func(_changed: bool) -> void: _clock_held = false)
	var speed: Array = _slider_row(time, "hours a minute", 0.0, 2.0, 0.01, _on_speed)
	_speed = speed[0]
	_speed_number = speed[1]
	_freeze = _button_row(time, [["FREEZE", _on_freeze], ["RE-ROLL", _on_reroll]])[0]

	var weather: VBoxContainer = _tab("WEATHER")
	_kind_label = _choice_row(weather, "kind", _on_kind_step)
	var strength: Array = _slider_row(weather, "strength", 0.0, 1.0, 0.01, _on_strength)
	_strength = strength[0]
	_strength_number = strength[1]
	_hold_while_dragged(_strength)
	for name: String in GROUND:
		var made: Array = _slider_row(weather, name.replace("_", " "), 0.0, 1.0, 0.01, _on_ground.bind(name))
		_ground_sliders[name] = made[0]
		_ground_numbers[name] = made[1]
		_hold_while_dragged(made[0])
	_hold = _button_row(weather, [["HOLD", _on_hold], ["CHANGE NOW", _on_change_now], ["RE-ROLL", _on_weather_reroll], ["DRY", _on_dry], ["LIGHTNING", _on_lightning]])[0]
	_coming = _label("", 0.0)
	_coming.modulate = TAB_OFF
	weather.add_child(_coming)
	for name: String in MatchLook.WEATHER:
		var range: Array = MatchLook.WEATHER_RANGES[name]
		var made: Array = _slider_row(weather, name.replace("_", " "), range[0], range[1], range[2], _on_weather_look.bind(name))
		_weather_sliders[name] = made[0]
		_weather_numbers[name] = made[1]
	_button_row(weather, [["SAVE", _on_save], ["RELOAD", _on_reload]])

	# What the weather does to the game (WeatherFeel).
	var feel: VBoxContainer = _tab("FEEL", FEEL_HEIGHT)
	_feel_now = _label("", 0.0)
	_feel_now.modulate = TAB_ON
	_feel_now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feel.add_child(_feel_now)
	_button_row(feel, [["SAVE", _on_feel_save], ["RELOAD", _on_feel_reload], ["DEFAULTS", _on_feel_defaults]])
	for name: String in WeatherFeel.DEFAULTS:
		var range: Array = WeatherFeel.RANGES[name]
		var made: Array = _slider_row(feel, name.replace("_", " "), range[0], range[1], range[2], _on_feel.bind(name))
		# The wheel scrolls the tab, not whatever slider is under the mouse.
		(made[0] as HSlider).scrollable = false
		_feel_sliders[name] = made[0]
		_feel_numbers[name] = made[1]

	_note = Label.new()
	_note.add_theme_font_size_override(&"font_size", 13)
	_note.modulate = Color(0.75, 0.8, 0.9)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.text = "F4 closes. Not saved until SAVE."
	_column.add_child(_note)
	show_tab("LOOK")


## A new tab called `tab`: its button, and what to put its rows in. With a
## `height` the rows scroll in that much of the panel.
func _tab(tab: String, height: float = 0.0) -> VBoxContainer:
	var button: Button = _button(tab, show_tab.bind(tab))
	_tab_row.add_child(button)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 4)
	if height > 0.0:
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0.0, height)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(rows)
		_column.add_child(scroll)
		_tabs[tab] = scroll
	else:
		_column.add_child(rows)
		_tabs[tab] = rows
	_tab_buttons[tab] = button
	return rows


func _button(text: String, on_press: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	# The arrow keys and the gamepad stay the game's.
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	button.pressed.connect(on_press)
	return button


func _label(text: String, width: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(width, 0.0)
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	return label


## A row with a name, a slider and its number: [the slider, the number's label].
## `on_changed` is called with the slider's value.
func _slider_row(rows: VBoxContainer, text: String, least: float, most: float, step: float, on_changed: Callable) -> Array:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_label(text, LABEL_WIDTH))
	var slider: HSlider = HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(on_changed)
	row.add_child(slider)
	var number: Label = _label("", NUMBER_WIDTH)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	rows.add_child(row)
	return [slider, number]


## A row with a name and one of several things to choose, gone through with
## < and >: the label that shows which. `on_step` is called with -1 or 1.
func _choice_row(rows: VBoxContainer, text: String, on_step: Callable) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_label(text, LABEL_WIDTH))
	row.add_child(_button("<", on_step.bind(-1)))
	var shown: Label = _label("", 0.0)
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(shown)
	row.add_child(_button(">", on_step.bind(1)))
	rows.add_child(row)
	return shown


## A row of buttons, each [what it says, what it does]: the buttons.
func _button_row(rows: VBoxContainer, entries: Array) -> Array[Button]:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	rows.add_child(row)
	var made: Array[Button] = []
	for entry: Array in entries:
		var button: Button = _button(entry[0], entry[1] as Callable)
		row.add_child(button)
		made.append(button)
	return made


## Sets every control to the numbers in use.
func _fill() -> void:
	_filling = true
	_moment_label.text = "%s  (%s)" % [MatchLook.MOMENTS[_moment].to_upper(), clock_text(MatchLook.MOMENT_HOURS[_moment])]
	for name: String in _sliders:
		var now: float = MatchLook.value_of(name, _moment)
		_sliders[name].value = now
		_numbers[name].text = _text(name, now)
	for name: String in _weather_sliders:
		_weather_sliders[name].value = MatchLook.weather[name]
		_weather_numbers[name].text = _weather_text(name, MatchLook.weather[name])
	_speed.value = _game.conditions.hours_per_minute
	_speed_number.text = "%.2f" % _game.conditions.hours_per_minute
	for name: String in _feel_sliders:
		_feel_sliders[name].value = WeatherFeel.get_value(name)
		_feel_numbers[name].text = _feel_text(name, WeatherFeel.get_value(name))
	_filling = false
	_show_feel_now()


func _text(name: String, number: float) -> String:
	return ("%.0f" if float(MatchLook.RANGES[name][2]) >= 1.0 else "%.2f") % number


func _on_moment_step(by: int) -> void:
	_moment = posmod(_moment + by, MatchLook.MOMENTS.size())
	_game.conditions.time = MatchLook.MOMENT_HOURS[_moment]
	_game.conditions.frozen = true
	_game.light()
	_fill()
	_note.text = "The clock stands at the %s. RUN on the TIME tab starts it again." % MatchLook.MOMENTS[_moment]


func _on_changed(to: float, name: String) -> void:
	_numbers[name].text = _text(name, to)
	if _filling:
		return
	MatchLook.values[name][_moment] = to
	_game.light()
	_note.text = "Changed, not saved."


## While the person drags `slider` the WEATHER tab does not follow the weather.
func _hold_while_dragged(slider: HSlider) -> void:
	slider.drag_started.connect(func() -> void: _weather_held += 1)
	slider.drag_ended.connect(func(_changed: bool) -> void: _weather_held = maxi(_weather_held - 1, 0))


func _weather_text(name: String, number: float) -> String:
	return ("%.4f" if float(MatchLook.WEATHER_RANGES[name][2]) < 0.01 else "%.2f") % number


## The next kind, or the one before: falling at once, at least fairly hard.
func _on_kind_step(by: int) -> void:
	var weather: Conditions = _game.conditions
	var to: Conditions.Kind = posmod(int(weather.kind) + by, Conditions.KIND_NAMES.size()) as Conditions.Kind
	weather.set_weather(to, maxf(weather.strength, 0.6), 0.0)
	_game.light()
	_note.text = "%s from now on, and no change to come." % Conditions.KIND_NAMES[to].capitalize()


func _on_strength(to: float) -> void:
	_strength_number.text = "%.2f" % to
	if _filling or _game.conditions.kind == Conditions.Kind.CLEAR:
		return
	_game.conditions.set_weather(_game.conditions.kind, to, 0.0)
	_game.light()


func _on_ground(to: float, name: String) -> void:
	_ground_numbers[name].text = "%.2f" % to
	if _filling:
		return
	_game.conditions.set(name, to)
	_game.conditions.held = true
	_game.light()
	_note.text = "The weather is held, so the ground stays as set. RUN lets it go."


func _on_hold() -> void:
	_game.conditions.held = not _game.conditions.held


func _on_change_now() -> void:
	_game.conditions.held = false
	_game.conditions.change_now()
	_note.text = "The weather turns: %s." % Conditions.KIND_NAMES[_game.conditions.kind]


func _on_weather_reroll() -> void:
	var weather: Conditions = _game.conditions
	weather.held = false
	weather.roll_weather(_rng)
	weather.lay_puddles(_game.tuning.field_length, _game.tuning.field_width, _game.tuning.end_zone_depth)
	_game.light()
	_note.text = "A new roll: %s at %.2f. %s." % [Conditions.KIND_NAMES[weather.kind], weather.strength, coming_text(weather).capitalize()]


func _on_lightning() -> void:
	_game.conditions.strike_now()
	_note.text = "Lightning."


func _on_dry() -> void:
	_game.conditions.dry()
	_game.light()
	_note.text = "Clear and dry."


func _on_weather_look(to: float, name: String) -> void:
	_weather_numbers[name].text = _weather_text(name, to)
	if _filling:
		return
	MatchLook.weather[name] = to
	_game.light()
	_note.text = "Changed, not saved."


func _feel_text(name: String, number: float) -> String:
	return ("%.0f" if float(WeatherFeel.RANGES[name][2]) >= 1.0 else "%.2f") % number


## What the FEEL tab's numbers come to in the match's weather as it is now.
func _show_feel_now() -> void:
	var weather: Conditions = _game.conditions
	_feel_now.text = "now: slick %.2f, grip of feet %.2f, of the ground %.2f, catch x%.2f, fumble x%.2f, slip at a move %.0f%%, at a cut %.0f%%, ball %.2f wet" % [weather.slick(), weather.grip_feet(), weather.grip_ground(_game.ball.position), weather.catch_factor(), weather.fumble_factor(), weather.slip_chance(false) * 100.0, weather.slip_chance(true) * 100.0, weather.ball_wet]


func _on_feel(to: float, name: String) -> void:
	_feel_numbers[name].text = _feel_text(name, to)
	if _filling:
		return
	WeatherFeel.values[name] = to
	_show_feel_now()
	_note.text = "Changed, not saved."


func _on_feel_save() -> void:
	var result: Error = WeatherFeel.save_values()
	_note.text = "Saved the feel to %s" % WeatherFeel.file if result == OK else "Could not save (%s)" % error_string(result)


func _on_feel_reload() -> void:
	WeatherFeel.load_values()
	_fill()
	_note.text = "The feel is back to what was last saved."


func _on_feel_defaults() -> void:
	WeatherFeel.values = WeatherFeel.DEFAULTS.duplicate()
	_fill()
	_note.text = "The built-in feel. Not saved until SAVE."


func _on_clock(to: float) -> void:
	if _filling:
		return
	_game.conditions.time = to
	_game.light()


func _on_speed(to: float) -> void:
	_speed_number.text = "%.2f" % to
	if _filling:
		return
	_game.conditions.hours_per_minute = to
	_game.tuning.day_hours_per_minute = to
	_note.text = "For this match only: the number to keep is Tuning.day_hours_per_minute."


func _on_freeze() -> void:
	_game.conditions.frozen = not _game.conditions.frozen


func _on_reroll() -> void:
	_game.conditions.time = Conditions.roll(_rng).time
	_game.light()
	_note.text = "A new roll: %s." % clock_text(_game.conditions.time)


func _on_save() -> void:
	var result: Error = MatchLook.save_values()
	_note.text = "Saved every moment to %s" % MatchLook.file if result == OK else "Could not save (%s)" % error_string(result)


func _on_reload() -> void:
	MatchLook.load_values()
	_game.light()
	_fill()
	_note.text = "Back to what was last saved."


func _on_defaults() -> void:
	for name: String in MatchLook.TUNABLES:
		MatchLook.values[name] = MatchLook.TUNABLES[name].duplicate()
	MatchLook.weather = MatchLook.WEATHER.duplicate()
	_game.light()
	_fill()
	_note.text = "The built-in numbers. Not saved until SAVE."
