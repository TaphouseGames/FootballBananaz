extends SceneTree
## Pictures of what a game does to a kit (PlayerStains): players of a team at
## four points of a game (clean, a few falls in, halftime, the end), each in the
## away and the home kit, from in front, a quarter turned, from behind at an
## angle and behind.
##   stains_<team>.png         the whole body
##   stains_<team>_close_<n>.png   the two players n% of the way through a
##                             game, from the knees up
##   stains_<team>_far.png     small, as the game's camera has them
## Needs a window (no --headless), since headless does not render.
##
## Run:  godot --path . --script res://tests/stain_gallery.gd -- out=<folder>
## Optional user args after "--":
##   team=<name>   a file name in resources/teams, without .tres (bananaz)
##   seed=<n>      other stains

const STAGES: PackedFloat32Array = [0.0, 0.2, 0.5, 1.0]
const TURNS: PackedFloat32Array = [0.0, 0.7, 2.4, 3.14159]

var _out_dir: String = "user://stain_gallery"
var _team: String = "bananaz"
var _seed: int = 7
var _cam: Camera3D
var _view: SubViewport
var _models: Array[PlayerModel] = []
## Kept so the stains are not freed under their materials.
var _stains: Array[PlayerStains] = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("team="):
			_team = arg.trim_prefix("team=")
		elif arg.begins_with("seed="):
			_seed = int(arg.trim_prefix("seed="))
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.42, 0.2)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	_view.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	_view.add_child(sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_cam)
	_run()


func _run() -> void:
	await process_frame
	var team: TeamData = load("res://resources/teams/%s.tres" % _team) as TeamData
	if team == null or team.roster == null:
		print("no such team: ", _team)
		quit(1)
		return
	var tuning: Tuning = Tuning.new()
	var spacing: float = 1.5
	var count: int = STAGES.size() * 2
	for i: int in count:
		@warning_ignore("integer_division")
		var stage: int = i / 2
		var ratings: PlayerRatings = team.roster.players[(i % 2 * 3 + stage) % team.roster.players.size()]
		var model: PlayerModel = PlayerModel.new()
		_view.add_child(model)
		model.show_look(ratings.look_or_default(), team.team_color, ratings.number, ratings.display_name, i % 2 == 1)
		model.position = Vector3((float(i) - float(count - 1) / 2.0) * spacing, 0.0, 0.0)
		_models.append(model)
		var stains: PlayerStains = PlayerStains.new()
		stains.setup(model, tuning)
		stains._rng.seed = _seed * 100 + i
		stains.age_to(STAGES[stage])
		_stains.append(stains)
	await _sheet("stains_%s" % _team, 0, count, spacing, 2.35, 1.1, 800)
	await _sheet("stains_%s_far" % _team, 0, count, spacing, 2.35, 1.1, 110)
	for stage: int in STAGES.size():
		if STAGES[stage] > 0.0:
			await _sheet("stains_%s_close_%d" % [_team, roundi(STAGES[stage] * 100.0)], stage * 2, 2, spacing, 1.5, 0.95, 900)
	print("stain gallery saved to ", ProjectSettings.globalize_path(_out_dir))
	quit()


## One picture of `count` of the models from `first` on, side by side, a row
## for each side they are seen from: `tall` metres from the bottom of a row to its top, the middle of it
## `middle` metres up, a row `row_px` high.
func _sheet(sheet: String, first: int, count: int, spacing: float, tall: float, middle: float, row_px: int) -> void:
	var cell_px: int = roundi(spacing / tall * float(row_px))
	_view.size = Vector2i(cell_px * count, row_px)
	_cam.size = tall
	var across: float = (_models[first].position.x + _models[first + count - 1].position.x) / 2.0
	_cam.look_at_from_position(Vector3(across, middle, 10.0), Vector3(across, middle, 0.0))
	var picture: Image = Image.create_empty(_view.size.x, row_px * TURNS.size(), false, Image.FORMAT_RGBA8)
	for row: int in TURNS.size():
		for model: PlayerModel in _models:
			model.rotation.y = TURNS[row]
		for frame: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot: Image = _view.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		picture.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(0, row * row_px))
	picture.save_png(_out_dir.path_join("%s.png" % sheet))
	print("saved ", sheet)
