class_name ResourceIcon
extends Control

## A small flat icon for the resource bar (feature 007, R9, Q5), drawn with
## shapes so the art folder keeps only the facility and supply images.

enum Kind { FOOD, WATER, MATERIALS, DEVELOPMENT }

## The icons are drawn on a SIZE x SIZE grid, then scaled to fit.
const SIZE := 20.0
const COLORS := {
	Kind.FOOD: Palette.ICON_FOOD,
	Kind.WATER: Palette.ICON_WATER,
	Kind.MATERIALS: Palette.ICON_MATERIALS,
	Kind.DEVELOPMENT: Palette.ICON_DEVELOPMENT,
}

@export var kind := Kind.FOOD:
	set(value):
		kind = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


## The icon's colour (from the palette).
func color() -> Color:
	return COLORS[kind]


func _draw() -> void:
	var scale_by := minf(size.x, size.y) / SIZE
	draw_set_transform((size - Vector2(SIZE, SIZE) * scale_by) * 0.5, 0.0, Vector2(scale_by, scale_by))
	match kind:
		Kind.FOOD:
			_draw_bowl()
		Kind.WATER:
			_draw_drop()
		Kind.MATERIALS:
			_draw_crate()
		Kind.DEVELOPMENT:
			_draw_arrow()


## A bowl heaped with food: a dome over a half disc, split by a dark rim line.
func _draw_bowl() -> void:
	var ink := color()
	draw_colored_polygon(_arc(Vector2(10, 9), 6.0, PI, TAU), ink)  # the heap
	draw_colored_polygon(_arc(Vector2(10, 9), 9.0, 0.0, PI), ink)  # the bowl
	draw_line(Vector2(1, 9), Vector2(19, 9), Palette.PANEL, 1.5)
	draw_rect(Rect2(6.5, 17, 7, 2), ink)  # the foot


## A water drop: a point on top of a round bottom, with a dark glint.
func _draw_drop() -> void:
	var centre := Vector2(10, 12.5)
	var radius := 6.5
	var tip := Vector2(10, 1)
	# The sides leave the circle where they are tangent to it.
	var side := asin(radius / (centre.y - tip.y))
	var points := PackedVector2Array([tip])
	points.append_array(_arc(centre, radius, -side, PI + side))
	draw_colored_polygon(points, color())
	draw_arc(centre, radius - 2.5, PI * 0.55, PI * 0.95, 6, Palette.PANEL, 1.5)


## A crate: a box with a dark plank line and frame.
func _draw_crate() -> void:
	var ink := color()
	draw_rect(Rect2(2, 3, 16, 15), ink)
	draw_rect(Rect2(4, 5, 12, 11), Palette.PANEL, false, 1.5)
	draw_line(Vector2(4.5, 15.5), Vector2(15.5, 5.5), Palette.PANEL, 1.5)


## Development level: an arrow pointing up.
func _draw_arrow() -> void:
	var ink := color()
	draw_colored_polygon(PackedVector2Array([
		Vector2(10, 1), Vector2(19, 10), Vector2(13.5, 10), Vector2(13.5, 19),
		Vector2(6.5, 19), Vector2(6.5, 10), Vector2(1, 10)]), ink)


## Points along a circle from angle `from` to `to` (radians, clockwise on screen).
func _arc(centre: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 16
	for i in steps + 1:
		var angle := lerpf(from, to, float(i) / steps)
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	return points
