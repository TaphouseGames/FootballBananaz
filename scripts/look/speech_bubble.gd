class_name SpeechBubble
extends RefCounted
## The comic-book speech bubble shown over a player who is saying something
## (Player._update_bubble): white with a heavy black outline, a tail down to
## the speaker, a hard drop shadow and one, two or three dots. Drawn here once,
## so there is no picture to keep in step with it.

const WIDTH: int = 256
const HEIGHT: int = 208
## The balloon: its middle and its radii, a little squarer than an ellipse.
const MIDDLE: Vector2 = Vector2(128.0, 84.0)
const RADII: Vector2 = Vector2(104.0, 62.0)
const SQUARENESS: float = 2.6
## The tail, down and to the left: to the speaker, whom the bubble sits beside.
const TAIL: Array[Vector2] = [Vector2(70.0, 124.0), Vector2(118.0, 132.0), Vector2(40.0, 196.0)]
const OUTLINE: float = 9.0
const SHADOW: Vector2 = Vector2(9.0, 9.0)
const DOT_RADIUS: float = 13.0
const DOT_GAP: float = 46.0
const INK: Color = Color(0.07, 0.07, 0.1)
const PAPER: Color = Color(1.0, 1.0, 1.0)
const SHADOW_INK: Color = Color(0.07, 0.07, 0.1, 0.45)

static var _frames: Array[Texture2D] = []


## Draws the pictures made in script (the bubbles here, and the disc of the
## button badges) ahead of time. Drawing the bubbles takes about half a second:
## left to the first line a player says, that is a freeze in the middle of a
## play. Called while a screen is loading (the main menu, and a match that was
## started without it).
static func warm() -> void:
	frames()
	ButtonBadge.disc_texture()


## The bubble with one, two and three dots.
static func frames() -> Array[Texture2D]:
	if _frames.is_empty():
		for dots: int in [1, 2, 3]:
			_frames.append(_draw(dots))
	return _frames


## How far `at` is outside the bubble's shape, balloon and tail (negative
## inside), in pixels more or less.
static func _outside(at: Vector2) -> float:
	var rel: Vector2 = (at - MIDDLE) / RADII
	var reach: float = pow(pow(absf(rel.x), SQUARENESS) + pow(absf(rel.y), SQUARENESS), 1.0 / SQUARENESS)
	var balloon: float = (reach - 1.0) * minf(RADII.x, RADII.y)
	return minf(balloon, _outside_triangle(at))


static func _outside_triangle(at: Vector2) -> float:
	var centre: Vector2 = (TAIL[0] + TAIL[1] + TAIL[2]) / 3.0
	var worst: float = -INF
	for i: int in 3:
		var a: Vector2 = TAIL[i]
		var edge: Vector2 = (TAIL[(i + 1) % 3] - a).normalized()
		# How far to one side of this edge; the side the middle of the tail is on
		# is the inside, whichever way round the corners are given.
		var side: float = edge.x * (at.y - a.y) - edge.y * (at.x - a.x)
		var inside: float = edge.x * (centre.y - a.y) - edge.y * (centre.x - a.x)
		worst = maxf(worst, -side * signf(inside))
	return worst


static func _draw(dots: int) -> Texture2D:
	var image: Image = Image.create(WIDTH, HEIGHT, true, Image.FORMAT_RGBA8)
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var at: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			var away: float = _outside(at)
			var color: Color = Color(0.0, 0.0, 0.0, 0.0)
			# The shadow first, then the ink of the outline, then the paper.
			var shade: float = clampf(0.5 - (_outside(at - SHADOW) - OUTLINE), 0.0, 1.0)
			if shade > 0.0:
				color = Color(SHADOW_INK.r, SHADOW_INK.g, SHADOW_INK.b, SHADOW_INK.a * shade)
			var ink: float = clampf(0.5 - (away - OUTLINE), 0.0, 1.0)
			if ink > 0.0:
				color = color.lerp(Color(INK.r, INK.g, INK.b, 1.0), ink)
				color.a = maxf(color.a, ink)
			var paper: float = clampf(0.5 - away, 0.0, 1.0)
			if paper > 0.0:
				color = color.lerp(PAPER, paper)
			for i: int in dots:
				var dot: Vector2 = MIDDLE + Vector2((float(i) - 1.0) * DOT_GAP, 0.0)
				var in_dot: float = clampf(0.5 - (at.distance_to(dot) - DOT_RADIUS), 0.0, 1.0)
				if in_dot > 0.0:
					color = color.lerp(INK, in_dot)
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
