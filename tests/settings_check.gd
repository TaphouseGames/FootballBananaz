extends SceneTree
## Check of the person's settings (Settings): the defaults with no file, what is
## written is what is read, a file that says nothing of the window leaves it
## alone, and a file with nonsense in it falls back to the defaults.
##
## Run:  godot --headless --path . --script res://tests/settings_check.gd

const PATH: String = "user://settings_check.cfg"

var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	Settings.save_path = PATH
	DirAccess.remove_absolute(PATH)

	Settings.read()
	_expect(Settings.quality == Settings.DEFAULT_QUALITY, "no file: the quality is not the default")
	_expect(not Settings.window_set, "no file: the window counts as set")

	Settings.quality = Settings.Quality.HIGH
	Settings.save()
	Settings.read()
	_expect(Settings.quality == Settings.Quality.HIGH, "HIGH was written and %d read" % Settings.quality)
	_expect(not Settings.window_set, "a file without the window in it set the window")
	_expect(Settings.reflections, "reflections are off though nobody turned them off")
	Settings.reflections = false
	Settings.save()
	Settings.reflections = true
	Settings.read()
	_expect(not Settings.reflections, "reflections turned off were read as on")
	Settings.reflections = true
	Settings.save()
	Settings.read()
	_expect(Settings.reflections, "reflections turned on again were read as off")

	Settings.quality = Settings.Quality.LOW
	Settings.fullscreen = true
	Settings.vsync = false
	Settings.window_set = true
	Settings.save()
	Settings.read()
	_expect(Settings.quality == Settings.Quality.LOW, "LOW was written and %d read" % Settings.quality)
	_expect(Settings.window_set and Settings.fullscreen and not Settings.vsync, "the window was not read as written")

	for nonsense: Variant in [7, -1, "high", null]:
		var file: ConfigFile = ConfigFile.new()
		file.set_value(Settings.SECTION, "quality", nonsense)
		file.save(PATH)
		Settings.read()
		_expect(Settings.quality == Settings.DEFAULT_QUALITY, "a quality of %s was read as %d" % [str(nonsense), Settings.quality])

	var broken: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	broken.store_string("[video\nquality = = =\n")
	broken.close()
	Settings.read()
	_expect(Settings.quality == Settings.DEFAULT_QUALITY, "a broken file was read as %d" % Settings.quality)

	DirAccess.remove_absolute(PATH)
	if _failures.is_empty():
		print("SETTINGS CHECK PASSED")
	else:
		for failure: String in _failures:
			print("FAIL: ", failure)
		print("SETTINGS CHECK FAILED")
	quit(0 if _failures.is_empty() else 1)


func _expect(ok: bool, failure: String) -> void:
	if not ok:
		_failures.append(failure)
