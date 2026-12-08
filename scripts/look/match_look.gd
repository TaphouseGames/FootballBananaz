class_name MatchLook
extends RefCounted
## How a match is lit: by day under the sun, or at night under the stadium's
## lights (Game.night). One place for what differs between the two: the light,
## the sky, the air, how strongly bright things bloom, and the `night` value
## the shaders of the crowd, the stands and the kits read. The match's scene
## holds the day's values; both sets are written here every time, because the
## scene's Environment and sky are one object shared by every match.
##
## Night is faked with the one light there is: a cool white key from steep
## overhead, one shadow a player, and no light of their own on the towers.

## [day, night]
const SUN_COLOR: Array[Color] = [Color(1.0, 0.96, 0.88), Color(0.8, 0.89, 1.0)]
const AMBIENT_COLOR: Color = Color(0.3, 0.38, 0.6)
const FOG_COLOR: Array[Color] = [Color(0.56, 0.8, 0.96), Color(0.03, 0.05, 0.12)]
## The numbers that set the look, each by day and at night: what it is called
## here, in the file and on the dev panel (LookPanel), then
## [day, night, least, most, step]. `values` holds what is in use.
const TUNABLES: Dictionary[String, Array] = {
	"sun_energy": [1.15, 0.99, 0.0, 3.0, 0.01],
	# Degrees the light comes down at, from level.
	"sun_pitch": [60.0, 76.0, 20.0, 90.0, 1.0],
	"ambient_energy": [0.7, 0.38, 0.0, 2.0, 0.01],
	"glow_intensity": [0.5, 0.7, 0.0, 2.0, 0.01],
	"glow_threshold": [2.3, 1.8, 0.0, 4.0, 0.05],
	# Times the kits' own edge light (`rim` in the kit shaders).
	"rim_scale": [1.0, 2.0, 0.0, 3.0, 0.05],
	"exposure": [1.0, 1.0, 0.3, 2.0, 0.01],
	"contrast": [1.06, 1.06, 0.5, 1.5, 0.01],
	"saturation": [1.12, 1.12, 0.0, 2.0, 0.01],
}
## Where the numbers are kept once somebody has changed them on the dev panel
## and saved: a section for the day and one for the night. Without the file,
## or a number in it, TUNABLES says.
const FILE: String = "res://assets/look/match_look.cfg"
const SECTIONS: PackedStringArray = ["day", "night"]

## Per name in TUNABLES: [day, night]. Empty until first asked for.
static var values: Dictionary[String, Array] = {}

## The sky shader's values (cartoon_sky.gdshader).
const SKY: Dictionary[StringName, Array] = {
	&"top_color": [Color(0.07, 0.42, 0.96), Color(0.01, 0.02, 0.07)],
	&"horizon_color": [Color(0.56, 0.86, 1.0), Color(0.07, 0.1, 0.24)],
	&"ground_color": [Color(0.3, 0.52, 0.34), Color(0.02, 0.04, 0.05)],
	&"cloud_color": [Color(1.0, 1.0, 1.0), Color(0.2, 0.24, 0.38)],
	&"cloud_shade_color": [Color(0.74, 0.86, 1.0), Color(0.1, 0.12, 0.22)],
	&"sun_color": [Color(1.0, 0.93, 0.55), Color(0.93, 0.96, 1.0)],
	&"sun_size": [0.06, 0.035],
	&"stars": [0.0, 1.0],
}


## Lights `game`'s match for the day or the night, as Game.night says.
static func apply(game: Game) -> void:
	var at: int = 1 if Game.night else 0
	set_shaders(Game.night)
	game.field.fx.night = Game.night
	game.field.stadium.set_night(Game.night)

	var sun: DirectionalLight3D = game.get_node(^"Sun") as DirectionalLight3D
	sun.light_color = SUN_COLOR[at]
	sun.light_energy = value("sun_energy", at)
	sun.rotation = Vector3(deg_to_rad(-value("sun_pitch", at)), 0.0, 0.0)

	var environment: Environment = (game.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	# By day the sky lights what the sun does not; a night sky has no light to
	# give, and what fills the shadows is the stadium's own spill.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if Game.night else Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = AMBIENT_COLOR
	environment.ambient_light_energy = value("ambient_energy", at)
	environment.fog_light_color = FOG_COLOR[at]
	environment.glow_intensity = value("glow_intensity", at)
	environment.glow_hdr_threshold = value("glow_threshold", at)
	environment.tonemap_exposure = value("exposure", at)
	environment.adjustment_contrast = value("contrast", at)
	environment.adjustment_saturation = value("saturation", at)
	RenderingServer.global_shader_parameter_set(&"rim_scale", value("rim_scale", at))
	var sky: ShaderMaterial = environment.sky.sky_material as ShaderMaterial
	if sky != null:
		for value: StringName in SKY:
			sky.set_shader_parameter(value, SKY[value][at])


## The number called `name`, by day (`at` 0) or at night (1).
static func value(name: String, at: int) -> float:
	if values.is_empty():
		load_values()
	return values[name][at]


## Reads the numbers: TUNABLES, and over that whatever FILE has.
static func load_values() -> void:
	var file: ConfigFile = ConfigFile.new()
	var found: bool = file.load(FILE) == OK
	values.clear()
	for name: String in TUNABLES:
		var pair: Array = [TUNABLES[name][0], TUNABLES[name][1]]
		for at: int in 2:
			if found:
				var saved: Variant = file.get_value(SECTIONS[at], name, pair[at])
				if saved is float or saved is int:
					pair[at] = clampf(float(saved), TUNABLES[name][2], TUNABLES[name][3])
		values[name] = pair


## Writes the numbers in use to FILE. Only where the project's own files can
## be written: a game run from the editor or from the project's folder.
static func save_values() -> Error:
	var file: ConfigFile = ConfigFile.new()
	for name: String in TUNABLES:
		for at: int in 2:
			file.set_value(SECTIONS[at], name, snappedf(value(name, at), 0.001))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FILE.get_base_dir()))
	return file.save(FILE)


## A game of the season is played at night or not: the final always, and of
## the others about one in three, the same ones however often it is asked
## (`round` as Season counts them, the two teams as places in the league).
static func season_night(round: int, home: int, away: int) -> bool:
	return round >= Season.FINAL_ROUND or posmod(round * 7 + home * 3 + away * 5, 3) == 0


## The `night` value the shaders read. The main menu, which is always by day,
## sets it back.
static func set_shaders(night: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"night", 1.0 if night else 0.0)
