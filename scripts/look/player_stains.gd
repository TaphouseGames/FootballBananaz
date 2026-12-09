class_name PlayerStains
extends RefCounted
## The dirt, grass and blood one player's kit picks up over a game, drawn by
## assets/player/stains.gdshaderinc on his own material. Nothing ever comes
## off: by the end whoever was often on the turf is filthy.
##
## Two kinds of stain. The parts of the body that meet the turf in every fall
## (Zone) wear a little more each time. On top of them come single marks: a
## streak from a slide, a patch where he landed, blood from a hit. There is
## room for SPOTS of those; past that the oldest is ground into the part of the
## body it is on, and its place is used again.
##
## Places are on the body as it stands at rest, in shares of his height: x
## across (his left is positive), y back, z up.
## Purely cosmetic, with its own random numbers, so the game plays the same.

enum Zone { KNEES, SHINS, THIGHS, SEAT, BACK, CHEST, SHOULDERS, ARMS }

const ZONES: int = 8
const SPOTS: int = 24
## The side of the body a stain is on (see stain_opt in the shader).
const FRONT: float = -1.0
const REAR: float = 1.0
const ALL_ROUND: float = 0.0
## Seconds a new mark takes to show, and blood takes to dry.
const FADE_IN: float = 0.3
const DRY_TIME: float = 40.0
## How often drying blood is sent to the shader, in seconds.
const DRY_STEP: float = 0.5
## Yards slid on the turf for one streak.
const STREAK_EVERY: float = 1.0
## How much of a mark stays, in the part of the body it was on, when its place
## is used for a new one.
const KEPT: float = 0.3

## How much more soil a fall or a slide leaves in full mud, and how much less
## green.
const MUD_SOIL: float = 2.2
const MUD_GRASS_CUT: float = 0.6

## How muddy the field is, from 0 to 1 (MatchLook sets it: a wet field that
## is not under snow). All players are on the same field.
static var mud: float = 0.0

var _material: ShaderMaterial
var _dirt_rate: float = 1.0
var _blood_rate: float = 1.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

## What the shader reads: the zones first, then the spots.
var _at: PackedVector4Array = PackedVector4Array()
var _axis: PackedVector4Array = PackedVector4Array()
var _mix: PackedVector4Array = PackedVector4Array()
var _opt: PackedVector4Array = PackedVector4Array()
## Per spot: what it comes to once it has faded in, how old it is, and the
## part of the body it is on.
var _full: PackedVector4Array = PackedVector4Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _zone_of: PackedInt32Array = PackedInt32Array()
## 1 once a spot has faded in and its blood, if it has any, is dry.
var _settled: PackedByteArray = PackedByteArray()
var _next_spot: int = 0
var _used_spots: int = 0
## Something is fading in or drying.
var _live: bool = false
var _changed: bool = false
var _since_sent: float = 0.0

var _hip: Vector3
var _neck: Vector3
var _shoulder: Vector3
var _elbow: Vector3
var _wrist: Vector3
var _thigh: Vector3
var _knee: Vector3
var _ankle: Vector3

## The fall he is in: whether it has left its dirt yet, where he was last tick
## and how far he has slid since the last streak.
var _fall_frame: int = -10
var _fall_marked: bool = false
var _last_pos: Vector3 = Vector3.ZERO
var _slid: float = 0.0


func setup(model: PlayerModel, tuning: Tuning) -> void:
	_material = model.kit_material()
	_dirt_rate = tuning.kit_dirt_rate
	_blood_rate = tuning.kit_blood_rate if tuning.blood_enabled else 0.0
	_hip = _joint(model, "Hip")
	_neck = _joint(model, "NeckTwist01")
	_shoulder = _joint(model, "L_Upperarm")
	_elbow = _joint(model, "L_Forearm")
	_wrist = _joint(model, "L_Hand")
	_thigh = _joint(model, "L_Thigh")
	_knee = _joint(model, "L_Calf")
	_ankle = _joint(model, "L_Foot")
	var count: int = ZONES + SPOTS
	_at.resize(count)
	_axis.resize(count)
	_mix.resize(count)
	_opt.resize(count)
	_full.resize(SPOTS)
	_age.resize(SPOTS)
	_zone_of.resize(SPOTS)
	_settled.resize(SPOTS)
	for i: int in count:
		_at[i] = Vector4(0.0, 0.0, 0.0, 0.05)
		_axis[i] = Vector4(0.0, 0.0, 1.0, 1.0)
		_mix[i] = Vector4.ZERO
		_opt[i] = Vector4.ZERO

	var trunk: float = _neck.z - _hip.z
	var arm: Vector3 = _wrist - _elbow
	arm = arm.normalized() if arm.length_squared() > 0.000001 else Vector3.RIGHT
	_zone(Zone.KNEES, Vector3(_knee.x, _knee.y - 0.025, _knee.z), 0.085, Vector3.BACK, 1.25, FRONT * 0.7, true)
	_zone(Zone.SHINS, Vector3(_knee.x, _knee.y - 0.02, lerpf(_knee.z, _ankle.z, 0.5)), 0.06, Vector3.BACK, 2.2, FRONT * 0.8, true)
	_zone(Zone.THIGHS, Vector3(_thigh.x, _thigh.y - 0.03, lerpf(_thigh.z, _knee.z, 0.5)), 0.095, Vector3.BACK, 1.7, FRONT, true)
	_zone(Zone.SEAT, Vector3(0.0, _hip.y + 0.05, _hip.z - 0.03), 0.13, Vector3.RIGHT, 1.5, REAR, false)
	_zone(Zone.BACK, Vector3(0.0, _hip.y + 0.05, _hip.z + trunk * 0.6), 0.15, Vector3.BACK, 1.4, REAR, false)
	_zone(Zone.CHEST, Vector3(0.0, _hip.y - 0.05, _hip.z + trunk * 0.45), 0.15, Vector3.BACK, 1.5, FRONT, false)
	_zone(Zone.SHOULDERS, _shoulder, 0.09, Vector3.RIGHT, 1.2, ALL_ROUND, true)
	_zone(Zone.ARMS, _elbow.lerp(_wrist, 0.3), 0.055, arm, 2.6, ALL_ROUND, true)

	_material.set_shader_parameter(&"stain_top", model.kit_top())
	# How far out his shoulder and his elbow are: snow lies no further out
	# than the upper arm (stains.gdshaderinc).
	_material.set_shader_parameter(&"stain_arm", Vector2(absf(_shoulder.x), maxf(absf(_elbow.x), absf(_shoulder.x) + 0.01)))
	_material.set_shader_parameter(&"stain_count", count)
	_send()


## Every tick he is down, before the animator clears `fall.impact`: the turf
## he lands on and slides over comes off on him. `pos` is where he is.
func follow(fall: PlayerFall, pos: Vector3) -> void:
	var frame: int = Engine.get_physics_frames()
	if frame - _fall_frame > 2:
		# A new fall.
		_fall_marked = false
		_last_pos = pos
		_slid = 0.0
	_fall_frame = frame
	# Flat against the wall he is not on the turf yet.
	if fall.kind == PlayerFall.Kind.SPLAT and fall.stick > 0.0:
		_last_pos = pos
		return
	if fall.impact > 0.0:
		land(fall.kind, fall.on_back, fall.power, fall.impact)
		_fall_marked = true
	elif fall.landed and not _fall_marked:
		# Laid down too softly for an impact: still on the grass.
		land(fall.kind, fall.on_back, fall.power, 0.3)
		_fall_marked = true
	if fall.landed and fall.rise <= 0.0:
		var step: Vector3 = pos - _last_pos
		step.y = 0.0
		slide(step.length(), fall.on_back)
	_last_pos = pos


## He hits the turf, `impact` hard (0..1), on his back or on his front.
func land(kind: PlayerFall.Kind, on_back: bool, power: float, impact: float) -> void:
	var hard: float = (0.35 + 0.65 * clampf(impact, 0.0, 1.0)) * _dirt_rate
	if hard <= 0.0:
		return
	var dive: bool = kind == PlayerFall.Kind.DIVE
	if on_back:
		wear(Zone.BACK, hard * 0.1)
		wear(Zone.SEAT, hard * 0.13)
		wear(Zone.SHOULDERS, hard * 0.06)
		wear(Zone.ARMS, hard * 0.07)
		_soil_spot(REAR, hard, false)
	else:
		wear(Zone.CHEST, hard * (0.16 if dive else 0.1))
		wear(Zone.KNEES, hard * 0.14)
		wear(Zone.THIGHS, hard * (0.12 if dive else 0.07))
		wear(Zone.ARMS, hard * 0.09)
		wear(Zone.SHINS, hard * 0.05)
		_soil_spot(FRONT, hard, dive)
		if dive and power > 0.6:
			# Out of a jump: he ploughs the turf with all of his front.
			_soil_spot(FRONT, hard, true)
	match kind:
		PlayerFall.Kind.LOW:
			# Legs cut out from under him.
			wear(Zone.SHINS, hard * 0.07)
			wear(Zone.KNEES, hard * 0.05)
		PlayerFall.Kind.PANCAKE:
			# Sat down hard.
			wear(Zone.SEAT, hard * 0.1)


## He slides `distance` yards over the turf, lying on his back or his front.
func slide(distance: float, on_back: bool) -> void:
	# A big jump in position is the lineup, not a slide.
	if distance < 0.0005 or distance > 2.0 or _dirt_rate <= 0.0:
		return
	var ground: float = distance * 0.035 * _dirt_rate
	if on_back:
		wear(Zone.BACK, ground)
		wear(Zone.SEAT, ground)
		wear(Zone.SHOULDERS, ground * 0.5)
	else:
		wear(Zone.CHEST, ground)
		wear(Zone.THIGHS, ground)
		wear(Zone.KNEES, ground)
	_slid += distance
	if _slid >= STREAK_EVERY:
		_slid = 0.0
		_soil_spot(REAR if on_back else FRONT, 0.8 * _dirt_rate, true)


## Blood from a hit on him or next to him, `amount` of it (1 is a tackle's
## worth). `to_front` and `to_left` say where it came from as he stands: 1
## from straight ahead, or from his left.
func splash_blood(to_front: float, to_left: float, amount: float) -> void:
	var much: float = clampf(amount, 0.0, 1.5) * _blood_rate
	if much <= 0.02:
		return
	var side: float = ALL_ROUND
	if to_front > 0.25:
		side = FRONT
	elif to_front < -0.25:
		side = REAR
	var marks: int = 1 + int(much * 0.7 + _rng.randf() * 0.5)
	for i: int in marks:
		# From the belt to the collar; now and then on the neck and the face.
		var up: float = _rng.randf_range(_hip.z + 0.02, _neck.z + (0.07 if _rng.randf() < 0.3 else -0.01))
		var across: float = _rng.randf_range(0.0, _shoulder.x * 1.05)
		var left: float = signf(to_left) if absf(to_left) > 0.3 and _rng.randf() < 0.75 else (1.0 if _rng.randf() < 0.5 else -1.0)
		var at: Vector3 = Vector3(across * left, _hip.y + side * 0.05, up)
		var zone: int = Zone.SHOULDERS
		if side == ALL_ROUND:
			# From the side: on the shoulder and the upper arm.
			at = Vector3(left * _shoulder.x, _shoulder.y, _shoulder.z).lerp(Vector3(left * _elbow.x, _elbow.y, _elbow.z), _rng.randf_range(0.0, 0.6))
		elif side == FRONT:
			zone = Zone.CHEST
		else:
			zone = Zone.BACK
		var reach: float = _rng.randf_range(0.035, 0.065) * (0.75 + 0.5 * minf(much, 1.0))
		# Blood runs down a little.
		var run: Vector3 = Vector3(_rng.randf_range(-0.25, 0.25), 0.0, 1.0).normalized()
		var strength: float = clampf(_rng.randf_range(0.6, 1.0) * (0.5 + 0.6 * much), 0.0, 1.0)
		_spot(at, reach, run, _rng.randf_range(1.0, 1.6), Vector3(0.0, 0.0, strength), side, zone)


## A part of the body is rubbed on the turf: `amount` more grass and soil on it.
func wear(zone: Zone, amount: float) -> void:
	if amount <= 0.0:
		return
	var now: Vector4 = _mix[zone]
	# Grass goes on first; soil is ground into what is already green.
	# In the mud it is mostly soil, and it needs no green to hold on to.
	_mix[zone] = Vector4(
		minf(now.x + amount * (0.35 + 0.65 * now.y) + amount * MUD_SOIL * mud, 1.0),
		minf(now.y + amount * (1.0 - MUD_GRASS_CUT * mud), 0.9),
		now.z, now.w)
	_changed = true


## Water washes `share` (0..1) of the soil and the grass off him, and half as
## much of the blood: a slide through a puddle.
func rinse(share: float) -> void:
	var keep: float = 1.0 - clampf(share, 0.0, 1.0)
	var keep_blood: float = 1.0 - clampf(share, 0.0, 1.0) * 0.5
	for zone: int in ZONES:
		_mix[zone] = Vector4(_mix[zone].x * keep, _mix[zone].y * keep, _mix[zone].z * keep_blood, _mix[zone].w)
	for spot: int in SPOTS:
		_full[spot] = Vector4(_full[spot].x * keep, _full[spot].y * keep, _full[spot].z * keep_blood, _full[spot].w)
		var i: int = ZONES + spot
		_mix[i] = Vector4(_mix[i].x * keep, _mix[i].y * keep, _mix[i].z * keep_blood, _mix[i].w)
	_changed = true


## Muddy water thrown over him, `amount` of it (1 is a sheet off a slide
## through a puddle), from where splash_blood's `to_front` and `to_left` say:
## specks and runs of soil on that side of him.
func splash_mud(to_front: float, to_left: float, amount: float) -> void:
	var much: float = clampf(amount, 0.0, 1.5) * _dirt_rate
	if much <= 0.02:
		return
	var side: float = ALL_ROUND
	if to_front > 0.25:
		side = FRONT
	elif to_front < -0.25:
		side = REAR
	for i: int in 2 + int(much * 2.0 + _rng.randf()):
		# From the knees to the collar.
		var up: float = _rng.randf_range(_knee.z, _neck.z)
		var left: float = signf(to_left) if absf(to_left) > 0.3 and _rng.randf() < 0.8 else (1.0 if _rng.randf() < 0.5 else -1.0)
		var at: Vector3 = Vector3(_rng.randf_range(0.0, _shoulder.x) * left, _hip.y + side * 0.05, up)
		var zone: int = Zone.CHEST if side == FRONT else Zone.BACK
		if side == ALL_ROUND:
			at = Vector3(left * _shoulder.x * _rng.randf_range(0.6, 1.0), _hip.y, up)
			zone = Zone.SHOULDERS if up > _hip.z else Zone.THIGHS
		elif up < _hip.z:
			zone = Zone.THIGHS if side == FRONT else Zone.SEAT
		# Muddy water runs down.
		var run: Vector3 = Vector3(_rng.randf_range(-0.2, 0.2), 0.0, 1.0).normalized()
		_spot(at, _rng.randf_range(0.022, 0.045), run, _rng.randf_range(1.2, 2.6), Vector3(clampf(_rng.randf_range(0.45, 0.8) * much, 0.0, 1.0), 0.0, 0.0), side, zone)


## Each frame: new marks fade in, blood dries.
func update(delta: float) -> void:
	if _live:
		_live = false
		var fading: bool = false
		for spot: int in _used_spots:
			if _settled[spot] != 0:
				continue
			var full: Vector4 = _full[spot]
			var age: float = _age[spot] + delta
			_age[spot] = age
			var i: int = ZONES + spot
			var shown: float = smoothstep(0.0, FADE_IN, age)
			_mix[i] = Vector4(full.x * shown, full.y * shown, full.z * shown, full.w)
			var opt: Vector4 = _opt[i]
			opt.z = clampf(age / DRY_TIME, 0.0, 1.0)
			_opt[i] = opt
			if age < FADE_IN:
				fading = true
			# Soil is done once it shows; blood goes on drying.
			if age >= (DRY_TIME if full.z > 0.0 else FADE_IN):
				_settled[spot] = 1
			else:
				_live = true
		_since_sent += delta
		if fading or _since_sent >= DRY_STEP or not _live:
			_changed = true
	if _changed:
		_send()


## How much soil, grass and (old) blood a part of the body has on it, 0..1 each.
func worn(zone: Zone) -> Vector3:
	return Vector3(_mix[zone].x, _mix[zone].y, _mix[zone].z)


## How many single marks are on him, and how many of those have blood in them.
func spot_count() -> int:
	return _used_spots


func blood_spots() -> int:
	var count: int = 0
	for spot: int in _used_spots:
		if _full[spot].z > 0.0:
			count += 1
	return count


## The game so far, all at once: what a kit looks like `share` of the way
## through a game (1 is the end) for a player who is often on the turf. For
## pictures and tests.
func age_to(share: float) -> void:
	for fall: int in int(round(22.0 * share)):
		var kind: PlayerFall.Kind = [PlayerFall.Kind.HIGH, PlayerFall.Kind.LOW, PlayerFall.Kind.WRAP, PlayerFall.Kind.DIVE][_rng.randi() % 4] as PlayerFall.Kind
		land(kind, kind != PlayerFall.Kind.DIVE and _rng.randf() < 0.5, _rng.randf_range(0.3, 1.0), _rng.randf_range(0.3, 1.0))
		if _rng.randf() < 0.4:
			slide(1.2, _rng.randf() < 0.5)
		if _rng.randf() < 0.5:
			splash_blood(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(0.4, 1.0))
	# Marks from all through the game: most of the blood long dry.
	for spot: int in _used_spots:
		_age[spot] = _rng.randf_range(FADE_IN, DRY_TIME * 1.6)
		_settled[spot] = 0
	_live = true
	update(0.01)


func _joint(model: PlayerModel, bone: String) -> Vector3:
	var at: Vector3 = model.joint_share(bone)
	return Vector3(absf(at.x), at.y, at.z)


func _zone(zone: Zone, at: Vector3, reach: float, along: Vector3, stretch: float, side: float, both: bool) -> void:
	_at[zone] = Vector4(at.x, at.y, at.z, reach)
	_axis[zone] = Vector4(along.x, along.y, along.z, stretch)
	_mix[zone] = Vector4(0.0, 0.0, 0.0, _rng.randf())
	# What blood a zone has is old: dry, and spatter only.
	_opt[zone] = Vector4(side, 1.0 if both else 0.0, 1.0, 0.0)


## A patch of soil and grass on the front or the back of him, `hard` (about
## 0..1) deciding how much; a `streak` runs down the body.
func _soil_spot(side: float, hard: float, streak: bool) -> void:
	var trunk: float = _neck.z - _hip.z
	var up: float = _rng.randf_range(_hip.z - trunk * 0.35, _neck.z - trunk * 0.12)
	var across: float = _rng.randf_range(-1.0, 1.0) * _shoulder.x * 0.85
	var zone: int = Zone.CHEST
	if side == REAR:
		zone = Zone.BACK if up > _hip.z + 0.03 else Zone.SEAT
	elif up < _hip.z:
		zone = Zone.THIGHS
	var along: Vector3 = Vector3(_rng.randf_range(-0.2, 0.2), 0.0, 1.0).normalized()
	var stretch: float = _rng.randf_range(2.8, 4.0)
	var reach: float = _rng.randf_range(0.028, 0.042)
	if not streak:
		along = Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, _rng.randf_range(0.0, PI))
		stretch = _rng.randf_range(1.1, 2.0)
		reach = _rng.randf_range(0.04, 0.07) * (0.8 + 0.3 * minf(hard, 1.0))
	var soil: float = clampf(_rng.randf_range(0.4, 0.85) * hard * (1.0 + 0.8 * mud), 0.0, 1.0)
	var grass: float = clampf(_rng.randf_range(0.35, 0.9) * hard * (1.0 - MUD_GRASS_CUT * mud), 0.0, 0.9)
	reach *= 1.0 + 0.35 * mud
	_spot(Vector3(across, _hip.y + side * 0.05, up), reach, along, stretch, Vector3(soil, grass, 0.0), side, zone)


## A new single mark. `amount` is its soil, grass and blood.
func _spot(at: Vector3, reach: float, along: Vector3, stretch: float, amount: Vector3, side: float, zone: int) -> void:
	var spot: int = _next_spot
	var i: int = ZONES + spot
	if _used_spots == SPOTS:
		# The oldest is ground into the part of the body it was on.
		var old: Vector4 = _full[spot]
		var into: Vector4 = _mix[_zone_of[spot]]
		_mix[_zone_of[spot]] = Vector4(
			minf(into.x + old.x * KEPT, 1.0),
			minf(into.y + old.y * KEPT, 0.9),
			minf(into.z + old.z * KEPT, 0.35),
			into.w)
	else:
		_used_spots += 1
	_next_spot = (_next_spot + 1) % SPOTS
	_at[i] = Vector4(at.x, at.y, at.z, reach)
	_axis[i] = Vector4(along.x, along.y, along.z, maxf(stretch, 1.0))
	_full[spot] = Vector4(amount.x, amount.y, amount.z, _rng.randf())
	_mix[i] = Vector4(0.0, 0.0, 0.0, _full[spot].w)
	_opt[i] = Vector4(side, 0.0, 0.0, 1.0)
	_age[spot] = 0.0
	_settled[spot] = 0
	_zone_of[spot] = zone
	_live = true
	_changed = true


func _send() -> void:
	_changed = false
	_since_sent = 0.0
	_material.set_shader_parameter(&"stain_at", _at)
	_material.set_shader_parameter(&"stain_axis", _axis)
	_material.set_shader_parameter(&"stain_mix", _mix)
	_material.set_shader_parameter(&"stain_opt", _opt)
