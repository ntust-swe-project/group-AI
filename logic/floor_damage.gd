class_name FloorDamage
extends RefCounted

## What a meteor does to the station where it lands, and mending it (feature
## 021). Pure logic (SYSTEM.md S1, R10).
##
## When a big meteor (feature 020) reaches its 4x4 square, strike() cracks the
## floor there and breaks the facilities the square touches. A cracked cell is
## not walkable and takes no blueprint (R3); a blueprint over one is stalled
## (R4). Integrity was already taken when the wave came (007 R4): striking
## takes nothing more.
##
## A cracked cell is mended like feature 011's repairs: the player orders it
## for MEND_COST materials (R5), one colonist goes and works MEND_SECONDS
## beside it (R6, R7). As with builders, who mends what is read straight from
## the colonists' current tasks, so no record can outlive its job.
##
## Each strike is kept as a record of what it damaged; once all of it is
## mended (its facilities repaired or gone), integrity comes back by what one
## meteor took (R8).

const MEND_COST := 1  # R5, Q3: materials per cell
const MEND_SECONDS := 15.0  # R7, Q4: game seconds of one mender's work
const MEND_PRIORITY := 3  # R6, Q6: every order starts here
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var _grid: StationGrid
var _construction: Construction
var _production: Production
var _station: Station
var _stockpile: Stockpile
var _board: AssignmentBoard
## One per strike not yet given back, in order: {left: Dictionary of the cells
## it cracked that are not mended yet (already cracked ones too),
## facility_ids: Array[int] of the facilities it touched}.
var _strikes: Array[Dictionary] = []
## Ordered cells: cell -> {priority, done (game seconds of work), order (sequence)}.
var _orders := {}
var _next_order := 1


func _init(grid: StationGrid, construction: Construction, production: Production, station: Station,
		stockpile: Stockpile, board: AssignmentBoard) -> void:
	_grid = grid
	_construction = construction
	_production = production
	_station = station
	_stockpile = stockpile
	_board = board


## R1: whether a wave's meteors strike the floor at all: not when a shield took
## the wave (007 R5), nor with the debug "invincible" switch on (I2).
static func strikes_on(wave_blocked: bool, invincible: bool) -> bool:
	return not wave_blocked and not invincible


## R1, R2: a meteor reaches `square` (cells; the part off the grid is
## ignored). Every floor cell in it that no built facility covers and that is
## not kept for a supply point (I4) cracks; blueprints do not protect their
## cells. Every built facility with a cell in it breaks (shields excepted;
## already broken ones are left as they are). Then the builders of stalled
## blueprints put them down and everyone re-plans their route. A strike that
## damaged nothing gives its integrity back at once (R8).
## Returns what it damaged: {cells, facility_ids}.
func strike(square: Rect2i) -> Dictionary:
	var cells: Array[Vector2i] = []
	var facility_ids: Array[int] = []
	var area := square.intersection(Rect2i(Vector2i.ZERO, _grid.size))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var cell := Vector2i(x, y)
			var facility := _construction.at(cell)
			if facility and facility.built:
				if facility.kind != FacilityCatalog.Kind.SHIELD and not facility_ids.has(facility.id):
					facility_ids.append(facility.id)
				continue
			if not _grid.is_floor(cell) or _construction.is_reserved(cell):
				continue
			_grid.set_cracked(cell, true)
			cells.append(cell)
	for facility_id in facility_ids:
		_production.break_by_meteor(facility_id)
	var left := {}
	for cell in cells:
		left[cell] = true
	_strikes.append({"left": left, "facility_ids": facility_ids})
	_construction.release_stalled_builders()
	_construction.refresh_routes()
	_give_back_mended()
	return {"cells": cells, "facility_ids": facility_ids}


## Every cracked cell now.
func cracked_cells() -> Array[Vector2i]:
	return _grid.floor_cells().filter(_grid.is_cracked)


## R5: the cells of `cells` that are cracked and not ordered yet.
func orderable(cells: Array[Vector2i]) -> Array[Vector2i]:
	return cells.filter(func(c: Vector2i) -> bool: return _grid.is_cracked(c) and not _orders.has(c))


## R5: the cells of `cells` that have a mending order.
func ordered(cells: Array[Vector2i]) -> Array[Vector2i]:
	return cells.filter(func(c: Vector2i) -> bool: return _orders.has(c))


func is_ordered(cell: Vector2i) -> bool:
	return _orders.has(cell)


## R5: materials ordering `cells` would take.
func order_cost(cells: Array[Vector2i]) -> int:
	return orderable(cells).size() * MEND_COST


## R5: orders every cracked, unordered cell of `cells`, MEND_COST each, at
## MEND_PRIORITY. All or nothing: if the stock cannot cover them all, nothing
## changes. Returns how many were ordered.
func order(cells: Array[Vector2i]) -> int:
	var todo := orderable(cells)
	if todo.is_empty():
		return 0
	if not _stockpile.take(Stockpile.Kind.MATERIALS, order_cost(todo)):
		return 0
	for cell in todo:
		_orders[cell] = {"priority": MEND_PRIORITY, "done": 0.0, "order": _next_order}
		_next_order += 1
	return todo.size()


## R5, I1: calls off the orders on `cells`: MEND_COST back for each, the
## mender puts the job down in this same call, the work done is lost. Returns
## how many were called off.
func cancel(cells: Array[Vector2i]) -> int:
	var todo := ordered(cells)
	for cell in todo:
		_release_mender(cell)
		_orders.erase(cell)
	if not todo.is_empty():
		_stockpile.add(Stockpile.Kind.MATERIALS, todo.size() * MEND_COST)
	return todo.size()


## R5: the priority tool on ordered cells; the mender stays, and puts the job
## down if something more urgent is waiting (as 011 R2). Returns how many
## changed; 0 for a priority outside 1-5.
func set_priority(cells: Array[Vector2i], priority: int) -> int:
	if priority < Assignment.MIN_PRIORITY or priority > Assignment.MAX_PRIORITY:
		return 0
	var todo := ordered(cells)
	for cell in todo:
		_orders[cell].priority = priority
		var colonist_id := mender_of(cell)
		if colonist_id != -1:
			var walker: Wanderer = _board.walkers()[colonist_id]
			walker.tasks.current.priority = priority
			if walker.tasks.next_priority() > priority:
				walker.cancel(walker.tasks.current.id)
	return todo.size()


## The priority of the order on `cell`, or 0 without one.
func priority_of(cell: Vector2i) -> int:
	return _orders[cell].priority if _orders.has(cell) else 0


## 0..1 of the way through mending `cell`; 0 without an order.
func progress_of(cell: Vector2i) -> float:
	return _orders[cell].done / MEND_SECONDS if _orders.has(cell) else 0.0


## The colonist whose current task is mending `cell`, or -1.
func mender_of(cell: Vector2i) -> int:
	var walkers := _board.walkers()
	for colonist_id in walkers:
		var task: Assignment = walkers[colonist_id].tasks.current
		if task and task.mending and task.mend_cell == cell:
			return colonist_id
	return -1


## R6: gives each ordered cell without a mender one, most urgent first (the
## older order on a tie): the colonist with the shortest walk to a cell beside
## it, among those doing something less urgent, whatever their Stress (as 011
## R2). First lets go of any mending job whose order is gone. Call every frame.
func assign_menders() -> void:
	_release_stale()
	var queue: Array = _orders.keys()
	queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var x: Dictionary = _orders[a]
		var y: Dictionary = _orders[b]
		return x.priority > y.priority or (x.priority == y.priority and x.order < y.order))
	var steps_from := {}  # colonist id -> {cell: steps}, worked out once per call
	for cell: Vector2i in queue:
		if mender_of(cell) != -1:
			continue
		var best := _nearest_free_colonist(cell, _orders[cell].priority, steps_from)
		if not best.is_empty():
			_board.create_mend(best.id, best.cell, _orders[cell].priority, cell)


## R7: adds `seconds` of game time of work from each mender standing at their
## work cell; at MEND_SECONDS the cell is floor again, the mender is done and
## everyone re-plans their route. Time when nobody is there does not count;
## progress is kept when they leave. Then any strike that is all mended gives
## its integrity back (R8). Call every frame after moving the colonists.
func advance(seconds: float) -> void:
	if seconds > 0.0:
		var walkers := _board.walkers()
		var mended := false
		for cell: Vector2i in _orders.keys():
			var colonist_id := mender_of(cell)
			if colonist_id == -1 or not walkers[colonist_id].is_working():
				continue
			_orders[cell].done += seconds
			if _orders[cell].done >= MEND_SECONDS:
				_mend(cell)
				walkers[colonist_id].complete_current()
				mended = true
		if mended:
			_construction.refresh_routes()
	_give_back_mended()


func _mend(cell: Vector2i) -> void:
	_orders.erase(cell)
	_grid.set_cracked(cell, false)
	for record in _strikes:
		record.left.erase(cell)


## R8: every strike whose cracked cells are all mended and whose facilities are
## all repaired or gone gives back what one meteor took (007 R4).
func _give_back_mended() -> void:
	var still: Array[Dictionary] = []
	for record in _strikes:
		if record.left.is_empty() and record.facility_ids.all(_is_fixed):
			_station.restore(Crisis.DAMAGE_PER_METEOR)
		else:
			still.append(record)
	_strikes = still


func _is_fixed(facility_id: int) -> bool:
	var facility := _construction.find(facility_id)
	return facility == null or not facility.broken


## Drops mending jobs whose cell has no order any more (R5, A6).
func _release_stale() -> void:
	var walkers := _board.walkers()
	for colonist_id in walkers:
		var walker: Wanderer = walkers[colonist_id]
		var task: Assignment = walker.tasks.current
		if task and task.mending and not _orders.has(task.mend_cell):
			walker.cancel(task.id)


func _release_mender(cell: Vector2i) -> void:
	var colonist_id := mender_of(cell)
	if colonist_id != -1:
		var walker: Wanderer = _board.walkers()[colonist_id]
		walker.cancel(walker.tasks.current.id)


## {id, cell} of the colonist with the shortest walk to a walkable cell beside
## `target` (R7: any walkable floor, a blueprint's too, or a crack under a
## blueprint by a wall could never be mended), among those doing something
## less urgent than `priority` (whoever joined first on a tie); empty if
## nobody can get there. `steps_from` caches each colonist's walking
## distances for this frame, so many orders cost one search per colonist.
func _nearest_free_colonist(target: Vector2i, priority: int, steps_from: Dictionary) -> Dictionary:
	var spots: Array[Vector2i] = []
	for side in SIDES:
		if _grid.is_walkable(target + side):
			spots.append(target + side)
	if spots.is_empty():
		return {}
	var walkers := _board.walkers()
	var best := {}
	var best_steps := -1
	for colonist_id in walkers:
		var walker: Wanderer = walkers[colonist_id]
		if walker.tasks.current_priority() >= priority:
			continue
		if not steps_from.has(colonist_id):
			steps_from[colonist_id] = _distances_from(walker.cell)
		var steps: Dictionary = steps_from[colonist_id]
		for spot in spots:
			if steps.has(spot) and (best_steps == -1 or steps[spot] < best_steps):
				best_steps = steps[spot]
				best = {"id": colonist_id, "cell": spot}
	return best


## Steps to every walkable cell reachable from `from`, moving sideways (the
## same as find_path's length, as A* here never moves diagonally).
func _distances_from(from: Vector2i) -> Dictionary:
	var steps := {from: 0}
	var todo: Array[Vector2i] = [from]
	var i := 0
	while i < todo.size():
		var cell := todo[i]
		i += 1
		for side in SIDES:
			var next := cell + side
			if not steps.has(next) and _grid.is_walkable(next):
				steps[next] = steps[cell] + 1
				todo.append(next)
	return steps
