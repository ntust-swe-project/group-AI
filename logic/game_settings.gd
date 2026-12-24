class_name GameSettings
extends RefCounted
## The player's settings (feature 016, R5-R9; feature 017, R5, R6). Pure logic: the values, their
## ranges and the file they are kept in. Applying them to the window and the
## audio is the scene layer's job (settings_apply.gd).
##
## Every setter pulls a value back into its range, so whatever a file holds,
## what is read back is always a value the game can use.

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "settings"
## Window sizes to pick from (R6); the game's view scales to fit any of them.
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const DEFAULT_RESOLUTION := 2  # 1920 x 1080
const DEFAULT_SPEED := 1.0
const MAX_VOLUME := 100
const DEFAULT_VOLUME := 80  # Q1

## Where the game reads and writes them. The test run points it at a file of
## its own (test/hooks/pre_run.gd), so a player's settings never reach a test.
static var file_path := DEFAULT_PATH

## Borderless full screen when true, a window when false (R5, I1).
var fullscreen := false
## Index into RESOLUTIONS (R6).
var resolution := DEFAULT_RESOLUTION:
	set(value):
		resolution = clampi(value, 0, RESOLUTIONS.size() - 1)
## The clock's speed when a run starts (R7), on the time bar's steps.
var start_speed := DEFAULT_SPEED:
	set(value):
		start_speed = clampf(snappedf(value, DayClock.SPEED_STEP), DayClock.MIN_SPEED, DayClock.MAX_SPEED)
## 0-100 each, the Music and SFX buses (feature 017, R5; replaces 016 R8).
var music_volume := DEFAULT_VOLUME:
	set(value):
		music_volume = clampi(value, 0, MAX_VOLUME)
var sfx_volume := DEFAULT_VOLUME:
	set(value):
		sfx_volume = clampi(value, 0, MAX_VOLUME)


## The window size picked.
func window_size() -> Vector2i:
	return RESOLUTIONS[resolution]


## The sizes on offer (I2): those whose window, `frame` (title bar and
## borders) included, fits in `usable`. At least the smallest, so there is
## always one to use.
static func fitting(usable: Vector2i, frame: Vector2i) -> Array[int]:
	var fits: Array[int] = []
	for index in RESOLUTIONS.size():
		var outer := RESOLUTIONS[index] + frame
		if outer.x <= usable.x and outer.y <= usable.y:
			fits.append(index)
	if fits.is_empty():
		fits.append(0)
	return fits


## The size to use (I2): the picked one if it fits, else the largest that
## does. The picked one is kept, for a screen it fits on.
func resolution_for(fits: Array[int]) -> int:
	return resolution if resolution in fits else fits.max()


## Every speed on offer, slowest first (R7).
static func speeds() -> Array[float]:
	var all: Array[float] = []
	var speed := DayClock.MIN_SPEED
	while speed <= DayClock.MAX_SPEED:
		all.append(speed)
		speed += DayClock.SPEED_STEP
	return all


## Settings read from `path` (file_path when empty). A missing or broken
## file, or a missing or wrongly typed value, gives the default (R9).
static func load_from(path: String = "") -> GameSettings:
	var settings := GameSettings.new()
	var file := ConfigFile.new()
	if file.load(path if path else file_path) != OK:
		return settings
	settings.fullscreen = _read(file, "fullscreen", settings.fullscreen, TYPE_BOOL)
	settings.resolution = _read(file, "resolution", settings.resolution, TYPE_INT)
	settings.start_speed = _read(file, "start_speed", settings.start_speed, TYPE_FLOAT)
	# A file from before feature 017 has one volume: both take it (017 R6).
	var old: Variant = _read(file, "volume", settings.music_volume, TYPE_INT)
	settings.music_volume = _read(file, "music_volume", old, TYPE_INT)
	settings.sfx_volume = _read(file, "sfx_volume", old, TYPE_INT)
	return settings


## Writes the settings to `path` (file_path when empty); returns OK or the error.
func save_to(path: String = "") -> Error:
	var file := ConfigFile.new()
	file.set_value(SECTION, "fullscreen", fullscreen)
	file.set_value(SECTION, "resolution", resolution)
	file.set_value(SECTION, "start_speed", start_speed)
	file.set_value(SECTION, "music_volume", music_volume)
	file.set_value(SECTION, "sfx_volume", sfx_volume)
	return file.save(path if path else file_path)


const _FAR := 1 << 30  # beyond every int setting's range


static func _read(file: ConfigFile, key: String, fallback: Variant, type: int) -> Variant:
	var value: Variant = file.get_value(SECTION, key, fallback)
	if typeof(value) == TYPE_FLOAT and is_nan(value):
		return fallback  # no nearest value to a nan (016 S3)
	if type == TYPE_FLOAT and typeof(value) == TYPE_INT:
		return float(value)
	if type == TYPE_INT and typeof(value) == TYPE_FLOAT:
		if is_inf(value):  # int(inf) is not the nearest value; the setter clamps this one
			return _FAR if value > 0 else -_FAR
		return int(value)
	return value if typeof(value) == type else fallback
