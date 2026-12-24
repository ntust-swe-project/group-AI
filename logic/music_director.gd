class_name MusicDirector
extends RefCounted
## Which music plays (feature 017, R1, R2). Pure logic: normal music until a
## meteor wave lands, then danger music until DANGER_SECONDS of real time have
## passed since the last wave. Nothing changes before a wave lands, so the
## music never gives a wave away (SC3).

enum Track { NORMAL, DANGER }

const DANGER_SECONDS := 30.0  # real seconds after the last wave (Q2)

var _left := 0.0  # real seconds of danger music left


## A wave has just landed: danger music, timed from now.
func on_wave() -> void:
	_left = DANGER_SECONDS


## No more danger music, whatever is left of it (the summary screen, R1).
func calm() -> void:
	_left = 0.0


## Real time passes, paused or not.
func advance(real_seconds: float) -> void:
	_left = maxf(_left - real_seconds, 0.0)
	if is_zero_approx(_left):
		_left = 0.0  # 30 s in steps may leave a rounding crumb


func track() -> Track:
	return Track.DANGER if _left > 0.0 else Track.NORMAL
