class_name MeteorStrikes
extends Node2D

## The big meteors of feature 020, R5: when a wave lands, one per landing
## square, each flying from above the top of the screen straight onto its
## landing cell (feature 021, Q11: no longer the square's centre, which by the
## wall can be outside the station) in STRIKE_SECONDS of real time, then gone.
## A child of the station map, in its coordinates, drawn above the colonists
## (z_index) and below the HUD, which is a CanvasLayer of its own.
##
## Only the map's show_impact() starts one, after the wave has landed: never
## before (R6, SC3). Feature 021, R1: one that is to crack the floor says so
## with `landed` the moment it arrives.

## Feature 021, R1: a big meteor that cracks the floor reached `square` (cells).
signal landed(square: Rect2i)

const STRIKE_SECONDS := 0.5  # R5
## From where the meteor comes: up and to the right of its square, so it
## streaks in down and to the left like the small ones (R4).
const HEADING := Vector2(-0.45, 1.0)
## How far above the top of the screen it starts, in screen pixels.
const START_ABOVE_SCREEN := 80.0
## Its look, in map pixels: a bright head in a glow, a long trail tapering away.
const HEAD_RADIUS := 7.0
const GLOW_RADIUS := 14.0
const GLOW_ALPHA := 0.35
const TRAIL_LENGTH := 110.0
const TRAIL_ALPHA := 0.8

var _strikes := []  # {start, target, age, square, cracks}: map pixels, real seconds, cells


func _ready() -> void:
	z_index = 1  # above the colonists, who are later children of the same map


## A big meteor onto `target` (map pixels), starting now. With `cracks`, it
## emits `landed(square)` when it arrives (feature 021, R1).
func strike(target: Vector2, square := Rect2i(), cracks := false) -> void:
	var direction := HEADING.normalized()
	# Back along its path from the target until it is above the top of the screen.
	var target_on_screen := get_global_transform() * target
	var rise := target_on_screen.y + START_ABOVE_SCREEN
	var start_on_screen := target_on_screen - direction * rise / direction.y
	_strikes.append({
		"start": get_global_transform().affine_inverse() * start_on_screen,
		"target": target,
		"age": 0.0,
		"square": square,
		"cracks": cracks,
	})
	queue_redraw()


## The big meteors flying now: [{start, target, position}], map pixels.
func strikes() -> Array:
	return _strikes.map(func(item: Dictionary) -> Dictionary:
		return {"start": item.start, "target": item.target, "position": _position_of(item)})


## Real time, like the rest of the sky (R7).
func _process(delta: float) -> void:
	if _strikes.is_empty():
		return
	for item in _strikes:
		item.age += delta
	var arrived := _strikes.filter(func(item: Dictionary) -> bool: return item.age >= STRIKE_SECONDS)
	_strikes = _strikes.filter(func(item: Dictionary) -> bool: return item.age < STRIKE_SECONDS)
	for item in arrived:
		if item.cracks:
			landed.emit(item.square)
	queue_redraw()


func _position_of(item: Dictionary) -> Vector2:
	return item.start.lerp(item.target, clampf(item.age / STRIKE_SECONDS, 0.0, 1.0))


func _draw() -> void:
	for item in _strikes:
		var head := _position_of(item)
		var back: Vector2 = (item.start - item.target).normalized()
		var side := back.orthogonal() * HEAD_RADIUS
		draw_colored_polygon(PackedVector2Array([head + side, head - side,
				head + back * TRAIL_LENGTH]), Palette.faded(Palette.METEOR_TRAIL, TRAIL_ALPHA))
		draw_circle(head, GLOW_RADIUS, Palette.faded(Palette.METEOR_TRAIL, GLOW_ALPHA))
		draw_circle(head, HEAD_RADIUS, Palette.METEOR_HEAD)
