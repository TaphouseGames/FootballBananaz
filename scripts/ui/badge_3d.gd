class_name Badge3D
extends Node3D
## A gamepad button over the field: its letter on a disc of its colour, as the
## badges on screen are (ButtonBadge), always facing the camera and drawn over
## everything.

## Font size of the letter; its pixel size follows from the disc's.
const LETTER_FONT: int = 64
## How tall the letter's line is against the disc.
const LETTER_SHARE: float = 0.74
## Over everything else that is see-through on the field: the marks and blood
## on the turf (1 and 2), the drawing of a play (3), the name under a player
## (4) and a speech bubble (6). The letter and its outline go over the disc.
const DISC_PRIORITY: int = 7

## Yards across the disc.
@export var diameter: float = 0.8: set = set_diameter
## Where it sits on screen from this node, in yards: x right, y up.
var spot: Vector2 = Vector2.ZERO: set = set_spot
## Times its size, for a moment's swell.
var swell: float = 1.0: set = set_swell
var text: String = ""
var color: Color = Color.WHITE

var _disc: Sprite3D
var _letter: Label3D


func _init() -> void:
	_disc = Sprite3D.new()
	# (Not in the puddles' mirror.)
	_disc.layers = PuddleMirror.LABEL_LAYER
	_disc.texture = ButtonBadge.disc_texture()
	_disc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_disc.no_depth_test = true
	_disc.shaded = false
	_disc.render_priority = DISC_PRIORITY
	add_child(_disc)
	_letter = Label3D.new()
	_letter.layers = PuddleMirror.LABEL_LAYER
	_letter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_letter.no_depth_test = true
	_letter.render_priority = DISC_PRIORITY + 2
	_letter.outline_render_priority = DISC_PRIORITY + 1
	_letter.font_size = LETTER_FONT
	_letter.outline_size = 14
	_letter.outline_modulate = Color(0.05, 0.05, 0.08)
	add_child(_letter)
	_lay_out()


## The button it shows: `p_text` on a disc of `p_color`.
func show_button(p_text: String, p_color: Color) -> void:
	text = p_text
	color = p_color
	_letter.text = p_text
	_disc.modulate = p_color


func set_diameter(value: float) -> void:
	diameter = value
	_lay_out()


func set_spot(value: Vector2) -> void:
	spot = value
	_lay_out()


func set_swell(value: float) -> void:
	swell = value
	_lay_out()


func _lay_out() -> void:
	if _disc == null:
		return
	var across: float = diameter * swell
	_disc.pixel_size = across / float(ButtonBadge.TEXTURE_SIZE)
	_disc.offset = spot / _disc.pixel_size
	_letter.pixel_size = across * LETTER_SHARE / (float(LETTER_FONT) * 1.25)
	_letter.offset = spot / _letter.pixel_size
