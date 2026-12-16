class_name Farts
extends Node
## Players break wind. Now and then somebody on the field lets one go: lined
## up, running, on the turf, in the middle of a taunt or a dance. Each has a
## sound, a green cloud with the team's colour in it (FieldFx.fart), a little
## jolt of the body, and often a word about it: from whoever did it, by how
## much that player is one to own up (`fart_says` in
## resources/player_lines.json), or from whoever is standing in it.
##
## Comedy only: nothing about the play changes, and it has random numbers of
## its own, so a match plays the same with it on or off. In an online match
## the server decides and everybody is shown the same one. Reached as
## `game.farts`; the settings are the "Farts" group of Tuning.

## The kinds there are, each with a sound (`fart_<kind>`) and a shape of cloud.
const KINDS: Array[StringName] = [&"squeak", &"toot", &"rip", &"wet", &"stutter", &"silent"]
## Of each kind: how often it comes up against the others, and the smallest
## and biggest it comes in (a `size` of 1 is an ordinary one).
const SHAPES: Dictionary[StringName, Array] = {
	&"squeak": [3.0, 0.35, 0.7],
	&"toot": [4.0, 0.7, 1.1],
	&"rip": [2.0, 1.0, 1.6],
	&"wet": [1.5, 0.8, 1.25],
	&"stutter": [2.0, 0.6, 1.1],
	&"silent": [1.5, 1.2, 1.8],
}
## The kinds a big body leans to, and a slight one.
const HEAVY: Array[StringName] = [&"rip", &"wet", &"silent"]
const LIGHT: Array[StringName] = [&"squeak", &"stutter"]
## The states of a match with players in the picture to do it.
const STATES: Array[StringName] = [&"Intro", &"Kickoff", &"PreSnap", &"Live", &"Dead", &"Scored", &"Turnover", &"Warning", &"Overtime"]
## From this size up it is a big one: remarked on more, and the booth may notice.
const BIG: float = 1.2
## Seconds from the fart to its owner's word, and to a bystander's; after a
## silent one it takes a while to get there, and its owner speaks last, if at all.
const OWN_AFTER: float = 0.6
const WHIFF_AFTER: float = 0.9
const WHIFF_AFTER_OWN: float = 2.4
const SILENT_WHIFF_AFTER: float = 1.5
const SILENT_OWN_AFTER: float = 3.6
## How often a big one, and a silent one, gets a bystander's word.
const BIG_WHIFF: float = 0.6
const SILENT_WHIFF: float = 0.85
## How much less often the owner of a silent one says anything.
const SILENT_OWNS: float = 0.5
## No two closer together than this, whatever asks for one.
const APART: float = 1.5
## The jolt of the body: for a `size` of 0, and what each 1 of size adds.
const JOLT: Vector2 = Vector2(0.14, 0.16)

var game: Game
var tuning: Tuning
## How many there have been, in all and of each kind.
var total: int = 0
var count: Dictionary[StringName, int] = {}
## The last one: who, which kind and how big.
var last_player: Player
var last_kind: StringName = &""
var last_size: float = 0.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seconds until the next one that comes by itself.
var _wait: float = 0.0
## Seconds since the last one.
var _since: float = 100.0
## What is still to come: [seconds left, what (&"fart", or the moment of a
## line), whose, where it happened].
var _pending: Array[Array] = []


func setup(p_game: Game) -> void:
	game = p_game
	tuning = game.tuning
	_rng.randomize()
	_wait = _rng.randf_range(tuning.fart_gap.x, tuning.fart_gap.y) * _rng.randf_range(0.3, 1.0)


## Whether anything is decided here: not with them switched off, and not on a
## person's machine in an online match, which is shown the server's.
func active() -> bool:
	return game != null and tuning != null and tuning.farts_enabled and Game.net_mode != Game.NetMode.CLIENT


func _physics_process(delta: float) -> void:
	if not active():
		_pending.clear()
		return
	_since += delta
	var pc: PlayController = game.play_controller
	if pc == null or pc.state_machine == null:
		return
	var state: StringName = pc.state_machine.current_name()
	if not STATES.has(state):
		_pending.clear()
		return
	_run_pending(delta)
	_wait -= delta * (tuning.fart_presnap_hurry if state == &"PreSnap" else 1.0)
	if _wait > 0.0:
		return
	_wait = _rng.randf_range(tuning.fart_gap.x, tuning.fart_gap.y)
	var who: Player = _somebody(pc.players)
	if who != null:
		let_rip(who)


## Nothing more is said about the ones there have been, and none that was
## put off comes.
func hush() -> void:
	_pending.clear()


## `player` may break wind, `chance` of the time, `after` seconds from now:
## for the moments that squeeze one out (a big hit, a deep bow).
func maybe(player: Player, chance: float, after: float = 0.0) -> void:
	if not active() or player == null or _rng.randf() >= chance:
		return
	if after > 0.0:
		_pending.append([after, &"fart", player, player.position])
	elif _since >= APART:
		let_rip(player)


## `player` breaks wind now: a `kind` of KINDS and a `size`, or, left out,
## what comes of the body they have.
func let_rip(player: Player, kind: StringName = &"", size: float = 0.0) -> void:
	if not active() or player == null or not player.visible:
		return
	if kind == &"":
		kind = _kind_for(player)
	if size <= 0.0:
		size = _size_for(player, kind)
	total += 1
	count[kind] = count.get(kind, 0) + 1
	last_player = player
	last_kind = kind
	last_size = size
	_since = 0.0
	game.add_stat(&"farts")
	game.field.fx.fart(player, kind, size, _rng.randi())
	if player.animator != null:
		player.animator.jolt(player.facing, JOLT.x + JOLT.y * size)
	game.audio.fart(player, kind, size)
	game.rumble.play_mine(&"fart", player, null, clampf(size, 0.5, 1.6))
	_queue_words(player, kind, size)
	_tell_booth(player, size)


## Who says what about it, and when.
func _queue_words(player: Player, kind: StringName, size: float) -> void:
	var silent: bool = kind == &"silent"
	# A mascot has no voice; whoever made it did not give it one.
	var owns: bool = not (player is Mascot) and _rng.randf() < PlayerLines.fart_says(player) * tuning.fart_line_chance * (SILENT_OWNS if silent else 1.0)
	var whiff: float = tuning.fart_whiff_chance
	if silent:
		whiff = SILENT_WHIFF
	elif size >= BIG:
		whiff = BIG_WHIFF
	elif owns:
		whiff = 0.0
	var smelt: bool = _rng.randf() < whiff
	if silent:
		if smelt:
			_pending.append([SILENT_WHIFF_AFTER, &"whiff", player, player.position])
		if owns:
			_pending.append([SILENT_OWN_AFTER if smelt else SILENT_WHIFF_AFTER, &"own", player, player.position])
		return
	if owns:
		_pending.append([OWN_AFTER, &"own", player, player.position])
	if smelt:
		_pending.append([WHIFF_AFTER_OWN if owns else WHIFF_AFTER, &"whiff", player, player.position])


## Tony or Jim on a big one in a quiet moment, or one by whoever has the ball.
func _tell_booth(player: Player, size: float) -> void:
	var pc: PlayController = game.play_controller
	var quiet: bool = pc.ball_dead or pc.state_machine.current_name() == &"PreSnap"
	if not player.has_ball and not (size >= BIG and quiet):
		return
	if _rng.randf() < 0.55:
		game.audio.quip(&"color_fart", tuning.fart_booth_chance)
	else:
		game.audio.remark(&"announcer_fart", tuning.fart_booth_chance * 0.8)


func _run_pending(delta: float) -> void:
	var at: int = 0
	while at < _pending.size():
		var entry: Array = _pending[at]
		entry[0] = float(entry[0]) - delta
		if float(entry[0]) > 0.0:
			at += 1
			continue
		_pending.remove_at(at)
		var player: Player = entry[2]
		if not is_instance_valid(player) or not player.visible:
			continue
		match entry[1]:
			&"fart":
				if _since >= APART:
					let_rip(player)
			&"own":
				game.audio.player_say(player, &"fart")
			&"whiff":
				var other: Player = bystander(player, entry[3])
				if other != null:
					game.audio.player_say(other, &"whiff")


## Whoever is standing nearest to `where` and within reach of the smell, other
## than `player`, who did it; null if nobody is.
func bystander(player: Player, where: Vector3) -> Player:
	var nearest: Player = null
	var best: float = tuning.fart_reach * tuning.fart_reach
	for other: Player in game.play_controller.players:
		if other == player or other is Mascot or not other.visible or other.is_down():
			continue
		var apart: float = Vector2(other.position.x - where.x, other.position.z - where.z).length_squared()
		if apart < best:
			best = apart
			nearest = other
	return nearest


## Somebody in the picture, the big ones likelier, and the one who went last
## not likely to go again.
func _somebody(players: Array[Player]) -> Player:
	var pool: Array[Player] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	var sum: float = 0.0
	for player: Player in players:
		if player == null or not player.visible:
			continue
		var weight: float = lerpf(1.0, 1.7, clampf(bulk(player), 0.0, 1.0))
		if player == last_player:
			weight *= 0.2
		pool.append(player)
		weights.append(weight)
		sum += weight
	if pool.is_empty():
		return null
	var pick: float = _rng.randf() * sum
	for i: int in pool.size():
		pick -= weights[i]
		if pick <= 0.0:
			return pool[i]
	return pool[pool.size() - 1]


## How much body `player` has to put behind one: -1 a slight one, 0 an
## ordinary one, 1 a big one or a mascot.
static func bulk(player: Player) -> float:
	if player is Mascot:
		return 1.0
	if player.ratings == null:
		return 0.0
	var build: PlayerLook.Build = player.ratings.look_or_default().build
	var body: float = 1.0 if build == PlayerLook.Build.BIG else (-1.0 if build == PlayerLook.Build.LEAN else 0.0)
	if player.ratings.position == "LINE":
		body += 0.5
	return clampf(body, -1.0, 1.0)


func _kind_for(player: Player) -> StringName:
	var body: float = bulk(player)
	var sum: float = 0.0
	var weights: PackedFloat32Array = PackedFloat32Array()
	for kind: StringName in KINDS:
		var weight: float = SHAPES[kind][0]
		if HEAVY.has(kind):
			weight *= 1.0 + 0.8 * body
		elif LIGHT.has(kind):
			weight *= 1.0 - 0.6 * body
		weights.append(weight)
		sum += weight
	var pick: float = _rng.randf() * sum
	for i: int in KINDS.size():
		pick -= weights[i]
		if pick <= 0.0:
			return KINDS[i]
	return &"toot"


func _size_for(player: Player, kind: StringName) -> float:
	var shape: Array = SHAPES.get(kind, SHAPES[&"toot"])
	return clampf(_rng.randf_range(shape[1], shape[2]) * (1.0 + 0.15 * bulk(player)), 0.3, 2.0)
