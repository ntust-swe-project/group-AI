extends Control

## Start screen (feature 007, R1): covers the station until 開始遊戲 is pressed.
## Feature 014, R2: the space-colony cover behind a light scrim.
## Being a full-screen Control that stops the mouse, it keeps clicks off the
## HUD and the map underneath.

signal start_requested

const BACKDROP_ALPHA := 0.25  # over the cover (feature 014, Q1)


func _ready() -> void:
	theme = UiTheme.build()  # the HUD's style (feature 012, R9)
	%Cover.texture = Art.cover()
	$Backdrop.color = Palette.faded(Palette.SCRIM, BACKDROP_ALPHA)
	%StartButton.pressed.connect(_on_start_pressed)


func _on_start_pressed() -> void:
	hide()
	start_requested.emit()
