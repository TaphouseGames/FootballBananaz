extends SceneTree
## Contact sheets (one PNG per sequence, frames left to right) of a player's procedural motion: a walk, run and
## sprint stride, each kind of knock-down from the hit to getting back up, and every way of holding the ball
## (tests/hold_states.gd; those sheets have a row from his left side and a row from in front).
## The player is stepped by hand, so every run shows the same moments.
## Needs a window (no --headless), since headless does not render.
##
## Run:  godot --path . --resolution 1500x500 --script res://tests/motion_gallery.gd -- out=<folder>
## Optional user args after "--":
##   player=<text>  the player whose name contains the text (several: player=bunch,dash). Left out: the widest,
##                  the narrowest and the shortest whole character of the league, to see every build.
##   move=<text>    only the sequences whose name contains the text (several: move=carry,stiff)

const HoldStates: GDScript = preload("res://tests/hold_states.gd")

const TICK: float = 1.0 / 60.0
const SPOT: Vector3 = Vector3(60.0, 0.0, 0.0)

var _out_dir: String = "user://motion_gallery"
var _game: Game
var _cam: Camera3D
var _subject: Player
var _strip: Array[Image] = []
var _player_filter: PackedStringArray = PackedStringArray()
var _move_filter: PackedStringArray = PackedStringArray()
var _states: RefCounted
## What the sheets of the player being shown start with.
var _prefix: String = ""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("player="):
			_player_filter = arg.trim_prefix("player=").to_lower().split(",", false)
		elif arg.begins_with("move="):
			_move_filter = arg.trim_prefix("move=").to_lower().split(",", false)
	DirAccess.make_dir_recursive_absolute(_out_dir)
	physics_interpolation = false
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	root.add_child(_game)
	_cam = Camera3D.new()
	_cam.fov = 35.0
	root.add_child(_cam)
	_run()


func _run() -> void:
	await create_timer(0.6).timeout
	# From here on nothing moves unless this script steps it.
	_game.play_controller.set_physics_process(false)
	_game.hud.visible = false
	_subject = _game.home.players[3]
	_states = HoldStates.new(_game, _subject)
	# Only he is in the pictures.
	for other: Player in _game.play_controller.players:
		other.visible = other == _subject
	var first: bool = true
	for ratings: PlayerRatings in _subjects():
		_states.dress(ratings)
		_prefix = ratings.display_name.to_lower().replace(" ", "_") + "_"
		print("player: ", ratings.display_name)
		# The kit is drawn a moment after the model is made.
		for i: int in 4:
			await process_frame
		await _sequences(first or not _move_filter.is_empty())
		first = false
	quit(0)


## The players to show: the ones asked for, or one of each extreme of build.
func _subjects() -> Array[PlayerRatings]:
	var people: Array[PlayerRatings] = []
	for team: TeamData in _game.league.teams:
		if team.roster == null:
			continue
		for ratings: PlayerRatings in team.roster.players:
			if ratings.look != null and ratings.look.person_id() != "":
				people.append(ratings)
	var chosen: Array[PlayerRatings] = []
	if not _player_filter.is_empty():
		for ratings: PlayerRatings in people:
			for text: String in _player_filter:
				if ratings.display_name.to_lower().contains(text) and not chosen.has(ratings):
					chosen.append(ratings)
		return chosen
	var widest: PlayerRatings = null
	var narrowest: PlayerRatings = null
	var shortest: PlayerRatings = null
	var most: float = 0.0
	var least: float = INF
	for ratings: PlayerRatings in people:
		var info: KitBase = KitBase.of_person(ratings.look.person_id())
		var wide: float = 0.0
		for ring: Vector4 in info.trunk:
			wide = maxf(wide, ring.y)
		wide /= info.top_z("")
		if wide > most:
			most = wide
			widest = ratings
		if wide < least:
			least = wide
			narrowest = ratings
		if shortest == null or ratings.look.height_in < shortest.look.height_in:
			shortest = ratings
	for ratings: PlayerRatings in [widest, narrowest, shortest]:
		if ratings != null and not chosen.has(ratings):
			chosen.append(ratings)
	return chosen


func _wanted(label: String) -> bool:
	if _move_filter.is_empty():
		return true
	for text: String in _move_filter:
		if label.contains(text):
			return true
	return false


## Every sequence for the player being shown. The knock-downs look the same on
## everybody, so `falls` says whether this player's are worth the time.
func _sequences(falls: bool) -> void:
	if _wanted("walk"):
		await _stride("walk", 2.6, false, 5)
	if _wanted("run"):
		await _stride("run", 1.0, false, 4)
	if _wanted("sprint"):
		await _stride("sprint", 1.0, true, 3)
	if _wanted("backpedal"):
		await _backpedal()
	if _wanted("shuffle"):
		await _shuffle()
	if _wanted("stance_offense"):
		await _stance("stance_offense", 0)
	if _wanted("stance_defense"):
		await _stance("stance_defense", 1)
	if _wanted("jump"):
		await _jump()
	for kind: int in PlayerAnimator.IDLES:
		if _wanted("idle_%d" % kind):
			await _idle(kind)
	for state: String in HoldStates.STATES:
		if _wanted("hold_" + state):
			await _hold(state)
	if not falls or not _wanted("fall"):
		return
	var k: Tuning = _game.tuning
	var ahead: Vector3 = Vector3.RIGHT
	var side: Vector3 = Vector3.BACK
	await _knockdown("fall_front_high", ahead * 7.0, -ahead * 10.0, PlayerFall.Kind.HIGH, false, false)
	await _knockdown("fall_behind_high", ahead * 7.0, ahead * 10.0, PlayerFall.Kind.HIGH, false, false)
	await _knockdown("fall_side_high", ahead * 7.0, side * 10.0, PlayerFall.Kind.HIGH, false, false)
	await _knockdown("fall_low_flip", ahead * 9.0, -ahead * 8.0, PlayerFall.Kind.LOW, false, true)
	await _knockdown("fall_low_trip", ahead * 4.0, side * 8.0, PlayerFall.Kind.LOW, false, false)
	await _knockdown("fall_airborne", ahead * 6.0, -ahead * 8.0, PlayerFall.Kind.HIGH, true, false)
	await _knockdown("fall_wrap", ahead * 7.0, (side - ahead * 0.3).normalized() * 8.0, PlayerFall.Kind.WRAP, false, false)
	await _knockdown("fall_pancake", Vector3.ZERO, -ahead * 4.0, PlayerFall.Kind.PANCAKE, false, false, k.block_beaten_time)
	await _knockdown("fall_bounce_off", ahead * 6.0, -ahead * 3.0, PlayerFall.Kind.BOUNCE_OFF, false, false, k.broken_tackle_stun)
	await _dive()


## One way of holding the ball, six moments of it: seen from his left side
## (the arm the ball is carried in) and from in front.
func _hold(state: String) -> void:
	_states.begin(state)
	var total: int = HoldStates.STATES[state]
	var top: Array[Image] = []
	var done: int = 0
	for i: int in 6:
		@warning_ignore("integer_division")
		var at: int = total * (i + 1) / 6
		while done < at and _states.step():
			done += 1
		await _shot(4.2, Vector3(0.6, 0.5, -1.0))
		top.append(_strip.pop_back())
		await _shot(4.2, Vector3(1.0, 0.5, 0.25))
	var tile: Vector2i = top[0].get_size()
	var sheet: Image = Image.create(tile.x * 6, tile.y * 2, false, top[0].get_format())
	for i: int in 6:
		sheet.blit_rect(top[i], Rect2i(Vector2i.ZERO, tile), Vector2i(tile.x * i, 0))
		sheet.blit_rect(_strip[i], Rect2i(Vector2i.ZERO, tile), Vector2i(tile.x * i, tile.y))
	_strip.clear()
	sheet.save_png(_out_dir.path_join(_prefix + "hold_" + state + ".png"))
	print("saved hold_", state)


func _place(velocity: Vector3) -> void:
	_subject.reset_for_play(SPOT, Vector3.RIGHT)
	_subject.frozen = false
	_subject.velocity = velocity
	_subject.move_input = velocity.normalized()


func _step(ticks: int) -> void:
	for i: int in ticks:
		_subject.integrate(TICK)


## Six frames spread over one stride cycle, from the side.
func _stride(label: String, speed_divisor: float, turbo: bool, gap: int) -> void:
	_place(Vector3.ZERO)
	_subject.move_input = Vector3.RIGHT / speed_divisor
	_subject.wants_turbo = turbo
	_step(50)
	for i: int in 6:
		_step(gap)
		await _shot(5.5)
	_subject.wants_turbo = false
	_save_sheet(label)


## A quarterback dropping back: moving one way, facing the other.
func _backpedal() -> void:
	_place(Vector3.ZERO)
	_subject.look_dir = Vector3.RIGHT
	for i: int in 6:
		for tick: int in 6 if i > 0 else 30:
			_subject.move_input = Vector3.LEFT * 0.8
			_subject.integrate(TICK)
		await _shot(5.5)
	_subject.look_dir = Vector3.ZERO
	_save_sheet("backpedal")


## Standing about with nothing to do, in way `kind` of the animator's.
func _idle(kind: int) -> void:
	_place(Vector3.ZERO)
	_subject.animator.idle_pick = kind
	_step(70)
	for i: int in 6:
		_step(14)
		await _shot(5.0, Vector3(1.0, 0.3, 0.6) if i % 2 == 0 else Vector3(0.2, 0.3, 1.0))
	_subject.animator.idle_pick = -1
	_save_sheet("idle_%d" % kind)


## Lined up before the snap as a lineman: of the offence (0) or the defence (1).
## Seen from the side, from in front and to one side, and from behind.
func _stance(label: String, kind: int) -> void:
	_place(Vector3.ZERO)
	_subject.frozen = true
	_subject.animator.stance_pick = kind
	_step(60)
	for from: Vector3 in [Vector3(0.0, 0.15, 1.0), Vector3(1.0, 0.25, 0.6), Vector3(-0.8, 0.4, -1.0)]:
		await _shot(4.4, from)
	_subject.animator.stance_pick = -1
	_subject.frozen = false
	_save_sheet(label)


## A jump off a run, from leaving the turf to standing on it again.
func _jump() -> void:
	_place(Vector3.RIGHT * 6.0)
	_step(20)
	_subject.start_jump()
	var at: Array[int] = [2, 6, 11, 16, 21, 26, 30, 34, 42]
	var done: int = 0
	for i: int in at.size():
		_step(at[i] - done)
		done = at[i]
		await _shot(7.0)
	_save_sheet("jump")


## Moving across the way he faces, seen from in front: a sideways shuffle.
func _shuffle() -> void:
	_place(Vector3.ZERO)
	_subject.look_dir = Vector3.BACK
	for i: int in 8:
		for tick: int in 4 if i > 0 else 40:
			_subject.move_input = Vector3.RIGHT * 0.8
			_subject.integrate(TICK)
		await _shot(5.5, Vector3(0.0, 0.25, 1.0))
	_subject.look_dir = Vector3.ZERO
	_save_sheet("shuffle")


func _knockdown(label: String, velocity: Vector3, impulse: Vector3, kind: PlayerFall.Kind, jump: bool, want_flip: bool, duration: float = 1.1) -> void:
	for attempt: int in 40:
		_place(velocity)
		_step(20)
		if jump:
			_subject.start_jump()
			_step(10)
		_subject.move_input = Vector3.ZERO
		_subject.knock_down(impulse, duration, kind)
		if _subject.fall.flip == want_flip:
			break
	var total: int = int(duration * 60.0)
	var at: Array[int] = [4, 10, 17, 26, total - 22, total - 12, total - 4]
	var done: int = 0
	for i: int in at.size():
		_step(at[i] - done)
		done = at[i]
		await _shot(7.0)
	_save_sheet(label)


func _dive() -> void:
	_place(Vector3.RIGHT * 7.0)
	_step(20)
	_subject.start_dive(Vector3.RIGHT)
	var at: Array[int] = [6, 14, 20, 28, 45, 54, 60]
	var done: int = 0
	for i: int in at.size():
		_step(at[i] - done)
		done = at[i]
		await _shot(7.0)
	_save_sheet("fall_dive")


## One picture of him from `distance` away. `from` is where the camera is from
## him, as a direction: left out, from his right side and a little ahead.
func _shot(distance: float, from: Vector3 = Vector3.ZERO) -> void:
	var target: Vector3 = _subject.position + Vector3(0.0, 1.0 + _subject.air_height(), 0.0)
	var eye: Vector3 = target + Vector3(distance * 0.25, 1.2, distance)
	if from != Vector3.ZERO:
		eye = target + from.normalized() * distance
	_cam.look_at_from_position(eye, target, Vector3.UP)
	_cam.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	# Keep the middle of the frame, where the player is.
	var width: int = image.get_width() * 2 / 5
	_strip.append(image.get_region(Rect2i((image.get_width() - width) / 2, 0, width, image.get_height())))


func _save_sheet(label: String) -> void:
	if _strip.is_empty():
		return
	var tile: Vector2i = _strip[0].get_size()
	var sheet: Image = Image.create(tile.x * _strip.size(), tile.y, false, _strip[0].get_format())
	for i: int in _strip.size():
		sheet.blit_rect(_strip[i], Rect2i(Vector2i.ZERO, tile), Vector2i(tile.x * i, 0))
	sheet.save_png(_out_dir.path_join(_prefix + label + ".png"))
	print("saved ", label)
	_strip.clear()
