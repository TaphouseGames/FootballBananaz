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
const SUN_ENERGY: Array[float] = [1.15, 0.95]
## Degrees the light comes down at, from level.
const SUN_PITCH: Array[float] = [60.0, 76.0]
const AMBIENT_COLOR: Color = Color(0.3, 0.38, 0.6)
const AMBIENT_ENERGY: Array[float] = [0.7, 0.38]
const FOG_COLOR: Array[Color] = [Color(0.56, 0.8, 0.96), Color(0.03, 0.05, 0.12)]
const GLOW_INTENSITY: Array[float] = [0.7, 0.9]
const GLOW_THRESHOLD: Array[float] = [2.0, 1.5]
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
	sun.light_energy = SUN_ENERGY[at]
	sun.rotation = Vector3(deg_to_rad(-SUN_PITCH[at]), 0.0, 0.0)

	var environment: Environment = (game.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	# By day the sky lights what the sun does not; a night sky has no light to
	# give, and what fills the shadows is the stadium's own spill.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if Game.night else Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = AMBIENT_COLOR
	environment.ambient_light_energy = AMBIENT_ENERGY[at]
	environment.fog_light_color = FOG_COLOR[at]
	environment.glow_intensity = GLOW_INTENSITY[at]
	environment.glow_hdr_threshold = GLOW_THRESHOLD[at]
	var sky: ShaderMaterial = environment.sky.sky_material as ShaderMaterial
	if sky != null:
		for value: StringName in SKY:
			sky.set_shader_parameter(value, SKY[value][at])


## A game of the season is played at night or not: the final always, and of
## the others about one in three, the same ones however often it is asked
## (`round` as Season counts them, the two teams as places in the league).
static func season_night(round: int, home: int, away: int) -> bool:
	return round >= Season.FINAL_ROUND or posmod(round * 7 + home * 3 + away * 5, 3) == 0


## The `night` value the shaders read. The main menu, which is always by day,
## sets it back.
static func set_shaders(night: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"night", 1.0 if night else 0.0)
