class_name SettingsApply
## Puts GameSettings into effect (feature 016, R5, R6, R8): the window and the
## master bus. Scene-layer helpers, not a node; the values themselves are
## GameSettings' (pure logic).

const MASTER_BUS := 0


## Applies everything.
static func apply(settings: GameSettings) -> void:
	apply_window(settings)
	apply_volume(settings)


## Borderless full screen, or a window of the picked size centred on its
## screen (R5, R6, I1). A headless run has no window, so nothing changes there.
static func apply_window(settings: GameSettings) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if settings.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var size := settings.window_size()
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


## The master bus at volume / 100, muted at 0 (R8).
static func apply_volume(settings: GameSettings) -> void:
	AudioServer.set_bus_volume_linear(MASTER_BUS, settings.volume / float(GameSettings.MAX_VOLUME))
	AudioServer.set_bus_mute(MASTER_BUS, settings.volume == 0)


static var _applied := false


## Applies everything the first time the game loads (R9). 再玩一次 reloads the
## scene; the window is left where the player has put it, the volume set again.
static func apply_once(settings: GameSettings) -> void:
	if not _applied:
		_applied = true
		apply_window(settings)
	apply_volume(settings)
