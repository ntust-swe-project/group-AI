extends Node2D

## Draws the station: space around it, floor and wall cells, the facilities
## and supply points as images (feature 012, R2-R4), and the task marks.

## Pixels per grid cell in the map's own coordinates (Q4).
const CELL_SIZE := 32.0
## Feature 015, R2: the whole map is drawn scaled, so a cell is 46 px on
## screen; the colonists and the marks, children of the map, scale with it.
const MAP_SCALE := 46.0 / CELL_SIZE

const FLOOR_COLOR := Palette.FLOOR
const FLOOR_SEAM_COLOR := Palette.FLOOR_SEAM
const FLOOR_SEAM_WIDTH := 2.0  # each floor tile has a darker seam inside its edge
const WALL_COLOR := Palette.WALL
const WALL_EDGE_COLOR := Palette.WALL_EDGE
const WALL_EDGE_WIDTH := 3.0  # lighter rim along the wall's inner edge, next to the floor
const WALL_SMOOTH_WIDTH := 1.5  # same-colour line that smooths the wall's outer edge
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
## Light outline of a priority number, so it reads over a supply point too.
const MARK_HALO_COLOR := Palette.FLOOR
const MARK_HALO_SIZE := 6
## What each supply point stands for, for text such as the info panel (feature
## 003, A10). The map draws Art.supply() instead.
const SUPPLY_LABELS := {&"hunger": "食", &"thirst": "水"}  # the toilet and rest area are gone (006 R1)
const BLUEPRINT_EDGE_COLOR := Palette.FACILITY_EDGE
const GHOST_OK_COLOR := Palette.MAP_OK
const GHOST_BAD_COLOR := Palette.MAP_WARNING
## How a facility's image is tinted, by state; fill_color_of() reports it.
## A blueprint is the image made see-through (facility_alpha()).
const FACILITY_COLOR := Palette.IMAGE_AS_IS
## A blueprint's progress bar (feature 013, R9, I4): along the bottom,
## inside the frame; dark where unbuilt, green where built.
const PROGRESS_HEIGHT := 4.0
const PROGRESS_INSET := 3.0
const PROGRESS_BACK_COLOR := Palette.FACILITY_EDGE
const PROGRESS_FILL_COLOR := Palette.MAP_OK
## The toolbar's box (feature 013, R2, R4): blue, red when a repair cannot be paid for.
const TOOL_BOX_COLOR := Palette.MARK
const TOOL_BOX_WARNING_COLOR := Palette.MAP_WARNING
## A broken facility (feature 009, R8): its image tinted red, in a red frame.
const BROKEN_COLOR := Palette.BROKEN_TINT
const BROKEN_EDGE_COLOR := Palette.MAP_WARNING
const BROKEN_EDGE_WIDTH := 2.0
## Meteor marks (feature 007, R6): a 4x4-cell square from each landing
## cell, red where the wave hit the station, blue where a shield took it,
## shown for IMPACT_SECONDS of real time.
const IMPACT_CELLS := 4
const IMPACT_SECONDS := 2.0
const IMPACT_HIT_EDGE_COLOR := Palette.MAP_WARNING
const IMPACT_BLOCKED_EDGE_COLOR := Palette.MARK
const IMPACT_FILL_ALPHA := 0.3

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
var _tool_box := {}  # {rect: Rect2i in cells, warning} while dragging a tool (feature 013), else empty
var _drawn := []  # drawn_facilities() as of the last redraw
var _drawn_broken := []  # ids of the broken facilities as of the last redraw (009 R8)
var _drawn_fills := {}  # facility id -> the fill it was last drawn with
var _drawn_progress := []  # [{id, progress}] of the bars drawn last (feature 013, R9)
var _markers := Node2D.new()  # drawn above the floor, below the colonists
var _impacts := []  # {rect: Rect2i in cells, blocked, left: real seconds}


func _ready() -> void:
	scale = Vector2.ONE * MAP_SCALE
	# The images are drawn smaller than they are (64 px a cell, shown at 46); mipmaps keep them smooth.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_markers.draw.connect(_draw_markers)
	add_child(_markers)
	move_child(_markers, 0)


func _process(delta: float) -> void:
	# Tasks finish and move on while selected. Blueprints and facilities are
	# redrawn only when one is placed, finished or removed (feature 004).
	# Meteor marks fade out in real time (feature 007).
	var had_impacts := not _impacts.is_empty()
	for impact in _impacts:
		impact.left -= delta
	_impacts = _impacts.filter(func(impact: Dictionary) -> bool: return impact.left > 0.0)
	var drawn := drawn_facilities()
	var broken := _broken_ids()
	if _highlighted or drawn != _drawn or broken != _drawn_broken or had_impacts \
			or _blueprint_progress() != _drawn_progress:
		_drawn = drawn
		_drawn_broken = broken
		_markers.queue_redraw()


## Marks where one wave's meteors landed (feature 007, R6). The square from
## each landing cell is cut where it leaves the map.
func show_impact(cells: Array[Vector2i], blocked: bool) -> void:
	var bounds := Rect2i(Vector2i.ZERO, grid.size if grid else Vector2i.ZERO)
	for cell in cells:
		var rect := Rect2i(cell, Vector2i(IMPACT_CELLS, IMPACT_CELLS)).intersection(bounds)
		if rect.has_area():
			_impacts.append({"rect": rect, "blocked": blocked, "left": IMPACT_SECONDS})
	_markers.queue_redraw()


## The meteor marks shown now: [{rect (cells), blocked}].
func impacts() -> Array:
	return _impacts.map(func(impact: Dictionary) -> Dictionary:
		return {"rect": impact.rect, "blocked": impact.blocked})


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


## While dragging a tool: a dashed box over the cells it covers, red when
## `warning` (feature 013, R2, R4).
func set_tool_box(rect: Rect2i, warning: bool) -> void:
	_tool_box = {"rect": rect, "warning": warning}
	_markers.queue_redraw()


func clear_tool_box() -> void:
	_tool_box = {}
	_markers.queue_redraw()


## {rect, warning}, or empty when no box is shown.
func tool_box() -> Dictionary:
	return _tool_box.duplicate()


## What is drawn for each blueprint and facility, in placing order: [{id, built}].
func drawn_facilities() -> Array:
	var drawn := []
	for facility in _facilities():
		drawn.append({"id": facility.id, "built": facility.built})
	return drawn


## The progress bars drawn last, one per blueprint in placing order:
## [{id, progress}] (feature 013, R9).
func progress_bars() -> Array:
	return _drawn_progress.duplicate(true)


func _blueprint_progress() -> Array:
	var bars := []
	for facility in _facilities():
		if not facility.built:
			bars.append({"id": facility.id, "progress": construction.progress_of(facility.id)})
	return bars


## The fill a blueprint or facility was last drawn with; transparent if it
## has not been drawn, or not since it was removed.
func fill_color_of(facility_id: int) -> Color:
	return _drawn_fills.get(facility_id, Palette.CLEAR)


## [fill, edge, edge width] of a blueprint or facility; broken ones stand out (009 R8).
func _tint_of(facility: Facility) -> Color:
	if facility.built and facility.broken:
		return BROKEN_COLOR
	return Palette.tint(facility_alpha(facility.built))


func _broken_ids() -> Array:
	return _facilities().filter(func(f: Facility) -> bool: return f.broken).map(
		func(f: Facility) -> int: return f.id)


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


## The map's size on screen, scale included (feature 015, R3).
func screen_size() -> Vector2:
	return pixel_size() * scale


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
	# Outsides first, then holes filled back with space (plain, without stars).
	var outline := _outline_pixels()
	for hole in [false, true]:
		for loop in outline:
			if StationOutline.is_hole(loop) != hole:
				continue
			var color := SPACE_COLOR if hole else WALL_COLOR
			draw_colored_polygon(loop, color)
			# A filled polygon has no antialiasing; a thin antialiased line in
			# the same colour softens its rounded edge without showing as a border.
			var closed := loop.duplicate()
			closed.append(loop[0])
			draw_polyline(closed, color, WALL_SMOOTH_WIDTH, true)
	for x in grid.size.x:
		for y in grid.size.y:
			var cell := Vector2i(x, y)
			var rect := _cell_rect(cell)
			match grid.kind_of(cell):
				StationGrid.Cell.FLOOR:
					draw_rect(rect, FLOOR_SEAM_COLOR)
					draw_rect(rect.grow(-FLOOR_SEAM_WIDTH), FLOOR_COLOR)
				StationGrid.Cell.WALL:
					_draw_wall_rim(cell, rect)
	_draw_grid_lines()
	_draw_supply_points()


## The wall's outside in pixels (StationOutline): the station's edge against
## space with its corners rounded, filled with the wall colour under the floor
## so the wall reads as one band.
func _outline_pixels() -> Array[PackedVector2Array]:
	var loops: Array[PackedVector2Array] = []
	for loop in StationOutline.outline(grid):
		var pixels := PackedVector2Array()
		for point in loop:
			pixels.append(point * CELL_SIZE)
		loops.append(pixels)
	return loops


## The wall's inner rim: drawn only along sides that face floor, so the rims of
## neighbouring wall cells join into one outline round the floor. The outside
## of the wall has no rim. Where two such sides meet round an inside corner,
## the small square between them is filled too.
func _draw_wall_rim(cell: Vector2i, rect: Rect2) -> void:
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not _is_floor(cell + side):
			continue
		var pos := rect.position
		var size := rect.size
		if side.x != 0:
			size.x = WALL_EDGE_WIDTH
			if side.x > 0:
				pos.x = rect.end.x - WALL_EDGE_WIDTH
		if side.y != 0:
			size.y = WALL_EDGE_WIDTH
			if side.y > 0:
				pos.y = rect.end.y - WALL_EDGE_WIDTH
		draw_rect(Rect2(pos, size), WALL_EDGE_COLOR)
	for corner in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if _is_wall(cell + Vector2i(corner.x, 0)) and _is_wall(cell + Vector2i(0, corner.y)) \
				and _is_floor(cell + corner):
			var x := rect.position.x if corner.x < 0 else rect.end.x - WALL_EDGE_WIDTH
			var y := rect.position.y if corner.y < 0 else rect.end.y - WALL_EDGE_WIDTH
			draw_rect(Rect2(x, y, WALL_EDGE_WIDTH, WALL_EDGE_WIDTH), WALL_EDGE_COLOR)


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


## Each edge between two floor cells is drawn once; the wall has no grid lines,
## so it reads as one piece. Width -1 draws a thin line that stays one screen
## pixel wide however the window is scaled, so lines look even (A7).
func _draw_grid_lines() -> void:
	for x in grid.size.x + 1:
		for y in grid.size.y + 1:
			var corner := Vector2(x, y) * CELL_SIZE
			# Left edge of cell (x, y): between (x - 1, y) and (x, y).
			if _is_floor(Vector2i(x - 1, y)) and _is_floor(Vector2i(x, y)):
				draw_line(corner, corner + Vector2(0, CELL_SIZE), LINE_COLOR, -1.0)
			# Top edge of cell (x, y): between (x, y - 1) and (x, y).
			if _is_floor(Vector2i(x, y - 1)) and _is_floor(Vector2i(x, y)):
				draw_line(corner, corner + Vector2(CELL_SIZE, 0), LINE_COLOR, -1.0)


func _is_drawn(cell: Vector2i) -> bool:
	return grid.kind_of(cell) != StationGrid.Cell.SPACE


func _is_floor(cell: Vector2i) -> bool:
	return grid.kind_of(cell) == StationGrid.Cell.FLOOR


func _is_wall(cell: Vector2i) -> bool:
	return grid.kind_of(cell) == StationGrid.Cell.WALL


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * CELL_SIZE, Vector2(CELL_SIZE, CELL_SIZE))


func _mark(task: Assignment, is_current: bool) -> Dictionary:
	return {"cell": task.cell, "priority": task.priority, "current": is_current}


## Solid frame for the task being done, dashed for queued ones, priority in the corner.
func _draw_markers() -> void:
	var font := UiTheme.font()  # feature 019, R4
	_draw_facilities()
	_draw_impacts()
	_draw_ghost()
	_draw_tool_box()
	for mark in marked_cells():
		var rect := _cell_rect(mark.cell).grow(-2.0)
		if mark.current:
			_markers.draw_rect(rect, MARK_COLOR, false, 2.0)
		else:
			var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
			for i in 4:
				_markers.draw_dashed_line(corners[i], corners[(i + 1) % 4], MARK_COLOR, 2.0, 4.0)
		var corner := rect.position + Vector2(3, MARK_FONT_SIZE)
		_markers.draw_string_outline(font, corner, str(mark.priority),
			HORIZONTAL_ALIGNMENT_LEFT, -1, MARK_FONT_SIZE, MARK_HALO_SIZE, MARK_HALO_COLOR)
		_markers.draw_string(font, corner, str(mark.priority),
			HORIZONTAL_ALIGNMENT_LEFT, -1, MARK_FONT_SIZE, MARK_COLOR)


func _draw_impacts() -> void:
	for impact in _impacts:
		var rect := Rect2(Vector2(impact.rect.position) * CELL_SIZE, Vector2(impact.rect.size) * CELL_SIZE)
		var edge := IMPACT_BLOCKED_EDGE_COLOR if impact.blocked else IMPACT_HIT_EDGE_COLOR
		_markers.draw_rect(rect, Palette.faded(edge, IMPACT_FILL_ALPHA))
		_markers.draw_rect(rect, edge, false, 2.0)


func _draw_ghost() -> void:
	if _ghost.is_empty():
		return
	var rect := Rect2(Vector2(_ghost.cell) * CELL_SIZE, Vector2(FacilityCatalog.size_of(_ghost.kind)) * CELL_SIZE)
	_draw_dashed_rect(rect.grow(-1.0), GHOST_OK_COLOR if _ghost.valid else GHOST_BAD_COLOR)


func _draw_tool_box() -> void:
	if _tool_box.is_empty():
		return
	var rect := Rect2(Vector2(_tool_box.rect.position) * CELL_SIZE, Vector2(_tool_box.rect.size) * CELL_SIZE)
	_draw_dashed_rect(rect.grow(-1.0), TOOL_BOX_WARNING_COLOR if _tool_box.warning else TOOL_BOX_COLOR)


func _draw_dashed_rect(rect: Rect2, color: Color) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		_markers.draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, 4.0)


## Each facility is drawn as its image and nothing else, no name (R3). A
## blueprint is the same image, see-through, in a dashed frame (R4); a broken
## one is tinted red in a red frame (feature 009, R8).
func _draw_facilities() -> void:
	_drawn_fills.clear()
	_drawn_progress = []
	for facility in _facilities():
		var rect := Rect2(Vector2(facility.origin) * CELL_SIZE, Vector2(FacilityCatalog.size_of(facility.kind)) * CELL_SIZE)
		var tint := _tint_of(facility)
		_drawn_fills[facility.id] = tint
		_markers.draw_texture_rect(Art.facility(facility.kind), rect, false, tint)
		if not facility.built:
			_draw_dashed_rect(rect.grow(-1.0), BLUEPRINT_EDGE_COLOR)
			_draw_progress(facility, rect)
		elif facility.broken:
			_markers.draw_rect(rect.grow(-1.0), BROKEN_EDGE_COLOR, false, BROKEN_EDGE_WIDTH)


## Feature 013, R9: the blueprint's build progress as a bar along its bottom.
func _draw_progress(blueprint: Facility, rect: Rect2) -> void:
	var progress := clampf(construction.progress_of(blueprint.id), 0.0, 1.0)
	_drawn_progress.append({"id": blueprint.id, "progress": progress})
	var back := Rect2(rect.position.x + PROGRESS_INSET, rect.end.y - PROGRESS_INSET - PROGRESS_HEIGHT,
			rect.size.x - 2.0 * PROGRESS_INSET, PROGRESS_HEIGHT)
	_markers.draw_rect(back, PROGRESS_BACK_COLOR)
	if progress > 0.0:
		_markers.draw_rect(Rect2(back.position, Vector2(back.size.x * progress, back.size.y)), PROGRESS_FILL_COLOR)
