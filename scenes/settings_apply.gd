class_name SettingsApply
## Puts GameSettings into effect (feature 016, R5, R6; feature 017, R5): the
## window and the Music and SFX buses. Scene-layer helpers, not a node; the values themselves are
## GameSettings' (pure logic).

const SETTLE_FRAMES := 3  # frames to wait after leaving full screen
## A Windows title bar and borders as measured (1936 x 1119 around 1920 x 1080);
## used when there are none to measure, in full screen.
const FRAME_GUESS := Vector2i(16, 39)
const _HEADLESS_SCREEN := Vector2i(1 << 20, 1 << 20)  # every size fits


## Applies everything.
static func apply(settings: GameSettings) -> void:
	apply_window(settings)
	apply_volume(settings)


## The window sizes that fit the current screen (I2), as GameSettings.fitting().
static func fitting() -> Array[int]:
	return GameSettings.fitting(_usable().size, _frame())


## Borderless full screen, or a window of the picked size, or the largest that
## fits (I2), centred on its screen, title bar included (R5, R6, I1). A
## headless run has no window, so nothing changes there.
static func apply_window(settings: GameSettings) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if settings.fullscreen:
		_was_fullscreen = true
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if _was_fullscreen or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		_was_fullscreen = false
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		# Some window managers put the old window back a little after full
		# screen, over a size set at once (016 S3): set it after that.
		var tree := Engine.get_main_loop() as SceneTree
		for frame in SETTLE_FRAMES:
			await tree.process_frame
	var size := GameSettings.RESOLUTIONS[settings.resolution_for(fitting())]
	DisplayServer.window_set_size(size)
	var frame := _frame()
	var screen := _usable()
	var outer := screen.position + ((screen.size - size - frame) / 2).maxi(0)
	var inset := DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
	DisplayServer.window_set_position(outer + inset)


## The current screen's room for windows, task bar left out.
static func _usable() -> Rect2i:
	if DisplayServer.get_name() == "headless":
		return Rect2i(Vector2i.ZERO, _HEADLESS_SCREEN)
	return DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())


## Title bar and borders around the window.
static func _frame() -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i.ZERO
	var measured := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	return measured if measured != Vector2i.ZERO else FRAME_GUESS


## Feature 017: the Music and SFX buses, made at run time (no bus layout file,
## so project.godot is not touched), both sending to Master.
const BUSES: Array[StringName] = [&"Music", &"SFX"]


static func ensure_buses() -> void:
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, &"Master")


## The Music and SFX buses at their volume / 100, muted at 0 (017 R5).
static func apply_volume(settings: GameSettings) -> void:
	ensure_buses()
	_set_bus(&"Music", settings.music_volume)
	_set_bus(&"SFX", settings.sfx_volume)


static func _set_bus(bus: StringName, volume: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_linear(index, volume / float(GameSettings.MAX_VOLUME))
	AudioServer.set_bus_mute(index, volume == 0)


static var _applied := false
static var _was_fullscreen := false  # window_get_mode() has been seen to say windowed in full screen


## Applies everything the first time the game loads (R9). 再玩一次 reloads the
## scene; the window is left where the player has put it, the volume set again.
static func apply_once(settings: GameSettings) -> void:
	if not _applied:
		_applied = true
		apply_window(settings)
	apply_volume(settings)
