class_name WeatherIcon
extends Control
## The little picture of the sky on the score bug: the sun or the moon, or a
## cloud with what falls out of it.

const SUN: Color = Color(1.0, 0.84, 0.25)
const MOON: Color = Color(0.86, 0.9, 1.0)
const CLOUD: Color = Color(0.8, 0.83, 0.88)
const DROP: Color = Color(0.5, 0.75, 1.0)
const FLAKE: Color = Color(1.0, 1.0, 1.0)

## What falls (a Conditions.Kind), and whether it is night.
var kind: int = Conditions.Kind.CLEAR
var night: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(30.0, 26.0)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `conditions`: what falls now (not what is only on its way in or out).
func show_conditions(conditions: Conditions) -> void:
	var falls: int = Conditions.Kind.CLEAR
	var most: float = 0.15
	for of: int in [Conditions.Kind.RAIN, Conditions.Kind.HAIL, Conditions.Kind.SNOW]:
		if conditions.amount(of) > most:
			most = conditions.amount(of)
			falls = of
	var dark: bool = conditions.is_night()
	if falls != kind or dark != night:
		kind = falls
		night = dark
		queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	if kind == Conditions.Kind.CLEAR:
		if night:
			draw_circle(middle, 9.0, MOON)
			# The bite out of it, in the colour of the box behind.
			draw_circle(middle + Vector2(4.5, -3.0), 8.0, Scoreboard.CLOCK_COLOR)
		else:
			draw_circle(middle, 6.5, SUN)
			for ray: int in 8:
				var out: Vector2 = Vector2.RIGHT.rotated(TAU * float(ray) / 8.0)
				draw_line(middle + out * 8.5, middle + out * 12.0, SUN, 2.0)
		return
	# A cloud of three puffs on a flat bottom.
	var top: Vector2 = middle + Vector2(0.0, -4.0)
	draw_circle(top + Vector2(-6.0, 1.5), 5.0, CLOUD)
	draw_circle(top + Vector2(0.0, -2.0), 6.5, CLOUD)
	draw_circle(top + Vector2(6.5, 1.5), 4.5, CLOUD)
	draw_rect(Rect2(top + Vector2(-9.0, 1.5), Vector2(18.0, 5.0)), CLOUD)
	for at: int in 3:
		var under: Vector2 = middle + Vector2(-7.0 + 7.0 * float(at), 6.0)
		match kind:
			Conditions.Kind.RAIN:
				draw_line(under + Vector2(1.5, 0.0), under + Vector2(-1.5, 6.0), DROP, 2.0)
			Conditions.Kind.HAIL:
				draw_circle(under + Vector2(0.0, 3.0 + 2.0 * float(at % 2)), 2.2, FLAKE)
			Conditions.Kind.SNOW:
				var flake: Vector2 = under + Vector2(0.0, 3.0 + 2.0 * float(at % 2))
				draw_line(flake + Vector2(-2.5, 0.0), flake + Vector2(2.5, 0.0), FLAKE, 1.5)
				draw_line(flake + Vector2(0.0, -2.5), flake + Vector2(0.0, 2.5), FLAKE, 1.5)
