class_name StationGrid
extends RefCounted

## The station as a grid of cells, with pathfinding. Pure logic (SYSTEM.md S1);
## the scene decides how big a cell is on screen.
##
## A new grid is all space. Rooms (rectangles, ellipses) and corridors are laid
## on top as floor, and every space cell touching a floor cell, sideways or
## diagonally, becomes wall. More rooms can be added later (feature 001, R3).
##
## A floor cell can also be blocked by a built facility (feature 004, R7): it
## stays floor, so demolishing can unblock it, but nobody can walk through it.
## Feature 021, R3: a meteor can crack a floor cell. Cracked floor is not
## walkable either, until it is mended; the two are kept apart, so
## demolishing a facility never mends a crack.
## Keep rooms at least one cell inside the grid: there is no wall beyond the
## edge, so floor on the edge would touch space directly.

enum Cell { SPACE, WALL, FLOOR }

## Hall size in cells, outer wall included (Q4, A7). Feature 015, R1: 36 x 20,
## so the map, drawn at 46 px a cell, has its floor cover about 49% of a
## 1920 x 1080 screen (015 Q1).
const DEFAULT_HALL_SIZE := Vector2i(36, 20)

const _SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

const _NEIGHBOURS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

var size: Vector2i

var _cells: PackedByteArray
var _blocked := {}  # floor cell -> true while a facility stands on it
var _cracked := {}  # floor cell -> true while it is cracked (feature 021)
var _astar := AStarGrid2D.new()


func _init(grid_size: Vector2i) -> void:
	size = grid_size
	_cells.resize(size.x * size.y)
	_cells.fill(Cell.SPACE)
	_astar.region = Rect2i(Vector2i.ZERO, size)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_astar.update()
	_astar.fill_solid_region(_astar.region, true)


## One elliptical hall filling the grid inside a one-cell margin for its wall.
static func make_hall(grid_size: Vector2i = DEFAULT_HALL_SIZE) -> StationGrid:
	var grid := StationGrid.new(grid_size)
	grid.add_room_ellipse(Rect2i(Vector2i.ONE, grid_size - Vector2i(2, 2)))
	return grid


## Every cell in `rect` becomes floor. Also use it for corridors.
func add_room_rect(rect: Rect2i) -> void:
	var cells: Array[Vector2i] = []
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			cells.append(Vector2i(x, y))
	_add_floor(cells)


## Every cell whose centre lies inside the ellipse inscribed in `rect` becomes floor.
func add_room_ellipse(rect: Rect2i) -> void:
	var centre := Vector2(rect.position) + Vector2(rect.size) / 2.0
	var radius := Vector2(rect.size) / 2.0
	var cells: Array[Vector2i] = []
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var d := (Vector2(x, y) + Vector2(0.5, 0.5) - centre) / radius
			if d.length_squared() <= 1.0:
				cells.append(Vector2i(x, y))
	_add_floor(cells)


func set_wall(cell: Vector2i) -> void:
	_set_kind(cell, Cell.WALL)


func kind_of(cell: Vector2i) -> Cell:
	if not _in_bounds(cell):
		return Cell.SPACE
	return _cells[_index(cell)] as Cell


func is_wall(cell: Vector2i) -> bool:
	return kind_of(cell) == Cell.WALL


func is_floor(cell: Vector2i) -> bool:
	return kind_of(cell) == Cell.FLOOR


## Blocks or unblocks a floor cell. Does nothing to wall, space or outside cells.
func set_blocked(cell: Vector2i, blocked: bool) -> void:
	if not is_floor(cell):
		return
	if blocked:
		_blocked[cell] = true
	else:
		_blocked.erase(cell)
	_update_solid(cell)


func is_blocked(cell: Vector2i) -> bool:
	return _blocked.has(cell)


## Feature 021, R1, R7: cracks or mends a floor cell. Does nothing to wall,
## space or outside cells.
func set_cracked(cell: Vector2i, cracked: bool) -> void:
	if not is_floor(cell):
		return
	if cracked:
		_cracked[cell] = true
	else:
		_cracked.erase(cell)
	_update_solid(cell)


func is_cracked(cell: Vector2i) -> bool:
	return _cracked.has(cell)


## Every cracked cell, row by row: only the cracks, not the whole floor, as
## the map asks for them each frame (feature 021, R9).
func cracked_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(_cracked.keys())
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return cells


## Floor that nothing blocks and that is not cracked.
func is_walkable(cell: Vector2i) -> bool:
	return is_floor(cell) and not is_blocked(cell) and not is_cracked(cell)


## The walkable cell closest to `from` by sideways steps over floor (blocked
## or cracked floor may be crossed on the way). `from` itself if it is walkable, and
## `from` as well if no walkable floor touches it.
func nearest_walkable(from: Vector2i) -> Vector2i:
	if is_walkable(from):
		return from
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	var i := 0
	while i < todo.size():
		var cell := todo[i]
		i += 1
		for d in _SIDES:
			var next := cell + d
			if seen.has(next) or not is_floor(next):
				continue
			if is_walkable(next):
				return next
			seen[next] = true
			todo.append(next)
	return from


## Floor cells nothing blocks and that are not cracked.
func walkable_cells() -> Array[Vector2i]:
	return floor_cells().filter(is_walkable)


## True if also blocking `cells` would leave some walkable floor cut off from
## the rest of the floor it can reach now. Cells already blocked are ignored.
## Floor that was never joined (two rooms with no corridor) is not a split.
## Cracked floor counts as floor here (feature 021): a crack is mended in the
## end, and one walled in by facilities could never be reached to mend it.
func would_split(cells: Array[Vector2i]) -> bool:
	var removed := {}
	for cell in cells:
		if _is_open(cell):
			removed[cell] = true
	if removed.is_empty():
		return false
	# All of `cells` sit in one area when they touch; check each area they hit.
	var checked := {}
	for cell in removed:
		if checked.has(cell):
			continue
		var area := _reachable_from(cell, {})
		for c in area:
			checked[c] = true
		var left: Array = area.keys().filter(func(c): return not removed.has(c))
		if left.is_empty():
			continue
		if _reachable_from(left[0], removed).size() != left.size():
			return true
	return false


func floor_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in size.x:
		for y in size.y:
			if is_floor(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells


## Cells from `from` to `to`, both included, moving one cell up, down, left or
## right per step. Empty when either end is not floor or `to` is unreachable.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not is_floor(from) or not is_floor(to):
		return []
	return _astar.get_id_path(from, to)


## Steps to walk from `from` to `to`, or INF if there is no way.
func steps_between(from: Vector2i, to: Vector2i) -> float:
	if from == to:
		return 0.0
	var path := find_path(from, to)
	return INF if path.is_empty() else float(path.size() - 1)


## Floor nothing is built on, cracked or not (would_split's floor).
func _is_open(cell: Vector2i) -> bool:
	return is_floor(cell) and not is_blocked(cell)


## Open cells reachable from `start` moving sideways, skipping `skip`.
func _reachable_from(start: Vector2i, skip: Dictionary) -> Dictionary:
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		for d in _SIDES:
			var next := cell + d
			if not seen.has(next) and not skip.has(next) and _is_open(next):
				seen[next] = true
				todo.append(next)
	return seen


func _add_floor(cells: Array[Vector2i]) -> void:
	for cell in cells:
		if _in_bounds(cell):
			_set_kind(cell, Cell.FLOOR)
	for cell in cells:
		for d in _NEIGHBOURS:
			var next := cell + d
			if _in_bounds(next) and kind_of(next) == Cell.SPACE:
				_set_kind(next, Cell.WALL)


func _set_kind(cell: Vector2i, kind: Cell) -> void:
	_cells[_index(cell)] = kind
	if kind != Cell.FLOOR:
		_blocked.erase(cell)
		_cracked.erase(cell)
	_update_solid(cell)


## A* may step on a cell only while it is walkable.
func _update_solid(cell: Vector2i) -> void:
	_astar.set_point_solid(cell, not is_walkable(cell))


func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x
