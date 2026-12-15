extends Node2D

## Draws the station: space around it, floor and wall cells, the facilities
## and supply points as images (feature 007, R2-R4), and the task marks.

## Pixels per grid cell on screen. Placeholder until it is seen on screen (Q4).
const CELL_SIZE := 32.0

const FLOOR_COLOR := Palette.FLOOR
const FLOOR_SEAM_COLOR := Palette.FLOOR_SEAM
const FLOOR_SEAM_WIDTH := 2.0  # each floor tile has a darker seam inside its edge
const WALL_COLOR := Palette.WALL
const WALL_EDGE_COLOR := Palette.WALL_EDGE
const WALL_EDGE_WIDTH := 3.0  # lighter rim inside each wall cell
const LINE_COLOR := Palette.GRID
const SPACE_COLOR := Palette.SPACE
## How far space reaches past the map on every side; more than the margin
## left round the map in the 1920x1080 viewport.
const SPACE_MARGIN := 1024.0
## Stars per square pixel of space, from a fixed seed so they never move.
const STAR_DENSITY := 1.0 / 3000.0
const STAR_SEED := 7007
const MARK_COLOR := Palette.MARK
const MARK_FONT_SIZE := 12
## What each supply point stands for, for text such as the info panel (feature
## 003, A10). The map draws Art.supply() instead.
const SUPPLY_LABELS := {&"hunger": "食", &"thirst": "水"}  # the toilet and rest area are gone (006 R1)
const BLUEPRINT_EDGE_COLOR := Palette.FACILITY_EDGE
const GHOST_OK_COLOR := Palette.OK
const GHOST_BAD_COLOR := Palette.WARNING

var grid: StationGrid:
	set(value):
		grid = value
		queue_redraw()

var supply_points: SupplyPoints:
	set(value):
		supply_points = value
		queue_redraw()
var construction: Construction  # blueprints and facilities to draw (feature 004)

var _highlighted: TaskQueue  # the selected colonist's tasks, or null
var _ghost := {}  # {kind, cell, valid} while placing (feature 004, R2), else empty
var _drawn := []  # drawn_facilities() as of the last redraw
var _markers := Node2D.new()  # drawn above the floor, below the colonists


func _ready() -> void:
	# The images are drawn at half their size or less; mipmaps keep them smooth.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_markers.draw.connect(_draw_markers)
	add_child(_markers)
	move_child(_markers, 0)


func _process(_delta: float) -> void:
	# Tasks finish and move on while selected. Blueprints and facilities are
	# redrawn only when one is placed, finished or removed (feature 004).
	var drawn := drawn_facilities()
	if _highlighted or drawn != _drawn:
		_drawn = drawn
		_markers.queue_redraw()


## Mark the cells of one colonist's tasks (feature 002, I7); null clears.
func highlight(tasks: TaskQueue) -> void:
	_highlighted = tasks
	_markers.queue_redraw()


## While placing: a dashed outline of the facility under the mouse, green
## where it fits and red where it does not (feature 004, R2, R3).
func set_ghost(kind: FacilityCatalog.Kind, cell: Vector2i, valid: bool) -> void:
	_ghost = {"kind": kind, "cell": cell, "valid": valid}
	_markers.queue_redraw()


func clear_ghost() -> void:
	_ghost = {}
	_markers.queue_redraw()


## What is drawn for each blueprint and facility, in placing order: [{id, built}].
func drawn_facilities() -> Array:
	var drawn := []
	for facility in _facilities():
		drawn.append({"id": facility.id, "built": facility.built})
	return drawn


func _facilities() -> Array[Facility]:
	if construction == null:
		return []
	var all := construction.blueprints() + construction.facilities()
	all.sort_custom(func(a: Facility, b: Facility) -> bool: return a.id < b.id)
	return all


## {kind, cell, valid}, or empty when not placing.
func ghost() -> Dictionary:
	return _ghost.duplicate()


## What is marked now, current task first: [{cell, priority, current}].
func marked_cells() -> Array:
	var marks := []
	if _highlighted == null:
		return marks
	if _highlighted.current:
		marks.append(_mark(_highlighted.current, true))
	for task in _highlighted.queued():
		marks.append(_mark(task, false))
	return marks


## The supply points as drawn: {cell: label}. Empty until they are set.
func supply_labels() -> Dictionary:
	var labels := {}
	if supply_points:
		for need in SupplyPoints.NEEDS:
			labels[supply_points.cell_for(need)] = SUPPLY_LABELS[need]
	return labels


func pixel_size() -> Vector2:
	return Vector2(grid.size) * CELL_SIZE if grid else Vector2.ZERO


## Pixel position of a (possibly fractional) cell's centre, in map coordinates.
func cell_to_pixel(cell_position: Vector2) -> Vector2:
	return (cell_position + Vector2(0.5, 0.5)) * CELL_SIZE


## 1.0 for a built facility; a blueprint is the same image, see-through (R4).
static func facility_alpha(built: bool) -> float:
	return 1.0 if built else Palette.BLUEPRINT_ALPHA


func _draw() -> void:
	if grid == null:
		return
	_draw_space()
	for x in grid.size.x:
		for y in grid.size.y:
			var cell := Vector2i(x, y)
			var rect := _cell_rect(cell)
			match grid.kind_of(cell):
				StationGrid.Cell.FLOOR:
					draw_rect(rect, FLOOR_SEAM_COLOR)
					draw_rect(rect.grow(-FLOOR_SEAM_WIDTH), FLOOR_COLOR)
				StationGrid.Cell.WALL:
					draw_rect(rect, WALL_EDGE_COLOR)
					draw_rect(rect.grow(-WALL_EDGE_WIDTH), WALL_COLOR)
	_draw_grid_lines()
	_draw_supply_points()


## Space well past the map's edges, and stars where there is no station (R2).
## The same seed gives the same sky every time.
func _draw_space() -> void:
	var sky := Rect2(Vector2.ZERO, pixel_size()).grow(SPACE_MARGIN)
	draw_rect(sky, SPACE_COLOR)
	var rng := RandomNumberGenerator.new()
	rng.seed = STAR_SEED
	for i in int(sky.get_area() * STAR_DENSITY):
		var point := sky.position + Vector2(rng.randf() * sky.size.x, rng.randf() * sky.size.y)
		var bright := rng.randf() < 0.25
		if _is_drawn(Vector2i((point / CELL_SIZE).floor())):
			continue
		var size := 2.0 if bright else 1.5
		draw_rect(Rect2(point, Vector2(size, size)), Palette.STAR if bright else Palette.STAR_DIM)


## One image per supply point, under the task markers (R3).
func _draw_supply_points() -> void:
	if supply_points == null:
		return
	for need in SupplyPoints.NEEDS:
		draw_texture_rect(Art.supply(need), _cell_rect(supply_points.cell_for(need)), false)


## Each cell edge is drawn once. Width -1 draws a thin line that stays one
## screen pixel wide however the window is scaled, so lines look even (A7).
func _draw_grid_lines() -> void:
	for x in grid.size.x + 1:
		for y in grid.size.y + 1:
			var corner := Vector2(x, y) * CELL_SIZE
			# Left edge of cell (x, y): between (x - 1, y) and (x, y).
			if _is_drawn(Vector2i(x - 1, y)) or _is_drawn(Vector2i(x, y)):
				draw_line(corner, corner + Vector2(0, CELL_SIZE), LINE_COLOR, -1.0)
			# Top edge of cell (x, y): between (x, y - 1) and (x, y).
			if _is_drawn(Vector2i(x, y - 1)) or _is_drawn(Vector2i(x, y)):
				draw_line(corner, corner + Vector2(CELL_SIZE, 0), LINE_COLOR, -1.0)


func _is_drawn(cell: Vector2i) -> bool:
	return grid.kind_of(cell) != StationGrid.Cell.SPACE


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * CELL_SIZE, Vector2(CELL_SIZE, CELL_SIZE))


func _mark(task: Assignment, is_current: bool) -> Dictionary:
	return {"cell": task.cell, "priority": task.priority, "current": is_current}


## Solid frame for the task being done, dashed for queued ones, priority in the corner.
func _draw_markers() -> void:
	var font := ThemeDB.fallback_font
	_draw_facilities()
	_draw_ghost()
	for mark in marked_cells():
		var rect := _cell_rect(mark.cell).grow(-2.0)
		if mark.current:
			_markers.draw_rect(rect, MARK_COLOR, false, 2.0)
		else:
			var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
			for i in 4:
				_markers.draw_dashed_line(corners[i], corners[(i + 1) % 4], MARK_COLOR, 2.0, 4.0)
		_markers.draw_string(font, rect.position + Vector2(3, MARK_FONT_SIZE), str(mark.priority),
			HORIZONTAL_ALIGNMENT_LEFT, -1, MARK_FONT_SIZE, MARK_COLOR)


func _draw_ghost() -> void:
	if _ghost.is_empty():
		return
	var rect := Rect2(Vector2(_ghost.cell) * CELL_SIZE, Vector2(FacilityCatalog.size_of(_ghost.kind)) * CELL_SIZE)
	_draw_dashed_rect(rect.grow(-1.0), GHOST_OK_COLOR if _ghost.valid else GHOST_BAD_COLOR)


func _draw_dashed_rect(rect: Rect2, color: Color) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		_markers.draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, 4.0)


## Each facility is drawn as its image and nothing else, no name (R3). A
## blueprint is the same image, see-through, in a dashed frame (R4).
func _draw_facilities() -> void:
	for facility in _facilities():
		var rect := Rect2(Vector2(facility.origin) * CELL_SIZE, Vector2(FacilityCatalog.size_of(facility.kind)) * CELL_SIZE)
		_markers.draw_texture_rect(Art.facility(facility.kind), rect, false, Palette.tint(facility_alpha(facility.built)))
		if not facility.built:
			_draw_dashed_rect(rect.grow(-1.0), BLUEPRINT_EDGE_COLOR)
