extends SceneTree
## Prints how wide every roster player's body is as it is modelled: half the
## breadth of the trunk (see KitBase.trunk_half) in yards on the field, and the
## league's median, which is what Tuning.body_size_reference is set to; the
## same for how tall they are (Tuning.body_height_reference); and what each
## comes to: yards of width, reach, and build (-1 the smallest, 1 the biggest).
##
## Run:  godot --headless --path . --script res://tests/body_size_probe.gd

## How much bigger than life the model stands on the field (the Model node of
## scenes/player.tscn).
const FIELD_SCALE: float = 1.25


func _initialize() -> void:
	var league: League = load("res://resources/league.tres")
	var all: PackedFloat32Array = PackedFloat32Array()
	var heights: PackedFloat32Array = PackedFloat32Array()
	var rules: Tuning = load("res://resources/tuning.tres")
	for team: TeamData in league.teams:
		print("%s" % team.team_name)
		for ratings: PlayerRatings in team.roster.players:
			var look: PlayerLook = ratings.look_or_default()
			var half: float = PlayerModel.body_half(look) * FIELD_SCALE
			all.append(half)
			heights.append(PlayerModel.body_height(look))
			var reach: float = Player.body_reach(look, rules)
			var size: float = Player.body_size(look, FIELD_SCALE, rules)
			var build: float = (Player._share(size, rules.body_size_limits) + Player._share(reach, rules.body_reach_limits)) * 0.5
			print("  %-4s %-26s %s  %-9s half %.3f yd  width %+.3f  reach %+.1f%%  build %+.2f" % [ratings.position, ratings.display_name, look.height_text(), PlayerParts.BUILD_NAMES[look.build] if look.person_id() == "" else "own body", half, size, reach * 100.0, build])
	all.sort()
	print("players %d   least %.3f   median %.3f   most %.3f" % [all.size(), all[0], all[all.size() / 2], all[all.size() - 1]])
	heights.sort()
	print("height as modelled: least %.3f m   median %.3f m   most %.3f m" % [heights[0], heights[heights.size() / 2], heights[heights.size() - 1]])
	quit()
