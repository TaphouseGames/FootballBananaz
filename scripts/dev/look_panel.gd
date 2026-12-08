class_name LookPanel
extends CanvasLayer
## A panel for whoever is making the game, never in a released one (Game adds
## it only in a debug build): F4 opens it over a match. A slider for each of
## MatchLook's numbers, for the day or for the night, whichever the match is;
## moving one changes the match at once. DAY / NIGHT switches the match over.
## SAVE writes all of them, both sets, to MatchLook.file, which is part of the
## project and so becomes the look of every match; RELOAD goes back to what
## was last saved, DEFAULTS to the numbers in MatchLook.TUNABLES.

const TOGGLE_KEY: Key = KEY_F4
const WIDTH: float = 400.0

var _game: Game
var _panel: PanelContainer
var _title: Label
var _note: Label
var _sliders: Dictionary[String, HSlider] = {}
var _numbers: Dictionary[String, Label] = {}
## While the sliders are being set from the numbers: not a change to act on.
var _filling: bool = false
var _mouse_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func setup(game: Game) -> void:
	_game = game


func _ready() -> void:
	layer = 90
	# Still there while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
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
		_fill()
	else:
		Input.mouse_mode = _mouse_before
	get_viewport().set_input_as_handled()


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
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 4)
	_panel.add_child(column)

	_title = Label.new()
	_title.add_theme_font_size_override(&"font_size", 18)
	column.add_child(_title)
	for name: String in MatchLook.TUNABLES:
		var row: HBoxContainer = HBoxContainer.new()
		var label: Label = Label.new()
		label.text = name.replace("_", " ")
		label.custom_minimum_size = Vector2(130.0, 0.0)
		label.add_theme_font_size_override(&"font_size", 14)
		row.add_child(label)
		var slider: HSlider = HSlider.new()
		slider.min_value = MatchLook.RANGES[name][0]
		slider.max_value = MatchLook.RANGES[name][1]
		slider.step = MatchLook.RANGES[name][2]
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# The arrow keys and the gamepad stay the game's.
		slider.focus_mode = Control.FOCUS_NONE
		slider.value_changed.connect(_on_changed.bind(name))
		row.add_child(slider)
		var number: Label = Label.new()
		number.custom_minimum_size = Vector2(52.0, 0.0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.add_theme_font_size_override(&"font_size", 14)
		row.add_child(number)
		column.add_child(row)
		_sliders[name] = slider
		_numbers[name] = number

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 6)
	column.add_child(buttons)
	for entry: Array in [["DAY / NIGHT", _on_switch], ["SAVE", _on_save], ["RELOAD", _on_reload], ["DEFAULTS", _on_defaults]]:
		var button: Button = Button.new()
		button.text = entry[0]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", 14)
		button.pressed.connect(entry[1] as Callable)
		buttons.add_child(button)
	_note = Label.new()
	_note.add_theme_font_size_override(&"font_size", 13)
	_note.modulate = Color(0.75, 0.8, 0.9)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.text = "F4 closes. Not saved until SAVE."
	column.add_child(_note)


func _at() -> int:
	return MatchLook.NIGHT if Game.night else MatchLook.NOON


## Sets the sliders to the numbers in use for the match as it is.
func _fill() -> void:
	_filling = true
	_title.text = "LOOK (dev)  -  %s" % ("NIGHT" if Game.night else "DAY")
	for name: String in _sliders:
		var now: float = MatchLook.values[name][_at()]
		_sliders[name].value = now
		_numbers[name].text = _text(name, now)
	_filling = false


func _text(name: String, number: float) -> String:
	return ("%.0f" if float(MatchLook.RANGES[name][2]) >= 1.0 else "%.2f") % number


func _on_changed(to: float, name: String) -> void:
	_numbers[name].text = _text(name, to)
	if _filling:
		return
	MatchLook.values[name][_at()] = to
	MatchLook.apply(_game)
	_note.text = "Changed, not saved."


func _on_switch() -> void:
	Game.night = not Game.night
	_game.conditions = Conditions.at(22.0 if Game.night else 13.0, true)
	MatchLook.apply(_game)
	_fill()


func _on_save() -> void:
	var result: Error = MatchLook.save_values()
	_note.text = "Saved day and night to %s" % MatchLook.file if result == OK else "Could not save (%s)" % error_string(result)


func _on_reload() -> void:
	MatchLook.load_values()
	MatchLook.apply(_game)
	_fill()
	_note.text = "Back to what was last saved."


func _on_defaults() -> void:
	for name: String in MatchLook.TUNABLES:
		MatchLook.values[name] = MatchLook.TUNABLES[name].duplicate()
	MatchLook.apply(_game)
	_fill()
	_note.text = "The built-in numbers. Not saved until SAVE."
