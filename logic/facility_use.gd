class_name FacilityUse
extends RefCounted

## Colonists using the hygiene stall and the sleep pod (feature 006): which one
## a colonist goes to, who is using one and who waits by it. One user at a
## time (R4). Pure logic (SYSTEM.md S1).
##
## Nothing is stored about who uses or waits: it is read from the colonists'
## tasks each time, so no record can outlive the task it describes (A6), as
## with feature 004's builders.

## The needs a facility refills, instead of feature 003's toilet and rest area (R1, R2).
const NEEDS: Array[StringName] = [&"relief", &"stamina"]
## Game seconds to use a hygiene stall (R5, Q4).
const HYGIENE_SECONDS := 5.0
## Days for Stamina to climb from empty to full in a sleep pod (R6).
const SLEEP_DAYS := 1.0 / 3.0
const NO_ONE := -1

var _construction: Construction
var _grid: StationGrid
var _board: AssignmentBoard


func _init(construction: Construction, grid: StationGrid, board: AssignmentBoard) -> void:
	_construction = construction
	_grid = grid
	_board = board


## How long a colonist works at the facility for `need`. Sleep is not timed by
## the Wanderer (ColonistCare ends it when Stamina is full), so its value is unused.
static func work_seconds(need: StringName) -> float:
	return HYGIENE_SECONDS if need == &"relief" else Assignment.DEFAULT_WORK_SECONDS


## Stamina gained per game second asleep (R6).
static func sleep_per_second() -> float:
	return Physiology.per_second(SLEEP_DAYS)


## R3: the finished facility serving `need` that a colonist at `from` goes to:
## the nearest by path that no one occupies, or the nearest if all are
## occupied. Occupied (fixed 2026-12-17) means someone uses it or someone else
## is headed for it: walking there, waiting by it or off doing other work
## first, so tired colonists asking at once spread over the free ones.
## Returns {"facility_id", "cell"} with the cell to stand on, or {} when there
## is none or none can be reached (R2). A broken one is not used until it is
## repaired (feature 021, R2).
func target_for(need: StringName, from: Vector2i) -> Dictionary:
	var nearest := {}
	var nearest_free := {}
	for facility in _construction.facilities():
		if FacilityCatalog.serves(facility.kind) != need or facility.broken:
			continue
		var spot := _nearest_spot(facility, from)
		if spot.is_empty():
			continue
		if nearest.is_empty() or spot.steps < nearest.steps:
			nearest = spot
		if _is_free(facility.id) and (nearest_free.is_empty() or spot.steps < nearest_free.steps):
			nearest_free = spot
	var chosen := nearest_free if not nearest_free.is_empty() else nearest
	if chosen.is_empty():
		return {}
	return {"facility_id": chosen.facility_id, "cell": chosen.cell}


## R3: no one uses it and no one else is headed for it.
func _is_free(facility_id: int) -> bool:
	return user_of(facility_id) == NO_ONE and line_length(facility_id) == 0


## The colonist using the facility now, or NO_ONE (R4).
func user_of(facility_id: int) -> int:
	var walkers := _board.walkers()
	for colonist_id in walkers:
		var task: Assignment = walkers[colonist_id].tasks.current
		if task and task.use_facility_id == facility_id and not task.on_hold:
			return colonist_id
	return NO_ONE


## Colonists standing by the facility waiting for their turn, first in line
## first (R4, I3).
func waiting_at(facility_id: int) -> Array[int]:
	var walkers := _board.walkers()
	var ids: Array[int] = []
	for colonist_id in walkers:
		var walker: Wanderer = walkers[colonist_id]
		var task := walker.tasks.current
		if task and task.use_facility_id == facility_id and task.on_hold and walker.is_at_task():
			ids.append(colonist_id)
	ids.sort_custom(func(a: int, b: int) -> bool:
		return walkers[a].tasks.current.id < walkers[b].tasks.current.id)
	return ids


## How many colonists are headed for the facility and not yet using it: on
## the way, standing by it, or off doing other work first (R4). What the
## facility panel shows as the line (R9); counts each colonist once.
func line_length(facility_id: int) -> int:
	var count := 0
	for walker in _board.walkers().values():
		var tasks: Array[Assignment] = walker.tasks.queued()
		if walker.tasks.current:
			tasks.append(walker.tasks.current)
		for task in tasks:
			var using: bool = task == walker.tasks.current and not task.on_hold
			if task.use_facility_id == facility_id and not using:
				count += 1
				break
	return count


## Every free facility lets the first colonist in line start (R4, I3).
func admit() -> void:
	var walkers := _board.walkers()
	for facility in _construction.facilities():
		if user_of(facility.id) != NO_ONE:
			continue
		var line := waiting_at(facility.id)
		if not line.is_empty():
			walkers[line[0]].tasks.current.on_hold = false


## Someone waiting by a busy facility does the other work in their queue
## first, then comes back; their place in line still goes by when they asked
## (R4, I3). Only for work that is not another stall or pod, so no one walks
## back and forth between two lines.
func step_aside() -> void:
	for walker in _board.walkers().values():
		var task: Assignment = walker.tasks.current
		if task == null or task.use_facility_id == Assignment.NO_FACILITY:
			continue
		if not task.on_hold or not walker.is_at_task():
			continue
		# The first queued task that is not another stall or pod, not simply the
		# first queued task: that may be another line.
		for next: Assignment in walker.tasks.queued():
			if next.use_facility_id == Assignment.NO_FACILITY:
				walker.yield_to(next)
				break


## A use that was pushed aside goes back in the queue (002); it has to wait its
## turn again when it comes back (R7).
func hold_pushed_aside() -> void:
	for walker in _board.walkers().values():
		for task in walker.tasks.queued():
			if task.use_facility_id != Assignment.NO_FACILITY:
				task.on_hold = true


## The walkable cell next to `facility`, not on any facility or blueprint,
## nearest to `from`; {} if none can be reached. Sides only, as for builders
## (004 I3).
func _nearest_spot(facility: Facility, from: Vector2i) -> Dictionary:
	var best := {}
	for cell in facility.cells():
		for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var spot: Vector2i = cell + side
			if not _grid.is_walkable(spot) or _construction.at(spot) != null:
				continue
			var steps := _steps(from, spot)
			if steps < INF and (best.is_empty() or steps < best.steps):
				best = {"facility_id": facility.id, "cell": spot, "steps": steps}
	return best


func _steps(from: Vector2i, to: Vector2i) -> float:
	if from == to:
		return 0.0
	var path := _grid.find_path(from, to)
	return INF if path.is_empty() else float(path.size() - 1)
