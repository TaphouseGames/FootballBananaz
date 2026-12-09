class_name OptionsScreen
extends Control
## The screen behind OPTIONS: how finely the match is drawn, full screen or a
## window, and v-sync (Settings). Up and down pick a line, left and right (or
## (A)) change it, and it is so at once; (B) goes back and writes it down.

signal closed
## The line or its setting changed (the click).
signal moved

enum Row { QUALITY, REFLECTIONS, FULLSCREEN, VSYNC }

const ROW_NAMES: PackedStringArray = ["GRAPHICS", "REFLECTIONS", "FULL SCREEN", "V-SYNC"]
const REFLECTIONS_NOTE: String = "Puddles mirror the players and the stadium. Off is a little faster. LOW graphics never has them."
## What each level of GRAPHICS is, said under the lines.
const QUALITY_NOTES: PackedStringArray = [
	"FOR A SLOWER GRAPHICS CARD: PLAINER SHADOWS, NO SOFT SHADE",
	"SOFT SHADOWS AND SHADE WHERE BODIES MEET THE TURF",
	"THE SAME, DRAWN AT FULL SIZE"]
const PANEL_SIZE: Vector2 = Vector2(640.0, 250.0)
const ROW_HEIGHT: float = 62.0
const DIM: Color = Color(0.86, 0.9, 1.0)

var row: Row = Row.QUALITY
## Up and taking buttons: not so while it fades out.
var is_open: bool = false

var _font: SystemFont
var _names: Array[Label] = []
var _values: Array[Label] = []
var _backs: Array[Panel] = []
var _note: Label
## The sticks held over right now, by gamepad and way.
var _held: Dictionary[String, bool] = {}


func setup(font: SystemFont) -> void:
	_font = font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	var scrim: ColorRect = ColorRect.new()
	scrim.color = TeamSelect.SCRIM_COLOR
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 22)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	column.add_child(_label("OPTIONS", 58, Color.WHITE, 12))
	var holder: CenterContainer = CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_build_panel())
	column.add_child(holder)
	_note = _label("", 24, MainMenu.GOLD, 8)
	_note.custom_minimum_size = Vector2(900.0, 40.0)
	column.add_child(_note)
	var hint: PromptLine = PromptLine.new(22, Color.WHITE, 6)
	hint.font = _font
	hint.custom_minimum_size = Vector2(0.0, 30.0)
	hint.text = "UP / DOWN  CHOOSE          LEFT / RIGHT  CHANGE          (B)  BACK"
	column.add_child(hint)


## Shows the screen, on its first line.
func open() -> void:
	_held.clear()
	Settings.load_saved()
	Settings.read_window()
	row = Row.QUALITY
	is_open = true
	visible = true
	_refresh()


## Fades the screen out and writes the settings down.
func close() -> void:
	is_open = false
	Settings.save()
	ScreenFade.pop(self, false)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if _pressed(event, &"ui_up"):
		_step(-1)
	elif _pressed(event, &"ui_down"):
		_step(1)
	elif _pressed(event, &"ui_left"):
		change(-1)
	elif _pressed(event, &"ui_right") or event.is_action_pressed(&"confirm") or event.is_action_pressed(&"ui_accept"):
		change(1)
	elif event.is_action_pressed(&"back") or event.is_action_pressed(&"ui_cancel"):
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


## A stick held over sends one event after another: only the first one of each
## gamepad counts.
func _pressed(event: InputEvent, action: StringName) -> bool:
	if not event is InputEventJoypadMotion:
		return event.is_action_pressed(action)
	if not event.is_action(action):
		return false
	var key: String = "%d/%s" % [event.device, action]
	var down: bool = event.is_action_pressed(action)
	var was: bool = _held.get(key, false)
	_held[key] = down
	return down and not was


func _step(by: int) -> void:
	row = posmod(int(row) + by, Row.size()) as Row
	_refresh()
	moved.emit()


## Changes the line the person is on, `by` one step either way, and makes it so.
func change(by: int) -> void:
	match row:
		Row.QUALITY:
			Settings.quality = posmod(int(Settings.quality) + by, Settings.Quality.size()) as Settings.Quality
			Settings.apply_quality(get_viewport(), null)
		Row.REFLECTIONS:
			Settings.reflections = not Settings.reflections
		Row.FULLSCREEN:
			Settings.fullscreen = not Settings.fullscreen
			Settings.window_set = true
			Settings.apply_window()
		Row.VSYNC:
			Settings.vsync = not Settings.vsync
			Settings.window_set = true
			Settings.apply_window()
	_refresh()
	moved.emit()


func _refresh() -> void:
	var values: PackedStringArray = [
		Settings.QUALITY_NAMES[Settings.quality],
		"ON" if Settings.reflections else "OFF",
		"ON" if Settings.fullscreen else "OFF",
		"ON" if Settings.vsync else "OFF"]
	for i: int in Row.size():
		var on: bool = i == int(row)
		_values[i].text = "<   %s   >" % values[i] if on else values[i]
		_names[i].add_theme_color_override(&"font_color", Color.WHITE if on else DIM)
		_values[i].add_theme_color_override(&"font_color", MainMenu.GOLD if on else DIM)
		_backs[i].visible = on
	_note.text = QUALITY_NOTES[Settings.quality] if row == Row.QUALITY else (REFLECTIONS_NOTE if row == Row.REFLECTIONS else "")


# --- Building blocks -----------------------------------------------------------------

func _build_panel() -> Panel:
	var panel: Panel = Panel.new()
	panel.custom_minimum_size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = TeamSelect.PANEL_COLOR
	style.border_color = Color.WHITE
	style.set_border_width_all(5)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override(&"panel", style)
	var top: float = (PANEL_SIZE.y - ROW_HEIGHT * float(Row.size())) * 0.5
	for i: int in Row.size():
		var back: Panel = Panel.new()
		var lit: StyleBoxFlat = StyleBoxFlat.new()
		lit.bg_color = Color(MainMenu.BUTTON_HOVER_COLOR, 0.55)
		lit.set_corner_radius_all(8)
		back.add_theme_stylebox_override(&"panel", lit)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.position = Vector2(16.0, top + ROW_HEIGHT * float(i) + 4.0)
		back.size = Vector2(PANEL_SIZE.x - 32.0, ROW_HEIGHT - 8.0)
		panel.add_child(back)
		_backs.append(back)
		var name_label: Label = _label(ROW_NAMES[i], 34, Color.WHITE, 8)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.position = Vector2(36.0, top + ROW_HEIGHT * float(i))
		name_label.size = Vector2(PANEL_SIZE.x * 0.5, ROW_HEIGHT)
		panel.add_child(name_label)
		_names.append(name_label)
		var value_label: Label = _label("", 34, Color.WHITE, 8)
		value_label.position = Vector2(PANEL_SIZE.x * 0.5, top + ROW_HEIGHT * float(i))
		value_label.size = Vector2(PANEL_SIZE.x * 0.5 - 28.0, ROW_HEIGHT)
		panel.add_child(value_label)
		_values.append(value_label)
	return panel


func _label(text: String, font_size: int, color: Color, outline: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override(&"font", _font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	if outline > 0:
		label.add_theme_color_override(&"font_outline_color", MainMenu.OUTLINE)
		label.add_theme_constant_override(&"outline_size", outline)
	return label
