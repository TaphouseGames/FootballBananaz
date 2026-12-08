class_name AdArt
extends Control
## One advertisement of the boards on the wall, drawn into its cell of the
## picture Stadium bakes them into (Stadium._bake_ads): a background in the
## sponsor's two colours with a pattern on it, the sponsor's badge (a shape
## with its initials in it), its name as big as fits and a line of small print
## under that. The board's shader (ad_board.gdshader) does what moves.
##
## An ad is a Dictionary: `name`, `tag` (the small print), `mono` (the badge's
## initials), `bg` and `bg2` (the background, top and bottom), `ink` (the name),
## `accent` (badge, small print, frame), `style` (Style), `badge` (Badge) and
## `motion` (Motion, which the shader reads). `bare` with Style.TICKER: the
## name alone, as big as the cell.

## What is behind the writing.
enum Style { PLAIN, STRIPES, SPLIT, BURST, TICKER }
## The shape of the badge.
enum Badge { CIRCLE, SHIELD, DIAMOND, HEXAGON, STAR }
## What the board's shader does with the ad: a shine that crosses it, the
## whole of it running sideways (only for Style.TICKER, which is made to), a
## slow beat of its brightness, or arrows running along its edges.
enum Motion { SHINE, MARQUEE, PULSE, CHEVRONS }

var ad: Dictionary = {}
var font: Font


func _draw() -> void:
	var cell: Vector2 = size
	var bg: Color = ad.get("bg", Color(0.1, 0.1, 0.14))
	var bg2: Color = ad.get("bg2", bg.darkened(0.35))
	var ink: Color = ad.get("ink", Color.WHITE)
	var accent: Color = ad.get("accent", Color(1.0, 0.8, 0.2))
	var style: Style = ad.get("style", Style.PLAIN)
	var text: String = ad.get("name", "")
	var tag: String = ad.get("tag", "")

	# The background: one colour over another.
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(cell.x, 0.0), cell, Vector2(0.0, cell.y)]),
		PackedColorArray([bg, bg, bg2, bg2]))

	if style == Style.TICKER:
		# Made to run sideways and meet itself at the cell's edge: the words in
		# the middle, arrows at both ends, nothing that would show the join.
		if ad.get("bare", false):
			_fit(text, Rect2(cell.x * 0.03, cell.y * 0.08, cell.x * 0.94, cell.y * 0.84), ink, Color(0.0, 0.0, 0.0, 0.0))
			return
		var arrows: float = cell.y * 0.5
		for i: int in 3:
			_chevron(Vector2(cell.x * 0.04 + float(i) * arrows * 0.55, cell.y * 0.5), arrows * 0.6, accent)
			_chevron(Vector2(cell.x * 0.96 - arrows * 0.5 - float(2 - i) * arrows * 0.55, cell.y * 0.5), arrows * 0.6, accent)
		_fit(text, Rect2(cell.x * 0.2, cell.y * 0.12, cell.x * 0.6, cell.y * 0.76), ink, bg2.darkened(0.5))
		return

	var badge_at: Vector2 = Vector2(cell.y * 0.56, cell.y * 0.5)
	var badge_size: float = cell.y * 0.37
	match style:
		Style.STRIPES:
			# Slanted bands, lighter than what they lie on.
			var band: float = cell.y * 0.42
			var x: float = -cell.y
			while x < cell.x + cell.y:
				draw_polygon(
					PackedVector2Array([Vector2(x, cell.y), Vector2(x + band * 0.5, cell.y), Vector2(x + band * 0.5 + cell.y * 0.6, 0.0), Vector2(x + cell.y * 0.6, 0.0)]),
					PackedColorArray([Color(1.0, 1.0, 1.0, 0.07)]))
				x += band
		Style.SPLIT:
			# The badge's end in the accent's colour, cut off at a slant.
			var cut: float = cell.y * 1.25
			draw_polygon(
				PackedVector2Array([Vector2.ZERO, Vector2(cut, 0.0), Vector2(cut - cell.y * 0.35, cell.y), Vector2(0.0, cell.y)]),
				PackedColorArray([accent.darkened(0.1)]))
			draw_line(Vector2(cut + 10.0, 0.0), Vector2(cut - cell.y * 0.35 + 10.0, cell.y), Color(accent, 0.7), 5.0, true)
		Style.BURST:
			# Rays out from behind the badge.
			var rays: int = 18
			for i: int in rays:
				if i % 2 == 1:
					continue
				var a0: float = TAU * float(i) / float(rays)
				var a1: float = TAU * float(i + 1) / float(rays)
				draw_polygon(
					PackedVector2Array([badge_at, badge_at + Vector2.from_angle(a0) * cell.x, badge_at + Vector2.from_angle(a1) * cell.x]),
					PackedColorArray([Color(1.0, 1.0, 1.0, 0.09)]))

	# A thin frame, a little in from the edge.
	draw_rect(Rect2(Vector2(6.0, 6.0), cell - Vector2(12.0, 12.0)), Color(accent, 0.75), false, 3.0)

	var on_accent: bool = style == Style.SPLIT
	_badge(ad.get("badge", Badge.CIRCLE), badge_at, badge_size, bg2.darkened(0.2) if on_accent else accent, ink if on_accent else bg2.darkened(0.3), ad.get("mono", ""))

	var left: float = cell.y * (1.38 if on_accent else 1.12)
	var room: float = cell.x - left - cell.y * 0.14
	if tag == "":
		_fit(text, Rect2(left, cell.y * 0.14, room, cell.y * 0.72), ink, bg2.darkened(0.5))
	else:
		_fit(text, Rect2(left, cell.y * 0.1, room, cell.y * 0.52), ink, bg2.darkened(0.5))
		_fit(tag, Rect2(left, cell.y * 0.64, room, cell.y * 0.24), accent, Color(0.0, 0.0, 0.0, 0.0))


## `text` as big as fits `box`, in the middle of it, with a dark edge round
## the letters when `edge` is not clear.
func _fit(text: String, box: Rect2, color: Color, edge: Color) -> void:
	if text == "" or font == null:
		return
	var trial: int = 100
	var measured: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, trial)
	# Capitals only: they stand on the line and fill about 0.72 of the size.
	var font_size: int = maxi(int(float(trial) * minf(box.size.x / maxf(measured.x, 1.0), box.size.y / (float(trial) * 0.76))), 8)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var at: Vector2 = Vector2(box.position.x + (box.size.x - width) * 0.5, box.position.y + box.size.y * 0.5 + float(font_size) * 0.36)
	if edge.a > 0.0:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, maxi(font_size / 7, 3), edge)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


## The sponsor's badge: `shape` in `fill` with a ring in `ink` and the
## initials `mono` in the middle.
func _badge(shape: Badge, at: Vector2, radius: float, fill: Color, ink: Color, mono: String) -> void:
	var outline: PackedVector2Array = _shape(shape, at, radius)
	draw_colored_polygon(_shape(shape, at, radius + 7.0), ink)
	draw_colored_polygon(outline, fill)
	draw_polyline(_closed(_shape(shape, at, radius * 0.84)), Color(ink, 0.55), 3.0, true)
	if mono != "":
		var reach: float = radius * (1.05 if shape != Badge.STAR else 0.7)
		_fit(mono, Rect2(at - Vector2(reach, reach * 0.62), Vector2(reach * 2.0, reach * 1.24)), ink, Color(0.0, 0.0, 0.0, 0.0))


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	points.append(points[0])
	return points


func _shape(shape: Badge, at: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	match shape:
		Badge.SHIELD:
			for corner: Vector2 in [Vector2(-0.86, -0.92), Vector2(0.86, -0.92), Vector2(0.86, 0.12), Vector2(0.48, 0.7), Vector2(0.0, 1.0), Vector2(-0.48, 0.7), Vector2(-0.86, 0.12)]:
				points.append(at + corner * radius)
		Badge.DIAMOND:
			for corner: Vector2 in [Vector2(0.0, -1.0), Vector2(1.18, 0.0), Vector2(0.0, 1.0), Vector2(-1.18, 0.0)]:
				points.append(at + corner * radius)
		Badge.HEXAGON:
			for i: int in 6:
				points.append(at + Vector2.from_angle(TAU * float(i) / 6.0) * radius * 1.06)
		Badge.STAR:
			for i: int in 10:
				points.append(at + Vector2.from_angle(TAU * float(i) / 10.0 - PI * 0.5) * radius * (1.12 if i % 2 == 0 else 0.58))
		_:
			for i: int in 40:
				points.append(at + Vector2.from_angle(TAU * float(i) / 40.0) * radius)
	return points


## An arrowhead pointing right, `tall` high, its middle at `at`.
func _chevron(at: Vector2, tall: float, color: Color) -> void:
	var thick: float = tall * 0.3
	var half: float = tall * 0.5
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-half * 0.5, -half), at + Vector2(-half * 0.5 + thick, -half), at + Vector2(half * 0.5 + thick, 0.0),
		at + Vector2(-half * 0.5 + thick, half), at + Vector2(-half * 0.5, half), at + Vector2(half * 0.5, 0.0)]), color)
