extends Control

## Settings panel (feature 016, R4-R8, R10), opened from the start screen.
## Every change takes effect at once and is saved; 返回 closes it. Being a
## full-screen Control that stops the mouse, it keeps clicks off the start
## screen underneath.

signal closed

const BACKDROP_ALPHA := 0.5
const MODES := ["視窗", "全螢幕"]  # index 1 is full screen

var settings: GameSettings
var _fits: Array[int] = []  # the window sizes that fit the screen (I2)


func _ready() -> void:
	theme = UiTheme.build()  # the HUD's style (feature 012, R9)
	$Backdrop.color = Palette.faded(Palette.SCRIM, BACKDROP_ALPHA)
	for mode in MODES:
		%ModeOption.add_item(mode)
	for size in GameSettings.RESOLUTIONS:
		%ResolutionOption.add_item("%d × %d" % [size.x, size.y])
	for speed in GameSettings.speeds():
		%SpeedOption.add_item("%.1f×" % speed)
	%VolumeSlider.max_value = GameSettings.MAX_VOLUME
	%ModeOption.item_selected.connect(_on_mode_selected)
	%ResolutionOption.item_selected.connect(_on_resolution_selected)
	%SpeedOption.item_selected.connect(_on_speed_selected)
	%VolumeSlider.value_changed.connect(_on_volume_changed)
	%BackButton.pressed.connect(close)
	hide()


## Shows `with`'s values and opens the panel; changes are made to `with`.
## `fits` are the window sizes on offer, those that fit the screen (I2).
func open(with: GameSettings, fits: Array[int] = SettingsApply.fitting()) -> void:
	settings = with
	_fits = fits
	_show_values()
	show()


func close() -> void:
	hide()
	closed.emit()


func _show_values() -> void:
	%ModeOption.select(1 if settings.fullscreen else 0)
	for index in %ResolutionOption.item_count:
		%ResolutionOption.set_item_disabled(index, index not in _fits)
	%ResolutionOption.select(settings.resolution_for(_fits))
	%ResolutionOption.disabled = settings.fullscreen  # R6
	%SpeedOption.select(GameSettings.speeds().find(settings.start_speed))
	%VolumeSlider.set_value_no_signal(settings.volume)
	%VolumeValue.text = str(settings.volume)


func _on_mode_selected(index: int) -> void:
	settings.fullscreen = index == 1
	SettingsApply.apply_window(settings)
	_changed()


func _on_resolution_selected(index: int) -> void:
	settings.resolution = index
	SettingsApply.apply_window(settings)
	_changed()


func _on_speed_selected(index: int) -> void:
	settings.start_speed = GameSettings.speeds()[index]
	_changed()


func _on_volume_changed(value: float) -> void:
	settings.volume = int(value)
	SettingsApply.apply_volume(settings)
	_changed()


## Each handler applies only its own part, so dragging the volume does not
## move a window the player has moved.
func _changed() -> void:
	settings.save_to()
	_show_values()
