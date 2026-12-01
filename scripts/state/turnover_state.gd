extends GameState
## Change of possession (downs, interception, safety). Game.resolve_play() has
## already swapped the teams; this state gives it a moment. Nothing is written
## on the screen: the booth and the crowd say what happened (AudioDirector goes
## by Game.banner_text).


func enter() -> void:
	game.hud.set_hint("")


func exit() -> void:
	game.hold_camera_side = false


func physics_update(delta: float) -> void:
	pc.simulate_dead(delta)
	if time_in_state >= game.tuning.turnover_banner_time:
		machine.transition(game.next_play_state())


func hold_update(delta: float) -> void:
	pc.simulate_dead(delta)
