class_name MatchLook
extends RefCounted
## How a match is lit at the hour it is played (Game.conditions): from the dawn
## through the day to the night under the stadium's lights. One place for what
## differs with the hour: the light, the sky, the air, how strongly bright
## things bloom, and the `night` value the shaders of the crowd, the stands and
## the kits read. Six moments of the day are set down here, and an hour between
## two of them gets the look between theirs. The match's scene holds noon's
## values; all are written here every time, because the scene's Environment and
## sky are one object shared by every match.
##
## Night is faked with the one light there is: a cool white key from steep
## overhead, one shadow a player, and no light of their own on the towers.

## The moments, as they are called in the file and on the dev panel, and the
## hour of each. Every table below has one entry a moment, in this order.
const MOMENTS: PackedStringArray = ["dawn", "morning", "noon", "afternoon", "dusk", "night"]
const MOMENT_HOURS: PackedFloat32Array = [6.5, 9.0, 13.0, 16.5, 19.5, 22.0]
const NOON: int = 2
const NIGHT: int = 5

const SUN_COLOR: Array[Color] = [Color(1.0, 0.78, 0.6), Color(1.0, 0.94, 0.84), Color(1.0, 0.96, 0.88), Color(1.0, 0.9, 0.74), Color(1.0, 0.62, 0.4), Color(0.8, 0.89, 1.0)]
const AMBIENT_COLOR: Color = Color(0.3, 0.38, 0.6)
const FOG_COLOR: Array[Color] = [Color(0.8, 0.66, 0.62), Color(0.6, 0.82, 0.96), Color(0.56, 0.8, 0.96), Color(0.66, 0.8, 0.9), Color(0.6, 0.4, 0.42), Color(0.03, 0.05, 0.12)]
## The numbers that set the look, one a moment: what each is called here, in
## the file and on the dev panel (LookPanel). `values` holds what is in use.
const TUNABLES: Dictionary[String, Array] = {
	# The low sun of the dawn and the dusk hardly lights flat turf: it is
	# stronger than noon's to make up for that.
	"sun_energy": [1.5, 1.15, 1.15, 1.2, 1.45, 0.99],
	# Degrees the light comes down at, from level.
	"sun_pitch": [28.0, 44.0, 60.0, 42.0, 26.0, 76.0],
	# Degrees round from where the noon sun stands: the morning's on one side,
	# the evening's on the other.
	"sun_yaw": [-75.0, -50.0, 0.0, 50.0, 75.0, 0.0],
	"ambient_energy": [0.75, 0.7, 0.7, 0.7, 0.72, 0.38],
	"glow_intensity": [0.6, 0.5, 0.5, 0.5, 0.65, 0.7],
	"glow_threshold": [2.1, 2.3, 2.3, 2.3, 2.0, 1.8],
	# Times the kits' own edge light (`rim` in the kit shaders).
	"rim_scale": [1.4, 1.0, 1.0, 1.1, 1.6, 2.0],
	"exposure": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
	"contrast": [1.06, 1.06, 1.06, 1.06, 1.06, 1.06],
	"saturation": [1.12, 1.12, 1.12, 1.12, 1.12, 1.12],
}
## Per name in TUNABLES: [least, most, step].
const RANGES: Dictionary[String, Array] = {
	"sun_energy": [0.0, 3.0, 0.01],
	"sun_pitch": [10.0, 90.0, 1.0],
	"sun_yaw": [-180.0, 180.0, 1.0],
	"ambient_energy": [0.0, 2.0, 0.01],
	"glow_intensity": [0.0, 2.0, 0.01],
	"glow_threshold": [0.0, 4.0, 0.05],
	"rim_scale": [0.0, 3.0, 0.05],
	"exposure": [0.3, 2.0, 0.01],
	"contrast": [0.5, 1.5, 0.01],
	"saturation": [0.0, 2.0, 0.01],
}
## What the weather does to the hour's look, at its worst (Conditions.gloom
## at 1): the share it takes off the sun, off the depth of the shadows, off
## the light in them and off the strength of the colours, and how much thicker
## it makes the air, with as much again for the heaviest snow. `weather` holds
## what is in use; the file keeps it in a section of its own.
const WEATHER: Dictionary[String, float] = {
	"sun_cut": 0.6,
	"shadow_cut": 0.65,
	"ambient_cut": 0.2,
	"saturation_cut": 0.25,
	"fog_density": 0.0025,
	"mist": 0.0012,
	"snow_fog": 0.002,
	# Snow on the ground throws the lamps' light back up: so much more light
	# in the shadows on a white field at night.
	"snow_glow": 0.9,
}
## Per name in WEATHER: [least, most, step].
const WEATHER_RANGES: Dictionary[String, Array] = {
	"sun_cut": [0.0, 1.0, 0.01],
	"shadow_cut": [0.0, 1.0, 0.01],
	"ambient_cut": [0.0, 1.0, 0.01],
	"saturation_cut": [0.0, 1.0, 0.01],
	"fog_density": [0.0, 0.03, 0.0005],
	"mist": [0.0, 0.01, 0.0002],
	"snow_fog": [0.0, 0.03, 0.0005],
	"snow_glow": [0.0, 3.0, 0.05],
}
const WEATHER_SECTION: String = "weather"
## How thick the air is on a clear day (the match's scene says the same).
const CLEAR_FOG: float = 0.0008
## What standing water shows at night.
const NIGHT_WATER: Color = Color(0.4, 0.46, 0.58)
## The share of the weather's cuts to the light that counts at night.
const NIGHT_DIM: float = 0.3
## What an overcast sky's top, its horizon and the air under it turn toward by
## day; by night a tenth as bright.
## The share of the sky's places for a cloud that hold one on a clear day.
const CLEAR_CLOUDS: float = 0.65
const OVERCAST_TOP: Color = Color(0.46, 0.5, 0.56)
const OVERCAST_HORIZON: Color = Color(0.66, 0.69, 0.73)
const OVERCAST_AIR: Color = Color(0.62, 0.65, 0.7)

## A file from when there was only a day and a night has these two sections:
## the day's numbers are the morning's, noon's and the afternoon's.
const OLD_DAY: String = "day"
const OLD_DAY_MOMENTS: PackedInt32Array = [1, 2, 3]

## Where the numbers are kept once somebody has changed them on the dev panel
## and saved: a section a moment. Without the file, or a number in it, TUNABLES
## says. (Changed only by a check, to keep the project's own file out of it.)
static var file: String = "res://assets/look/match_look.cfg"

## Per name in TUNABLES: one number a moment. Empty until first asked for.
static var values: Dictionary[String, Array] = {}
## Per name in WEATHER. Read together with `values`.
static var weather: Dictionary[String, float] = WEATHER.duplicate()

## What the shaders were last told (set_shaders), by the name they read it by.
static var shown: Dictionary[StringName, float] = {}

## The sky shader's values (cartoon_sky.gdshader).
const SKY: Dictionary[StringName, Array] = {
	&"top_color": [Color(0.16, 0.3, 0.7), Color(0.1, 0.45, 0.96), Color(0.07, 0.42, 0.96), Color(0.08, 0.4, 0.92), Color(0.1, 0.14, 0.45), Color(0.01, 0.02, 0.07)],
	&"horizon_color": [Color(1.0, 0.7, 0.55), Color(0.66, 0.88, 1.0), Color(0.56, 0.86, 1.0), Color(0.7, 0.86, 0.96), Color(1.0, 0.52, 0.3), Color(0.07, 0.1, 0.24)],
	&"ground_color": [Color(0.22, 0.32, 0.26), Color(0.3, 0.52, 0.34), Color(0.3, 0.52, 0.34), Color(0.3, 0.5, 0.33), Color(0.16, 0.22, 0.2), Color(0.02, 0.04, 0.05)],
	&"cloud_color": [Color(1.0, 0.84, 0.76), Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), Color(1.0, 0.96, 0.88), Color(1.0, 0.66, 0.5), Color(0.2, 0.24, 0.38)],
	&"cloud_shade_color": [Color(0.6, 0.56, 0.76), Color(0.74, 0.86, 1.0), Color(0.74, 0.86, 1.0), Color(0.76, 0.8, 0.92), Color(0.45, 0.34, 0.56), Color(0.1, 0.12, 0.22)],
	&"sun_color": [Color(1.0, 0.75, 0.45), Color(1.0, 0.93, 0.6), Color(1.0, 0.93, 0.55), Color(1.0, 0.88, 0.5), Color(1.0, 0.55, 0.3), Color(0.93, 0.96, 1.0)],
	&"sun_size": [0.075, 0.06, 0.06, 0.065, 0.08, 0.035],
	&"stars": [0.2, 0.0, 0.0, 0.0, 0.3, 1.0],
}


## Lights `game`'s match for the hour it is.
static func apply(game: Game) -> void:
	var time: float = game.conditions.time
	var night: float = game.conditions.night_amount()
	set_shaders(night, game.conditions)
	game.field.set_puddles(game.conditions.puddle_shapes())
	game.field.fx.night = game.conditions.is_night()
	game.field.stadium.set_night(night)
	# Umbrellas go up in the rain and the hail, fewer in the snow.
	game.field.stadium.set_umbrellas(maxf(maxf(game.conditions.amount(Conditions.Kind.RAIN), game.conditions.amount(Conditions.Kind.HAIL)) * 1.3, game.conditions.amount(Conditions.Kind.SNOW) * 0.5))

	var sun: DirectionalLight3D = game.get_node(^"Sun") as DirectionalLight3D
	sun.light_color = color(SUN_COLOR, time)
	if values.is_empty():
		load_values()
	# The weather, over the hour's look: under cloud the sun is weak and
	# throws hardly a shadow, the colours are dull and the air is thick.
	var gloom: float = game.conditions.gloom()
	# A snowy night is never dark: the cloud itself glows with the light off the ground.
	var overcast: float = lerpf(1.0, lerpf(0.1, 0.3, game.conditions.snow), night)
	# At night the light is the stadium's own, which cloud takes little of.
	var dim: float = gloom * lerpf(1.0, NIGHT_DIM, night)
	sun.light_energy = value("sun_energy", time) * (1.0 - weather["sun_cut"] * dim)
	sun.shadow_opacity = 1.0 - weather["shadow_cut"] * dim
	sun.rotation = Vector3(deg_to_rad(-value("sun_pitch", time)), deg_to_rad(value("sun_yaw", time)), 0.0)

	var environment: Environment = (game.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	# By day the sky lights what the sun does not; a night sky has no light to
	# give, and what fills the shadows is the stadium's own spill: the ambient
	# colour, which the sky's share gives way to as the night comes. (The share
	# counts only while the source is the sky.)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 1.0 - night
	environment.ambient_light_color = AMBIENT_COLOR
	environment.ambient_light_energy = value("ambient_energy", time) * (1.0 - weather["ambient_cut"] * dim) * (1.0 + weather["snow_glow"] * game.conditions.snow * night)
	environment.fog_light_color = color(FOG_COLOR, time).lerp(OVERCAST_AIR * overcast, 0.8 * gloom)
	# Puddles mirror what stands in them (not on the lowest quality: it costs).
	environment.ssr_enabled = game.conditions.puddles > 0.02 and Settings.quality != Settings.Quality.LOW
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.1
	environment.ssr_fade_out = 2.5
	environment.ssr_depth_tolerance = 0.4
	# Mist rises off a soaked field once the sky has cleared.
	var mist: float = weather["mist"] * game.conditions.wetness * (1.0 - gloom)
	environment.fog_density = CLEAR_FOG + weather["fog_density"] * gloom + weather["snow_fog"] * game.conditions.amount(Conditions.Kind.SNOW) + mist
	environment.glow_intensity = value("glow_intensity", time)
	environment.glow_hdr_threshold = value("glow_threshold", time)
	environment.tonemap_exposure = value("exposure", time)
	environment.adjustment_contrast = value("contrast", time)
	environment.adjustment_saturation = value("saturation", time) * (1.0 - weather["saturation_cut"] * gloom)
	RenderingServer.global_shader_parameter_set(&"rim_scale", value("rim_scale", time))
	var sky: ShaderMaterial = environment.sky.sky_material as ShaderMaterial
	if sky != null:
		var at: Array = blend(time)
		var drawn: Dictionary[StringName, Variant] = {}
		for name: StringName in SKY:
			drawn[name] = lerp(SKY[name][at[0]], SKY[name][at[1]], at[2])
		drawn[&"top_color"] = (drawn[&"top_color"] as Color).lerp(OVERCAST_TOP * overcast, 0.9 * gloom)
		drawn[&"horizon_color"] = (drawn[&"horizon_color"] as Color).lerp(OVERCAST_HORIZON * overcast, 0.9 * gloom)
		drawn[&"cloud_color"] = (drawn[&"cloud_color"] as Color).lerp(drawn[&"cloud_shade_color"], 0.6 * gloom)
		drawn[&"sun_size"] = float(drawn[&"sun_size"]) * (1.0 - gloom)
		drawn[&"stars"] = float(drawn[&"stars"]) * (1.0 - gloom)
		drawn[&"cloud_cover"] = lerpf(CLEAR_CLOUDS, 1.0, gloom)
		drawn[&"overcast"] = gloom
		for name: StringName in drawn:
			sky.set_shader_parameter(name, drawn[name])
		# Standing water shows the sky.
		# At night it is the lamps it shows.
		game.field.turf_material.set_shader_parameter(&"puddle_color", (drawn[&"horizon_color"] as Color).lerp(NIGHT_WATER, night))


## Where `time` (an hour of the day) lies among the moments: [the moment it
## comes from, the one it goes to, how far along from 0 to 1]. After the night
## comes the dawn, over midnight, and not before the night is over.
static func blend(time: float) -> Array:
	var count: int = MOMENT_HOURS.size()
	for from: int in count:
		var to: int = (from + 1) % count
		var start: float = MOMENT_HOURS[from]
		var span: float = fposmod(MOMENT_HOURS[to] - start, 24.0)
		var along: float = fposmod(time - start, 24.0)
		if along >= span:
			continue
		if from == NIGHT:
			# The night stays as it is until the morning comes, and only then
			# turns into the dawn.
			var held: float = fposmod(Conditions.DAWN_FROM - start, 24.0)
			return [from, to, clampf((along - held) / (span - held), 0.0, 1.0)]
		return [from, to, along / span]
	return [NOON, NOON, 0.0]


## The number called `name` at `time` o'clock.
static func value(name: String, time: float) -> float:
	if values.is_empty():
		load_values()
	var at: Array = blend(time)
	return lerpf(values[name][at[0]], values[name][at[1]], at[2])


## The number called `name` at the moment `moment` itself (as MOMENTS).
static func value_of(name: String, moment: int) -> float:
	if values.is_empty():
		load_values()
	return values[name][moment]


## The colour of `table` (one a moment) at `time` o'clock.
static func color(table: Array, time: float) -> Color:
	var at: Array = blend(time)
	return (table[at[0]] as Color).lerp(table[at[1]], at[2])


## Reads the numbers: TUNABLES, and over that whatever the file has.
static func load_values() -> void:
	var saved: ConfigFile = ConfigFile.new()
	var found: bool = saved.load(file) == OK
	var old: bool = found and saved.has_section(OLD_DAY) and not saved.has_section(MOMENTS[NOON])
	values.clear()
	for name: String in TUNABLES:
		var row: Array = TUNABLES[name].duplicate()
		for moment: int in MOMENTS.size():
			if not found:
				continue
			var section: String = MOMENTS[moment]
			if old:
				if moment in OLD_DAY_MOMENTS:
					section = OLD_DAY
				elif moment != NIGHT:
					continue
			if not saved.has_section_key(section, name):
				continue
			var read: Variant = saved.get_value(section, name)
			if read is float or read is int:
				row[moment] = clampf(float(read), RANGES[name][0], RANGES[name][1])
		values[name] = row
	weather = WEATHER.duplicate()
	for name: String in WEATHER:
		if not found or not saved.has_section_key(WEATHER_SECTION, name):
			continue
		var read: Variant = saved.get_value(WEATHER_SECTION, name)
		if read is float or read is int:
			weather[name] = clampf(float(read), WEATHER_RANGES[name][0], WEATHER_RANGES[name][1])


## Writes the numbers in use to the file. Only where the project's own files
## can be written: a game run from the editor or from the project's folder.
static func save_values() -> Error:
	if values.is_empty():
		load_values()
	var saved: ConfigFile = ConfigFile.new()
	for moment: int in MOMENTS.size():
		for name: String in TUNABLES:
			saved.set_value(MOMENTS[moment], name, snappedf(values[name][moment], 0.001))
	for name: String in WEATHER:
		saved.set_value(WEATHER_SECTION, name, snappedf(weather[name], 0.0001))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file.get_base_dir()))
	return saved.save(file)


## The `night` value the shaders read, from 0 by day to 1 at night, and what
## they read of the weather: how wet the ground is, how much snow and hail lie
## on it, how hard it rains. The main menu, which is always by day and dry,
## sets them back (no `conditions`).
static func set_shaders(night: float, conditions: Conditions = null) -> void:
	if conditions == null:
		# (The menu: no flash of a match's lightning is left in its sky.)
		RenderingServer.global_shader_parameter_set(&"lightning", 0.0)
	shown = {
		&"night": night,
		&"wetness": conditions.wetness if conditions != null else 0.0,
		&"snow_cover": conditions.snow if conditions != null else 0.0,
		&"hail_cover": conditions.hail_cover if conditions != null else 0.0,
		&"rain": conditions.amount(Conditions.Kind.RAIN) if conditions != null else 0.0,
		# The players: wet through, and white on top (stains.gdshaderinc).
		&"soak": conditions.soak() if conditions != null else 0.0,
		&"frost": conditions.frost() if conditions != null else 0.0,
	}
	for name: StringName in shown:
		RenderingServer.global_shader_parameter_set(name, shown[name])
	# A wet field that is not under snow is mud on whoever falls on it.
	PlayerStains.mud = clampf(conditions.wetness * (1.0 - conditions.snow), 0.0, 1.0) if conditions != null else 0.0
