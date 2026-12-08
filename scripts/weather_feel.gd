class_name WeatherFeel
extends RefCounted
## What the weather does to the game, in numbers: how slippery each kind of
## ground is, what that takes off feet and off a slide, what rain, hail, snow
## and a wet ball take off a catch, and the rest. Conditions makes its factors
## of them (grip_feet(), catch_factor(), ...), and the game multiplies by those.
## The dev panel's FEEL tab (LookPanel) changes them while a match runs and
## saves them to `file`, which is part of the project.

## The built-in numbers.
const DEFAULTS: Dictionary[String, float] = {
	# How slippery the ground is, from 0 to 1, under deep snow, when soaked,
	# and under hailstones.
	"snow_slick": 1.0,
	"wet_slick": 0.45,
	"hail_slick": 0.6,
	# On the slipperiest ground: the share lost of a runner's acceleration and
	# of his stopping, and of what slows a body sliding on the turf.
	"feet_loss": 0.45,
	"ground_loss": 0.5,
	# In the middle of a puddle: the share lost, on top, of what slows a slide.
	"puddle_slide": 0.5,
	# The share of his top speed a runner loses in a puddle's middle, and in
	# deep snow.
	"puddle_slow": 0.15,
	"snow_slow": 0.06,
	# The share off a catch for the hardest rain, hail and snow and for a
	# soaked ball; together never more than the cap.
	"catch_rain": 0.14,
	"catch_hail": 0.3,
	"catch_snow": 0.15,
	"catch_wet_ball": 0.12,
	"catch_cap": 0.3,
	# Added to 1 for how much likelier a fumble is: a soaked ball, the hardest
	# hail, the hardest snow.
	"fumble_wet_ball": 0.6,
	"fumble_hail": 0.8,
	"fumble_cold": 0.3,
	# On the slipperiest ground: the chance that a spin or a juke ends on the
	# turf, and that a hard cut at speed does. Nobody slips going slower than
	# this share of his top speed. Seconds he is down for.
	"slip_move": 0.25,
	"slip_cut": 0.12,
	"slip_speed": 0.7,
	"slip_down_time": 0.7,
	# The share of the stamina's refill lost in the hardest hail.
	"hail_refill": 0.4,
	# Added to 1 for how wildly a loose ball bounces in hail.
	"hail_bounce": 0.8,
	# Yards a throw of a soaked ball strays, at the most.
	"wet_spray": 0.5,
	# Seconds of the hardest rain to soak the ball, seconds for it to dry, and
	# how much wetter landing in a puddle makes it.
	"ball_wets_in": 30.0,
	"ball_dries_in": 60.0,
	"puddle_wets": 0.5,
	# How far the CPU's calls shift toward runs and short throws in the worst
	# weather.
	"cpu_run_shift": 0.3,
}
## Per name in DEFAULTS: [least, most, step].
const RANGES: Dictionary[String, Array] = {
	"snow_slick": [0.0, 1.0, 0.01],
	"wet_slick": [0.0, 1.0, 0.01],
	"hail_slick": [0.0, 1.0, 0.01],
	"feet_loss": [0.0, 0.9, 0.01],
	"ground_loss": [0.0, 0.9, 0.01],
	"puddle_slide": [0.0, 0.9, 0.01],
	"puddle_slow": [0.0, 0.6, 0.01],
	"snow_slow": [0.0, 0.4, 0.01],
	"catch_rain": [0.0, 1.0, 0.01],
	"catch_hail": [0.0, 1.0, 0.01],
	"catch_snow": [0.0, 1.0, 0.01],
	"catch_wet_ball": [0.0, 1.0, 0.01],
	"catch_cap": [0.0, 0.9, 0.01],
	"fumble_wet_ball": [0.0, 3.0, 0.05],
	"fumble_hail": [0.0, 3.0, 0.05],
	"fumble_cold": [0.0, 3.0, 0.05],
	"slip_move": [0.0, 1.0, 0.01],
	"slip_cut": [0.0, 1.0, 0.01],
	"slip_speed": [0.0, 1.0, 0.01],
	"slip_down_time": [0.2, 2.0, 0.05],
	"hail_refill": [0.0, 0.7, 0.01],
	"hail_bounce": [0.0, 3.0, 0.05],
	"wet_spray": [0.0, 3.0, 0.05],
	"ball_wets_in": [1.0, 300.0, 1.0],
	"ball_dries_in": [1.0, 300.0, 1.0],
	"puddle_wets": [0.0, 1.0, 0.01],
	"cpu_run_shift": [0.0, 1.0, 0.01],
}
const SECTION: String = "feel"

## Where the numbers are kept once somebody has changed them on the dev panel
## and saved. (Changed only by a check, to keep the project's file out of it.)
static var file: String = "res://assets/look/weather.cfg"
## The numbers in use. Empty until first asked for.
static var values: Dictionary[String, float] = {}


## The number called `name`.
static func get_value(name: String) -> float:
	if values.is_empty():
		load_values()
	return values[name]


## Reads the numbers: DEFAULTS, and over that whatever the file has.
static func load_values() -> void:
	var saved: ConfigFile = ConfigFile.new()
	var found: bool = saved.load(file) == OK
	values = DEFAULTS.duplicate()
	for name: String in DEFAULTS:
		if not found or not saved.has_section_key(SECTION, name):
			continue
		var read: Variant = saved.get_value(SECTION, name)
		if read is float or read is int:
			values[name] = clampf(float(read), RANGES[name][0], RANGES[name][1])


## Writes the numbers in use to the file. Only where the project's own files
## can be written: a game run from the editor or from the project's folder.
static func save_values() -> Error:
	if values.is_empty():
		load_values()
	var saved: ConfigFile = ConfigFile.new()
	for name: String in DEFAULTS:
		saved.set_value(SECTION, name, snappedf(values[name], 0.001))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file.get_base_dir()))
	return saved.save(file)
