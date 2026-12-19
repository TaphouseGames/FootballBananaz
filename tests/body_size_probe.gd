extends SceneTree
## Prints how wide every roster player's body is as it is modelled: half the
## breadth of the trunk (see KitBase.trunk_half) in yards on the field, and the
## league's median, which is what Tuning.body_size_reference is set to.
##
## Run:  godot --headless --path . --script res://tests/body_size_probe.gd

## How much bigger than life the model stands on the field (the Model node of
## scenes/player.tscn).
const FIELD_SCALE: float = 1.25


func _initialize() -> void:
	var league: League = load("res://resources/league.tres")
	var all: PackedFloat32Array = PackedFloat32Array()
	for team: TeamData in league.teams:
		print("%s" % team.team_name)
		for ratings: PlayerRatings in team.roster.players:
			var look: PlayerLook = ratings.look_or_default()
			var half: float = PlayerModel.body_half(look) * FIELD_SCALE
			all.append(half)
			print("  %-4s %-26s %s  %-9s half %.3f yd" % [ratings.position, ratings.display_name, look.height_text(), PlayerParts.BUILD_NAMES[look.build] if look.person_id() == "" else "own body", half])
	all.sort()
	print("players %d   least %.3f   median %.3f   most %.3f" % [all.size(), all[0], all[all.size() / 2], all[all.size() - 1]])
	quit()
