extends SceneTree
## Headless check that a footballer is as wide as his or her model: the width
## every roster player comes to (Player.body_size, Tuning "Body size"), that
## the players of a match have it, how far apart two wide, two narrow and two
## median bodies are held, and how near the wall a wide and a narrow one get.
## And what else goes by size: the tall reach further for a catch and a tipped
## ball, the small are harder to cover and to tackle.
##
## The play is lined up and snapped, then stopped, and each case moves the
## players by hand.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/body_size_check.gd

const DT: float = 1.0 / 60.0
## How much bigger than life the model stands on the field (the Model node of
## scenes/player.tscn).
const FIELD_SCALE: float = 1.25
## Tackles tried per build in _check_tackle().
const TACKLES: int = 300

var _game: Game
var _pc: PlayController
var _tuning: Tuning
var _done: bool = false
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_game = scene.instantiate() as Game
	_game.autoplay = true
	root.add_child(_game)
	physics_frame.connect(_tick)


func _tick() -> void:
	if _done or _game == null or not _game.is_node_ready() or _game.play_controller == null:
		return
	_done = true
	_pc = _game.play_controller
	_tuning = _game.tuning
	_check_league()
	_stage()
	_check_match()
	_check_apart()
	_check_wall()
	_check_reach()
	_check_cover()
	_check_tackle()
	_finish()


# --- The cases ---------------------------------------------------------------------

## Every roster player's width is inside the limits, the league is spread over
## them, and its middle is where Tuning says it is.
func _check_league() -> void:
	var league: League = load("res://resources/league.tres")
	var sizes: PackedFloat32Array = PackedFloat32Array()
	var halves: PackedFloat32Array = PackedFloat32Array()
	var off: Tuning = _tuning.duplicate() as Tuning
	off.body_size_weight = 0.0
	for team: TeamData in league.teams:
		for ratings: PlayerRatings in team.roster.players:
			var look: PlayerLook = ratings.look_or_default()
			var size: float = Player.body_size(look, FIELD_SCALE, _tuning)
			sizes.append(size)
			halves.append(PlayerModel.body_half(look) * FIELD_SCALE)
			_expect(size >= _tuning.body_size_limits.x - 0.0001 and size <= _tuning.body_size_limits.y + 0.0001, "%s is %.3f yd off the usual width, outside the limits" % [ratings.display_name, size])
			_expect(is_zero_approx(Player.body_size(look, FIELD_SCALE, off)), "%s has a width of his own with body_size_weight at 0" % ratings.display_name)
	sizes.sort()
	halves.sort()
	var median: float = halves[halves.size() / 2]
	print("league:       %d players, widths %+.3f to %+.3f yd, median breadth %.3f yd" % [sizes.size(), sizes[0], sizes[sizes.size() - 1], median])
	_expect(sizes[sizes.size() - 1] - sizes[0] >= 0.15, "the widest and the narrowest player are only %.3f yd apart" % (sizes[sizes.size() - 1] - sizes[0]))
	_expect(absf(median - _tuning.body_size_reference) <= 0.02, "the league's median breadth is %.3f yd, Tuning.body_size_reference %.3f" % [median, _tuning.body_size_reference])
	var stock: PlayerLook = PlayerLook.new()
	stock.height_in = 70
	var tall: PlayerLook = PlayerLook.new()
	tall.height_in = 80
	_expect(PlayerModel.body_half(stock) > 0.0, "a body nothing was measured on has no breadth")
	_expect(PlayerModel.body_half(tall) > PlayerModel.body_half(stock), "a taller body nothing was measured on is no wider")


## The players on the field have the width of their look, and the two teams
## between them are not all the same.
func _check_match() -> void:
	var least: float = INF
	var most: float = -INF
	for player: Player in _pc.players:
		var want: float = Player.body_size(player.ratings.look_or_default(), FIELD_SCALE, _tuning)
		_expect(is_equal_approx(player.extra_radius, want), "%s is %+.3f yd wide on the field, his look says %+.3f" % [player.ratings.display_name, player.extra_radius, want])
		_expect(is_equal_approx(player.radius(), _tuning.player_radius + player.extra_radius), "%s's radius is not player_radius and his own width" % player.ratings.display_name)
		least = minf(least, player.extra_radius)
		most = maxf(most, player.extra_radius)
	print("match:        widths %+.3f to %+.3f yd" % [least, most])
	_expect(most - least >= 0.1, "the players of the match are all within %.3f yd of each other in width" % (most - least))


## Two wide bodies are held further apart than two narrow ones, by as much as
## they are wider; two of the median width exactly as far as before.
func _check_apart() -> void:
	var home: Array[Player] = _by_width(_game.home)
	var away: Array[Player] = _by_width(_game.away)
	var narrow: float = _settle(home[0], home[1])
	var wide: float = _settle(home[home.size() - 1], home[home.size() - 2])
	var narrow_extra: float = home[0].extra_radius + home[1].extra_radius
	var wide_extra: float = home[home.size() - 1].extra_radius + home[home.size() - 2].extra_radius
	print("teammates:    two narrow %.3f yd apart, two wide %.3f yd" % [narrow, wide])
	_expect(absf(narrow - (_tuning.player_radius * 2.0 + narrow_extra)) < 0.01, "two narrow teammates stand %.3f yd apart, not %.3f" % [narrow, _tuning.player_radius * 2.0 + narrow_extra])
	_expect(absf(wide - (_tuning.player_radius * 2.0 + wide_extra)) < 0.01, "two wide teammates stand %.3f yd apart, not %.3f" % [wide, _tuning.player_radius * 2.0 + wide_extra])
	_expect(wide > narrow + 0.05, "two wide teammates stand no further apart than two narrow ones")

	var a: Player = home[home.size() - 1]
	var b: Player = away[away.size() - 1]
	var foes: float = _settle(a, b)
	var small: float = _settle(home[0], away[0])
	print("opponents:    two narrow %.3f yd apart, two wide %.3f yd" % [small, foes])
	_expect(absf(foes - (_tuning.body_radius * 2.0 + a.extra_radius + b.extra_radius)) < 0.01, "two wide opponents stand %.3f yd apart, not %.3f" % [foes, _tuning.body_radius * 2.0 + a.extra_radius + b.extra_radius])
	_expect(foes > small + 0.05, "two wide opponents stand no further apart than two narrow ones")

	var kept: Vector2 = Vector2(a.extra_radius, b.extra_radius)
	a.extra_radius = 0.0
	b.extra_radius = 0.0
	var median: float = _settle(a, b)
	a.extra_radius = kept.x
	b.extra_radius = kept.y
	print("median:       two opponents of the median width %.3f yd apart" % median)
	_expect(absf(median - _tuning.body_radius * 2.0) < 0.01, "two opponents of the median width stand %.3f yd apart, not %.3f" % [median, _tuning.body_radius * 2.0])


## A wide player run at the wall stops further from it than a narrow one.
func _check_wall() -> void:
	var team: Array[Player] = _by_width(_game.away)
	var narrow: float = _run_at_wall(team[0])
	var wide: float = _run_at_wall(team[team.size() - 1])
	print("wall:         a narrow player %.3f yd from it, a wide one %.3f yd" % [narrow, wide])
	_expect(absf(narrow - (_tuning.wall_standoff + team[0].extra_radius)) < 0.03, "a narrow player stands %.3f yd from the wall, not %.3f" % [narrow, _tuning.wall_standoff + team[0].extra_radius])
	_expect(absf(wide - (_tuning.wall_standoff + team[team.size() - 1].extra_radius)) < 0.03, "a wide player stands %.3f yd from the wall, not %.3f" % [wide, _tuning.wall_standoff + team[team.size() - 1].extra_radius])
	_expect(wide > narrow + 0.05, "a wide player gets as near the wall as a narrow one")


## The tall reach further and higher than the short: for a catch, for a tipped
## ball, and their reach is what their look says.
func _check_reach() -> void:
	var least: Player = null
	var most: Player = null
	for player: Player in _pc.players:
		var look: PlayerLook = player.ratings.look_or_default()
		_expect(is_equal_approx(player.reach_scale, 1.0 + Player.body_reach(look, _tuning)), "%s's reach is not what his look says" % player.ratings.display_name)
		_expect(player.reach_scale >= 1.0 + _tuning.body_reach_limits.x - 0.0001 and player.reach_scale <= 1.0 + _tuning.body_reach_limits.y + 0.0001, "%s's reach is outside the limits" % player.ratings.display_name)
		_expect(player.build >= -1.0 and player.build <= 1.0 and is_equal_approx(player.smallness(), maxf(-player.build, 0.0)), "%s's build is %.2f, smallness %.2f" % [player.ratings.display_name, player.build, player.smallness()])
		if player.team != _pc.defense:
			continue
		if least == null or player.reach_scale < least.reach_scale:
			least = player
		if most == null or player.reach_scale > most.reach_scale:
			most = player
	var spot: Vector3 = Vector3(60.0, 0.0, 0.0)
	var short_reach: float = _pc.catch_reach(least, spot)
	var tall_reach: float = _pc.catch_reach(most, spot)
	print("reach:        the shortest defender %.3f yd (x%.3f), the tallest %.3f yd (x%.3f)" % [short_reach, least.reach_scale, tall_reach, most.reach_scale])
	_expect(is_equal_approx(short_reach, _tuning.defender_catch_radius * least.reach_scale), "the shortest defender reaches %.3f yd" % short_reach)
	_expect(is_equal_approx(tall_reach, _tuning.defender_catch_radius * most.reach_scale), "the tallest defender reaches %.3f yd" % tall_reach)
	_expect(tall_reach > short_reach + 0.05, "the tallest defender reaches no further than the shortest")

	# A tipped ball just over what a median player gets a hand to, right by both.
	_put(least, Vector3(60.0, 0.0, 0.0))
	_put(most, Vector3(60.0, 0.0, 0.0))
	var kept: Vector3 = _pc.ball.position
	_pc.ball.position = Vector3(60.2, _tuning.tip_catch_height * 1.01, 0.0)
	var short_gets: bool = _pc.reaches_tip(least)
	var tall_gets: bool = _pc.reaches_tip(most)
	_pc.ball.position = kept
	print("tipped ball:  %.2f yd up, the shortest %s, the tallest %s" % [_tuning.tip_catch_height * 1.01, "gets it" if short_gets else "does not", "gets it" if tall_gets else "does not"])
	_expect(tall_gets and not short_gets, "a tipped ball just over the usual height: the tallest %s, the shortest %s" % ["gets it" if tall_gets else "does not", "gets it" if short_gets else "does not"])


## The defender on a small receiver is later on his cuts than on the same
## receiver at the median build.
func _check_cover() -> void:
	var defender: Player = _pc.defense.players[0]
	var target: Player = _pc.offense.players[_pc.offense.players.size() - 1]
	var kept: float = target.build
	target.build = 0.0
	var usual: float = defender.brain._cover_handicap(target)
	target.build = 1.0
	var big: float = defender.brain._cover_handicap(target)
	target.build = -1.0
	var small: float = defender.brain._cover_handicap(target)
	target.build = kept
	print("coverage:     handicap %.3f on a median receiver, %.3f on the smallest, %.3f on the biggest" % [usual, small, big])
	_expect(is_equal_approx(small, usual * (1.0 + _tuning.body_small_open_gain)), "covering the smallest receiver the handicap is %.3f, not %.3f" % [small, usual * (1.0 + _tuning.body_small_open_gain)])
	_expect(is_equal_approx(big, usual), "a big receiver is covered differently from a median one")


## The smallest carrier breaks more tackles than the same carrier at the
## median build. The cut is turned well up so that a few hundred tackles show it.
func _check_tackle() -> void:
	var kept: float = _tuning.body_small_tackle_cut
	_tuning.body_small_tackle_cut = 0.5
	var usual: int = _broken(0.0)
	var small: int = _broken(-1.0)
	var big: int = _broken(1.0)
	_tuning.body_small_tackle_cut = kept
	print("tackles:      of %d each, %d broken by a median carrier, %d by the smallest, %d by the biggest" % [TACKLES, usual, small, big])
	_expect(small > usual + TACKLES / 10, "the smallest carrier broke %d of %d tackles, a median one %d" % [small, TACKLES, usual])
	_expect(absi(big - usual) < TACKLES / 8, "the biggest carrier broke %d of %d tackles, a median one %d" % [big, TACKLES, usual])


## How many of TACKLES tackles the quarterback breaks at this build.
func _broken(build: float) -> int:
	var before: int = _game.get_stat(&"broken_tackles")
	for i: int in TACKLES:
		_stage()
		var carrier: Player = _pc.ball.carrier
		var tackler: Player = _pc.defense.players[0]
		var own: float = carrier.build
		carrier.build = build
		_put(carrier, Vector3(60.0, 0.0, 0.0))
		_put(tackler, Vector3(60.8, 0.0, 0.0))
		tackler.tackle_cooldown = 0.0
		tackler.block_slow_timer = 0.0
		_pc._attempt_tackle(tackler, carrier, false)
		carrier.build = own
	return _game.get_stat(&"broken_tackles") - before


# --- Helpers -----------------------------------------------------------------------

func _stage() -> void:
	var team: Team = _game.home
	_pc.process_mode = Node.PROCESS_MODE_INHERIT
	_game.conversion = false
	_game.half = 1
	_game.clock = 100.0
	_game.start_drive(team, _tuning.yard_to_x(team.attack_dir, 40.0))
	var play: OffensePlay = null
	for candidate: OffensePlay in _game.offense_playbook.plays:
		if not candidate.is_run and not candidate.play_action and not candidate.flea_flicker:
			play = candidate
			break
	_pc.line_up(play, _game.defense_playbook.plays[0])
	_pc.snap()
	_pc.state_machine.transition(&"Live")
	_pc.process_mode = Node.PROCESS_MODE_DISABLED


## The team's players, narrowest first.
func _by_width(team: Team) -> Array[Player]:
	var sorted: Array[Player] = []
	sorted.assign(team.players)
	sorted.sort_custom(func(a: Player, b: Player) -> bool: return a.extra_radius < b.extra_radius)
	return sorted


## Stands `a` and `b` nearly on one spot, everybody else far away, and returns
## how far apart the game leaves them.
func _settle(a: Player, b: Player) -> float:
	var row: int = 0
	for player: Player in _pc.players:
		_put(player, Vector3(10.0 + 3.0 * float(row), 0.0, -15.0 + 6.0 * float(row % 6)))
		player.is_blocking = false
		row += 1
	_put(a, Vector3(60.0, 0.0, 0.0))
	_put(b, Vector3(60.1, 0.0, 0.05))
	_pc._pushes.resize(_pc.players.size())
	for i: int in 30:
		_pc._separate_bodies()
	return Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length()


func _run_at_wall(player: Player) -> float:
	var side: float = _tuning.half_width() + _tuning.wall_gap
	_put(player, Vector3(50.0, 0.0, side - 3.0))
	player.move_input = Vector3(0.0, 0.0, 1.0)
	for i: int in 90:
		player.integrate(DT)
	return -Stadium.wall_distance(_tuning, player.position.x, player.position.z)


func _put(player: Player, spot: Vector3) -> void:
	player.position = spot
	player.velocity = Vector3.ZERO
	player.move_input = Vector3.ZERO
	player.state = Player.State.NORMAL
	player.state_timer = 0.0
	player.frozen = false
	player.drag_partner = null
	player.fall.reset()


func _expect(ok: bool, what: String) -> void:
	if not ok and not _failures.has(what):
		_failures.append(what)


func _finish() -> void:
	physics_frame.disconnect(_tick)
	if _failures.is_empty():
		print("body_size_check PASSED")
		quit(0)
	else:
		for failure: String in _failures:
			print("FAIL: %s" % failure)
		print("body_size_check FAILED")
		quit(1)
