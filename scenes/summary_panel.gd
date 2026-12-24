extends Control

## Summary screen (feature 007, R9, R10): lays out the lines a Summary gives
## and offers 再玩一次. Hidden until the run ends; then, as a full-screen
## Control that stops the mouse, it keeps clicks off the HUD and the map.
## Feature 014, R3: the same cover as the start screen. Feature 016, R2: 退出.

signal play_again_requested
signal quit_requested

const BACKDROP_ALPHA := 0.5  # over the cover (feature 014, Q1)


func _ready() -> void:
	theme = UiTheme.build()  # the HUD's style (feature 012, R9)
	%Cover.texture = Art.cover()
	$Backdrop.color = Palette.faded(Palette.SCRIM, BACKDROP_ALPHA)
	%PlayAgainButton.pressed.connect(play_again_requested.emit)
	%QuitButton.pressed.connect(quit_requested.emit)


func show_summary(summary: Summary) -> void:
	%Headline.text = summary.headline()
	%Stats.text = "\n".join(summary.stat_lines())
	var colonist_lines := summary.colonist_lines()
	%Colonists.text = "\n".join(colonist_lines)
	%Colonists.visible = not colonist_lines.is_empty()
	show()
