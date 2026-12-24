extends Control

## Summary screen (feature 007, R9, R10): lays out the lines a Summary gives
## and offers 再玩一次. Hidden until the run ends; then, as a full-screen
## Control that stops the mouse, it keeps clicks off the HUD and the map.
## Feature 016, R2: 退出. Feature 024, R3-R5: a picture for each ending, with the
## panel on the right, clear of the station.

signal play_again_requested
signal quit_requested


func _ready() -> void:
	theme = UiTheme.build()  # the HUD's style (feature 012, R9)
	%PlayAgainButton.pressed.connect(play_again_requested.emit)
	%QuitButton.pressed.connect(quit_requested.emit)


func show_summary(summary: Summary) -> void:
	%Cover.texture = Art.ending_cover(summary.reason)
	%Headline.text = summary.headline()
	%Stats.text = "\n".join(summary.stat_lines())
	var colonist_lines := summary.colonist_lines()
	%Colonists.text = "\n".join(colonist_lines)
	%Colonists.visible = not colonist_lines.is_empty()
	show()
