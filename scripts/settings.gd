class_name Settings
extends RefCounted
## What the person has set on the options screen (OptionsScreen), kept in a file
## of its own: how finely the match is drawn, full screen or a window, and
## v-sync. The main menu loads it and sets the window; the match sets how it is
## drawn from it (apply_quality).

## How finely the match is drawn. LOW is for a weak graphics card: nothing that
## costs a pass of its own.
enum Quality { LOW, MEDIUM, HIGH }

const QUALITY_NAMES: PackedStringArray = ["LOW", "MEDIUM", "HIGH"]
const SECTION: String = "video"

## Where it is kept. A test points this somewhere else.
static var save_path: String = "user://settings.cfg"
## What a game that has never been set shows.
const DEFAULT_QUALITY: Quality = Quality.HIGH
static var quality: Quality = DEFAULT_QUALITY
static var fullscreen: bool = false
static var vsync: bool = true
## The puddles mirror the players and the stadium (PuddleMirror): a second
## drawing of the match, about a tenth of a frame. Never on LOW.
static var reflections: bool = true
## The file says how the window is to be: without that the window stays as the
## game opened it.
static var window_set: bool = false

static var _loaded: bool = false


## Reads the file, once. Anything missing or out of range keeps its default.
static func load_saved() -> void:
	if _loaded:
		return
	_loaded = true
	read()


## Reads the file whether or not it has been read before.
static func read() -> void:
	quality = DEFAULT_QUALITY
	fullscreen = false
	vsync = true
	window_set = false
	reflections = true
	var file: ConfigFile = ConfigFile.new()
	if file.load(save_path) != OK:
		return
	var saved: Variant = file.get_value(SECTION, "quality", int(DEFAULT_QUALITY))
	if (saved is int or saved is float) and int(saved) >= 0 and int(saved) < Quality.size():
		quality = int(saved) as Quality
	reflections = file.get_value(SECTION, "reflections", true) != false
	if file.has_section_key(SECTION, "fullscreen") and file.has_section_key(SECTION, "vsync"):
		fullscreen = file.get_value(SECTION, "fullscreen", false) == true
		vsync = file.get_value(SECTION, "vsync", true) == true
		window_set = true


static func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, "quality", int(quality))
	file.set_value(SECTION, "reflections", reflections)
	if window_set:
		file.set_value(SECTION, "fullscreen", fullscreen)
		file.set_value(SECTION, "vsync", vsync)
	file.save(save_path)


## For a test: this quality, whatever the person's file says.
static func use(level: Quality) -> void:
	_loaded = true
	quality = level


## With nothing saved about the window, what it is now is what the options
## screen shows.
static func read_window() -> void:
	if window_set or not drawing():
		return
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	fullscreen = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	vsync = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED


## Makes the window what the person set. Nothing until they have set it.
static func apply_window() -> void:
	if not window_set or not drawing():
		return
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var full: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if full != fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


## Draws what `viewport` shows as finely as the person set. `environment` is
## the match's (null on a screen that has none of the costly passes).
##
##            edges     shade in the corners    the sun's shadows
##   LOW      2x MSAA   none                    2048, hard edge smoothed a little
##   MEDIUM   4x MSAA   at half size            4096, soft
##   HIGH     4x MSAA   at full size            4096, softer
static func apply_quality(viewport: Viewport, environment: Environment) -> void:
	if not drawing():
		return
	viewport.msaa_3d = Viewport.MSAA_2X if quality == Quality.LOW else Viewport.MSAA_4X
	match quality:
		Quality.LOW:
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		Quality.MEDIUM:
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50.0, 300.0)
		Quality.HIGH:
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, false, 0.5, 2, 50.0, 300.0)
	if environment != null:
		environment.ssao_enabled = quality != Quality.LOW


## Something is drawn at all (not headless).
static func drawing() -> bool:
	return DisplayServer.get_name() != "headless"
