class_name FieldFx
extends Node3D
## Everything the players leave on the turf: cleat prints, scuffs where someone
## went down, and blood; and what a move throws up for a moment: dust, bits of
## turf, streaks of air, rings and stars (see pop() and _watch()). Drops fly on
## simple arcs and turn into splats where they land. Marks and splats stay for the whole game: each layer holds more than a
## game leaves (see Tuning.max_footprints and the two beside it). Only past
## that, in a long overtime, is the oldest of a layer reused. Cleat prints have
## a layer of their own, so they never push out a scuff.
## Purely cosmetic, with its own random numbers, so the game plays the same.

const MARK_SHADER: Shader = preload("res://assets/field/ground_mark.gdshader")
const SPLAT_SHADER: Shader = preload("res://assets/field/blood_splat.gdshader")
const RING_SHADER: Shader = preload("res://assets/field/fx_ring.gdshader")
const MAX_DROPS: int = 320
const DROP_GRAVITY: float = 18.0
const MARK_HEIGHT: float = 0.014
const SPLAT_HEIGHT: float = 0.02
const PRINT_COLOR: Color = Color(0.06, 0.12, 0.04, 0.55)
const DIRT_COLOR: Color = Color(0.25, 0.18, 0.09, 0.62)
## A step in snow, snow kicked up, and the spray off a wet field.
const SNOW_PRINT_COLOR: Color = Color(0.42, 0.5, 0.62, 0.5)
const SNOW_DUST_COLOR: Color = Color(0.95, 0.97, 1.0)
## A puddle as deep as this (Conditions.puddle_at) begins to count as standing
## water, and as this fully; blood in it spreads this much wider.
const WATER_FROM: float = 0.1
const WATER_FULL: float = 0.4
const WATER_SPREAD: float = 0.9
## A slide through a puddle throws water up from this speed (yards a second),
## the most of it from this one.
const WAVE_SPEED: float = 2.5
const WAVE_FULL_SPEED: float = 8.0
## The walls of water stand this far to either side of him, each is this
## long, leans out this much (0 straight up) and its streaks leave the ground
## at between these speeds (yards a second) at the most.
const WAVE_APART: float = 0.45
const WAVE_LENGTH: float = 1.1
const WAVE_LEAN: float = 0.28
const WAVE_RISE: Vector2 = Vector2(4.0, 10.5)
## Breath: a shade off white (it has to show over snow), how fast it leaves
## the mouth (yards a second), and how many can be in the air at once.
const BREATH_COLOR: Color = Color(0.9, 0.94, 1.0, 1.0)
const BREATH_SPEED: Vector2 = Vector2(0.7, 1.6)
## Breaking wind (fart()): the sickly green of it, the yellower green some of
## them lean to, and how many puffs and hazes there are to go round.
const FART_GREEN: Color = Color(0.42, 1.0, 0.08, 1.0)
const FART_YELLOW: Color = Color(0.72, 0.95, 0.1, 1.0)
const FART_PUFF_POOL: int = 30
const FART_HAZE_POOL: int = 8
## Seconds between the puffs of one that keeps coming.
const FART_EVERY: float = 0.09
## How much of a cloud is in the team's colour (least to most), and how solid
## a puff is at its fullest.
const FART_TEAM_SHARE: Vector2 = Vector2(0.14, 0.22)
const FART_THICK: float = 0.62
const BREATH_POOL: int = 14
const SPRAY_COLOR: Color = Color(0.72, 0.8, 0.86)
const BLOOD_COLOR: Color = Color(0.42, 0.015, 0.02, 0.93)
## Dust off the grass, and off the worn strip between the hash marks.
const DUST_COLOR: Color = Color(0.62, 0.52, 0.34)
const STRIP_DUST_COLOR: Color = Color(0.5, 0.35, 0.19)
const GRASS_BITS_COLOR: Color = Color(0.3, 0.55, 0.17)
const DIRT_BITS_COLOR: Color = Color(0.27, 0.19, 0.1)
const RING_COLOR: Color = Color(1.0, 0.97, 0.88, 0.6)
const RING_HEIGHT: float = 0.03
## Jump dives that can land at nearly the same moment and each get their burst.
const IMPACT_POOL: int = 4
## How many of each can be in the picture at once: the oldest is used again.
const PUFF_POOL: int = 24
const CLOUD_POOL: int = 8
const WISP_POOL: int = 16
const WAVE_POOL: int = 12
const BITS_POOL: int = 8
const STREAK_POOL: int = 8
const POP_POOL: int = 6
const RING_POOL: int = 12
## A hit this hard or harder (pop()'s `force`) also shows a burst of light
## where the bodies meet: how many of those there can be at once, how long one
## lasts and how wide it is, in yards.
const SPARK_FORCE: float = 0.9
const SPARK_POOL: int = 4
const SPARK_TIME: float = 0.12
const SPARK_SIZE: float = 1.3
## A score: the end zone lights up for this long, this strongly at most, and
## the tubes on the wall behind it send up their shells.
const FLASH_TIME: float = 1.1
const FLASH_PEAK: float = 0.2
## The tubes: the model, how many stand along the wall behind each end zone,
## over what share of the field's width, how tall one is, and how far out from
## the face of the wall its middle is (the wall's rail is behind it).
const TUBE_FILE: String = "res://assets/stadium/firework_tube.glb"
const TUBES: int = 5
const TUBE_SPREAD: float = 0.8
const TUBE_HEIGHT: float = 1.1
const TUBE_OUT: float = 0.36
const STEEL_COLOR: Color = Color(0.13, 0.14, 0.16)
## Volleys for a touchdown and for a try that is good, how far apart they are,
## how long the row of tubes takes to fire from one end to the other, how long
## a shell climbs and how high above its tube it bursts.
const VOLLEYS: int = 3
const TRY_VOLLEYS: int = 2
const VOLLEY_GAP: float = 0.75
const VOLLEY_SWEEP: float = 0.4
const SHELL_FLIGHT: float = 0.6
const SHELL_HEIGHT: float = 9.0
const FIREWORK_POOL: int = 12
const COMET_POOL: int = 10
const SMOKE_POOL: int = 16
## The trail a shell leaves on its way up, and the smoke it leaves behind.
const COMET_COLOR: Color = Color(1.0, 0.82, 0.45)
const SMOKE_COLOR: Color = Color(0.8, 0.8, 0.83)
## The second colour of the fireworks, beside the scoring team's: white-hot,
## which shows against the crowd in daylight.
const SPARK_COLOR: Color = Color(1.0, 0.98, 0.88)
## How many times brighter than white paper a firework's light is drawn: over
## the match's glow threshold (see the Environment in main.tscn), so it blooms.
const SPARK_GAIN: float = 2.2
## Distance run on turbo between wisps of dust, and in a burst through the hole
## between streaks.
const TRAIL_STRIDE: float = 1.2
const LINES_STRIDE: float = 1.4
## A cut throws up dust at most this often.
const CUT_WAIT: float = 0.4


## A MultiMesh of ground quads used as a ring buffer.
class Layer:
	extends RefCounted

	var multimesh: MultiMesh
	var next: int = 0

	func stamp(xform: Transform3D, color: Color, custom: Color) -> void:
		var capacity: int = multimesh.instance_count
		if capacity <= 0:
			return
		multimesh.set_instance_transform(next, xform)
		# Instance colours reach the shader as-is, so convert to linear here.
		multimesh.set_instance_color(next, color.srgb_to_linear())
		multimesh.set_instance_custom_data(next, custom)
		next += 1
		if multimesh.visible_instance_count < capacity:
			multimesh.visible_instance_count = next
		next %= capacity


## Blood went up at `pos`, thrown along `dir`: Game puts some of it on the
## players standing in it.
signal bled(pos: Vector3, dir: Vector3, drops: int)
## A shell left its tube or burst: `sound` is to be heard, `volume` loud. Each
## machine times its own fireworks, so each plays these itself.
signal sounded(sound: StringName, volume: float)
## `who` slid through a puddle at `pos`, going `dir`, and threw water up to
## both sides, `force` (0..1) hard.
signal waved(pos: Vector3, dir: Vector3, force: float, who: Player)

var tuning: Tuning
## The match's weather (Game sets it): what is thrown up off the ground and
## trodden into it takes the colour of what lies there.
var conditions: Conditions
## The paint of the end zones at x below 0 and beyond the far goal line: their
## dust is that colour (Field.setup).
## The match is played at night (MatchLook). It may become one while it is
## played: the fireworks made by day are changed over.
var night: bool = false:
	set(to):
		if to == night:
			return
		night = to
		for material: StandardMaterial3D in _firework_materials:
			material.blend_mode = _firework_blend()
## The materials of the fireworks' sparks and rays, which are added to what is
## behind them at night and not by day.
var _firework_materials: Array[StandardMaterial3D] = []
var left_color: Color = DUST_COLOR
var right_color: Color = DUST_COLOR
## How often each move effect has been shown, by name: for the tests.
var fired: Dictionary[StringName, int] = {}

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _prints: Layer
var _scuffs: Layer
var _splats: Layer
var _drops: MultiMesh
var _drop_pos: PackedVector3Array = PackedVector3Array()
var _drop_vel: PackedVector3Array = PackedVector3Array()
var _drop_size: PackedFloat32Array = PackedFloat32Array()

## Per player, in the order track() receives them.
var _last_pos: PackedVector3Array = PackedVector3Array()
var _travelled: PackedFloat32Array = PackedFloat32Array()
var _foot_side: PackedFloat32Array = PackedFloat32Array()
var _last_state: PackedInt32Array = PackedInt32Array()
var _last_vel: PackedVector3Array = PackedVector3Array()
var _last_burst: PackedFloat32Array = PackedFloat32Array()
## His speed a moment behind: a cut is a turn away from it.
var _heading: PackedVector3Array = PackedVector3Array()
var _cut_wait: PackedFloat32Array = PackedFloat32Array()
var _trail: PackedFloat32Array = PackedFloat32Array()
var _lines: PackedFloat32Array = PackedFloat32Array()

## Emitters for jump-dive landings, made at the first one and used in turn.
var _dust: Array[CPUParticles3D] = []
var _star_bursts: Array[CPUParticles3D] = []
var _next_impact: int = 0
## Each made at its first use; the one at the front is the next to go.
var _puffs: Array[CPUParticles3D] = []
var _waves: Array[CPUParticles3D] = []
var _breaths: Array[CPUParticles3D] = []
var _fart_puffs: Array[CPUParticles3D] = []
var _fart_hazes: Array[CPUParticles3D] = []
## The ones still coming (a long one, a stutter): what _run_farts needs of each.
var _fart_runs: Array[Dictionary] = []
var _gas: ImageTexture
## What the last fart() made of its seed, for the tests.
var last_fart: Dictionary = {}
var _wave_turn: int = 0
var _wisps: Array[CPUParticles3D] = []
var _clouds: Array[CPUParticles3D] = []
var _bits: Array[CPUParticles3D] = []
var _streaks: Array[CPUParticles3D] = []
var _pops: Array[CPUParticles3D] = []
var _hit_sparks: Array[CPUParticles3D] = []
var _rings: Array[MeshInstance3D] = []
var _next_ring: int = 0
var _ring_age: PackedFloat32Array = PackedFloat32Array()
var _ring_life: PackedFloat32Array = PackedFloat32Array()
var _ring_from: PackedFloat32Array = PackedFloat32Array()
var _ring_to: PackedFloat32Array = PackedFloat32Array()
## The sheet of light over an end zone, and how long it has been on (below 0:
## it is off).
var _flash: MeshInstance3D
var _flash_material: StandardMaterial3D
var _flash_color: Color = Color.WHITE
var _flash_age: float = -1.0
## What sends a shell up out of each of the four tubes of the end zone scored
## in, and the bursts overhead.
var _comets: Array[CPUParticles3D] = []
var _fireworks: Array[CPUParticles3D] = []
var _rays: Array[CPUParticles3D] = []
var _glitter: Array[CPUParticles3D] = []
var _flashes: Array[CPUParticles3D] = []
var _smokes: Array[CPUParticles3D] = []
## Shells still in their tubes: [seconds until it leaves, the tube's mouth,
## where it bursts, its colour]. And those on their way up: [its comet, from,
## to, seconds in the air, its colour].
var _shells: Array[Array] = []
var _flights: Array[Array] = []
var _bursts_heard: int = 0


func setup(p_tuning: Tuning) -> void:
	tuning = p_tuning
	# Instances are moved every rendered frame and reused out of order, so
	# physics interpolation would smear them.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bounds: AABB = AABB(
		Vector3(-tuning.end_zone_depth - 5.0, -0.5, -tuning.half_width() - 5.0),
		Vector3(tuning.field_length + tuning.end_zone_depth * 2.0 + 10.0, 8.0, tuning.field_width + 10.0))

	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2.ONE
	var mark_material: ShaderMaterial = _shader_material(MARK_SHADER, 1)
	_prints = _add_layer(quad, mark_material, tuning.max_footprints, bounds)
	_scuffs = _add_layer(quad, mark_material, tuning.max_scuffs, bounds)
	_splats = _add_layer(quad, _shader_material(SPLAT_SHADER, 2), tuning.max_blood_splats, bounds)

	var bead: SphereMesh = SphereMesh.new()
	bead.radius = 0.5
	bead.height = 1.0
	bead.radial_segments = 8
	bead.rings = 4
	var bead_material: StandardMaterial3D = StandardMaterial3D.new()
	bead_material.albedo_color = Color(0.5, 0.02, 0.03)
	bead_material.roughness = 0.2
	_drops = MultiMesh.new()
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.mesh = bead
	_drops.instance_count = MAX_DROPS
	_drops.visible_instance_count = 0
	_drops.custom_aabb = bounds
	_add_instance(_drops, bead_material)
	_add_tubes()


## Sprays `drops` of blood from chest height at `pos`, thrown mostly along `dir`.
## With `pool`, a bigger splat lands right away where the victim falls.
func blood_burst(pos: Vector3, dir: Vector3, drops: int, pool: bool) -> void:
	if NetEvents.recording:
		NetEvents.tell(NetEvents.Part.FX, &"blood_burst", [pos, dir, drops, pool])
	if tuning == null or not tuning.blood_enabled:
		return
	var origin: Vector3 = Vector3(pos.x, 1.0, pos.z)
	for i: int in drops:
		if _drop_pos.size() >= MAX_DROPS:
			break
		var spread: Vector3 = Vector3(_rng.randf_range(-2.5, 2.5), _rng.randf_range(1.5, 6.0), _rng.randf_range(-2.5, 2.5))
		_drop_pos.append(origin + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.3, 0.4), _rng.randf_range(-0.2, 0.2)))
		_drop_vel.append(dir * _rng.randf_range(1.0, 6.5) + spread)
		_drop_size.append(_rng.randf_range(0.07, 0.17))
	if pool:
		var size: float = _rng.randf_range(0.8, 1.2)
		_splat(pos + dir * 0.7, dir, size * 1.3, size, true)
	bled.emit(pos, dir, drops)


## Everything still in the air is on the turf at once: each drop where it was
## going to land, and the dust and stars out of the picture until the next burst.
## Called as the teams line up, so nothing of the last play lands in the picture
## of the next one.
func settle() -> void:
	if NetEvents.recording:
		NetEvents.tell(NetEvents.Part.FX, &"settle", [])
	for i: int in _drop_pos.size():
		var pos: Vector3 = _drop_pos[i]
		var vel: Vector3 = _drop_vel[i]
		# How long until it is down: the arc from here under DROP_GRAVITY.
		var left: float = (vel.y + sqrt(maxf(vel.y * vel.y + 2.0 * DROP_GRAVITY * maxf(pos.y, 0.0), 0.0))) / DROP_GRAVITY
		_land_drop(pos + Vector3(vel.x, 0.0, vel.z) * left, vel, _drop_size[i])
	_drop_pos.clear()
	_drop_vel.clear()
	_drop_size.clear()
	if _drops != null:
		_drops.visible_instance_count = 0
	for burst: CPUParticles3D in _bursts():
		# Not restart(): that throws a first frame of the burst out again.
		burst.emitting = false
		burst.visible = false
	for ring: MeshInstance3D in _rings:
		ring.visible = false
	_shells.clear()
	_flights.clear()
	_fart_runs.clear()
	_flash_age = -1.0
	if _flash != null:
		_flash.visible = false


## How many shells of a score's fireworks are still in their tubes or on
## their way up.
func shells_waiting() -> int:
	return _shells.size() + _flights.size()


## How many drops are still in the air.
func drops_in_flight() -> int:
	return _drop_pos.size()


## How many bursts of dust and stars, and rings, are in the picture.
func dust_showing() -> int:
	var showing: int = 0
	for burst: CPUParticles3D in _bursts():
		if burst.visible:
			showing += 1
	for ring: MeshInstance3D in _rings:
		if ring.visible:
			showing += 1
	if _flash != null and _flash.visible:
		showing += 1
	return showing


func _bursts() -> Array[CPUParticles3D]:
	return _dust + _star_bursts + _puffs + _waves + _breaths + _wisps + _clouds + _bits + _streaks + _pops + _hit_sparks + _comets + _fireworks + _rays + _glitter + _flashes + _smokes + _fart_puffs + _fart_hazes


## How many cleat prints, scuffs and splats have been left so far (each stops
## counting at what its layer holds).
func mark_counts() -> Vector3i:
	return Vector3i(_prints.multimesh.visible_instance_count, _scuffs.multimesh.visible_instance_count, _splats.multimesh.visible_instance_count)


## A jump dive coming down at `pos`, sliding along `dir` at `speed`: turf and
## dust thrown up the way he is going, stars knocked out of his head, and a
## long gouge in the grass.
func daze_impact(pos: Vector3, dir: Vector3, speed: float) -> void:
	if NetEvents.recording:
		NetEvents.tell(NetEvents.Part.FX, &"daze_impact", [pos, dir, speed])
	if tuning == null:
		return
	var along: Vector3 = Vector3(dir.x, 0.0, dir.z)
	along = along.normalized() if along.length_squared() > 0.01 else Vector3.RIGHT
	# `speed` is what he slides on at: the dust goes with him.
	var force: float = clampf(speed / 6.0, 0.5, 1.6)
	if _dust.is_empty():
		for i: int in IMPACT_POOL:
			_dust.append(_make_dust())
			_star_bursts.append(_make_star_burst())
	var dust: CPUParticles3D = _dust[_next_impact]
	dust.position = Vector3(pos.x, 0.12, pos.z) + along * 0.5
	dust.direction = (along + Vector3(0.0, 0.7, 0.0)).normalized()
	dust.initial_velocity_min = 1.5 * force
	dust.initial_velocity_max = 6.0 * force
	dust.visible = true
	dust.restart()
	var stars: CPUParticles3D = _star_bursts[_next_impact]
	stars.position = Vector3(pos.x, 0.5, pos.z) + along * 1.2
	stars.direction = (Vector3.UP + along * 0.5).normalized()
	stars.visible = true
	stars.restart()
	_next_impact = (_next_impact + 1) % IMPACT_POOL
	_mark(pos + along * 1.2, along, _rng.randf_range(2.6, 3.4), _rng.randf_range(1.0, 1.4), DIRT_COLOR, 1.0)


## A small puff of dust at `pos`, thrown along `dir` (flat; zero for all round)
## and up: feet planted hard, or a throw off one foot. `force` of 1 is a stamp.
func dust_puff(pos: Vector3, dir: Vector3, force: float) -> void:
	if NetEvents.recording:
		NetEvents.tell(NetEvents.Part.FX, &"dust_puff", [pos, dir, force])
	if tuning == null:
		return
	_puff(Vector3(pos.x, maxf(pos.y, 0.1), pos.z), dir, force, ground_tint(pos))


## Something that happens once in a play and is not a move of one player (those
## are seen for themselves: _watch()). `kind` says what: &"catch", &"pick",
## &"hurdle", &"pancake", &"hit", &"break" (a tackle broken), &"scuffle" (two
## of the CPU's men knocking each other about), &"score" (the end zone lights
## up and fireworks go up at its corners), &"kick" or &"bounce". `dir` is the
## way it goes (flat; zero for none), `force` of 1 the usual size, and `team`
## whose colour a pick and a score are in.
func pop(kind: StringName, pos: Vector3, dir: Vector3, force: float, team: Team) -> void:
	if NetEvents.recording:
		NetEvents.tell(NetEvents.Part.FX, &"pop", [kind, pos, dir, force, team])
	if not _moves_on():
		return
	_count(kind)
	var ground: Vector3 = Vector3(pos.x, 0.1, pos.z)
	var along: Vector3 = _flat(dir)
	var tint: Color = ground_tint(pos)
	var team_ring: Color = Color(team.team_color.lightened(0.3), 0.75) if team != null else RING_COLOR
	match kind:
		&"catch":
			_stars(pos, 0.7)
		&"pick":
			_stars(pos, 1.2)
			_ring(pos, 0.6, 3.4, 0.45, team_ring, 0.0)
		&"hurdle":
			_streak(pos, along, 1.0)
			_stars(pos + Vector3(0.0, 0.6, 0.0), 0.7)
		&"pancake":
			_puff(ground, Vector3.ZERO, 1.5, tint, true)
			_bits_burst(ground, Vector3.ZERO, 1.0)
			_ring(pos, 0.5, 3.0, 0.4, RING_COLOR, 0.0)
			_spark(pos)
		&"hit":
			_puff(ground, along, 0.8 + 0.6 * force, tint)
			_ring(pos, 0.5, lerpf(2.2, 4.4, clampf(force, 0.0, 1.0)), 0.4, RING_COLOR, 0.0)
			if force >= SPARK_FORCE:
				_spark(pos)
		&"break":
			# He is through: stars off the tackler, and air behind the carrier.
			_stars(pos + Vector3(0.0, 1.1, 0.0), 1.0)
			_streak(pos + Vector3(0.0, 1.0, 0.0), -along, 0.9)
			_puff(ground, -along, 0.7, tint)
		&"scuffle":
			_wisp(ground, along, 0.9, tint)
		&"score":
			_puff(ground, Vector3.ZERO, 2.0, tint, true)
			_puff(ground, Vector3.ZERO, 1.4, tint)
			_bits_burst(ground, Vector3.ZERO, 1.4)
			_stars(pos + Vector3(0.0, 1.0, 0.0), 1.4)
			# A touchdown gets the whole show, a try that is good (a `force` under 1)
			# a shorter one.
			_celebrate(pos.x > tuning.field_length * 0.5, team.team_color if team != null else SPARK_COLOR, VOLLEYS if force >= 1.0 else TRY_VOLLEYS)
		&"kick":
			_puff(ground, along, 1.3, tint)
			_bits_burst(ground, along, 1.2)
		&"bounce":
			_wisp(ground, Vector3.ZERO, 0.5 + 0.9 * force, tint)
		&"splash":
			# Water thrown up and a ring going out over the puddle.
			_puff(ground, Vector3.ZERO, 0.6 + 0.7 * force, SPRAY_COLOR, true)
			_ring(pos, 0.3, lerpf(1.6, 2.8, clampf(force, 0.0, 1.0)), 0.5, Color(SPRAY_COLOR, 0.7), 0.0)
		&"doused":
			# A sheet of water breaks over somebody standing by.
			_puff(pos, along, 1.1 + 0.6 * force, SPRAY_COLOR)
			_wisp(pos, Vector3.ZERO, 0.8, Color(SPRAY_COLOR, 0.8))
		&"slip":
			# Snow or spray thrown up the way he was going.
			_puff(ground, along, 0.7 + 0.6 * force, tint)
			_wisp(ground, along, 0.9, tint)


## A score in the end zone beyond the far goal line (`far`) or the near one:
## the whole end zone lights up and dims, and the tubes on the wall behind it
## send up `volleys` of fireworks in the scoring team's `color` and in white.
func _celebrate(far: bool, color: Color, volleys: int) -> void:
	var depth: float = tuning.end_zone_depth
	var middle: float = tuning.field_length + depth * 0.5 if far else -depth * 0.5
	if _flash == null:
		var sheet: PlaneMesh = PlaneMesh.new()
		sheet.size = Vector2(depth, tuning.field_width)
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash_material.render_priority = 3
		_flash = MeshInstance3D.new()
		_flash.mesh = sheet
		_flash.material_override = _flash_material
		_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_flash)
	_flash.position = Vector3(middle, RING_HEIGHT, 0.0)
	_flash_color = color.lightened(0.6)
	_flash_age = 0.0
	_flash_material.albedo_color = Color(_flash_color, 0.0)
	_flash.visible = true

	_shells.clear()
	var bright: Color = color.lightened(0.1)
	var onto_field: float = -1.0 if far else 1.0
	var feet: Array[Vector3] = _tube_feet(far)
	for volley: int in volleys:
		for tube: int in feet.size():
			# A volley runs along the wall, and the next one back the other way.
			var turn: int = tube if volley % 2 == 0 else feet.size() - 1 - tube
			var leaves: float = float(volley) * VOLLEY_GAP + float(turn) / float(feet.size()) * VOLLEY_SWEEP + _rng.randf_range(0.0, 0.05)
			# The two colours take turns, tube by tube and volley by volley.
			var shade: Color = bright if (tube + volley) % 2 == 0 else SPARK_COLOR
			var mouth: Vector3 = feet[tube] + Vector3(0.0, TUBE_HEIGHT, 0.0)
			# It bursts out over the end zone, not over the seats.
			var overhead: Vector3 = mouth + Vector3(onto_field * _rng.randf_range(1.5, 4.0), SHELL_HEIGHT * _rng.randf_range(0.8, 1.15), _rng.randf_range(-1.5, 1.5))
			_shells.append([leaves, mouth, overhead, shade])


func _run_celebration(delta: float) -> void:
	if _flash_age >= 0.0:
		_flash_age += delta
		var progress: float = _flash_age / FLASH_TIME
		if progress >= 1.0:
			_flash_age = -1.0
			_flash.visible = false
		else:
			# Up at once, then down in three beats that die away.
			var beat: float = 0.6 + 0.4 * cos(progress * TAU * 3.0)
			_flash_material.albedo_color = Color(_flash_color, FLASH_PEAK * (1.0 - progress) * beat)
	var at: int = 0
	while at < _shells.size():
		var shell: Array = _shells[at]
		shell[0] = float(shell[0]) - delta
		if float(shell[0]) > 0.0:
			at += 1
			continue
		_shells.remove_at(at)
		_launch(shell[1], shell[2], shell[3])
	at = 0
	while at < _flights.size():
		var flight: Array = _flights[at]
		var age: float = float(flight[3]) + delta
		flight[3] = age
		var comet: CPUParticles3D = flight[0]
		var from: Vector3 = flight[1]
		var to: Vector3 = flight[2]
		# Fast out of the tube and slowing toward the top.
		var left: float = 1.0 - minf(age / SHELL_FLIGHT, 1.0)
		comet.position = from.lerp(to, 1.0 - left * left)
		if left > 0.0:
			at += 1
			continue
		_flights.remove_at(at)
		comet.emitting = false
		(comet.get_child(0) as Node3D).visible = false
		_burst(to, flight[4])


## A shell leaves the tube whose mouth is at `mouth` for `overhead`: a lick of
## flame and a cough of smoke at the tube, and a comet that climbs.
func _launch(mouth: Vector3, overhead: Vector3, shade: Color) -> void:
	var comet: CPUParticles3D = _take(_comets, COMET_POOL, _make_comet)
	comet.position = mouth
	comet.visible = true
	(comet.get_child(0) as Node3D).visible = true
	comet.restart()
	comet.emitting = true
	_flights.append([comet, mouth, overhead, 0.0, shade])
	var flame: CPUParticles3D = _take(_flashes, FIREWORK_POOL, _make_flash)
	flame.color = COMET_COLOR
	flame.scale_amount_min = 0.25
	flame.scale_amount_max = 0.25
	_fire(flame, mouth + Vector3(0.0, 0.2, 0.0), Vector3.UP, 0.0, 0.0, 0.0)
	_smoke(mouth + Vector3(0.0, 0.2, 0.0), 0.4, SMOKE_COLOR, 35.0, 3.0)
	sounded.emit(&"firework_launch", 0.5)


## A shell bursts at `where` in `shade`: a flash, a round shell of stars that
## start white-hot, hang and droop, the rays they draw on the way out, slow
## glitter falling out of the middle, and the smoke that is left.
func _burst(where: Vector3, shade: Color) -> void:
	var hot: Color = shade.lerp(Color.WHITE, 0.8)
	var flash: CPUParticles3D = _take(_flashes, FIREWORK_POOL, _make_flash)
	flash.color = hot
	flash.scale_amount_min = 1.0
	flash.scale_amount_max = 1.0
	_fire(flash, where, Vector3.UP, 0.0, 0.0, 0.0)
	var stars: CPUParticles3D = _take(_fireworks, FIREWORK_POOL, _make_firework)
	_heat(stars, hot, shade)
	_fire(stars, where, Vector3.UP, 180.0, 9.0, 10.5)
	var rays: CPUParticles3D = _take(_rays, FIREWORK_POOL, _make_rays)
	_heat(rays, hot, shade)
	_fire(rays, where, Vector3.UP, 180.0, 10.0, 12.5)
	var glitter: CPUParticles3D = _take(_glitter, FIREWORK_POOL, _make_glitter)
	_fire(glitter, where, Vector3.UP, 180.0, 1.5, 6.5)
	_smoke(where, 1.0, SMOKE_COLOR.lerp(shade, 0.2), 180.0, 1.6)
	# Every other one is heard with its crackle; the rest only boom, or the
	# crackles pile up into noise.
	sounded.emit(&"firework_burst" if _bursts_heard % 2 == 0 else &"firework_pop", 0.8)
	_bursts_heard += 1


## `burst` starts out `hot` and cools to `shade` before it fades.
func _heat(burst: CPUParticles3D, hot: Color, shade: Color) -> void:
	var cooling: Gradient = burst.color_ramp
	cooling.set_color(0, hot)
	cooling.set_color(1, shade)
	cooling.set_color(2, shade)
	cooling.set_color(3, Color(shade, 0.0))


func _smoke(where: Vector3, size: float, tint: Color, spread: float, speed: float) -> void:
	var smoke: CPUParticles3D = _take(_smokes, SMOKE_POOL, _make_smoke)
	smoke.color = tint
	smoke.scale_amount_min = 0.7 * size
	smoke.scale_amount_max = 1.3 * size
	_fire(smoke, where, Vector3.UP, spread, speed * 0.3, speed)


## Where the tubes behind the far end zone (`far`) or the near one stand: in a
## row on brackets at the top of the wall, in front of its rail. With no
## stadium, on the ground where the wall would be.
func _tube_feet(far: bool) -> Array[Vector3]:
	var face: float = tuning.end_zone_depth + tuning.wall_gap - TUBE_OUT
	var x: float = tuning.field_length + face if far else -face
	var y: float = Stadium.WALL_HEIGHT if tuning.stadium_enabled else 0.0
	var feet: Array[Vector3] = []
	for i: int in TUBES:
		feet.append(Vector3(x, y, lerpf(-1.0, 1.0, float(i) / float(TUBES - 1)) * tuning.half_width() * TUBE_SPREAD))
	return feet


## The tubes the fireworks of a score come out of, each on a steel bracket
## bolted to the face of the wall.
func _add_tubes() -> void:
	var steel: StandardMaterial3D = StandardMaterial3D.new()
	steel.albedo_color = STEEL_COLOR
	steel.metallic = 0.6
	steel.roughness = 0.45
	var shelf: BoxMesh = BoxMesh.new()
	shelf.size = Vector3(TUBE_OUT * 2.0 + 0.1, 0.07, 0.8)
	# A right-angled gusset under the shelf, its upright side on the wall.
	var gusset: PrismMesh = PrismMesh.new()
	gusset.size = Vector3(TUBE_OUT * 2.0, 0.55, 0.06)
	gusset.left_to_right = 1.0
	var scene: PackedScene = load(TUBE_FILE) as PackedScene if ResourceLoader.exists(TUBE_FILE) else null
	for far: bool in [false, true]:
		for foot: Vector3 in _tube_feet(far):
			# +X of a tube's holder points onto the field.
			var holder: Node3D = Node3D.new()
			holder.position = foot
			holder.rotation.y = PI if far else 0.0
			add_child(holder)
			if scene != null:
				var model: Node3D = scene.instantiate() as Node3D
				var bounds: AABB = _model_bounds(model, Transform3D.IDENTITY)
				var scale_by: float = TUBE_HEIGHT / maxf(bounds.size.y, 0.001)
				var centre: Vector3 = bounds.get_center()
				# The model looks along -Z; its front goes toward the field.
				var turned: Basis = Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3.ONE * scale_by)
				model.transform = Transform3D(turned, turned * Vector3(-centre.x, -bounds.position.y, -centre.z))
				holder.add_child(model)
			else:
				var barrel: CylinderMesh = CylinderMesh.new()
				barrel.top_radius = 0.2
				barrel.bottom_radius = 0.26
				barrel.height = TUBE_HEIGHT
				barrel.radial_segments = 12
				holder.add_child(_part(barrel, steel, Vector3(0.0, TUBE_HEIGHT * 0.5, 0.0)))
			if not tuning.stadium_enabled:
				continue
			holder.add_child(_part(shelf, steel, Vector3(0.05, -0.035, 0.0)))
			for side: float in [-0.3, 0.3]:
				var brace: MeshInstance3D = _part(gusset, steel, Vector3(0.0, -0.07 - 0.275, side))
				brace.rotation.z = PI
				holder.add_child(brace)


func _part(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


## The box round every mesh under `node`, in the space `xform` leads from.
func _model_bounds(node: Node, xform: Transform3D) -> AABB:
	var here: Transform3D = xform
	if node is Node3D:
		here = xform * (node as Node3D).transform
	var bounds: AABB = AABB()
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		bounds = here * (node as MeshInstance3D).mesh.get_aabb()
	for child: Node in node.get_children():
		var inner: AABB = _model_bounds(child, here)
		if inner.size != Vector3.ZERO:
			bounds = inner if bounds.size == Vector3.ZERO else bounds.merge(inner)
	return bounds


## A body knocked down has hit the turf at `pos`, `impact` hard (0..1). Each
## machine shows its own (PlayController.on_body_landed).
func body_landed(pos: Vector3, impact: float) -> void:
	if not _moves_on():
		return
	_count(&"body")
	var ground: Vector3 = Vector3(pos.x, 0.1, pos.z)
	_puff(ground, Vector3.ZERO, 0.6 + impact, ground_tint(pos), true)
	if impact > 0.5:
		_bits_burst(ground, Vector3.ZERO, impact)


## The colour of the dust at `pos`: the paint of an end zone, browner on the
## worn strip between the hash marks (as turf.gdshader has them).
func ground_tint(pos: Vector3) -> Color:
	return _weathered(_dry_tint(pos))


## Snow where it lies, spray where the ground is wet, `dry` otherwise.
func _weathered(dry: Color) -> Color:
	if conditions == null:
		return dry
	var tint: Color = dry.lerp(SPRAY_COLOR, smoothstep(0.4, 0.8, conditions.wetness) * 0.8)
	return tint.lerp(SNOW_DUST_COLOR, smoothstep(0.05, 0.45, conditions.snow))


func _dry_tint(pos: Vector3) -> Color:
	if tuning == null:
		return DUST_COLOR
	if pos.x < 0.0:
		return DUST_COLOR.lerp(left_color.lightened(0.15), 0.65)
	if pos.x > tuning.field_length:
		return DUST_COLOR.lerp(right_color.lightened(0.15), 0.65)
	return DUST_COLOR.lerp(STRIP_DUST_COLOR, 1.0 - smoothstep(2.0, 9.0, absf(pos.z)))


## The colour of the bits of turf torn out at `pos`.
func _bits_tint(pos: Vector3) -> Color:
	if tuning == null:
		return GRASS_BITS_COLOR
	if pos.x < 0.0:
		return left_color
	if pos.x > tuning.field_length:
		return right_color
	return GRASS_BITS_COLOR.lerp(DIRT_BITS_COLOR, 1.0 - smoothstep(2.0, 9.0, absf(pos.z)))


## Whether the effects of moves are shown here: not on a server, which has no
## picture.
func _moves_on() -> bool:
	return tuning != null and tuning.move_fx_enabled and Game.net_mode != Game.NetMode.SERVER


## A player's breath in the cold: a small white puff from `pos` (his head) the
## way he faces.
func breath(pos: Vector3, dir: Vector3) -> void:
	if not _moves_on():
		return
	_count(&"breath")
	var puff: CPUParticles3D = _take(_breaths, BREATH_POOL, _make_breath)
	puff.color = BREATH_COLOR
	var ahead: Vector3 = _flat(dir)
	# From the mouth: in front of the head and a little under its middle.
	_fire(puff, pos + ahead * 0.22 + Vector3(0.0, -0.08, 0.0), (ahead + Vector3(0.0, 0.2, 0.0)).normalized(), 16.0, BREATH_SPEED.x, BREATH_SPEED.y)


## `player` breaks wind: a sickly green cloud from the seat of the pants with
## the team's colour through it. `kind` is one of Farts.KINDS and sets the
## shape (a wisp, a puff, a jet that keeps coming, a heavy blob, a row of
## pops, a slow haze), `size` (about 0.3 to 2) how much of it there is, and
## everything else about this one comes out of `roll`, so it looks the same on
## every machine.
func fart(player: Player, kind: StringName, size: float, roll: int) -> void:
	if NetEvents.recording:
		NetEvents.tell(NetEvents.Part.FX, &"fart", [player, kind, size, roll])
	if player == null or tuning == null or not tuning.farts_enabled or Game.net_mode == Game.NetMode.SERVER:
		return
	_count(&"fart")
	_count(StringName("fart_%s" % kind))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = roll
	var tints: Array[Color] = fart_tints(player.team.team_color if player.team != null else Color.WHITE, rng.randf())
	var look: Dictionary = {
		"player": player, "kind": kind, "size": size, "green": tints[0], "team": tints[1],
		# How far it fans out, how hard it comes, how long it hangs, and how
		# far up of straight back it goes: no two alike.
		"spread": rng.randf_range(0.75, 1.35), "speed": rng.randf_range(0.8, 1.3),
		"life": rng.randf_range(0.85, 1.25), "tilt": rng.randf_range(0.15, 0.75),
		"swerve": rng.randf_range(-0.35, 0.35), "share": rng.randf_range(FART_TEAM_SHARE.x, FART_TEAM_SHARE.y),
		"left": 0.0, "wait": 0.0, "every": FART_EVERY, "puffs": 0,
	}
	match kind:
		&"squeak":
			_fart_puff(look, 8, 16.0, Vector2(1.2, 2.2), 0.5, 0.8)
		&"rip":
			look["left"] = rng.randf_range(0.9, 1.6)
		&"stutter":
			look["every"] = rng.randf_range(0.13, 0.2)
			look["left"] = look["every"] * (float(rng.randi_range(3, 5)) - 0.5)
		&"wet":
			look["green"] = (look["green"] as Color).darkened(0.22)
			look["tilt"] = -0.25
			_fart_puff(look, 20, 58.0, Vector2(0.6, 1.7), 0.85, 1.5, -0.9)
			_fart_haze(look, 0.6, 2.2)
		&"silent":
			_fart_puff(look, 12, 80.0, Vector2(0.25, 0.7), 0.8, 2.8, 0.35)
			_fart_haze(look, 1.0, rng.randf_range(4.0, 5.0))
		_:
			_fart_puff(look, 20, 30.0, Vector2(1.2, 2.8), 0.78, 1.25)
	# What rises off any of them but the smallest: a few slow wisps of stink.
	if size >= 0.7 and float(look["left"]) <= 0.0:
		_fart_wisps(look)
	if float(look["left"]) > 0.0:
		_fart_runs.append(look)
	elif size >= 1.25 and kind != &"wet" and kind != &"silent":
		_fart_haze(look, 0.55, 2.4)
	last_fart = look.duplicate()
	last_fart.erase("player")


## The green and the team's colour for one cloud; `lean` (0 to 1) is how far
## toward yellow this one's green is. A team whose colour is near that green
## has it lightened and the green made murkier, so the two can be told apart.
static func fart_tints(team_color: Color, lean: float) -> Array[Color]:
	var team: Color = team_color
	var apart: float = absf(team.h - FART_GREEN.h)
	apart = minf(apart, 1.0 - apart)
	# Next to a yellow team it stays green.
	var green: Color = FART_GREEN.lerp(FART_YELLOW, lean * 0.6 * clampf((apart - 0.1) / 0.1, 0.0, 1.0))
	if apart < 0.07 and team.s > 0.3:
		team = team.lightened(0.55)
		green = green.darkened(0.1)
	return [green, team]


## How big a cloud of `size` is drawn: the biggest are not so many times the
## smallest as their sizes are.
static func fart_girth(size: float) -> float:
	return 0.5 + 0.4 * size


## Where `player`'s cloud comes from and the way it goes: out of the seat of
## the pants the way it points (Player.seat_out), a little up and aside.
func _fart_from(look: Dictionary) -> Array[Vector3]:
	var player: Player = look["player"]
	var out: Vector3 = player.seat_out()
	var side: Vector3 = Vector3(-out.z, 0.0, out.x)
	var dir: Vector3 = (out + side * float(look["swerve"]) + Vector3(0.0, float(look["tilt"]) * 0.6, 0.0)).normalized()
	return [player.seat_position(), dir]


## The shades one push of it comes in, each puff one of them: murky, the
## green, a brighter green, and for `share` of them the team's colour.
func _fart_shades(puff: CPUParticles3D, green: Color, team: Color, share: float) -> void:
	var shades: Gradient = puff.color_initial_ramp
	var rest: float = 1.0 - share
	shades.offsets = PackedFloat32Array([0.0, rest * 0.3, rest * 0.72, rest])
	shades.colors = PackedColorArray([green.darkened(0.3), green, green.lightened(0.22), team])


## One push of it: `amount` puffs within `spread` degrees at `speed` (slowest
## to fastest), each `scale` across for a `size` of 1 and gone in `life`
## seconds; `lift` is how they rise (or, below zero, sink).
func _fart_puff(look: Dictionary, amount: int, spread: float, speed: Vector2, scale: float, life: float, lift: float = 0.6) -> void:
	var from: Array[Vector3] = _fart_from(look)
	var size: float = look["size"]
	var girth: float = fart_girth(size)
	if Settings.quality == Settings.Quality.LOW:
		amount = maxi(amount / 2, 2)
	var puff: CPUParticles3D = _take(_fart_puffs, FART_PUFF_POOL, _make_fart_puff)
	puff.amount = amount
	puff.lifetime = life * float(look["life"])
	_fart_shades(puff, look["green"], look["team"], look["share"])
	puff.gravity = Vector3(0.0, lift, 0.0)
	puff.scale_amount_min = scale * girth * 0.55
	puff.scale_amount_max = scale * girth * 1.15
	_fire(puff, from[0], from[1], spread * float(look["spread"]), speed.x * float(look["speed"]), speed.y * float(look["speed"]) * lerpf(0.85, 1.15, clampf(size - 0.5, 0.0, 1.0)))
	look["puffs"] = int(look["puffs"]) + 1


## What hangs about afterwards: a few big faint blobs of the green, a touch of
## the team's colour in one or two, that swell, drift up and thin out over
## `life` seconds.
func _fart_haze(look: Dictionary, scale: float, life: float) -> void:
	var from: Array[Vector3] = _fart_from(look)
	var girth: float = fart_girth(look["size"])
	var haze: CPUParticles3D = _take(_fart_hazes, FART_HAZE_POOL, _make_fart_haze)
	haze.lifetime = life
	_fart_shades(haze, (look["green"] as Color).darkened(0.08), (look["green"] as Color).lerp(look["team"], 0.5), float(look["share"]))
	haze.scale_amount_min = scale * girth * 1.1
	haze.scale_amount_max = scale * girth * 1.7
	_fire(haze, from[0] + from[1] * 0.25, from[1], 70.0, 0.15, 0.55)


func _fart_wisps(look: Dictionary) -> void:
	var from: Array[Vector3] = _fart_from(look)
	var wisp: CPUParticles3D = _take(_fart_puffs, FART_PUFF_POOL, _make_fart_puff)
	var green: Color = (look["green"] as Color).lightened(0.15)
	wisp.amount = 3
	wisp.lifetime = 1.9
	_fart_shades(wisp, green, green, 0.0)
	wisp.gravity = Vector3(0.0, 0.5, 0.0)
	wisp.scale_amount_min = 0.16 * fart_girth(look["size"])
	wisp.scale_amount_max = 0.26 * fart_girth(look["size"])
	_fire(wisp, from[0] + Vector3(0.0, 0.15, 0.0), Vector3.UP, 28.0, 0.5, 1.2)


## The ones that keep coming: a long one is a jet of small fast puffs from
## wherever its owner has got to by now (a trail, if they are running), with a
## ring in the team's colour off the biggest; a stutter is a pop at a time.
func _run_farts(delta: float) -> void:
	var at: int = 0
	while at < _fart_runs.size():
		var look: Dictionary = _fart_runs[at]
		var player: Player = look["player"]
		if not is_instance_valid(player) or not player.visible:
			_fart_runs.remove_at(at)
			continue
		look["left"] = float(look["left"]) - delta
		look["wait"] = float(look["wait"]) - delta
		if float(look["wait"]) <= 0.0:
			look["wait"] = float(look["wait"]) + float(look["every"])
			if look["kind"] == &"stutter":
				_fart_puff(look, 9, 34.0, Vector2(1.2, 2.5), 0.62, 1.0)
			else:
				_fart_puff(look, 6, 13.0, Vector2(2.8, 5.0), 0.55, 1.0)
		if float(look["left"]) <= 0.0:
			_fart_runs.remove_at(at)
			_fart_wisps(look)
			if look["kind"] == &"rip":
				_fart_haze(look, 0.6, 2.8)
				if float(look["size"]) >= 1.3:
					var where: Vector3 = _fart_from(look)[0]
					_ring(where, 0.3, 1.3 * fart_girth(float(look["size"])), 0.45, Color((look["team"] as Color).lightened(0.3), 0.5), 0.0)
			continue
		at += 1


## How many farts are still coming out.
func farts_running() -> int:
	return _fart_runs.size()


func _count(kind: StringName) -> void:
	fired[kind] = fired.get(kind, 0) + 1


func _flat(dir: Vector3) -> Vector3:
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	return flat.normalized() if flat.length_squared() > 0.01 else Vector3.ZERO


## The next of `pool` to use, which is made of `size` of what `maker` makes.
func _take(pool: Array[CPUParticles3D], size: int, maker: Callable) -> CPUParticles3D:
	if pool.is_empty():
		for i: int in size:
			pool.append(maker.call())
	var burst: CPUParticles3D = pool.pop_front()
	pool.append(burst)
	return burst


func _fire(burst: CPUParticles3D, pos: Vector3, dir: Vector3, spread: float, slowest: float, fastest: float) -> void:
	burst.position = pos
	burst.direction = dir
	burst.spread = spread
	burst.initial_velocity_min = slowest
	burst.initial_velocity_max = fastest
	burst.visible = true
	burst.restart()


## A puff of dust at `pos`, thrown along `dir` (flat; zero for all round) and
## up. `low` keeps it along the ground: a ring of dust from under a landing.
func _puff(pos: Vector3, dir: Vector3, force: float, tint: Color, low: bool = false) -> void:
	var puff: CPUParticles3D = _take(_puffs, PUFF_POOL, _make_puff)
	_throw_dust(puff, pos, dir, force, tint, low)


## A cartoon cloud of dust from under the feet of a jump: round white balls
## that pop out all round along the ground, swell and shrink away. `force` of
## 1 is a take-off.
func _cloud(pos: Vector3, force: float, tint: Color) -> void:
	var cloud: CPUParticles3D = _take(_clouds, CLOUD_POOL, _make_cloud)
	# Mostly white, with a little of the ground it comes off.
	cloud.color = Color(0.97, 0.96, 0.93).lerp(tint, 0.22)
	cloud.scale_amount_min = 0.7 * force
	cloud.scale_amount_max = 1.25 * force
	_fire(cloud, Vector3(pos.x, 0.2, pos.z), Vector3.RIGHT, 180.0, 4.5 * force, 7.0 * force)


## A wisp: a few specks of dust, for what happens over and over.
func _wisp(pos: Vector3, dir: Vector3, force: float, tint: Color) -> void:
	var wisp: CPUParticles3D = _take(_wisps, WISP_POOL, _make_wisp)
	_throw_dust(wisp, pos, dir, force, tint, false)


func _throw_dust(dust: CPUParticles3D, pos: Vector3, dir: Vector3, force: float, tint: Color, low: bool) -> void:
	var along: Vector3 = _flat(dir)
	dust.color = tint
	dust.flatness = 0.0
	if low:
		dust.flatness = 0.85
		_fire(dust, pos, Vector3.RIGHT, 180.0, 1.2 * force, 3.2 * force)
	elif along != Vector3.ZERO:
		_fire(dust, pos, (along + Vector3(0.0, 0.6, 0.0)).normalized(), 40.0, 0.8 * force, 2.6 * force)
	else:
		_fire(dust, pos, Vector3.UP, 80.0, 0.8 * force, 2.6 * force)


## Bits of turf torn out at `pos` and thrown along `dir` (zero for all round).
func _bits_burst(pos: Vector3, dir: Vector3, force: float) -> void:
	var bits: CPUParticles3D = _take(_bits, BITS_POOL, _make_bits)
	var along: Vector3 = _flat(dir)
	bits.color = _bits_tint(pos)
	if along != Vector3.ZERO:
		_fire(bits, pos, (along + Vector3(0.0, 0.9, 0.0)).normalized(), 35.0, 2.0 * force, 5.0 * force)
	else:
		_fire(bits, pos, Vector3.UP, 55.0, 2.0 * force, 4.5 * force)


## Lines of air from `pos` along `dir`: an arm thrown out, a man going by fast.
func _streak(pos: Vector3, dir: Vector3, force: float) -> void:
	var streak: CPUParticles3D = _take(_streaks, STREAK_POOL, _make_streak)
	_fire(streak, pos, dir if dir != Vector3.ZERO else Vector3.RIGHT, 7.0, 5.0 * force, 9.0 * force)


## A few stars popping out at `pos`.
## The burst of light of a hard hit, at the height of a chest over `pos`.
func _spark(pos: Vector3) -> void:
	var spark: CPUParticles3D = _take(_hit_sparks, SPARK_POOL, _make_hit_spark)
	_fire(spark, Vector3(pos.x, maxf(pos.y, 0.0) + 1.1, pos.z), Vector3.UP, 0.0, 0.0, 0.0)


func _stars(pos: Vector3, force: float) -> void:
	var stars: CPUParticles3D = _take(_pops, POP_POOL, _make_pop)
	_fire(stars, pos, Vector3.UP, 180.0, 1.5 * force, 3.5 * force)


## A ring on the turf round `pos` that grows from `from` to `to` across in
## `life` seconds and fades. `swirl` of +1 or -1 makes it arcs that turn (+1
## the way a player turns over his left shoulder).
func _ring(pos: Vector3, from: float, to: float, life: float, tint: Color, swirl: float) -> void:
	if _rings.is_empty():
		var quad: PlaneMesh = PlaneMesh.new()
		quad.size = Vector2.ONE
		var material: ShaderMaterial = _shader_material(RING_SHADER, 3)
		for i: int in RING_POOL:
			var made: MeshInstance3D = MeshInstance3D.new()
			made.mesh = quad
			made.material_override = material
			made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			made.visible = false
			add_child(made)
			_rings.append(made)
		_ring_age.resize(RING_POOL)
		_ring_life.resize(RING_POOL)
		_ring_from.resize(RING_POOL)
		_ring_to.resize(RING_POOL)
	var at: int = _next_ring
	_next_ring = (_next_ring + 1) % RING_POOL
	var ring: MeshInstance3D = _rings[at]
	ring.position = Vector3(pos.x, RING_HEIGHT, pos.z)
	ring.rotation.y = _rng.randf() * TAU
	ring.scale = Vector3(from, 1.0, from)
	ring.set_instance_shader_parameter(&"tint", tint)
	ring.set_instance_shader_parameter(&"swirl", swirl)
	ring.set_instance_shader_parameter(&"progress", 0.0)
	ring.visible = true
	_ring_age[at] = 0.0
	_ring_life[at] = maxf(life, 0.05)
	_ring_from[at] = from
	_ring_to[at] = to


func _run_rings(delta: float) -> void:
	for at: int in _rings.size():
		var ring: MeshInstance3D = _rings[at]
		if not ring.visible:
			continue
		_ring_age[at] += delta
		var progress: float = _ring_age[at] / _ring_life[at]
		if progress >= 1.0:
			ring.visible = false
			continue
		# Fast out and slowing, as a shock does.
		var size: float = lerpf(_ring_from[at], _ring_to[at], 1.0 - (1.0 - progress) * (1.0 - progress))
		ring.scale = Vector3(size, 1.0, size)
		ring.set_instance_shader_parameter(&"progress", progress)


func _make_dust() -> CPUParticles3D:
	var puff: QuadMesh = QuadMesh.new()
	puff.size = Vector2(0.5, 0.5)
	var fill: Gradient = Gradient.new()
	fill.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	fill.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var round_spot: GradientTexture2D = GradientTexture2D.new()
	round_spot.gradient = fill
	round_spot.fill = GradientTexture2D.FILL_RADIAL
	round_spot.fill_from = Vector2(0.5, 0.5)
	round_spot.fill_to = Vector2(1.0, 0.5)
	round_spot.width = 32
	round_spot.height = 32
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = round_spot
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	# Times `color`, which each burst sets to the dust of where it is: it
	# greens a little as it thins.
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.85))
	fade.set_color(1, Color(0.73, 0.96, 0.88, 0.0))
	var grow: Curve = Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))

	var dust: CPUParticles3D = _make_burst(puff, material, 30, 0.8)
	dust.spread = 40.0
	dust.gravity = Vector3(0.0, -5.0, 0.0)
	dust.damping_min = 3.0
	dust.damping_max = 6.0
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.2
	dust.scale_amount_curve = grow
	dust.color_ramp = fade
	dust.color = DUST_COLOR
	return dust


## One side's wall of water off a slide through a puddle, like the one a
## truck throws up from a flooded road: a thin curtain of streaks that stands
## along the way he slides, shoots straight up and falls back where it rose.
func _make_wave() -> CPUParticles3D:
	var streak: QuadMesh = QuadMesh.new()
	streak.size = Vector2(0.09, 0.5)
	var fill: Gradient = Gradient.new()
	fill.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	fill.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var soft: GradientTexture2D = GradientTexture2D.new()
	soft.gradient = fill
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 16
	soft.height = 32
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = soft
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
	fade.set_color(1, Color(0.85, 0.93, 1.0, 0.0))
	fade.add_point(0.7, Color(0.9, 0.96, 1.0, 0.8))
	var wave: CPUParticles3D = _make_burst(streak, material, 110, 0.95)
	# Each streak stands along the way it flies.
	wave.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	wave.explosiveness = 0.85
	# A line along his way (the emitter's x), no thicker than a hand.
	wave.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wave.emission_box_extents = Vector3(WAVE_LENGTH * 0.5, 0.02, 0.04)
	wave.spread = 5.0
	wave.gravity = Vector3(0.0, -17.0, 0.0)
	wave.scale_amount_min = 0.6
	wave.scale_amount_max = 1.5
	wave.color_ramp = fade
	return wave


func _make_puff() -> CPUParticles3D:
	var puff: CPUParticles3D = _make_dust()
	puff.amount = 10
	puff.lifetime = 0.5
	return puff


func _make_cloud() -> CPUParticles3D:
	var ball: QuadMesh = QuadMesh.new()
	ball.size = Vector2(0.5, 0.5)
	# A disc with a firm edge, a shade darker toward it: a ball, not a haze.
	var fill: Gradient = Gradient.new()
	fill.offsets = PackedFloat32Array([0.0, 0.55, 0.86, 1.0])
	fill.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 1.0), Color(0.86, 0.86, 0.88, 1.0), Color(0.86, 0.86, 0.88, 0.0)])
	var disc: GradientTexture2D = GradientTexture2D.new()
	disc.gradient = fill
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	disc.width = 64
	disc.height = 64
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = disc
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	# Out at once, then gone by shrinking, with no fading.
	var swell: Curve = Curve.new()
	swell.add_point(Vector2(0.0, 0.35))
	swell.add_point(Vector2(0.22, 1.0))
	swell.add_point(Vector2(0.6, 0.8))
	swell.add_point(Vector2(1.0, 0.0))
	var cloud: CPUParticles3D = _make_burst(ball, material, 9, 0.5)
	cloud.flatness = 0.92
	cloud.gravity = Vector3(0.0, 1.2, 0.0)
	cloud.damping_min = 5.0
	cloud.damping_max = 7.0
	cloud.scale_amount_curve = swell
	return cloud


## A breath in the cold: a few soft puffs blown out ahead that slow, swell,
## rise a little and are gone in a second.
func _make_breath() -> CPUParticles3D:
	var breath: CPUParticles3D = _make_dust()
	breath.amount = 10
	breath.lifetime = 1.4
	breath.explosiveness = 0.6
	breath.gravity = Vector3(0.0, 0.5, 0.0)
	breath.damping_min = 1.2
	breath.damping_max = 2.0
	breath.scale_amount_min = 0.55
	breath.scale_amount_max = 1.0
	return breath


## A puff of a fart: a lumpy little cloud that comes in small, swells and
## turns as it thins, and hangs where dust would fall. Each takes one of the
## shades _fart_shades() gives the push.
func _make_fart_puff() -> CPUParticles3D:
	var ball: QuadMesh = QuadMesh.new()
	ball.size = Vector2(1.0, 1.0)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = _gas_texture()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	# In at once; murky and thin as it goes.
	var sour: Gradient = Gradient.new()
	sour.offsets = PackedFloat32Array([0.0, 0.1, 0.55, 1.0])
	sour.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, FART_THICK), Color(0.84, 0.88, 0.7, FART_THICK * 0.6), Color(0.62, 0.68, 0.46, 0.0)])
	var swell: Curve = Curve.new()
	swell.add_point(Vector2(0.0, 0.3))
	swell.add_point(Vector2(0.25, 0.85))
	swell.add_point(Vector2(1.0, 1.3))
	var shades: Gradient = Gradient.new()
	shades.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var puff: CPUParticles3D = _make_burst(ball, material, 12, 1.0)
	puff.explosiveness = 0.72
	puff.damping_min = 1.4
	puff.damping_max = 2.8
	puff.angle_min = 0.0
	puff.angle_max = 360.0
	puff.angular_velocity_min = -50.0
	puff.angular_velocity_max = 50.0
	puff.scale_amount_curve = swell
	puff.color_ramp = sour
	puff.color_initial_ramp = shades
	return puff


## The picture of one puff: a cartoon cloud of a few round lumps run together,
## full in the middle, a shade darker toward the soft edge.
func _gas_texture() -> ImageTexture:
	if _gas != null:
		return _gas
	const ACROSS: int = 96
	# Each lump: where its middle is (of a picture 1 across) and its radius.
	var lumps: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.34), Vector3(0.19, -0.13, 0.22), Vector3(-0.2, -0.07, 0.23), Vector3(0.09, 0.18, 0.22),
		Vector3(-0.13, 0.17, 0.21), Vector3(0.27, 0.07, 0.16), Vector3(-0.29, 0.1, 0.14), Vector3(-0.03, -0.24, 0.17),
		Vector3(0.26, 0.21, 0.11),
	]
	var image: Image = Image.create(ACROSS, ACROSS, false, Image.FORMAT_RGBA8)
	for y: int in ACROSS:
		for x: int in ACROSS:
			var at: Vector2 = Vector2((float(x) + 0.5) / float(ACROSS) - 0.5, (float(y) + 0.5) / float(ACROSS) - 0.5)
			var deep: float = 0.0
			for lump: Vector3 in lumps:
				# Added up, so the lumps run into each other with only a soft crease.
				deep += pow(maxf(1.0 - at.distance_to(Vector2(lump.x, lump.y)) / lump.z, 0.0), 1.6)
			deep = minf(deep, 1.0)
			var shade: float = lerpf(0.78, 1.0, smoothstep(0.1, 0.9, deep))
			image.set_pixel(x, y, Color(shade, shade, shade * 0.94, smoothstep(0.0, 0.6, deep)))
	_gas = ImageTexture.create_from_image(image)
	return _gas


## The haze a big one leaves: the same lumps, bigger, fainter and slower.
func _make_fart_haze() -> CPUParticles3D:
	var haze: CPUParticles3D = _make_fart_puff()
	var thin: Gradient = Gradient.new()
	thin.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	thin.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, FART_THICK * 0.5), Color(0.8, 0.84, 0.62, FART_THICK * 0.3), Color(0.6, 0.66, 0.4, 0.0)])
	haze.color_ramp = thin
	haze.amount = 7
	haze.explosiveness = 0.5
	haze.gravity = Vector3(0.0, 0.22, 0.0)
	haze.angular_velocity_min = -18.0
	haze.angular_velocity_max = 18.0
	return haze


func _make_wisp() -> CPUParticles3D:
	var wisp: CPUParticles3D = _make_dust()
	wisp.amount = 4
	wisp.lifetime = 0.4
	wisp.scale_amount_min = 0.3
	wisp.scale_amount_max = 0.7
	return wisp


func _make_bits() -> CPUParticles3D:
	var fleck: QuadMesh = QuadMesh.new()
	fleck.size = Vector2(0.075, 0.04)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	# The colours are the ones of the turf, as they are seen.
	material.vertex_color_is_srgb = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.7, 0.9))
	shrink.add_point(Vector2(1.0, 0.0))
	var bits: CPUParticles3D = _make_burst(fleck, material, 12, 0.7)
	bits.gravity = Vector3(0.0, -14.0, 0.0)
	bits.angle_min = 0.0
	bits.angle_max = 360.0
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.3
	bits.scale_amount_curve = shrink
	return bits


func _make_streak() -> CPUParticles3D:
	# A thin bar, so it shows as a line from every side; its length lies along
	# the way it flies.
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(0.02, 0.7, 0.02)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.6))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var streak: CPUParticles3D = _make_burst(bar, material, 6, 0.28)
	streak.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	streak.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	streak.emission_sphere_radius = 0.28
	streak.gravity = Vector3.ZERO
	streak.damping_min = 6.0
	streak.damping_max = 10.0
	streak.scale_amount_min = 0.6
	streak.scale_amount_max = 1.2
	streak.color_ramp = fade
	return streak


func _firework_blend() -> BaseMaterial3D.BlendMode:
	return BaseMaterial3D.BLEND_MODE_ADD if night else BaseMaterial3D.BLEND_MODE_MIX


## Sparks for the fireworks of a touchdown. Not added to what is behind them
## by day: in daylight, against a bright crowd, that shows as nothing. At
## `night` they are, as light is against the dark.
func _make_sparks(amount: int, lifetime: float, size: float) -> CPUParticles3D:
	var spot: QuadMesh = QuadMesh.new()
	spot.size = Vector2(size, size)
	# A firm bright middle with a soft rim: it has to show from across the field.
	var fill: Gradient = Gradient.new()
	fill.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	fill.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
	var glow: GradientTexture2D = GradientTexture2D.new()
	glow.gradient = fill
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 32
	glow.height = 32
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = glow
	material.albedo_color = Color(SPARK_GAIN, SPARK_GAIN, SPARK_GAIN)
	material.blend_mode = _firework_blend()
	_firework_materials.append(material)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.render_priority = 2
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.6, 0.8))
	shrink.add_point(Vector2(1.0, 0.2))
	var sparks: CPUParticles3D = _make_burst(spot, material, amount, lifetime)
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.4
	sparks.scale_amount_curve = shrink
	sparks.color_ramp = fade
	return sparks


## A round soft spot, solid out to `firm` of its radius.
func _spot_texture(firm: float) -> GradientTexture2D:
	var fill: Gradient = Gradient.new()
	fill.offsets = PackedFloat32Array([0.0, firm, 1.0])
	fill.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
	var spot: GradientTexture2D = GradientTexture2D.new()
	spot.gradient = fill
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	spot.width = 32
	spot.height = 32
	return spot


## A shell on its way up: a bright head, and the sparks it sheds, which stay
## where they were shed and sink. _run_celebration() moves it.
func _make_comet() -> CPUParticles3D:
	var trail: CPUParticles3D = _make_sparks(48, 0.5, 0.2)
	trail.one_shot = false
	trail.explosiveness = 0.0
	trail.color = COMET_COLOR
	trail.spread = 180.0
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 1.2
	trail.gravity = Vector3(0.0, -2.5, 0.0)
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_texture = _spot_texture(0.45)
	glow.albedo_color = Color(1.0, 0.97, 0.85) * SPARK_GAIN
	glow.albedo_color.a = 1.0
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.render_priority = 2
	var dot: QuadMesh = QuadMesh.new()
	dot.size = Vector2(0.42, 0.42)
	var head: MeshInstance3D = _part(dot, glow, Vector3.ZERO)
	head.visible = false
	trail.add_child(head)
	return trail


## The stars of a shell bursting overhead: thrown out all round at nearly one
## speed, so they make a ball, and stopped by the air to hang and droop.
func _make_firework() -> CPUParticles3D:
	var burst: CPUParticles3D = _make_sparks(90, 1.6, 0.4)
	burst.gravity = Vector3(0.0, -3.5, 0.0)
	burst.damping_min = 8.0
	burst.damping_max = 8.5
	burst.color_ramp = _cooling()
	return burst


## The colours of a burst over its life: _heat() fills them in.
func _cooling() -> Gradient:
	var cooling: Gradient = Gradient.new()
	cooling.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	cooling.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	return cooling


## The lines the stars draw on their way out: thin bars that lie along the way
## they fly, so they show as lines from every side.
func _make_rays() -> CPUParticles3D:
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(0.1, 1.5, 0.1)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_color = Color(SPARK_GAIN, SPARK_GAIN, SPARK_GAIN)
	material.blend_mode = _firework_blend()
	_firework_materials.append(material)
	material.render_priority = 2
	var thin: Curve = Curve.new()
	thin.add_point(Vector2(0.0, 1.0))
	thin.add_point(Vector2(1.0, 0.25))
	var rays: CPUParticles3D = _make_burst(bar, material, 44, 0.6)
	rays.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	rays.gravity = Vector3(0.0, -2.0, 0.0)
	rays.damping_min = 9.0
	rays.damping_max = 10.0
	rays.scale_amount_curve = thin
	rays.color_ramp = _cooling()
	return rays


## Small sparks that fall out of the middle of a burst, not all at once: what
## crackles.
func _make_glitter() -> CPUParticles3D:
	var glitter: CPUParticles3D = _make_sparks(48, 1.9, 0.2)
	glitter.explosiveness = 0.55
	glitter.color = SPARK_COLOR
	glitter.gravity = Vector3(0.0, -5.0, 0.0)
	glitter.damping_min = 2.0
	glitter.damping_max = 3.0
	glitter.scale_amount_min = 0.5
	glitter.scale_amount_max = 1.8
	return glitter


## One big spot of light for a moment: the burst itself, and the flame at a
## tube's mouth.
func _make_flash() -> CPUParticles3D:
	var flash: CPUParticles3D = _make_sparks(1, 0.16, 4.5)
	flash.gravity = Vector3.ZERO
	return flash


## The burst of light of a hard hit: one spot, bright enough to bloom, that
## is there and gone.
func _make_hit_spark() -> CPUParticles3D:
	var spot: QuadMesh = QuadMesh.new()
	spot.size = Vector2(SPARK_SIZE, SPARK_SIZE)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _spot_texture(0.08)
	material.albedo_color = Color(SPARK_GAIN, SPARK_GAIN, SPARK_GAIN)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.no_depth_test = true
	material.render_priority = 2
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.36))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var swell: Curve = Curve.new()
	swell.add_point(Vector2(0.0, 0.5))
	swell.add_point(Vector2(1.0, 1.0))
	var spark: CPUParticles3D = _make_burst(spot, material, 1, SPARK_TIME)
	spark.gravity = Vector3.ZERO
	spark.scale_amount_curve = swell
	spark.color_ramp = fade
	spark.color = SPARK_COLOR
	return spark


## What a shell leaves hanging in the air: soft grey puffs that swell, drift
## up and thin out. Drawn behind the sparks.
func _make_smoke() -> CPUParticles3D:
	var puff: QuadMesh = QuadMesh.new()
	puff.size = Vector2(2.6, 2.6)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = _spot_texture(0.15)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.render_priority = 1
	var thin: Gradient = Gradient.new()
	thin.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	thin.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.42), Color(1.0, 1.0, 1.0, 0.22), Color(1.0, 1.0, 1.0, 0.0)])
	var swell: Curve = Curve.new()
	swell.add_point(Vector2(0.0, 0.45))
	swell.add_point(Vector2(0.3, 1.0))
	swell.add_point(Vector2(1.0, 1.5))
	var smoke: CPUParticles3D = _make_burst(puff, material, 9, 2.6)
	smoke.gravity = Vector3(0.0, 0.35, 0.0)
	smoke.damping_min = 1.2
	smoke.damping_max = 2.0
	smoke.scale_amount_curve = swell
	smoke.color_ramp = thin
	return smoke


func _make_pop() -> CPUParticles3D:
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var stars: CPUParticles3D = _make_burst(DazeFx.star_mesh(), DazeFx.star_material(true), 6, 0.5)
	stars.gravity = Vector3(0.0, -5.0, 0.0)
	stars.damping_min = 2.0
	stars.damping_max = 4.0
	stars.scale_amount_min = 0.07
	stars.scale_amount_max = 0.13
	stars.scale_amount_curve = shrink
	return stars


func _make_star_burst() -> CPUParticles3D:
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.6, 0.9))
	shrink.add_point(Vector2(1.0, 0.0))
	var stars: CPUParticles3D = _make_burst(DazeFx.star_mesh(), DazeFx.star_material(true), 9, 0.85)
	stars.direction = Vector3.UP
	stars.spread = 65.0
	stars.gravity = Vector3(0.0, -11.0, 0.0)
	stars.initial_velocity_min = 3.0
	stars.initial_velocity_max = 6.5
	stars.scale_amount_min = 0.09
	stars.scale_amount_max = 0.17
	stars.scale_amount_curve = shrink
	return stars


## A one-shot emitter that fires its whole `amount` at once on restart().
func _make_burst(mesh: Mesh, material: Material, amount: int, lifetime: float) -> CPUParticles3D:
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.mesh = mesh
	burst.material_override = material
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.amount = amount
	burst.lifetime = lifetime
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.emitting = false
	burst.visible = false
	add_child(burst)
	return burst


## Call once per physics tick, after the players have moved.
func track(players: Array[Player]) -> void:
	if tuning == null:
		return
	if _last_pos.size() != players.size():
		_last_pos.resize(players.size())
		_travelled.resize(players.size())
		_foot_side.resize(players.size())
		_last_state.resize(players.size())
		_last_vel.resize(players.size())
		_last_burst.resize(players.size())
		_heading.resize(players.size())
		_cut_wait.resize(players.size())
		_trail.resize(players.size())
		_lines.resize(players.size())
		for i: int in players.size():
			_last_pos[i] = players[i].position
			_travelled[i] = 0.0
			_foot_side[i] = 1.0
			_last_state[i] = players[i].state
			_last_vel[i] = players[i].velocity
			_last_burst[i] = players[i].burst_timer
			_heading[i] = Vector3.ZERO
			_cut_wait[i] = 0.0
			_trail[i] = 0.0
			_lines[i] = 0.0
		return

	var moves: bool = _moves_on()
	for i: int in players.size():
		var player: Player = players[i]
		var step: Vector3 = player.position - _last_pos[i]
		step.y = 0.0
		var moved: float = step.length()
		_last_pos[i] = player.position
		var was: int = _last_state[i]
		var down: bool = player.state == Player.State.DOWN
		if down and was != Player.State.DOWN:
			# Hit the ground: tear up a patch of turf.
			_mark(player.position, player.facing, _rng.randf_range(1.2, 1.7), _rng.randf_range(0.9, 1.3), DIRT_COLOR, 1.0)
		_last_state[i] = player.state

		# A big jump in position is the lineup, not running.
		if moves and moved <= 2.0 and player.visible and not player.frozen:
			_watch(i, player, was, moved)
		else:
			_heading[i] = Vector3.ZERO
		_last_vel[i] = player.velocity
		_last_burst[i] = player.burst_timer
		if moved < 0.0005 or moved > 2.0:
			continue
		if player.state == Player.State.JUMPING or player.state == Player.State.DIVING:
			continue
		_travelled[i] += moved
		var dir: Vector3 = step / moved
		if down:
			# Sliding on the ground leaves a skid.
			if _travelled[i] >= 0.4:
				_travelled[i] = 0.0
				slide_mark(player.position, dir, player.velocity.length(), player)
		elif _travelled[i] >= tuning.footprint_stride:
			_travelled[i] = 0.0
			_foot_side[i] = -_foot_side[i]
			var side: Vector3 = Vector3(-dir.z, 0.0, dir.x) * (0.16 * _foot_side[i])
			footprint(player.position + side, dir)


## What `player` (number `i` of track()) throws up with the move he has just
## started or ended: he was in state `was` a tick ago and has `moved` since.
## Seen from what he is doing, so every machine of an online match shows it for
## itself and nothing of it is sent.
func _watch(i: int, player: Player, was: int, moved: float) -> void:
	var now: int = player.state
	var pos: Vector3 = Vector3(player.position.x, 0.1, player.position.z)
	var vel: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	var speed: float = vel.length()
	var going: Vector3 = vel / speed if speed > 0.1 else _flat(player.facing)
	var tint: Color = ground_tint(pos)
	if now != was:
		match now:
			Player.State.JUMPING:
				_count(&"jump")
				_cloud(pos, 1.0, tint)
			Player.State.SPINNING:
				# A juke is a spin with a kick to one side in it: what his
				# speed has gained across the line he was running on.
				var before: Vector3 = _flat(_last_vel[i])
				var kick: Vector3 = vel - Vector3(_last_vel[i].x, 0.0, _last_vel[i].z)
				kick -= before * kick.dot(before)
				var juke_speed: float = tuning.spin_juke_distance / maxf(tuning.spin_time, 0.05)
				if before != Vector3.ZERO and kick.length() > juke_speed * 0.4:
					_count(&"juke")
					var side: Vector3 = kick.normalized()
					_puff(pos - side * 0.3, -side, 1.1, tint)
					_bits_burst(pos - side * 0.3, -side, 0.8)
				else:
					_count(&"spin")
					_puff(pos, Vector3.ZERO, 0.5, tint, true)
					_ring(pos, 1.0, 2.3, tuning.spin_time + 0.15, Color(tint.lightened(0.5), 0.95), player.move_side)
			Player.State.DIVING:
				_count(&"dive")
				_puff(pos, -going, 0.9, tint)
				_bits_burst(pos, -going, 0.7)
			Player.State.STIFF_ARM:
				_count(&"stiff_arm")
				var forward: Vector3 = _flat(player.facing)
				var arm: Vector3 = Vector3.UP.cross(forward) * player.move_side
				_streak(pos + arm * 0.5 + Vector3(0.0, 1.2, 0.0), (arm + forward * 0.5).normalized(), 0.8)
			Player.State.SHOVING:
				_count(&"shove")
				var front: Vector3 = _flat(player.facing)
				_streak(pos + front * 0.5 + Vector3(0.0, 1.15, 0.0), front, 1.0)
				_puff(pos, -front, 0.6, tint)
			Player.State.NORMAL:
				if was == Player.State.JUMPING or was == Player.State.WALL_KICK:
					_count(&"land")
					_cloud(pos, 0.75, tint)
			Player.State.DOWN:
				if was == Player.State.DIVING:
					_count(&"dive_land")
					_puff(pos + going * 0.4, going, 1.9, tint)
					_puff(pos, Vector3.ZERO, 1.0, tint, true)
					_bits_burst(pos + going * 0.4, going, 1.2)

	# On turbo: dust behind the man with the ball and behind a person's own.
	if now == Player.State.NORMAL and player.turbo_active and tuning.turbo_trail_enabled and speed > 3.0 \
			and (player.has_ball or player.human != null):
		_trail[i] += moved
		if _trail[i] >= TRAIL_STRIDE:
			_trail[i] = 0.0
			_count(&"turbo")
			_wisp(pos - going * 0.3, -going, 0.7, tint)
	else:
		_trail[i] = 0.0

	# The burst through the hole: off the mark, then lines of air behind him.
	if player.burst_timer > 0.0 and player.has_ball:
		if _last_burst[i] <= 0.0:
			_count(&"burst")
			_puff(pos, -going, 1.2, tint)
			_lines[i] = LINES_STRIDE
		_lines[i] += moved
		if _lines[i] >= LINES_STRIDE:
			_lines[i] = 0.0
			_streak(pos - going * 0.3 + Vector3(0.0, 0.9, 0.0), -going, 0.4)

	# A hard cut at speed: the dust goes on the way he was going. `_heading`
	# is his speed a third of a second behind, so a curve never gets far from
	# it and a cut does.
	_cut_wait[i] = maxf(_cut_wait[i] - 1.0 / float(Engine.physics_ticks_per_second), 0.0)
	if now != Player.State.NORMAL or was != Player.State.NORMAL:
		_heading[i] = vel if now == Player.State.NORMAL else Vector3.ZERO
		return
	var heading: Vector3 = _heading[i]
	var pace: float = heading.length()
	if pace >= tuning.move_fx_cut_speed and speed > 2.0 and _cut_wait[i] <= 0.0 \
			and going.dot(heading / pace) < cos(deg_to_rad(tuning.move_fx_cut_angle)):
		_count(&"cut")
		_cut_wait[i] = CUT_WAIT
		_heading[i] = vel
		_puff(pos, heading, 0.8, tint)
		return
	_heading[i] = heading.lerp(vel, 0.05)


func _process(delta: float) -> void:
	_run_rings(delta)
	_run_farts(delta)
	_run_celebration(delta)
	var count: int = _drop_pos.size()
	if count == 0:
		if _drops != null and _drops.visible_instance_count != 0:
			_drops.visible_instance_count = 0
		return
	var i: int = 0
	while i < count:
		var vel: Vector3 = _drop_vel[i]
		vel.y -= DROP_GRAVITY * delta
		var pos: Vector3 = _drop_pos[i] + vel * delta
		if pos.y <= 0.0:
			_land_drop(pos, vel, _drop_size[i])
			# Swap in the last drop and look at this slot again.
			count -= 1
			_drop_pos[i] = _drop_pos[count]
			_drop_vel[i] = _drop_vel[count]
			_drop_size[i] = _drop_size[count]
			continue
		_drop_pos[i] = pos
		_drop_vel[i] = vel
		_drops.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _drop_size[i]), pos))
		i += 1
	_drop_pos.resize(count)
	_drop_vel.resize(count)
	_drop_size.resize(count)
	_drops.visible_instance_count = count


## A drop of `size` coming down at `pos` with `vel`: a splat stretched the way
## it was flying.
func _land_drop(pos: Vector3, vel: Vector3, size: float) -> void:
	var flat: Vector3 = Vector3(vel.x, 0.0, vel.z)
	var speed: float = flat.length()
	var dir: Vector3 = flat / speed if speed > 0.01 else Vector3.RIGHT
	# Wider than the blood in it: the shader fills only part of the quad.
	var width: float = size * _rng.randf_range(3.2, 5.2)
	_splat(pos, dir, width * (1.0 + minf(speed * 0.16, 1.3)), width, false)


func _splat(pos: Vector3, dir: Vector3, length: float, width: float, pool: bool) -> void:
	var color: Color = BLOOD_COLOR.darkened(_rng.randf_range(0.0, 0.3))
	color.a = BLOOD_COLOR.a
	# In a puddle it runs into the water: a wider, rounder, thinner cloud
	# (blood_splat.gdshader draws it so by the custom's third number).
	var water: float = water_at(pos)
	if water > 0.0:
		_count(&"blood_in_water")
		var across: float = maxf(length, width) * (1.0 + WATER_SPREAD * water)
		length = lerpf(length, across, water)
		width = lerpf(width, across, water)
		if pool and _moves_on():
			_ring(pos, 0.3, across * 1.2, 0.6, Color(SPRAY_COLOR, 0.6), 0.0)
	_splats.stamp(_ground_transform(pos, dir, length, width, SPLAT_HEIGHT), color, Color(_rng.randf(), 1.0 if pool else 0.0, water, 0.0))


## How much standing water is at `pos`, from 0 (none, or only a film at a
## puddle's edge) to 1.
func water_at(pos: Vector3) -> float:
	if conditions == null:
		return 0.0
	return smoothstep(WATER_FROM, WATER_FULL, conditions.puddle_at(pos))


## A foot comes down at `at`, going `dir`: a cleat print in the turf or the
## snow, or in a puddle a ripple and a little spray and nothing that stays.
func footprint(at: Vector3, dir: Vector3) -> void:
	if water_at(at) > 0.5:
		_wade(at, dir, 0.9)
		return
	_mark(at, dir, 0.38, 0.18, PRINT_COLOR.lerp(SNOW_PRINT_COLOR, smoothstep(0.05, 0.45, conditions.snow)) if conditions != null else PRINT_COLOR, 0.0)


## `who` slides over `at` on the ground, going `dir` at `speed`: a skid in the
## turf, or through a puddle a sheet of water thrown up on either side, like a
## truck's through a flooded road (Game wets who stands in it).
func slide_mark(at: Vector3, dir: Vector3, speed: float, who: Player) -> void:
	if water_at(at) <= 0.5:
		_mark(at, dir, 0.95, 0.6, Color(DIRT_COLOR, 0.4), 1.0)
		return
	if speed < WAVE_SPEED:
		_wade(at, dir, 1.6)
		return
	_count(&"bow_wave")
	var force: float = clampf(speed / WAVE_FULL_SPEED, 0.4, 1.0)
	waved.emit(at, dir, force, who)
	# Every other mark of a slide (they come 0.4 yards apart): a sheet is in
	# the air for a second, and there are only so many.
	_wave_turn += 1
	if not _moves_on() or _wave_turn % 2 == 0:
		return
	var side: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	for way: float in [-1.0, 1.0]:
		var from: Vector3 = Vector3(at.x, 0.05, at.z) + side * (way * WAVE_APART)
		# A wall of water: straight up, leaning out only a little.
		var sheet: CPUParticles3D = _take(_waves, WAVE_POOL, _make_wave)
		sheet.color = Color(SPRAY_COLOR, 0.95)
		# (Its x along his way: the line the water rises from.)
		sheet.rotation = Vector3(0.0, atan2(-dir.z, dir.x), 0.0)
		_fire(sheet, from, (Vector3.UP + side * (way * WAVE_LEAN)).normalized(), 5.0, WAVE_RISE.x * force, WAVE_RISE.y * force)
	_ring(at, 0.4, 2.6, 0.5, Color(SPRAY_COLOR, 0.6), 0.0)


func _wade(at: Vector3, dir: Vector3, size: float) -> void:
	_count(&"wade")
	if not _moves_on():
		return
	_ring(at, 0.15, size, 0.45, Color(SPRAY_COLOR, 0.5), 0.0)
	_wisp(Vector3(at.x, 0.05, at.z), dir * 0.5 + Vector3(0.0, 0.5, 0.0), 0.35, SPRAY_COLOR)


## `kind` is 0 for a cleat print, 1 for a scuff (see ground_mark.gdshader).
func _mark(pos: Vector3, dir: Vector3, length: float, width: float, color: Color, kind: float) -> void:
	var layer: Layer = _prints if kind < 0.5 else _scuffs
	layer.stamp(_ground_transform(pos, dir, length, width, MARK_HEIGHT), color, Color(_rng.randf(), kind, 0.0, 0.0))


## A flat quad `length` x `width`, its long side along `dir`.
func _ground_transform(pos: Vector3, dir: Vector3, length: float, width: float, height: float) -> Transform3D:
	var yaw: float = atan2(-dir.z, dir.x)
	return Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(length, 1.0, width)), Vector3(pos.x, height, pos.z))


func _shader_material(shader: Shader, priority: int) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	return material


func _add_layer(mesh: Mesh, material: Material, capacity: int, bounds: AABB) -> Layer:
	var layer: Layer = Layer.new()
	layer.multimesh = MultiMesh.new()
	layer.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	layer.multimesh.use_colors = true
	layer.multimesh.use_custom_data = true
	layer.multimesh.mesh = mesh
	layer.multimesh.instance_count = maxi(capacity, 0)
	layer.multimesh.visible_instance_count = 0
	layer.multimesh.custom_aabb = bounds
	_add_instance(layer.multimesh, material)
	return layer


func _add_instance(multimesh: MultiMesh, material: Material) -> void:
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
