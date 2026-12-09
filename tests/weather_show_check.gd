extends SceneTree
## Check of how the weather is shown and told: lightning and its thunder, the
## call when the weather turns, what the intro card and the score bug say, the
## rain's and the wind's sound, a thinner crowd, and what the players and the
## crowd look like in it.
##
## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/weather_show_check.gd

var _failures: PackedStringArray = PackedStringArray()
var _turns: Array[int] = []
var _strikes: Array[float] = []


func _initialize() -> void:
	_expect(_check_events(), "the check of the events did not get to its end")
	_expect(await _check_match(), "the check of the match did not get to its end")
	_finish()


## What Conditions says happened: the weather turned, lightning struck.
func _check_events() -> bool:
	var weather: Conditions = Conditions.at(13.0, true)
	weather.turned.connect(func(to: int) -> void: _turns.append(to))
	weather.struck.connect(func(near: float) -> void: _strikes.append(near))
	weather.changes = [[5.0, Conditions.Kind.RAIN, 1.0], [200.0, Conditions.Kind.CLEAR, 0.0]]
	for i: int in 40:
		weather.step(0.1)
	_expect(_turns.is_empty(), "the weather turned before its time")
	for i: int in 20:
		weather.step(0.1)
	_expect(_turns == [Conditions.Kind.RAIN], "at its time the weather turned %s" % str(_turns))
	_expect(_strikes.is_empty(), "lightning before the rain is hard")
	for i: int in 1200:
		weather.step(0.1)
	_expect(_strikes.size() >= 3 and _strikes.size() <= 16, "two minutes of the hardest rain had %d strikes of lightning" % _strikes.size())
	for near: float in _strikes:
		_expect(near >= 0.0 and near <= 1.0, "a strike is %.2f near" % near)
	for i: int in 800:
		weather.step(0.1)
	_expect(_turns == [Conditions.Kind.RAIN, Conditions.Kind.CLEAR], "the weather turned %s in all" % str(_turns))
	var before: int = _strikes.size()
	for i: int in 600:
		weather.step(0.1)
	_expect(_strikes.size() == before, "lightning from a clear sky")
	# No lightning in snow or in a light rain; always some in hail.
	for quiet: Array in [[Conditions.Kind.SNOW, 1.0], [Conditions.Kind.RAIN, 0.4]]:
		var calm: Conditions = Conditions.at(13.0, true).set_weather(quiet[0], quiet[1], 10.0)
		_strikes.clear()
		calm.struck.connect(func(near: float) -> void: _strikes.append(near))
		for i: int in 1200:
			calm.step(0.1)
		_expect(_strikes.is_empty(), "lightning in %s at %.1f" % [Conditions.KIND_NAMES[quiet[0]], quiet[1]])
	var squall: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.HAIL, 1.0, 1.0)
	_strikes.clear()
	squall.struck.connect(func(near: float) -> void: _strikes.append(near))
	for i: int in 600:
		squall.step(0.1)
	_expect(_strikes.size() >= 2, "a minute of hail had %d strikes" % _strikes.size())
	squall.strike_now()
	_expect(_strikes.size() >= 3, "asked for, no lightning came")

	# What the intro card and the score bug say of it.
	_expect(Conditions.at(13.0, true).describe() == "CLEAR", "a clear day reads %s" % Conditions.at(13.0, true).describe())
	_expect(Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 1.0, 5.0).describe() == "HEAVY RAIN", "the hardest rain reads %s" % Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 1.0, 5.0).describe())
	_expect(Conditions.at(13.0, true).set_weather(Conditions.Kind.SNOW, 0.35, 5.0).describe() == "LIGHT SNOW", "a little snow reads %s" % Conditions.at(13.0, true).set_weather(Conditions.Kind.SNOW, 0.35, 5.0).describe())
	_expect(Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 0.6, 5.0).describe() == "RAIN", "a middling rain reads %s" % Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 0.6, 5.0).describe())
	_expect(Conditions.at(13.0, true).set_weather(Conditions.Kind.HAIL, 1.0, 1.0).describe() == "HAIL", "hail reads %s" % Conditions.at(13.0, true).set_weather(Conditions.Kind.HAIL, 1.0, 1.0).describe())
	var after: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.RAIN, 1.0, 30.0)
	after.set_weather(Conditions.Kind.CLEAR, 0.0, 0.0)
	_expect(after.describe() == "CLEAR, WET FIELD", "a clear sky over a soaked field reads %s" % after.describe())
	var white: Conditions = Conditions.at(13.0, true).set_weather(Conditions.Kind.SNOW, 1.0, 60.0)
	white.set_weather(Conditions.Kind.CLEAR, 0.0, 0.0)
	_expect(white.describe() == "CLEAR, SNOW ON THE FIELD", "a clear sky over snow reads %s" % white.describe())
	_expect(Conditions.clock_text(19.5) == "7:30 PM" and Conditions.clock_text(0.2) == "12:12 AM" and Conditions.clock_text(12.0) == "12:00 PM", "the clock reads %s, %s, %s" % [Conditions.clock_text(19.5), Conditions.clock_text(0.2), Conditions.clock_text(12.0)])
	return true


func _check_match() -> bool:
	await process_frame
	Settings.use(Settings.Quality.LOW)
	var game: Game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	game.autoplay = true
	root.add_child(game)
	await process_frame
	var weather: Conditions = game.conditions
	var audio: AudioDirector = game.audio
	var pc: PlayController = game.play_controller
	game.start_drive(game.home, 50.0)
	pc.line_up(game.offense_playbook.plays[0], game.defense_playbook.plays[0])
	await _frames(5)
	game.human.team = game.home
	game.human.controlled = pc.eligible[0]

	# The intro card and the score bug.
	weather.time = 22.5
	weather.set_weather(Conditions.Kind.SNOW, 1.0, 20.0)
	_expect(IntroCard.conditions_line(weather) == "10:30 PM  -  HEAVY SNOW", "the intro card's line reads %s" % IntroCard.conditions_line(weather))
	await _frames(3)
	var icon: WeatherIcon = game.hud.scoreboard.weather_icon
	_expect(icon != null and icon.kind == Conditions.Kind.SNOW and icon.night, "the score bug shows %s" % ("nothing" if icon == null else "%s, %s" % [Conditions.KIND_NAMES[icon.kind], "night" if icon.night else "day"]))
	weather.dry()
	weather.time = 13.0
	await _frames(3)
	_expect(icon.kind == Conditions.Kind.CLEAR and not icon.night, "on a clear day the score bug shows %s" % Conditions.KIND_NAMES[icon.kind])

	# The weather turns: a note on the screen, and the booth calls it.
	weather.changes = [[0.0, Conditions.Kind.RAIN, 1.0]]
	weather.held = false
	weather.elapsed = 1.0
	await _frames(3)
	_expect(game.hud.weather_note.visible and game.hud.weather_note.text == "RAIN!", "the weather turned and the screen says: %s" % game.hud.weather_note.text)
	_expect((audio._announcer_queue.has(&"announcer_turn_rain") or audio.play_counts.get(&"announcer_turn_rain", 0) >= 1) and audio.quip_asks.get(&"color_turn_rain", 0) >= 1, "the booth did not call the rain")
	game.hud._weather_note_left = 0.05
	await _frames(10)
	_expect(not game.hud.weather_note.visible, "the note stays up")

	# The rain is heard, and the crowd is thinner under it.
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 5.0)
	await _frames(5)
	var bed_rain: float = audio._bed.volume_linear
	_expect(audio.weather_level(Conditions.Kind.RAIN) > 0.2 and audio.weather_level(Conditions.Kind.SNOW) < 0.01, "in the hardest rain the rain's sound is at %.2f, the wind's at %.2f" % [audio.weather_level(Conditions.Kind.RAIN), audio.weather_level(Conditions.Kind.SNOW)])
	weather.dry()
	await _frames(5)
	_expect(audio.weather_level(Conditions.Kind.RAIN) < 0.01, "the rain is heard under a clear sky")
	_expect(bed_rain < audio._bed.volume_linear * 0.9, "the crowd is as loud in the rain (%.3f) as on a clear day (%.3f)" % [bed_rain, audio._bed.volume_linear])

	# Lightning: the flash at once, the thunder after it, and it is felt.
	game.lightning(0.9)
	_expect(game.weather_fx.flash > 0.5, "lightning did not flash (%.2f)" % game.weather_fx.flash)
	_expect(audio.play_counts.get(&"thunder", 0) == 0, "the thunder came with the flash")
	await _frames(90)
	_expect(audio.play_counts.get(&"thunder", 0) == 1 and game.rumble.play_counts.get(&"thunder", 0) == 1, "after the flash: thunder %d, rumble %d" % [audio.play_counts.get(&"thunder", 0), game.rumble.play_counts.get(&"thunder", 0)])
	_expect(game.weather_fx.flash < 0.05, "the flash is still on after a second and a half")
	# It strikes by itself in a storm.
	weather.set_weather(Conditions.Kind.HAIL, 1.0, 1.0)
	weather.held = false
	weather.strike_now()
	_expect(game.weather_fx.flash > 0.0, "the storm's own lightning did not flash")

	# The players are wet in the rain and white-shouldered in the snow, the
	# crowd puts umbrellas up, and breath shows in the cold.
	weather.dry()
	game.light()
	var breaths_before: int = game.field.fx.fired.get(&"breath", 0)
	await _frames(240)
	var stadium: Stadium = game.field.stadium
	var breaths: int = game.field.fx.fired.get(&"breath", 0) - breaths_before
	_expect(MatchLook.shown[&"soak"] == 0.0 and MatchLook.shown[&"frost"] == 0.0, "players are wet or white on a clear day")
	_expect(stadium.umbrellas != null and stadium.umbrellas.multimesh.instance_count > 200, "the crowd has no umbrellas to put up")
	_expect(stadium.umbrellas.multimesh.visible_instance_count == 0, "umbrellas are up under a clear sky")
	_expect(breaths == 0, "breath shows on a warm day (%d)" % breaths)
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 5.0)
	game.light()
	_expect(MatchLook.shown[&"soak"] > 0.9 and MatchLook.shown[&"frost"] == 0.0, "in the hardest rain players are %.2f wet" % MatchLook.shown[&"soak"])
	_expect(stadium.umbrellas.multimesh.visible_instance_count > stadium.umbrellas.multimesh.instance_count * 0.8, "in the hardest rain %d of %d umbrellas are up" % [stadium.umbrellas.multimesh.visible_instance_count, stadium.umbrellas.multimesh.instance_count])
	weather.dry()
	weather.set_weather(Conditions.Kind.SNOW, 1.0, 30.0)
	game.light()
	_expect(MatchLook.shown[&"frost"] > 0.9 and MatchLook.shown[&"soak"] < 0.4, "in the hardest snow players are %.2f white and %.2f wet" % [MatchLook.shown[&"frost"], MatchLook.shown[&"soak"]])
	_expect(weather.cold() > 0.9, "deep snow is %.2f cold" % weather.cold())
	await _frames(240)
	var in_snow: int = game.field.fx.fired.get(&"breath", 0) - breaths_before - breaths
	_expect(in_snow >= pc.players.size(), "in four seconds of snow breath showed %d times for %d players" % [in_snow, pc.players.size()])
	weather.dry()

	# In a puddle blood runs into the water and a foot leaves a ripple, not a print.
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 30.0)
	var fx: FieldFx = game.field.fx
	var pool: Vector3 = weather.puddle_shapes()[0]
	var in_water: Vector3 = Vector3(pool.x, 0.0, pool.y)
	var on_grass: Vector3 = in_water
	for x: int in range(8, 92, 2):
		if weather.puddle_at(Vector3(x, 0.0, 14.0)) == 0.0:
			on_grass = Vector3(x, 0.0, 14.0)
			break
	_expect(weather.puddle_at(in_water) > 0.9 and weather.puddle_at(on_grass) == 0.0, "no puddle and dry spot to test on")
	var watered: int = fx.fired.get(&"blood_in_water", 0)
	fx.blood_burst(on_grass, Vector3.RIGHT, 0, true)
	_expect(fx.fired.get(&"blood_in_water", 0) == watered, "blood on the grass ran as if into water")
	fx.blood_burst(in_water - Vector3.RIGHT * 0.7, Vector3.RIGHT, 0, true)
	_expect(fx.fired.get(&"blood_in_water", 0) == watered + 1, "blood in a puddle lay as on grass")
	var prints: int = fx._prints.next
	var wades: int = fx.fired.get(&"wade", 0)
	fx.footprint(on_grass, Vector3.RIGHT)
	_expect(fx._prints.next == prints + 1 and fx.fired.get(&"wade", 0) == wades, "a step on the grass left no print")
	fx.footprint(in_water, Vector3.RIGHT)
	_expect(fx._prints.next == prints + 1 and fx.fired.get(&"wade", 0) == wades + 1, "a step in a puddle left a print and no ripple")
	# A slide through a puddle throws a sheet of water up on either side,
	# and it is heard; on grass it tears the turf as ever.
	var waves: int = fx.fired.get(&"bow_wave", 0)
	var heard: int = audio.play_counts.get(&"splash", 0)
	var scuffs: int = fx._scuffs.next
	fx.slide_mark(on_grass, Vector3.RIGHT, 6.0, null)
	_expect(fx.fired.get(&"bow_wave", 0) == waves and fx._scuffs.next == scuffs + 1, "a slide over grass threw water up or left no skid")
	fx.slide_mark(in_water, Vector3.RIGHT, 6.0, null)
	_expect(fx.fired.get(&"bow_wave", 0) == waves + 1 and fx._scuffs.next == scuffs + 1, "a slide through a puddle threw no water up, or left a skid")
	_expect(audio.play_counts.get(&"splash", 0) == heard + 1, "a slide through a puddle was not heard")
	fx.slide_mark(in_water, Vector3.RIGHT, 6.0, null)
	_expect(audio.play_counts.get(&"splash", 0) == heard + 1, "every yard of a slide through a puddle is heard")
	fx.slide_mark(in_water, Vector3.RIGHT, 0.5, null)
	_expect(fx.fired.get(&"bow_wave", 0) == waves + 2, "somebody barely moving in a puddle threw up a sheet of water")
	weather.dry()

	# Mist over a soaked field under a sky that has cleared.
	game.light()
	var clear_air: float = MatchLook.CLEAR_FOG
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 30.0)
	weather.set_weather(Conditions.Kind.CLEAR, 0.0, 0.0)
	game.light()
	var env: Environment = (game.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	_expect(env.fog_density > clear_air + 0.0008, "the air over a soaked field under a clear sky is %.4f thick, a dry day's %.4f" % [env.fog_density, clear_air])
	weather.dry()
	game.light()
	_expect(is_equal_approx(env.fog_density, clear_air), "dry again, the air is %.4f thick" % env.fog_density)

	# A flash does not stand still while the game is paused, the note is
	# under the menus, and in weather the booth opens with the weather alone
	# (an opening and the weather together outlast the intro).
	game.weather_fx.flash_now(1.0)
	paused = true
	await _frames(60)
	_expect(game.weather_fx.flash == 0.0 and not game.weather_fx._bolt.visible, "paused, the flash stays on (%.2f)" % game.weather_fx.flash)
	paused = false
	_expect(game.hud.weather_note.get_index() == 0, "the weather's note is drawn over %d other parts of the HUD" % game.hud.weather_note.get_index())
	var opened: int = audio.play_counts.get(AudioDirector.QUIP_INTRO, 0)
	audio.intro()
	_expect(audio.play_counts.get(AudioDirector.QUIP_INTRO, 0) == opened + 1, "on a dry day the booth did not open as ever")
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 5.0)
	var sky: StringName = AudioDirector.sky_moment(weather)
	var skies: int = audio.play_counts.get(sky, 0)
	audio.intro()
	_expect(sky != &"" and audio.play_counts.get(sky, 0) == skies + 1 and audio.play_counts.get(AudioDirector.QUIP_INTRO, 0) == opened + 1, "in the rain the booth opened with something other than the rain")
	weather.dry()

	# A soaked field is mud: a fall on it leaves more soil on the kit, a
	# slide through a puddle rinses the one sliding and spatters who stands by.
	var dry_one: Player = pc.players[2]
	var mud_one: Player = pc.players[3]
	var by: Player = pc.players[4]
	_expect(dry_one.stains != null and mud_one.stains != null and by.stains != null, "players have no stains to test")
	game.light()
	_expect(PlayerStains.mud == 0.0, "a dry field is %.2f mud" % PlayerStains.mud)
	dry_one.stains.land(PlayerFall.Kind.DIVE, false, 0.5, 1.0)
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 30.0)
	game.light()
	_expect(PlayerStains.mud > 0.8, "a field rained on for half an hour is %.2f mud" % PlayerStains.mud)
	mud_one.stains.land(PlayerFall.Kind.DIVE, false, 0.5, 1.0)
	var dry_soil: float = dry_one.stains.worn(PlayerStains.Zone.CHEST).x
	var mud_soil: float = mud_one.stains.worn(PlayerStains.Zone.CHEST).x
	_expect(mud_soil > dry_soil * 1.8, "a dive leaves %.3f soil on a chest in the mud, %.3f on a dry field" % [mud_soil, dry_soil])
	var marks: int = by.stains.spot_count()
	var here: Vector3 = Vector3(weather.puddle_shapes()[0].x, 0.0, weather.puddle_shapes()[0].y)
	by.position = here + Vector3(0.0, 0.0, 2.0)
	fx.waved.emit(here, Vector3.RIGHT, 1.0, mud_one)
	_expect(by.stains.spot_count() > marks, "a sheet of puddle water left nothing on who stood by")
	_expect(mud_one.stains.worn(PlayerStains.Zone.CHEST).x < mud_soil * 0.7, "a slide through a puddle rinsed nothing off (%.3f of %.3f)" % [mud_one.stains.worn(PlayerStains.Zone.CHEST).x, mud_soil])
	var arm: Variant = mud_one.model.kit_material().get_shader_parameter(&"stain_arm")
	_expect(arm is Vector2 and (arm as Vector2).y > (arm as Vector2).x and (arm as Vector2).x > 0.0, "the kit is not told where the arms are, to keep snow off the hands (%s)" % str(arm))
	weather.set_weather(Conditions.Kind.SNOW, 1.0, 30.0)
	game.light()
	_expect(PlayerStains.mud < 0.1, "a field under snow is %.2f mud" % PlayerStains.mud)

	# The rain stops on a soaked field: at the next huddle the booth has its
	# exchange about the wet field, once.
	weather.dry()
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 30.0)
	weather.set_weather(Conditions.Kind.CLEAR, 0.0, 0.0)
	var wet_asks: int = audio.quip_asks.get(&"color_sky_wet", 0)
	weather.turned.emit(Conditions.Kind.CLEAR)
	_expect(audio.quip_asks.get(&"color_sky_wet", 0) == wet_asks, "the wet field is talked about before the ball is dead")
	audio._on_state_changed(&"Live", &"PlaySelect")
	_expect(audio.quip_asks.get(&"color_sky_wet", 0) == wet_asks + 1, "the booth said nothing of the wet field at the huddle after the rain")
	weather.dry()
	weather.turned.emit(Conditions.Kind.CLEAR)
	audio._on_state_changed(&"Live", &"PlaySelect")
	_expect(audio.quip_asks.get(&"color_sky_wet", 0) == wet_asks + 1, "a clearing over a dry field got the wet field's exchange")

	# A pass dropped or a ball lost in bad weather: the booth blames the weather.
	audio.weather_blame = 1.0
	weather.dry()
	var plain_drop: int = audio.quip_asks.get(&"color_drop", 0)
	var plain_fumble: int = audio.quip_asks.get(&"color_fumble", 0)
	audio.dropped()
	audio.fumbled()
	_expect(audio.quip_asks.get(&"color_drop", 0) == plain_drop + 1 and audio.quip_asks.get(&"color_fumble", 0) == plain_fumble + 1, "on a dry day a drop or a fumble is not talked about as ever")
	for blamed: Array in [[Conditions.Kind.RAIN, &"color_drop_rain"], [Conditions.Kind.SNOW, &"color_drop_snow"], [Conditions.Kind.HAIL, &"color_drop_hail"]]:
		weather.dry()
		weather.set_weather(blamed[0], 1.0, 5.0)
		var before: int = audio.quip_asks.get(blamed[1], 0)
		var jim: int = audio.remark_asks.get(&"announcer_drop_weather", 0)
		audio.dropped()
		_expect(audio.quip_asks.get(blamed[1], 0) == before + 1 and audio.remark_asks.get(&"announcer_drop_weather", 0) == jim + 1, "a drop in %s is not put down to it" % Conditions.KIND_NAMES[blamed[0]])
	var wet_fumble: int = audio.quip_asks.get(&"color_fumble_wet", 0)
	audio.fumbled()
	_expect(audio.quip_asks.get(&"color_fumble_wet", 0) == wet_fumble + 1 and audio.quip_asks.get(&"color_fumble", 0) == plain_fumble + 1, "a ball lost in hail is not put down to the wet")
	audio.weather_blame = 0.0
	audio.dropped()
	_expect(audio.quip_asks.get(&"color_drop", 0) == plain_drop + 2, "with no blame on the weather a drop in hail has no line")
	weather.dry()

	# The puddles' mirror: a camera under the ground, only while there are puddles.
	var mirror: PuddleMirror = game.puddle_mirror
	_expect(mirror != null and not mirror.active, "no mirror for the puddles, or one drawing over a dry field")
	# (This check runs on the lowest quality, which has no mirror.)
	Settings.quality = Settings.Quality.HIGH
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 30.0)
	await _frames(3)
	var seen: Transform3D = game.camera_rig.camera.global_transform
	_expect(mirror.active and mirror.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "with puddles on the field nothing is mirrored")
	_expect(mirror.camera.global_position.is_equal_approx(seen.origin * Vector3(1.0, -1.0, 1.0)) and seen.origin.y > 1.0, "the mirror's camera is at %s for the game's at %s" % [mirror.camera.global_position, seen.origin])
	var ahead: Vector3 = -seen.basis.z
	_expect((-mirror.camera.global_transform.basis.z).is_equal_approx(ahead * Vector3(1.0, -1.0, 1.0)) and mirror.camera.global_transform.basis.determinant() > 0.0, "the mirror's camera does not look the game's way, turned over")
	weather.dry()
	await _frames(3)
	_expect(not mirror.active and mirror.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the mirror goes on drawing over a dry field")
	weather.set_weather(Conditions.Kind.RAIN, 1.0, 30.0)
	Settings.quality = Settings.Quality.LOW
	await _frames(3)
	_expect(not mirror.active, "the mirror draws on the lowest quality")
	Settings.quality = Settings.Quality.HIGH
	Settings.reflections = false
	await _frames(3)
	_expect(not mirror.active, "the mirror draws though reflections are off in the options")
	Settings.reflections = true
	await _frames(3)
	_expect(mirror.active, "reflections on again in the options, and nothing is mirrored")
	Settings.quality = Settings.Quality.LOW
	weather.dry()

	# A slip and a splash are heard.
	var slipper: Player = pc.eligible[0]
	var asked: int = audio.line_asks.get(&"ouch", 0)
	slipper.slip()
	_expect(audio.play_counts.get(&"slip", 0) == 1, "a slip made no sound")
	_expect(audio.line_asks.get(&"ouch", 0) == asked + 1, "who slips is not asked for a word about it")
	# Who matters to the play is likelier to say something: the carrier, then
	# a defender who was about to tackle the carrier, then anybody else.
	var carrier: Player = slipper
	var others: Array[Player] = pc.players.filter(func(one: Player) -> bool: return one.team != carrier.team and one.human == null)
	var chaser: Player = others[0]
	var far_off: Player = others[1]
	game.ball.carrier = carrier
	carrier.has_ball = true
	chaser.position = carrier.position + Vector3(2.0, 0.0, 0.0)
	far_off.position = carrier.position + Vector3(25.0, 0.0, 10.0)
	var by_carrier: float = audio.slip_word_chance(carrier)
	var by_chaser: float = audio.slip_word_chance(chaser)
	var by_other: float = audio.slip_word_chance(far_off)
	_expect(by_carrier >= 0.6 and by_chaser >= 0.4 and by_carrier > by_chaser and by_other <= 0.1 and by_other > 0.0, "a word after a slip: carrier %.2f, a tackler beaten by it %.2f, somebody far off %.2f" % [by_carrier, by_chaser, by_other])
	_expect(audio.slip_volume(far_off) < audio.slip_volume(carrier) * 0.6, "a slip far from the play is as loud (%.2f) as the carrier's (%.2f)" % [audio.slip_volume(far_off), audio.slip_volume(carrier)])
	carrier.has_ball = false
	game.ball.carrier = null
	var splashes: int = audio.play_counts.get(&"splash", 0)
	game.ball.splashed.emit(0.8)
	_expect(audio.play_counts.get(&"splash", 0) == splashes + 1, "a splash made no sound")
	game.free()
	return true


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("weather_show_check PASSED")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: ", failure)
	quit(1)
