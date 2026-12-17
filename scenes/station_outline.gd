class_name StationOutline
extends RefCounted

## The station's outer edge as closed curves (feature 007): the cell edges
## where the station (wall or floor) meets space are traced into loops, and
## each corner is rounded off with a short arc, so the outside of the wall
## keeps its steps but has no sharp corners. Only the side facing space is
## rounded; nobody walks there. Points are in cells: multiply by the cell size
## to draw.

## How far back from a corner its arc starts, in cells.
const CORNER_RADIUS := 0.35
## Straight pieces per arc.
const ARC_STEPS := 4


## The traced edge of every separate piece of station, corners rounded.
static func outline(grid: StationGrid, radius := CORNER_RADIUS) -> Array[PackedVector2Array]:
	var loops: Array[PackedVector2Array] = []
	for loop in trace(grid):
		loops.append(round_corners(loop, radius))
	return loops


## One loop of grid corners per edge of station against space, with the
## corners of straight runs dropped. Loops keep the station on their right:
## the outside of a piece runs clockwise on screen, a hole inside one (space
## enclosed by station) runs the other way; see is_hole(). Where two pieces
## touch only at a corner, each gets its own loop.
static func trace(grid: StationGrid) -> Array[PackedVector2Array]:
	var next := {}  # corner -> corners an edge leaves it for
	for x in grid.size.x:
		for y in grid.size.y:
			var cell := Vector2i(x, y)
			if not _is_station(grid, cell):
				continue
			# Each side facing space, clockwise round the cell.
			if not _is_station(grid, cell + Vector2i.UP):
				_link(next, cell, cell + Vector2i(1, 0))
			if not _is_station(grid, cell + Vector2i.RIGHT):
				_link(next, cell + Vector2i(1, 0), cell + Vector2i(1, 1))
			if not _is_station(grid, cell + Vector2i.DOWN):
				_link(next, cell + Vector2i(1, 1), cell + Vector2i(0, 1))
			if not _is_station(grid, cell + Vector2i.LEFT):
				_link(next, cell + Vector2i(0, 1), cell)
	var loops: Array[PackedVector2Array] = []
	while not next.is_empty():
		var start: Vector2i = next.keys()[0]
		var corners: Array[Vector2i] = []
		var at := start
		var came := Vector2i.ZERO  # the direction of the last step
		while true:
			corners.append(at)
			var leaving: Array = next[at]
			var to := _pick(leaving, at, came)
			leaving.erase(to)
			if leaving.is_empty():
				next.erase(at)
			came = to - at
			at = to
			if at == start:
				break
		loops.append(_drop_straight(corners))
	return loops


## Each corner of a closed loop becomes an arc: a quadratic curve from
## `radius` before the corner to `radius` after it, with the corner as its
## control point. The radius shrinks to half of a shorter neighbouring edge, so
## arcs of neighbouring corners never cross.
static func round_corners(loop: PackedVector2Array, radius: float) -> PackedVector2Array:
	var rounded := PackedVector2Array()
	for i in loop.size():
		var corner := loop[i]
		var before := loop[i - 1]
		var after := loop[(i + 1) % loop.size()]
		var r := minf(radius, minf(corner.distance_to(before), corner.distance_to(after)) * 0.5)
		var from := corner + corner.direction_to(before) * r
		var to := corner + corner.direction_to(after) * r
		for step in ARC_STEPS + 1:
			var t := float(step) / ARC_STEPS
			rounded.append(from.lerp(corner, t).lerp(corner.lerp(to, t), t))
	return rounded


## Whether a loop from trace() (or rounded from one) runs round a hole: its
## signed area, with y pointing down the screen, is negative.
static func is_hole(loop: PackedVector2Array) -> bool:
	var twice_area := 0.0
	for i in loop.size():
		var a := loop[i]
		var b := loop[(i + 1) % loop.size()]
		twice_area += a.x * b.y - b.x * a.y
	return twice_area < 0.0


## Where to go from `at`. At a corner where two pieces touch, two edges leave
## it; turning right (towards the station) keeps to the piece just walked, so
## each piece closes its own loop.
static func _pick(leaving: Array, at: Vector2i, came: Vector2i) -> Vector2i:
	if leaving.size() > 1 and came != Vector2i.ZERO:
		var right := Vector2i(-came.y, came.x)  # y points down the screen
		for turn in [right, came, -right]:
			if leaving.has(at + turn):
				return at + turn
	return leaving.back()


static func _is_station(grid: StationGrid, cell: Vector2i) -> bool:
	return grid.kind_of(cell) != StationGrid.Cell.SPACE


static func _link(next: Dictionary, from: Vector2i, to: Vector2i) -> void:
	if not next.has(from):
		next[from] = []
	next[from].append(to)


## The corners where the loop turns; points in the middle of a straight run go.
static func _drop_straight(corners: Array[Vector2i]) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for i in corners.size():
		var before := corners[i - 1]
		var after := corners[(i + 1) % corners.size()]
		if (corners[i] - before) != (after - corners[i]):
			kept.append(Vector2(corners[i]))
	return kept
