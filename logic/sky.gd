class_name SpaceSky
extends RefCounted

## The moving space behind the station (feature 020). Pure logic: where each
## star is and how bright, and the small meteors and the shuttle flying by, in
## screen pixels, as real time passes (R7).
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
## R4: a small meteor every 3-6 s, from just above the top edge, down and to
## the left, gone once off screen. Fast and short, behind the station.
const METEOR_MIN_GAP := 3.0
const METEOR_MAX_GAP := 6.0
const METEOR_MIN_SPEED := 500.0  # px per real second
const METEOR_MAX_SPEED := 700.0
const METEOR_HEADING := Vector2(-1.0, 0.6)  # before a little random turn
const METEOR_MAX_TURN := 0.25  # radians either way
const METEOR_LENGTH := 40.0  # px of trail behind the head
## R3: a shuttle every 40-70 s (start to start), crossing the screen from one
## side to the other in 12 s at a random height.
const SHUTTLE_MIN_GAP := 40.0
const SHUTTLE_MAX_GAP := 70.0
const SHUTTLE_SECONDS := 12.0
const SHUTTLE_MARGIN := 60.0  # px off screen where it starts and ends
const SHUTTLE_MIN_HEIGHT := 0.1  # share of the screen's height
const SHUTTLE_MAX_HEIGHT := 0.9

var size: Vector2  # the screen the sky fills

var _rng := RandomNumberGenerator.new()
var _time := 0.0  # real seconds since the sky was made
var _stars := []  # {start: Vector2, bright: bool, period: float, phase: float}
# Meteors and shuttles have their own random numbers, so what comes when does
# not depend on how time is cut into frames.
var _meteor_rng := RandomNumberGenerator.new()
var _shuttle_rng := RandomNumberGenerator.new()
var _next_meteor := 0.0  # when the next small meteor sets off
var _next_shuttle := 0.0
var _meteors := []  # {born, start, velocity, life}
var _shuttle := {}  # {born, from, to} while one is flying, else empty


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
	_meteor_rng.seed = seed + 1
	_shuttle_rng.seed = seed + 2
	_next_meteor = _meteor_rng.randf_range(METEOR_MIN_GAP, METEOR_MAX_GAP)
	_next_shuttle = _shuttle_rng.randf_range(SHUTTLE_MIN_GAP, SHUTTLE_MAX_GAP)


## Moves the sky on by `real_seconds`; negative times are ignored.
func advance(real_seconds: float) -> void:
	var end := _time + maxf(real_seconds, 0.0)
	while _next_meteor <= end:
		_meteors.append(_new_meteor(_next_meteor))
		_next_meteor += _meteor_rng.randf_range(METEOR_MIN_GAP, METEOR_MAX_GAP)
	while _next_shuttle <= end:
		_shuttle = _new_shuttle(_next_shuttle)
		_next_shuttle += _shuttle_rng.randf_range(SHUTTLE_MIN_GAP, SHUTTLE_MAX_GAP)
	_time = end
	_meteors = _meteors.filter(func(meteor: Dictionary) -> bool:
		return _time - meteor.born < meteor.life)
	if not _shuttle.is_empty() and _time - _shuttle.born >= SHUTTLE_SECONDS:
		_shuttle = {}


## The small meteors flying now: {born, head, tail, velocity}. `born` is when
## it set off, in real seconds since the sky was made; the trail runs head to tail.
func meteors() -> Array:
	return _meteors.map(func(meteor: Dictionary) -> Dictionary:
		var head: Vector2 = meteor.start + meteor.velocity * (_time - meteor.born)
		return {
			"born": meteor.born,
			"head": head,
			"tail": head - meteor.velocity.normalized() * METEOR_LENGTH,
			"velocity": meteor.velocity,
		})


## The shuttle flying now, {born, position, facing (+1 right, -1 left)}, or
## empty when there is none.
func shuttle() -> Dictionary:
	if _shuttle.is_empty():
		return {}
	var share: float = (_time - _shuttle.born) / SHUTTLE_SECONDS
	return {
		"born": _shuttle.born,
		"position": _shuttle.from.lerp(_shuttle.to, share),
		"facing": signf(_shuttle.to.x - _shuttle.from.x),
	}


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


func _new_meteor(born: float) -> Dictionary:
	var start := Vector2(_meteor_rng.randf_range(0.2, 1.2) * size.x, -METEOR_LENGTH)
	var heading := METEOR_HEADING.normalized().rotated(
			_meteor_rng.randf_range(-METEOR_MAX_TURN, METEOR_MAX_TURN))
	var velocity := heading * _meteor_rng.randf_range(METEOR_MIN_SPEED, METEOR_MAX_SPEED)
	# It flies left and down, so it is gone, trail and all, once its head is a
	# trail's length past the left edge or past the bottom edge, whichever first.
	var life := minf((start.x + METEOR_LENGTH) / -velocity.x,
			(size.y + METEOR_LENGTH - start.y) / velocity.y)
	return {"born": born, "start": start, "velocity": velocity, "life": life}


func _new_shuttle(born: float) -> Dictionary:
	var y := _shuttle_rng.randf_range(SHUTTLE_MIN_HEIGHT, SHUTTLE_MAX_HEIGHT) * size.y
	var left := Vector2(-SHUTTLE_MARGIN, y)
	var right := Vector2(size.x + SHUTTLE_MARGIN, y)
	var rightwards := _shuttle_rng.randf() < 0.5
	return {"born": born, "from": left if rightwards else right, "to": right if rightwards else left}
