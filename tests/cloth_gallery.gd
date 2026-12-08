extends SceneTree
## Pictures of a team whose players wear the uniform as cloth garments
## (tools/fit_uniform.py, kit_cloth.gdshader), to look for what should not
## show: the base layer under the cloth, skin through it, a jersey that rides
## up off the pants. Both sides are that team, so every player is seen twice.
##   1_lineup_<n>_*   each player in his stance before the snap, from in
##                    front, from behind and from low behind (bent over)
##   2_move_<n>_*     each in the air, diving, face down and on his back
##   6_sway_<n>_*   each with the cloth thrown by a hit and trailing in a sprint
##   3_dance_<style>  the scorer in every dance, front and back
##   4_cheer_<n>, 5_sulk_<n>   each team mate cheering and each opponent
##                    sulking, front and back
## Needs a window (no --headless).
##
## Run:  godot --path . --resolution 700x700 --script res://tests/cloth_gallery.gd -- out=<folder>
## Optional user args after "--":
##   team=<name>   the team (a file name in resources/teams), bananaz if not given
##   check=1       looks for the base layer itself: the shader shows it in a
##                 colour nothing else has, each picture is searched for that,
##                 only pictures with some are saved, and the exit code is 1
##                 if there were any. Look at those; the rest need no look.
##   check=2       the same with the cloth taken away: every player should
##                 then be found, or the check is blind to their base layer

var _out_dir: String = "user://cloth_gallery"
var _team: String = "bananaz"
var _check: int = 0
var _leaks: int = 0
## A picture with less of it marked than this is not a leak: a sliver seen up
## a pant leg, not something anybody sees in a game.
const LEAK_SHARE: float = 0.0001
var _game: Game
var _cam: Camera3D


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out_dir = arg.trim_prefix("out=")
		elif arg.begins_with("check="):
			_check = int(arg.trim_prefix("check="))
		elif arg.begins_with("team="):
			_team = arg.trim_prefix("team=")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	_game.tuning.scored_banner_time = 300.0
	_game.tuning.cheap_shot_chance = 0.0
	# (by file name, as the roster and the skill name a team: its short name
	# is spelled another way for some, and a team not found would be the
	# game's own pick of two teams, checked under the wrong name)
	var pick: int = -1
	for i: int in _game.league.teams.size():
		if _game.league.teams[i].resource_path.get_file().get_basename() == _team:
			pick = i
	if pick < 0:
		printerr("CLOTH GALLERY: no team '%s' in resources/teams" % _team)
		quit(1)
		return
	Game.team_picks = PackedInt32Array([pick, pick])
	root.add_child(_game)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	root.add_child(_cam)
	_run()


func _run() -> void:
	await _wait(0.5)
	var pc: PlayController = _game.play_controller
	for player: Player in pc.players:
		var material: ShaderMaterial = player.model.body_mesh.material_override as ShaderMaterial
		material.set_shader_parameter(&"leak_check", _check)
		# The base layer is on the trunk and the top of the thighs: from well
		# under the crotch up to the neck, as the body was measured at rest.
		# (Not the head: grey hair and a moustache are grey too.)
		var trunk: PackedVector4Array = player.model._info.trunk
		if trunk.size() > 1:
			material.set_shader_parameter(&"leak_span", Vector2(trunk[0].x * 0.6, trunk[trunk.size() - 1].x))
	_game.start_drive(_game.home, _game.tuning.yard_to_x(_game.home.attack_dir, 50.0))
	pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	await _wait(0.6)
	paused = true
	for n: int in _game.home.players.size():
		var player: Player = _game.home.players[n]
		await _round("1_lineup_%d" % n, player, 0.9)
		await _shot("1_lineup_%d_low" % n, player.position - player.facing * 2.2 + Vector3(0.0, 0.5, 0.0), player.position + Vector3(0.0, 0.8, 0.0), player)
	paused = false

	for n: int in _game.away.players.size():
		var player: Player = _game.away.players[n]
		_stand(player)
		await _wait(0.3)
		player.start_jump()
		await _wait(0.2)
		paused = true
		await _round("2_move_%d_jump" % n, player, 1.3)
		paused = false
		await _wait(1.2)
		_stand(player, Vector3(1.0, 0.0, 0.0))
		await _wait(0.3)
		player.start_dive(player.facing)
		await _wait(0.16)
		await _freeze("2_move_%d_dive" % n, player.position + Vector3(0.0, 1.2, 3.4), player.position + Vector3(0.0, 0.6, 0.0), player)
		await _wait(0.45)
		await _freeze("2_move_%d_face_down" % n, player.position + Vector3(0.0, 2.0, 2.8), player.position + Vector3(0.0, 0.2, 0.0), player)
		await _wait(1.5)
		_stand(player)
		await _wait(0.3)
		player.knock_down(player.facing * -6.0, 1.1)
		await _wait(0.5)
		await _freeze("2_move_%d_on_back" % n, player.position + Vector3(0.0, 2.0, 2.8), player.position + Vector3(0.0, 0.2, 0.0), player)
		await _wait(1.5)

	# The sway of the cloth, as far as it goes: thrown to one side (a hit), and
	# trailing behind a sprint.
	for n: int in _game.away.players.size():
		var player: Player = _game.away.players[n]
		_stand(player)
		await _wait(0.3)
		if player.model == null:
			print("NO MODEL %s: no sway pictures of this player" % player.ratings.display_name)
			continue
		paused = true
		for throw: Array in [["hit", Vector3(12.0, 0.0, 0.0)], ["sprint", Vector3(0.0, 0.0, 8.0)]]:
			player.model._lag = Vector3.ZERO
			player.model._lag_speed = Vector3.ZERO
			player.model._last_velocity = Vector3.ZERO
			player.model.sway(0.016, throw[1])
			for i: int in 4:
				player.model.sway(0.016, throw[1])
			await _round("6_sway_%d_%s" % [n, throw[0]], player, 0.9)
		player.model.sway(0.016, Vector3.ZERO)
		paused = false

	# A touchdown: the scorer dances, his side cheers, the other sulks.
	var team: Team = _game.home
	_game.conversion = false
	_game.start_drive(team, _game.tuning.yard_to_x(team.attack_dir, 92.0))
	pc.line_up(_game.offense_playbook.plays[0], _game.defense_playbook.plays[0])
	pc.snap()
	pc.state_machine.transition(&"Live")
	await physics_frame
	await physics_frame
	var scorer: Player = pc.ball.carrier
	scorer.position = Vector3(_game.tuning.goal_x(team.attack_dir) + float(team.attack_dir) * 4.0, 0.0, 0.0)
	await _wait(4.5)
	for style: int in PlayerAnimator.DANCES:
		pc.celebration_style = style
		for moment: int in 3:
			await _wait(0.3)
			paused = true
			await _round("3_dance_%d_%d" % [style, moment], scorer, 1.1)
			paused = false
	for group: Array in [["4_cheer", team], ["5_sulk", team.opponent]]:
		var side: Team = group[1]
		for n: int in side.players.size():
			var player: Player = side.players[n]
			if player == scorer:
				continue
			paused = true
			await _round("%s_%d" % [group[0], n], player, 1.1)
			paused = false
			await _wait(0.2)
	Game.team_picks = PackedInt32Array([-1, -1])
	if _check > 0:
		print("LEAKS: %d pictures show the base layer" % _leaks)
	quit(1 if _leaks > 0 else 0)


func _stand(player: Player, facing: Vector3 = Vector3(0.0, 0.0, 1.0)) -> void:
	player.reset_for_play(Vector3.ZERO, facing)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## From in front of him and from behind.
func _round(label: String, player: Player, height: float) -> void:
	var middle: Vector3 = player.position + Vector3(0.0, height, 0.0)
	await _shot(label + "_front", middle + player.facing * 3.3 + Vector3(0.0, 0.4, 0.0), middle, player)
	await _shot(label + "_back", middle - player.facing * 3.3 + Vector3(0.0, 0.4, 0.0), middle, player)


func _freeze(label: String, eye: Vector3, target: Vector3, player: Player) -> void:
	paused = true
	await _shot(label, eye, target, player)
	paused = false


## The picture, with nobody but him in it.
func _shot(label: String, eye: Vector3, target: Vector3, player: Player) -> void:
	for other: Player in _game.play_controller.players:
		other.visible = other == player
	_cam.look_at_from_position(eye, target, Vector3.UP)
	_cam.reset_physics_interpolation()
	_cam.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if _check > 0:
		var marked: int = 0
		var data: PackedByteArray = image.get_data()
		var step: int = data.size() / (image.get_width() * image.get_height())
		for i: int in range(0, data.size(), step):
			# (the mark and nothing near it: the purple of the Grapes' kit is
			# red and blue with little green too, but nowhere near as bright)
			if data[i] > 215 and data[i + 2] > 215 and data[i + 1] < 60:
				marked += 1
		if marked >= int(LEAK_SHARE * image.get_width() * image.get_height()):
			_leaks += 1
			print("LEAK %s (%s): %d pixels" % [label, player.ratings.display_name, marked])
			image.save_png(_out_dir.path_join(label + ".png"))
	else:
		image.save_png(_out_dir.path_join(label + ".png"))
		print("saved ", label)
	for other: Player in _game.play_controller.players:
		other.visible = true
