class_name ComicBanner
extends Control
## The headline that comes up over the game (KICKOFF, 30 SECOND WARNING,
## HALFTIME ...), drawn like a panel of an old superhero comic: a jagged burst
## with printed dots in it, slanted block letters with a thick black edge and
## a shadow, and the line under it in a caption box. It pops in.
## Hud.show_banner() and hide_banner() drive it.

## The burst, the letters and the letters' shadow, one set per headline (by
## its text, so the same headline always looks the same).
const PALETTES: Array[Array] = [
	[Color(1.0, 0.84, 0.1), Color(0.93, 0.14, 0.12), Color(0.35, 0.03, 0.05)],
	[Color(0.93, 0.16, 0.13), Color(1.0, 0.88, 0.15), Color(0.3, 0.05, 0.02)],
	[Color(0.15, 0.62, 0.95), Color(1.0, 0.9, 0.2), Color(0.04, 0.12, 0.35)],
]
const INK: Color = Color(0.05, 0.04, 0.06)
const CAPTION_PAPER: Color = Color(1.0, 0.95, 0.68)
## Where the headline's middle is, up from the middle of the screen, and the
## caption's, in the game's 720 lines.
const HEADLINE_UP: float = 216.0
const CAPTION_UP: float = 130.0
## The size of the letters, the most of the screen's width they take, and how
## far they lean and tilt.
const HEADLINE_SIZE: int = 84
const MOST_WIDTH: float = 0.58
const LEAN: float = 0.2
const TILT: float = -0.05
const CAPTION_SIZE: int = 24
const SPIKES: int = 22
## Seconds the pop takes, and how far past its size it goes on the way.
const POP_TIME: float = 0.28
const POP_OVER: float = 1.18

var _headline: String = ""
var _caption: String = ""
var _font: FontVariation
var _caption_font: SystemFont
## 0 as it starts to pop in, 1 once it is there.
var _pop: float = 1.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var block: SystemFont = SystemFont.new()
	block.font_names = PackedStringArray(["Impact", "Haettenschweiler", "Arial Black"])
	_font = FontVariation.new()
	_font.base_font = block
	_font.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-LEAN, 1.0), Vector2.ZERO)
	_caption_font = SystemFont.new()
	_caption_font.font_names = PackedStringArray(["Comic Sans MS", "Arial Black", "Impact"])
	_caption_font.font_weight = 700
	visible = false
	resized.connect(queue_redraw)


## Puts `headline` up with `caption` under it (either may be empty), popping
## in if the headline is a new one.
func show_text(headline: String, caption: String) -> void:
	var fresh: bool = headline != _headline or not visible
	_headline = headline
	_caption = caption
	visible = headline != "" or caption != ""
	if fresh and visible:
		if _tween != null:
			_tween.kill()
		_pop = 0.0
		_tween = create_tween()
		_tween.tween_method(_set_pop, 0.0, 1.0, POP_TIME)
	queue_redraw()


func hide_text() -> void:
	visible = false
	_headline = ""
	_caption = ""


func _set_pop(to: float) -> void:
	_pop = to
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = Vector2(size.x * 0.5, size.y * 0.5 - HEADLINE_UP)
	# Up to past its size, then back: the pop.
	var grown: float = lerpf(0.3, POP_OVER, _pop / 0.7) if _pop < 0.7 else lerpf(POP_OVER, 1.0, (_pop - 0.7) / 0.3)
	if _headline != "":
		var palette: Array = PALETTES[absi(hash(_headline)) % PALETTES.size()]
		var font_size: int = HEADLINE_SIZE
		var wide: float = _font.get_string_size(_headline, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var most: float = size.x * MOST_WIDTH
		if wide > most:
			font_size = int(float(font_size) * most / wide)
			wide = _font.get_string_size(_headline, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var reach: Vector2 = Vector2(wide * 0.5 + float(font_size) * 0.85, float(font_size) * 1.05)
		draw_set_transform(middle, TILT * (2.0 - grown), Vector2(grown, grown))
		_burst(reach, palette[0], hash(_headline))
		# The letters: a shadow down and right, a thick black edge, the fill.
		var at: Vector2 = Vector2(-wide * 0.5 + LEAN * float(font_size) * 0.3, float(font_size) * 0.36)
		var edge: int = maxi(font_size / 5, 6)
		var drop: Vector2 = Vector2(float(font_size) * 0.07, float(font_size) * 0.09)
		draw_string_outline(_font, at + drop, _headline, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, edge, palette[2])
		draw_string_outline(_font, at, _headline, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, edge, INK)
		draw_string(_font, at, _headline, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, palette[1])
		# A band of light across the top of the letters, as the old colourists did.
		draw_string(_font, at + Vector2(-1.5, -2.5), _headline, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(1.0, 1.0, 1.0, 0.22))
	if _caption != "":
		var font_size: int = CAPTION_SIZE
		var wide: float = _caption_font.get_string_size(_caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var most: float = size.x * 0.86
		if wide > most:
			font_size = int(float(font_size) * most / wide)
			wide = _caption_font.get_string_size(_caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var box: Rect2 = Rect2(-wide * 0.5 - 18.0, -float(font_size) * 0.85, wide + 36.0, float(font_size) * 1.7)
		draw_set_transform(Vector2(size.x * 0.5, size.y * 0.5 - CAPTION_UP), 0.012, Vector2(minf(grown, 1.0), minf(grown, 1.0)))
		draw_rect(Rect2(box.position + Vector2(5.0, 6.0), box.size), INK)
		draw_rect(box, CAPTION_PAPER)
		draw_rect(box, INK, false, 3.0)
		draw_string(_caption_font, Vector2(-wide * 0.5, float(font_size) * 0.36), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, INK)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The jagged shape behind the letters, `reach` wide and high from its middle:
## its shadow, its black edge, its colour, and printed dots that thin out
## toward the top left. `seed_value` settles how uneven the spikes are.
func _burst(reach: Vector2, color: Color, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in SPIKES * 2:
		var angle: float = TAU * float(i) / float(SPIKES * 2)
		var out: float = rng.randf_range(1.2, 1.42) if i % 2 == 0 else rng.randf_range(0.96, 1.04)
		points.append(Vector2(cos(angle) * reach.x, sin(angle) * reach.y) * out)
	var shadow: PackedVector2Array = PackedVector2Array()
	var edge: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		shadow.append(point * 1.04 + Vector2(9.0, 11.0))
		edge.append(point * 1.04 + point.normalized() * 5.0)
	draw_colored_polygon(shadow, Color(INK, 0.55))
	draw_colored_polygon(edge, INK)
	draw_colored_polygon(points, color)
	# A paler middle.
	var inner: PackedVector2Array = PackedVector2Array()
	for i: int in 32:
		var angle: float = TAU * float(i) / 32.0
		inner.append(Vector2(cos(angle) * reach.x, sin(angle) * reach.y) * 0.8)
	draw_colored_polygon(inner, color.lightened(0.28))
	# Printer's dots, inside the smooth part of the shape only.
	var step: float = 11.0
	var dot_color: Color = Color(color.darkened(0.35), 0.5)
	var y: float = -reach.y
	var row: int = 0
	while y < reach.y:
		var x: float = -reach.x + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < reach.x:
			var inside: float = Vector2(x / reach.x, y / reach.y).length()
			if inside < 0.9:
				# Bigger toward the bottom right.
				var share: float = clampf((x / reach.x + y / reach.y) * 0.5 + 0.35, 0.0, 1.0)
				if share > 0.08:
					draw_circle(Vector2(x, y), step * 0.42 * share, dot_color)
			x += step
		y += step * 0.86
		row += 1
