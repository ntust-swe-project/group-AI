class_name SpaceSky
extends RefCounted

## The moving space behind the station (feature 020). Pure logic: where each
## star is and how bright, in screen pixels, as real time passes (R7).
##
## Only its own random numbers decide anything here. It knows nothing of the
## meteor waves, so nothing it shows can give a wave away (R6, SC3).

## Stars per square screen pixel: the density 012 drew (1 per 3000 map px² at
## 46/32 scale).
const STAR_DENSITY := 1.0 / 6200.0
## A quarter of the stars are bright.
const BRIGHT_SHARE := 0.25
## R1, I1: bright stars drift faster than faint ones, so the sky has depth.
const BRIGHT_SPEED := 6.0  # px per real second
const DIM_SPEED := 3.0
## Which way the whole sky drifts.
const DRIFT := Vector2.LEFT
## R1: each star twinkles once every 2-4 s, from its own starting point.
const MIN_PERIOD := 2.0
const MAX_PERIOD := 4.0
## How dim a star gets at the bottom of its twinkle (1.0 = full brightness).
const MIN_BRIGHTNESS := 0.35
const SEED := 7007

var size: Vector2  # the screen the sky fills

var _rng := RandomNumberGenerator.new()
var _time := 0.0  # real seconds since the sky was made
var _stars := []  # {start: Vector2, bright: bool, period: float, phase: float}


func _init(screen_size: Vector2, seed: int = SEED) -> void:
	size = screen_size
	_rng.seed = seed
	for i in int(size.x * size.y * STAR_DENSITY):
		_stars.append({
			"start": Vector2(_rng.randf() * size.x, _rng.randf() * size.y),
			"bright": _rng.randf() < BRIGHT_SHARE,
			"period": _rng.randf_range(MIN_PERIOD, MAX_PERIOD),
			"phase": _rng.randf() * TAU,
		})


## Moves the sky on by `real_seconds`; negative times are ignored.
func advance(real_seconds: float) -> void:
	_time += maxf(real_seconds, 0.0)


## Every star now: {position, bright, period, brightness}. A star that drifts
## off one side comes back on the other (R1). Brightness is MIN_BRIGHTNESS..1.
func stars() -> Array:
	var now := []
	for star in _stars:
		var speed := BRIGHT_SPEED if star.bright else DIM_SPEED
		var moved: Vector2 = star.start + DRIFT * speed * _time
		var wave := 0.5 + 0.5 * sin(TAU * _time / star.period + star.phase)
		now.append({
			"position": Vector2(_wrap(moved.x, size.x), _wrap(moved.y, size.y)),
			"bright": star.bright,
			"period": star.period,
			"brightness": lerpf(MIN_BRIGHTNESS, 1.0, wave),
		})
	return now


## 0 <= result < length; fposmod alone can round a tiny negative up to `length`.
static func _wrap(value: float, length: float) -> float:
	var wrapped := fposmod(value, length)
	return 0.0 if wrapped >= length else wrapped
