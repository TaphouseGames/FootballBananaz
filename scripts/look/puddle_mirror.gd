class_name PuddleMirror
extends Node
## What the puddles show: the match seen by a second camera that is the
## game's own mirrored in the ground, drawn at a share of the screen's size
## into a picture the turf's shader lays on the standing water (turf.gdshader,
## `mirror_tex`). Only while there are puddles, and not on the lowest quality:
## it draws the players, the stadium and the sky a second time. The crowd is
## left out of it (far too many, and from the field's puddles hardly seen).

## The mirror's picture is this share of the screen's width and height.
const SHARE: float = 0.5
## There are puddles to speak of from this much of them (Conditions.puddles).
const FROM: float = 0.02
## The crowd is drawn on this layer alone, which the mirror's camera leaves out.
const CROWD_LAYER: int = 2
## Names and other lettering that hangs in the air goes on this one, likewise.
const LABEL_LAYER: int = 4

## Off: nothing is mirrored whatever the weather (tests/stadium_perf.gd
## measures what the mirror costs with it).
static var enabled: bool = true

## Drawing now.
var active: bool = false
var view: SubViewport
var camera: Camera3D
var _game: Game


func setup(game: Game) -> void:
	_game = game
	# After the camera rig has moved the game's camera for the frame.
	process_priority = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	view = SubViewport.new()
	view.name = "PuddleMirrorView"
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size = 0
	add_child(view)
	camera = Camera3D.new()
	camera.cull_mask = 0xFFFFF & ~CROWD_LAYER & ~LABEL_LAYER
	view.add_child(camera)


## Where a camera at `seen` stands and looks when mirrored in the ground (the
## plane y = 0). Its picture is the mirror image upside down: a camera cannot
## be left-handed, so its up is turned over, and the shader reads the picture
## from the bottom up.
static func mirrored(seen: Transform3D) -> Transform3D:
	var flip: Vector3 = Vector3(1.0, -1.0, 1.0)
	return Transform3D(Basis(seen.basis.x * flip, -(seen.basis.y * flip), seen.basis.z * flip), seen.origin * flip)


func _process(_delta: float) -> void:
	if _game == null or _game.conditions == null or _game.field == null or _game.camera_rig == null:
		return
	var wanted: bool = enabled and Settings.reflections and _game.conditions.puddles > FROM and Settings.quality != Settings.Quality.LOW
	if wanted != active:
		active = wanted
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
		_game.field.turf_material.set_shader_parameter(&"mirror_on", 1.0 if active else 0.0)
		if active:
			view.world_3d = _game.get_viewport().world_3d
			_game.field.turf_material.set_shader_parameter(&"mirror_tex", view.get_texture())
			_hide_crowd()
	if not active:
		return
	var seen: Camera3D = _game.camera_rig.camera
	var size: Vector2i = Vector2i(Vector2(_game.get_viewport().get_visible_rect().size) * SHARE).max(Vector2i(64, 64))
	if view.size != size:
		view.size = size
	camera.global_transform = mirrored(seen.global_transform)
	camera.fov = seen.fov
	camera.near = seen.near
	camera.far = seen.far
	camera.keep_aspect = seen.keep_aspect


## The crowd's pieces go onto a layer of their own, which the game's camera
## draws and the mirror's does not.
func _hide_crowd() -> void:
	var crowd: Node = _game.field.stadium.find_child("Crowd", true, false)
	if crowd == null:
		return
	for piece: Node in crowd.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).layers = CROWD_LAYER
	# No names upside down in the water. (The scoreboard's are in the crowd's
	# stands or on the wall: those may be mirrored.)
	if _game.play_controller != null:
		for player: Player in _game.play_controller.players:
			for label: Node in player.find_children("*", "Label3D", true, false):
				(label as Label3D).layers = LABEL_LAYER
