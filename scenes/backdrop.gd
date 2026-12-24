class_name Backdrop
extends Node2D

## The moving space behind the station (feature 020): drawn under the map in
## screen pixels, filling the whole view. What moves where is SpaceSky's.

## R2, Q4: a distant planet in the top-right corner, part of it off screen,
## with a ring; the lit side is a smaller circle inside the shadowed one, so
## the shadow shows as a crescent on the station's side.
const PLANET_CENTRE_FROM_TOP_RIGHT := Vector2(-90.0, 90.0)
const PLANET_RADIUS := 150.0
const PLANET_LIT_SHARE := 0.85  # radius of the lit side, as a share of the planet's
const RING_RADII := Vector2(230.0, 48.0)
const RING_TILT := -0.35  # radians
const RING_WIDTH := 6.0
const RING_ALPHA := 0.7
## R2, Q4: the nebula in the bottom-left corner, see-through clouds:
## [centre from the bottom-left corner, radius, colour, alpha].
const NEBULA_CLOUDS := [
	[Vector2(120.0, -100.0), 200.0, Palette.NEBULA_VIOLET, 0.16],
	[Vector2(260.0, -40.0), 150.0, Palette.NEBULA_TEAL, 0.14],
	[Vector2(60.0, -220.0), 130.0, Palette.NEBULA_TEAL, 0.12],
	[Vector2(200.0, -150.0), 90.0, Palette.NEBULA_VIOLET, 0.12],
]
## Star squares, in screen pixels (012 drew 2 and 1.5 map px at 46/32 scale).
const BRIGHT_STAR_SIZE := 3.0
const DIM_STAR_SIZE := 2.0
const CIRCLE_POINTS := 64
## R4: a small meteor is a thin trail fading out behind a small head.
const METEOR_HEAD_RADIUS := 1.5
const METEOR_TRAIL_WIDTH := 1.5
const METEOR_TRAIL_ALPHA := 0.5
## R3: the shuttle, small and far off: hull length and height in px.
const SHUTTLE_SIZE := Vector2(34.0, 10.0)

var sky: SpaceSky


func _ready() -> void:
	sky = SpaceSky.new(get_viewport_rect().size)


## Real time, not game time: on while paused, not faster at 2x or 3x (R7).
## Nothing here knows of the meteor waves (R6).
func _process(delta: float) -> void:
	sky.advance(delta)
	queue_redraw()


## The planet as [centre, radius], in screen pixels.
func planet() -> Array:
	return [Vector2(sky.size.x, 0.0) + PLANET_CENTRE_FROM_TOP_RIGHT, PLANET_RADIUS]


## The planet's ring, a tilted ellipse round it, as a closed line in screen pixels.
func ring() -> PackedVector2Array:
	var centre: Vector2 = planet()[0]
	var points := PackedVector2Array()
	for i in CIRCLE_POINTS + 1:
		var angle := TAU * i / CIRCLE_POINTS
		var point := Vector2(cos(angle) * RING_RADII.x, sin(angle) * RING_RADII.y)
		points.append(centre + point.rotated(RING_TILT))
	return points


## The nebula's clouds as [[centre, radius], ...], in screen pixels.
func nebula() -> Array:
	return NEBULA_CLOUDS.map(func(cloud: Array) -> Array:
		return [Vector2(0.0, sky.size.y) + cloud[0], cloud[1]])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, sky.size), Palette.SPACE)
	_draw_nebula()
	_draw_planet()
	for star in sky.stars():
		var colour: Color = Palette.STAR if star.bright else Palette.STAR_DIM
		var side := BRIGHT_STAR_SIZE if star.bright else DIM_STAR_SIZE
		draw_rect(Rect2(star.position, Vector2(side, side)),
				colour.lerp(Palette.SPACE, 1.0 - star.brightness))
	for meteor in sky.meteors():
		draw_line(meteor.tail, meteor.head,
				Palette.faded(Palette.METEOR_SMALL, METEOR_TRAIL_ALPHA), METEOR_TRAIL_WIDTH, true)
		draw_circle(meteor.head, METEOR_HEAD_RADIUS, Palette.METEOR_SMALL)
	var shuttle := sky.shuttle()
	if not shuttle.is_empty():
		_draw_shuttle(shuttle.position, shuttle.facing)


func _draw_nebula() -> void:
	for i in NEBULA_CLOUDS.size():
		var cloud: Array = nebula()[i]
		draw_circle(cloud[0], cloud[1], Palette.faded(NEBULA_CLOUDS[i][2], NEBULA_CLOUDS[i][3]))


func _draw_planet() -> void:
	var centre: Vector2 = planet()[0]
	draw_circle(centre, PLANET_RADIUS, Palette.PLANET_SHADOW)
	# Lit side: touches the planet's edge on the side away from the station.
	var lit_radius := PLANET_RADIUS * PLANET_LIT_SHARE
	var away := Vector2(1.0, -1.0).normalized() * (PLANET_RADIUS - lit_radius)
	draw_circle(centre + away, lit_radius, Palette.PLANET)
	draw_polyline(ring(), Palette.faded(Palette.PLANET_RING, RING_ALPHA), RING_WIDTH, true)


## A flat shuttle pointing the way it flies: a hull with a round nose, a fin
## at the back, a cockpit window near the nose and an engine glow behind.
func _draw_shuttle(centre: Vector2, facing: float) -> void:
	var half := SHUTTLE_SIZE / 2.0
	var forward := Vector2(facing, 0.0)
	draw_rect(Rect2(centre - half, SHUTTLE_SIZE), Palette.SHUTTLE_HULL)
	draw_circle(centre + forward * half.x, half.y, Palette.SHUTTLE_HULL)
	var back := centre - forward * half.x
	draw_colored_polygon(PackedVector2Array([
		back + Vector2(0.0, -half.y),
		back + forward * half.x * 0.6 + Vector2(0.0, -half.y),
		back + Vector2(0.0, -half.y * 2.2),
	]), Palette.SHUTTLE_HULL)
	draw_circle(centre + forward * half.x * 0.7, half.y * 0.5, Palette.SHUTTLE_WINDOW)
	draw_circle(back - forward * 2.0, half.y * 0.6, Palette.SHUTTLE_ENGINE)
