class_name Production
extends RefCounted

## Production facilities at work (feature 005, R5, R6). Pure logic.
##
## Deliberately a copy of Construction's build-job dispatch (the team chose
## duplication over refactoring feature 004; the ~40 duplicated lines are known
## technical debt). A production job is an Assignment with a facility id and
## `producing = true`, so like a build job it is never queued: pushed aside, it
## is dropped and handed out again. "Who produces what" is read straight from
## the colonists, so no job can outlive its facility (A7).

const DEFAULT_PRIORITY := 2  # Q3
const SECONDS_PER_UNIT := 0.05 * DayClock.SECONDS_PER_DAY  # 023 R1 (was 005 Q3 0.1 day): one unit per 0.05 day of work
## R11, Q6: producing wears people out. A producer at STRESS_STOP puts the job
## down; nobody at or above STRESS_RESUME is sent to produce. Facilities with a
## priority of STRESS_EXEMPT_PRIORITY or more (more urgent than supplies and
## building) ignore both limits.
const STRESS_STOP := 70.0
const STRESS_RESUME := 40.0
const STRESS_EXEMPT_PRIORITY := 4
## Feature 009, R8: materials to repair a broken facility; a repair always works.
const REPAIR_COST := 10
## Feature 011: game seconds of one repairer's work (Q1), and the repair job's
## default priority (Q2). One repairer at a time (Q3); Stress is not looked at,
## as for building (Q5).
const REPAIR_SECONDS := 30.0
const REPAIR_PRIORITY := 3

var _construction: Construction
var _board: AssignmentBoard
var _grid: StationGrid
var _stockpile: Stockpile
var _colony: Colony  # null: Stress is not looked at (R11)


func _init(construction: Construction, board: AssignmentBoard, grid: StationGrid, stockpile: Stockpile,
		colony: Colony = null) -> void:
	_construction = construction
	_board = board
	_grid = grid
	_stockpile = stockpile
	_colony = colony


## R5: gives each built, unpaused production facility without a producer one,
## most urgent facility first (smaller id on a tie). A colonist only takes a
## job more urgent than what they do now, and the one with the shortest walk
## goes first (whoever joined the colony first on a tie). Also lets go of any
## producer whose facility is gone, unbuilt or paused, or who is too stressed
## (R11). Call every frame.
func assign_producers() -> void:
	_release_stale()
	var queue: Array[Facility] = _construction.facilities().filter(
		func(f: Facility) -> bool: return _is_working(f) and not f.paused)
	queue.sort_custom(func(a: Facility, b: Facility) -> bool:
		return a.production_priority > b.production_priority \
				or (a.production_priority == b.production_priority and a.id < b.id))
	for facility in queue:
		if producer_of(facility.id) != -1:
			continue
		var best := _nearest_free_colonist(facility, facility.production_priority, true)
		if not best.is_empty():
			_board.create_production(best.id, best.cell, facility.production_priority, facility.id)


## Feature 011, R2: gives each facility with a repair order and no repairer one,
## most urgent repair first (smaller id on a tie), picked as for production
## but whatever their Stress (Q5). First lets go of any repair job whose
## facility is gone, repaired or no longer ordered (R4). Call every frame.
func assign_repairers() -> void:
	_release_stale_repairs()
	var queue: Array[Facility] = _construction.facilities().filter(
		func(f: Facility) -> bool: return f.broken and f.repair_ordered)
	queue.sort_custom(func(a: Facility, b: Facility) -> bool:
		return a.repair_priority > b.repair_priority \
				or (a.repair_priority == b.repair_priority and a.id < b.id))
	for facility in queue:
		if repairer_of(facility.id) != -1:
			continue
		var best := _nearest_free_colonist(facility, facility.repair_priority, false)
		if not best.is_empty():
			_board.create_repair(best.id, best.cell, facility.repair_priority, facility.id)


## R5: adds `seconds` of game time of work from each producer standing at their
## work cell; every full `SECONDS_PER_UNIT` puts one unit in the stock. Time
## when nobody is there does not count; progress is kept when they leave.
func advance(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var walkers := _board.walkers()
	for facility in _construction.facilities():
		if not _is_working(facility) or facility.paused:
			continue
		var colonist_id := producer_of(facility.id)
		if colonist_id == -1 or not walkers[colonist_id].is_working():
			continue
		facility.output_done += seconds
		while facility.output_done >= SECONDS_PER_UNIT:
			facility.output_done -= SECONDS_PER_UNIT
			_stockpile.add(FacilityCatalog.product_of(facility.kind), 1)
	_advance_repairs(seconds, walkers)


## Feature 011, R3: repair work counts only while the repairer stands at the
## work cell; at REPAIR_SECONDS the facility works again.
func _advance_repairs(seconds: float, walkers: Dictionary) -> void:
	for facility in _construction.facilities():
		if not facility.broken or not facility.repair_ordered:
			continue
		var colonist_id := repairer_of(facility.id)
		if colonist_id == -1 or not walkers[colonist_id].is_working():
			continue
		facility.repair_done += seconds
		if facility.repair_done >= REPAIR_SECONDS:
			facility.broken = false
			facility.repair_ordered = false
			facility.repair_done = 0.0
			walkers[colonist_id].complete_current()


## Feature 011: the colonist whose current task is this facility's repair job, or -1.
func repairer_of(facility_id: int) -> int:
	var walkers := _board.walkers()
	for colonist_id in walkers:
		var task: Assignment = walkers[colonist_id].tasks.current
		if task and task.repairing and task.facility_id == facility_id:
			return colonist_id
	return -1


## Feature 011: 0..1 of the way through the repair; 0 without a repair order.
func repair_progress_of(facility_id: int) -> float:
	var facility := _construction.find(facility_id)
	if facility == null or not facility.broken or not facility.repair_ordered:
		return 0.0
	return facility.repair_done / REPAIR_SECONDS


## Feature 011, R2: changes a repair's priority without swapping the repairer,
## who puts the job down if something more urgent is waiting. False (no
## change) without a repair order or for a priority outside 1-5.
func set_repair_priority(facility_id: int, priority: int) -> bool:
	var facility := _construction.find(facility_id)
	if facility == null or not facility.broken or not facility.repair_ordered:
		return false
	if priority < Assignment.MIN_PRIORITY or priority > Assignment.MAX_PRIORITY:
		return false
	facility.repair_priority = priority
	var colonist_id := repairer_of(facility_id)
	if colonist_id != -1:
		var walker: Wanderer = _board.walkers()[colonist_id]
		walker.tasks.current.priority = priority
		if walker.tasks.next_priority() > priority:
			walker.cancel(walker.tasks.current.id)
	return true


## The colonist whose current task is this facility's production job, or -1.
func producer_of(facility_id: int) -> int:
	var walkers := _board.walkers()
	for colonist_id in walkers:
		var task: Assignment = walkers[colonist_id].tasks.current
		if task and task.producing and task.facility_id == facility_id:
			return colonist_id
	return -1


## 0..1 of the way to the next unit; 0 for an unknown or non-production id.
func progress_of(facility_id: int) -> float:
	var facility := _construction.find(facility_id)
	if facility == null or not _is_production(facility):
		return 0.0
	return facility.output_done / SECONDS_PER_UNIT


## R6: changes a facility's production priority without swapping the producer,
## who puts the job down if something more urgent is waiting. False (no
## change) for an unknown, unbuilt or non-production id, or a priority outside 1-5.
func set_priority(facility_id: int, priority: int) -> bool:
	var facility := _construction.find(facility_id)
	if facility == null or not _is_production(facility):
		return false
	if priority < Assignment.MIN_PRIORITY or priority > Assignment.MAX_PRIORITY:
		return false
	facility.production_priority = priority
	var colonist_id := producer_of(facility_id)
	if colonist_id != -1:
		var walker: Wanderer = _board.walkers()[colonist_id]
		walker.tasks.current.priority = priority
		if walker.tasks.next_priority() > priority:
			walker.cancel(walker.tasks.current.id)
	return true


## R6: a paused facility's producer puts the job down at once and nobody takes
## it until it is resumed. False for an unknown, unbuilt or non-production id.
func set_paused(facility_id: int, paused: bool) -> bool:
	var facility := _construction.find(facility_id)
	if facility == null or not _is_production(facility):
		return false
	facility.paused = paused
	if paused:
		_release(facility_id)
	return true


## Feature 009, R8: the facility breaks down; its producer puts the job down
## at once and nobody takes it until it is repaired. False for an unknown,
## unbuilt, non-production or already broken id.
func break_down(facility_id: int) -> bool:
	var facility := _construction.find(facility_id)
	if facility == null or not _is_working(facility):
		return false
	facility.broken = true
	_release(facility_id)
	return true


## Feature 021, R2: a meteor breaks any built facility but a shield, not only
## a production one (021 does not break shields). Its producer puts the job
## down, and whoever uses, waits for or is headed to a hygiene stall or sleep
## pod loses that task (a sleeper wakes). It is repaired as in feature 011.
## False (nothing changes) for an unknown, unbuilt, shield or already broken
## id: a broken one keeps its repair order and progress.
func break_by_meteor(facility_id: int) -> bool:
	var facility := _construction.find(facility_id)
	if facility == null or not facility.built or facility.broken \
			or facility.kind == FacilityCatalog.Kind.SHIELD:
		return false
	facility.broken = true
	_release(facility_id)
	_construction.release_users(facility_id)
	return true


## Feature 011, R1 (in place of 009's instant repair): pays REPAIR_COST
## materials for a repair order; the facility stays broken until a repairer
## has done the work (R3). Every order starts at REPAIR_PRIORITY (R2). False
## (nothing changes) unless `can_repair`.
func repair(facility_id: int) -> bool:
	if not can_repair(facility_id) or not _stockpile.take(Stockpile.Kind.MATERIALS, REPAIR_COST):
		return false
	var facility := _construction.find(facility_id)
	facility.repair_ordered = true
	facility.repair_priority = REPAIR_PRIORITY
	return true


## True when a facility is broken, has no repair order yet, and the stock
## holds enough to order one (009 R8, 011 R1).
func can_repair(facility_id: int) -> bool:
	var facility := _construction.find(facility_id)
	return facility != null and facility.broken and not facility.repair_ordered \
			and _stockpile.amount(Stockpile.Kind.MATERIALS) >= REPAIR_COST


## Feature 011, R4: calls off a repair order: the REPAIR_COST materials come
## back, the repairer puts the job down in this same call, and the work done
## is lost; the facility is broken with no order again. False (nothing
## changes) without a repair order.
func cancel_repair(facility_id: int) -> bool:
	var facility := _construction.find(facility_id)
	if facility == null or not facility.broken or not facility.repair_ordered:
		return false
	_release_repairer(facility_id)
	facility.repair_ordered = false
	facility.repair_done = 0.0
	_stockpile.add(Stockpile.Kind.MATERIALS, REPAIR_COST)
	return true


## R8: the producer (and, feature 011 R4, the repairer) moves on first, then
## the facility is removed with nothing back (A7).
func demolish(facility_id: int) -> bool:
	_release(facility_id)
	_release_repairer(facility_id)
	return _construction.demolish(facility_id)


## A built facility that makes something.
func _is_production(facility: Facility) -> bool:
	return facility.built and FacilityCatalog.product_of(facility.kind) != -1


## A production facility that is not broken (feature 009, R8).
func _is_working(facility: Facility) -> bool:
	return _is_production(facility) and not facility.broken


func _release(facility_id: int) -> void:
	var colonist_id := producer_of(facility_id)
	if colonist_id != -1:
		var walker: Wanderer = _board.walkers()[colonist_id]
		walker.cancel(walker.tasks.current.id)


func _release_repairer(facility_id: int) -> void:
	var colonist_id := repairer_of(facility_id)
	if colonist_id != -1:
		var walker: Wanderer = _board.walkers()[colonist_id]
		walker.cancel(walker.tasks.current.id)


## Feature 011, R4: drops repair jobs whose facility is gone, no longer broken
## or no longer ordered.
func _release_stale_repairs() -> void:
	var walkers := _board.walkers()
	for colonist_id in walkers:
		var walker: Wanderer = walkers[colonist_id]
		var task: Assignment = walker.tasks.current
		if task == null or not task.repairing:
			continue
		var facility := _construction.find(task.facility_id)
		if facility == null or not facility.broken or not facility.repair_ordered:
			walker.cancel(task.id)


## Drops production jobs whose facility is gone, unbuilt or paused, and (R11)
## those of producers whose Stress reached STRESS_STOP.
func _release_stale() -> void:
	var walkers := _board.walkers()
	for colonist_id in walkers:
		var walker: Wanderer = walkers[colonist_id]
		var task: Assignment = walker.tasks.current
		if task == null or not task.producing:
			continue
		var facility := _construction.find(task.facility_id)
		if facility == null or not _is_working(facility) or facility.paused \
				or _too_stressed_to_keep(colonist_id, facility):
			walker.cancel(task.id)


## R11: true once the colonist's Stress is at the stop limit. Never true for
## exempt facilities, without a colony, or for a colonist the colony does not
## have (nothing to measure; the board and the colony let go of the dead).
func _too_stressed_to_keep(colonist_id: int, facility: Facility) -> bool:
	var stress := _stress_of(colonist_id)
	return _limits_apply(facility) and stress >= STRESS_STOP


## R11: Stress must be under the resume line; a colonist the colony does not
## have (dead) is no candidate.
func _rested_enough_to_start(colonist_id: int, facility: Facility) -> bool:
	if not _limits_apply(facility):
		return true
	var stress := _stress_of(colonist_id)
	return not is_nan(stress) and stress < STRESS_RESUME


func _limits_apply(facility: Facility) -> bool:
	return _colony != null and facility.production_priority < STRESS_EXEMPT_PRIORITY


## The colonist's Stress, or NAN with no colony or no such colonist.
func _stress_of(colonist_id: int) -> float:
	if _colony == null:
		return NAN
	for colonist in _colony.colonists:
		if colonist.id == colonist_id:
			return colonist.psychology.stress
	return NAN


## {id, cell} of the colonist with the shortest walk to a cell beside the
## facility, among those doing something less urgent than `priority` and, when
## `mind_stress`, rested enough to start (R11); empty if nobody.
func _nearest_free_colonist(facility: Facility, priority: int, mind_stress: bool) -> Dictionary:
	var spots := _work_cells(facility)
	var walkers := _board.walkers()
	var best := {}
	var best_steps := INF
	for colonist_id in walkers:
		var walker: Wanderer = walkers[colonist_id]
		if walker.tasks.current_priority() >= priority:
			continue
		if mind_stress and not _rested_enough_to_start(colonist_id, facility):
			continue
		for spot in spots:
			var steps := _steps(walker.cell, spot)
			if steps < best_steps:
				best_steps = steps
				best = {"id": colonist_id, "cell": spot}
	return best


## Walkable cells sharing a side with the facility, not on any blueprint or
## facility, so finishing a blueprint never bumps the producer.
func _work_cells(facility: Facility) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for cell in facility.cells():
		for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var spot: Vector2i = cell + side
			if not spots.has(spot) and _grid.is_walkable(spot) and _construction.at(spot) == null:
				spots.append(spot)
	return spots


## Steps to walk from `from` to `to`, or INF if there is no way.
func _steps(from: Vector2i, to: Vector2i) -> float:
	if from == to:
		return 0.0
	var path := _grid.find_path(from, to)
	return INF if path.is_empty() else float(path.size() - 1)
