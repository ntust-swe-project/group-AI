extends Control

## Start screen (feature 007, R1): covers the station until 開始遊戲 is pressed.
## Feature 016: 設定 and 退出. Feature 024, R1, R2, R5: the title, the goal and the
## buttons lie straight on the picture, above and below the station.
## Being a full-screen Control that stops the mouse, it keeps clicks off the
## HUD and the map underneath.

signal start_requested
signal settings_requested
signal quit_requested


func _ready() -> void:
	theme = UiTheme.build()  # the HUD's style (feature 012, R9)
	%Cover.texture = Art.start_cover()
	%StartButton.pressed.connect(_on_start_pressed)
	%SettingsButton.pressed.connect(settings_requested.emit)
	%QuitButton.pressed.connect(quit_requested.emit)


func _on_start_pressed() -> void:
	hide()
	start_requested.emit()
