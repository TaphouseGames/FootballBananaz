class_name PromptLine
extends HBoxContainer
## A line of prompt text in which every button written in brackets, "(A)" or
## "(LB/RB)", is drawn as its badge (ButtonBadge) and the rest as words. Used
## as a Label is: set `text`.

var text: String = "": set = set_text
var font_size: int = 18
var color: Color = Color.WHITE: set = set_color
var outline: int = 6
## The font of the words, when it is not the default one.
var font: Font

static var _button: RegEx
var _words: Array[Label] = []


func _init(p_font_size: int = 18, p_color: Color = Color.WHITE, p_outline: int = 6) -> void:
	font_size = p_font_size
	color = p_color
	outline = p_outline
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", maxi(roundi(float(font_size) * 0.2), 3))


func set_color(value: Color) -> void:
	color = value
	for label: Label in _words:
		label.add_theme_color_override(&"font_color", color)


func set_text(value: String) -> void:
	if value == text:
		return
	text = value
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_words.clear()
	if _button == null:
		_button = RegEx.create_from_string("\\(([A-Z]{1,2}(?:/[A-Z]{1,2})*)\\)")
	var at: int = 0
	for found: RegExMatch in _button.search_all(text):
		_add_words(text.substr(at, found.get_start() - at), true)
		for button: String in found.get_string(1).split("/"):
			add_child(ButtonBadge.of(button, float(font_size) * 1.3))
		at = found.get_end()
	_add_words(text.substr(at), false)


## The words between two buttons. The gap from a badge to its word is the
## row's own, so the spaces written there are not drawn as well; a run of
## spaces before the next button (`button_next`) parts one prompt from the
## next and is kept.
func _add_words(words: String, button_next: bool) -> void:
	var gap: int = words.length() - words.strip_edges(false, true).length()
	words = words.strip_edges()
	if words != "":
		_add_label(words)
	if button_next and gap >= 3 and get_child_count() > 0:
		var space: Control = Control.new()
		space.custom_minimum_size = Vector2(float(gap * font_size) * 0.28, 0.0)
		space.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(space)


func _add_label(words: String) -> void:
	var label: Label = Label.new()
	label.text = words
	if font != null:
		label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", outline)
	add_child(label)
	_words.append(label)
