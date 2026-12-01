class_name ButtonBadge
extends RefCounted
## A gamepad button drawn as the audible menu draws it: a face button is its
## letter on a disc of its colour, any other (LB, RT, LS) its name on a grey key.
## One look for every prompt, on screen (PromptLine) and over the field (Badge3D).

## Pixels across the disc texture of the badges over the field.
const TEXTURE_SIZE: int = 128

static var _disc: ImageTexture


## The badge of `button` ("A", "LB"...), `size` pixels tall.
static func of(button: String, size: float = 22.0) -> Control:
	var slot: int = HumanController.PAD_LABELS.find(button)
	if slot >= 0:
		return disc(button, HumanController.PAD_COLORS[slot], size)
	return key(button, size)


## A round button: `text` on a disc of `color`.
static func disc(text: String, color: Color, size: float = 22.0) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(size, size)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = AudibleMenu.box(color.darkened(0.25), ceili(size * 0.5))
	style.border_color = color.lightened(0.3)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override(&"panel", style)
	var letter: Label = AudibleMenu.text_label(roundi(size * 0.6), Color.WHITE)
	letter.text = text
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(letter)
	return panel


## A shoulder button, trigger or stick: its name on a grey key.
static func key(text: String, size: float = 22.0) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(0.0, size)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = AudibleMenu.box(AudibleMenu.KEY_COLOR, 4)
	style.border_color = AudibleMenu.EDGE_COLOR
	style.set_border_width_all(1)
	style.content_margin_left = size * 0.27
	style.content_margin_right = size * 0.27
	panel.add_theme_stylebox_override(&"panel", style)
	var label: Label = AudibleMenu.text_label(roundi(size * 0.6), Color.WHITE)
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


## The disc of a badge over the field, in white to be tinted with the button's
## colour: darker in the middle, a bright rim and a dark edge round it, as the
## disc on screen has.
static func disc_texture() -> Texture2D:
	if _disc != null:
		return _disc
	var image: Image = Image.create(TEXTURE_SIZE, TEXTURE_SIZE, true, Image.FORMAT_RGBA8)
	var middle: float = float(TEXTURE_SIZE) * 0.5
	var edge: float = middle - 1.0
	var rim: float = edge - 5.0
	var fill: float = rim - 8.0
	for y: int in TEXTURE_SIZE:
		for x: int in TEXTURE_SIZE:
			var from_middle: float = Vector2(float(x) + 0.5 - middle, float(y) + 0.5 - middle).length()
			var shade: float = lerpf(0.72, 1.0, clampf(from_middle - fill + 0.5, 0.0, 1.0))
			shade = lerpf(shade, 0.08, clampf(from_middle - rim + 0.5, 0.0, 1.0))
			image.set_pixel(x, y, Color(shade, shade, shade, clampf(edge - from_middle + 0.5, 0.0, 1.0)))
	image.generate_mipmaps()
	_disc = ImageTexture.create_from_image(image)
	return _disc
