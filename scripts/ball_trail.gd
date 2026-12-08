class_name BallTrail
extends MeshInstance3D
## The streak a pass or a kick draws behind it: a ribbon through the last places
## the ball was drawn at, turned to face the camera, widest and brightest at the
## ball and gone a moment behind it. Nothing for a ball that is held, tossed or
## on the loose; when a flight ends what is drawn fades where it is.
## Ball makes one, where something is drawn at all.

## Seconds a place of the ball stays in the streak.
const LIFE: float = 0.26
## Width at the ball, in yards.
const WIDTH: float = 0.16
## Yards the ball has to move before the next place is kept.
const STEP: float = 0.12
const COLOR: Color = Color(1.0, 0.97, 0.86)
## How strong it is at the ball (0..1).
const PEAK: float = 0.45

var ball: Ball

var _points: PackedVector3Array = PackedVector3Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _ribbon: ImmediateMesh = ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _ribbon
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = 1
	material_override = material


func _process(delta: float) -> void:
	for i: int in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > LIFE:
		_ages.remove_at(0)
		_points.remove_at(0)
	if ball != null and ball.throws_a_streak():
		# Where the ball is drawn this frame, between two ticks.
		var at: Vector3 = ball.visual.get_global_transform_interpolated().origin
		if _points.is_empty() or _points[_points.size() - 1].distance_to(at) >= STEP:
			_points.append(at)
			_ages.append(0.0)
	_draw()


## Takes away what is drawn: the ball has been put somewhere else.
func clear() -> void:
	_points.clear()
	_ages.clear()
	_ribbon.clear_surfaces()


func _draw() -> void:
	_ribbon.clear_surfaces()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _points.size() < 2 or camera == null:
		return
	var eye: Vector3 = camera.global_position
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in _points.size():
		var along: Vector3 = _points[mini(i + 1, _points.size() - 1)] - _points[maxi(i - 1, 0)]
		var side: Vector3 = along.cross(eye - _points[i])
		side = side.normalized() if side.length_squared() > 0.000001 else Vector3.UP
		var fresh: float = clampf(1.0 - _ages[i] / LIFE, 0.0, 1.0)
		var half: float = WIDTH * 0.5 * fresh
		var color: Color = Color(COLOR, PEAK * fresh * fresh)
		_ribbon.surface_set_color(color)
		_ribbon.surface_add_vertex(_points[i] + side * half)
		_ribbon.surface_set_color(color)
		_ribbon.surface_add_vertex(_points[i] - side * half)
	_ribbon.surface_end()
