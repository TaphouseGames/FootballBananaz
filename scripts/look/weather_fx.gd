class_name WeatherFx
extends Node3D
## What falls in a match (Game.conditions): rain, hail and snow, drawn in a box
## of air over the place the camera looks at, wide enough to take in the field
## from the game's camera, with the hailstones hopping on the ground under it.
## (Where the rain lands is the turf's own drawing: turf.gdshader.) How much falls
## goes with how hard the weather is and with the GRAPHICS quality.
##
## Each kind is several emitters of the same size, lit one after the other as
## it falls harder: what is in the air thins out and thickens by itself, and
## nothing is made anew while it shows.

## Drops of the hardest rain in the air, per quality; hail and snow are shares
## of that (SHARES, by Conditions.Kind).
const COUNTS: Dictionary[int, int] = {
	Settings.Quality.LOW: 600,
	Settings.Quality.MEDIUM: 1300,
	Settings.Quality.HIGH: 2200,
}
const SHARES: PackedFloat32Array = [0.0, 1.0, 0.3, 1.8]
## Emitters a kind: how hard it must fall for each to be lit.
const TIERS: PackedFloat32Array = [0.02, 0.3, 0.55, 0.8]
## The box of air, in yards: across, along, and how high it starts.
const BOX: Vector2 = Vector2(84.0, 60.0)
const HEIGHT: float = 16.0
## The camera looks at the ground no farther off than this, for placing the box.
const REACH: float = 45.0
## A move of the box by more than this is a cut: the air there is filled at once.
const CUT: float = 15.0
## Yards a second each kind falls at.
const FALL_SPEED: PackedFloat32Array = [0.0, 26.0, 30.0, 2.4]
## Seconds a flake of snow falls for.
## Seconds a flash of lightning takes to fade, and how bright its light is.
## How cold it has to be for breath to show, and the seconds between two of a
## player's breaths.
const COLD_FROM: float = 0.2
const BREATH_EVERY: Vector2 = Vector2(1.8, 3.2)
const FLASH_TIME: float = 0.55
const BOLT_ENERGY: float = 1.6
const SNOW_LIFE: float = 3.5
const RAIN_COLOR: Color = Color(0.85, 0.9, 1.0, 0.55)
const HAIL_COLOR: Color = Color(0.96, 0.97, 1.0, 0.95)
const SNOW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)

## The middle of the box, on the ground.
## How bright the lightning is this moment, from 0 to 1.
var flash: float = 0.0
var _flash_age: float = 0.0
var _bolt: DirectionalLight3D
## Seconds until each player's next breath shows.
var _breath: Dictionary[Player, float] = {}

var centre: Vector3 = Vector3.ZERO

var _game: Game
var _quality: int = -1
## Per Conditions.Kind: its emitters (none for CLEAR).
var _falls: Array[Array] = [[], [], [], []]
var _hops: CPUParticles3D


func setup(game: Game) -> void:
	_game = game
	# (Always: see the flash in _process. What falls stops by itself, its
	# emitters being children that pause.)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Lightning lights the whole stadium from above for an instant.
	_bolt = DirectionalLight3D.new()
	_bolt.rotation_degrees = Vector3(-70.0, 30.0, 0.0)
	_bolt.light_color = Color(0.86, 0.9, 1.0)
	_bolt.shadow_enabled = false
	_bolt.light_energy = 0.0
	_bolt.visible = false
	add_child(_bolt)
	# Moved every frame, with the camera: not to be smoothed between ticks.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## How many of `of` are asked for in the air now.
func falling(of: Conditions.Kind) -> int:
	var count: int = 0
	for fall: CPUParticles3D in _falls[of]:
		if fall.emitting:
			count += fall.amount
	return count


## Lightning, `near` from 0 to 1: the sky and the stadium go white, flicker
## and are back in under a second.
func flash_now(near: float) -> void:
	flash = lerpf(0.6, 1.0, clampf(near, 0.0, 1.0))
	_flash_age = 0.0


func _process(delta: float) -> void:
	if _game == null or _game.conditions == null:
		return
	# The flash first, and while the game is paused too (this node runs
	# always for it): a pause must not hold the sky white. One swell and a
	# fade, no flicker: easier on the eyes than a stroke that pulses.
	if flash > 0.0 or _bolt.visible:
		_flash_age += delta
		flash = maxf(flash - delta / FLASH_TIME, 0.0)
		_bolt.visible = flash > 0.0
		_bolt.light_energy = flash * BOLT_ENERGY
		RenderingServer.global_shader_parameter_set(&"lightning", flash)
	if get_tree().paused:
		return
	# Breath shows in the cold: every player's, each in a rhythm of his own,
	# quicker when he has been running.
	var cold: float = _game.conditions.cold()
	if cold > COLD_FROM and _game.play_controller != null:
		for player: Player in _game.play_controller.players:
			if not player.visible:
				continue
			var left: float = float(_breath.get(player, randf() * BREATH_EVERY.y)) - delta * (1.6 if player.turbo < 0.6 else 1.0)
			if left <= 0.0:
				left = randf_range(BREATH_EVERY.x, BREATH_EVERY.y)
				_game.field.fx.breath(player.head_position(), player.facing)
			_breath[player] = left
	if _quality != int(Settings.quality):
		_build()
	var before: Vector3 = centre
	centre = _looked_at()
	var cut: bool = before.distance_to(centre) > CUT
	var weather: Conditions = _game.conditions
	for kind: int in _falls.size():
		var hard: float = weather.amount(kind as Conditions.Kind)
		for tier: int in _falls[kind].size():
			var fall: CPUParticles3D = _falls[kind][tier]
			fall.position = centre + Vector3(0.0, float(fall.get_meta(&"up", HEIGHT)), 0.0)
			var on: bool = hard >= TIERS[tier]
			if on and (cut or not fall.emitting):
				# Lit, or the camera has cut: the air is full from the first frame.
				fall.emitting = true
				if cut:
					fall.restart()
			elif not on:
				fall.emitting = false
			_show(fall, delta)
	_hops.position = centre + Vector3(0.0, 0.05, 0.0)
	_hops.emitting = weather.amount(Conditions.Kind.HAIL) >= 0.15
	_show(_hops, delta)


## An emitter is drawn while it emits and until the last of what it emitted
## is gone. (One that has never emitted draws rubbish if it is left showing.)
func _show(emitter: CPUParticles3D, delta: float) -> void:
	var idle: float = 0.0 if emitter.emitting else float(emitter.get_meta(&"idle", 1000.0)) + delta
	emitter.set_meta(&"idle", idle)
	emitter.visible = idle <= emitter.lifetime


## Where the camera looks at the ground, or the ground under a point some way
## along its line of sight when it looks out over the field.
func _looked_at() -> Vector3:
	var camera: Camera3D = _game.camera_rig.camera
	var from: Vector3 = camera.global_position
	var along: Vector3 = -camera.global_transform.basis.z
	var far: float = REACH
	if along.y < -0.01:
		far = minf(from.y / -along.y, REACH)
	var at: Vector3 = from + along * far
	return Vector3(at.x, 0.0, at.z)


## Makes every emitter anew, for the quality as it is.
func _build() -> void:
	_quality = int(Settings.quality)
	for child: Node in get_children():
		if child != _bolt:
			child.free()
	var full: int = COUNTS.get(_quality, COUNTS[Settings.Quality.MEDIUM])
	for kind: int in [Conditions.Kind.RAIN, Conditions.Kind.HAIL, Conditions.Kind.SNOW]:
		_falls[kind] = []
		for tier: int in TIERS.size():
			var fall: CPUParticles3D = _make_fall(kind, maxi(int(float(full) * SHARES[kind] / float(TIERS.size())), 1))
			# (Stops with a pause, though this node does not.)
			fall.process_mode = Node.PROCESS_MODE_PAUSABLE
			add_child(fall)
			_falls[kind].append(fall)
	_hops = _make_ground(maxi(full / 6, 1), 0.3, Vector2(0.09, 0.09), HAIL_COLOR, 2.6)


func _make_fall(kind: int, count: int) -> CPUParticles3D:
	var fall: CPUParticles3D = _emitter(count, HEIGHT / FALL_SPEED[kind])
	fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(BOX.x * 0.5, 0.5, BOX.y * 0.5)
	fall.direction = Vector3.DOWN
	fall.gravity = Vector3.ZERO
	fall.initial_velocity_min = FALL_SPEED[kind] * 0.9
	fall.initial_velocity_max = FALL_SPEED[kind] * 1.1
	var quad: QuadMesh = QuadMesh.new()
	var material: StandardMaterial3D = _material(RAIN_COLOR)
	match kind:
		Conditions.Kind.RAIN:
			fall.spread = 1.5
			quad.size = Vector2(0.03, 1.0)
			material.albedo_texture = _streak()
			material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			material.billboard_keep_scale = true
		Conditions.Kind.HAIL:
			fall.spread = 3.0
			quad.size = Vector2(0.1, 0.24)
			material.albedo_color = HAIL_COLOR
			material.albedo_texture = _soft_dot()
			material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			material.billboard_keep_scale = true
		_:
			# Flakes are slow. They are born all through the air and fall for
			# a few seconds each, so that a cut or a pan of the camera finds
			# them at every height at once, and nothing has to be worked out
			# for the seconds a flake would take from the top to the ground.
			fall.lifetime = SNOW_LIFE
			fall.preprocess = 0.5
			fall.emission_box_extents.y = HEIGHT * 0.5
			fall.set_meta(&"up", HEIGHT * 0.5 + SNOW_LIFE * FALL_SPEED[kind] * 0.5)
			# Flakes wander on their way down.
			fall.spread = 22.0
			fall.initial_velocity_min = FALL_SPEED[kind] * 0.7
			fall.initial_velocity_max = FALL_SPEED[kind] * 1.3
			fall.scale_amount_min = 0.6
			fall.scale_amount_max = 1.5
			quad.size = Vector2(0.16, 0.16)
			material.albedo_color = SNOW_COLOR
			material.albedo_texture = _soft_dot()
			material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	fall.mesh = quad
	return fall


## An emitter for what happens on the ground under the box: `count` marks that
## last `life` seconds, `size` across and high, thrown up at `hop` yards a second.
func _make_ground(count: int, life: float, size: Vector2, tint: Color, hop: float) -> CPUParticles3D:
	var ground: CPUParticles3D = _emitter(count, life)
	ground.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ground.emission_box_extents = Vector3(BOX.x * 0.5, 0.0, BOX.y * 0.5)
	ground.direction = Vector3.UP
	ground.spread = 35.0 if hop > 0.0 else 0.0
	ground.initial_velocity_min = hop * 0.6
	ground.initial_velocity_max = hop
	ground.gravity = Vector3(0.0, -18.0 if hop > 0.0 else 0.0, 0.0)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	var material: StandardMaterial3D = _material(tint)
	material.albedo_texture = _soft_dot()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	ground.mesh = quad
	# (Stops with a pause, though this node does not.)
	ground.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ground)
	return ground


func _emitter(count: int, life: float) -> CPUParticles3D:
	var made: CPUParticles3D = CPUParticles3D.new()
	made.amount = count
	made.lifetime = life
	made.preprocess = life
	made.local_coords = false
	made.emitting = false
	made.visible = false
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The box moves with the camera, and what has fallen out of it still shows.
	made.visibility_aabb = AABB(Vector3(-BOX.x, -HEIGHT - 2.0, -BOX.y), Vector3(BOX.x * 2.0, HEIGHT + 4.0, BOX.y * 2.0))
	return made


func _material(tint: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = tint
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_receive_shadows = true
	return material


## A streak that fades out toward both its ends and its sides.
func _streak() -> GradientTexture2D:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var streak: GradientTexture2D = GradientTexture2D.new()
	streak.gradient = fade
	streak.fill = GradientTexture2D.FILL_RADIAL
	streak.fill_from = Vector2(0.5, 0.35)
	streak.fill_to = Vector2(0.5, 1.0)
	streak.width = 8
	streak.height = 64
	return streak


## A round dot that fades toward its edge.
func _soft_dot() -> GradientTexture2D:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var dot: GradientTexture2D = GradientTexture2D.new()
	dot.gradient = fade
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	return dot
