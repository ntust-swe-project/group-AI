extends GutTest

# A1-A3 of docs/specs/features/011-repair.md: a repair order on a broken
# facility (R1) is a job dispatched like building (R2) that a repairer works
# off beside the facility (R3).

const Stock005 := preload("res://test/stock_005.gd")
const MATERIALS := Stockpile.Kind.MATERIALS
const FOOD := Stockpile.Kind.FOOD
const BAY := FacilityCatalog.Kind.HYDROPONICS_BAY

var colony: Colony
var stock: Stockpile
var grid: StationGrid
var board: AssignmentBoard
var construction: Construction
var production: Production
var walkers := {}  # colonist id -> Wanderer


func before_each():
	colony = Colony.new()  # three colonists
	stock = Stock005.pin(Stockpile.new())  # 6 food, 8 water, 30 materials (005 Q1)
	# One open room, cells 1..16 x 1..6; the colonists stand at (1..3, 6).
	grid = StationGrid.new(Vector2i(18, 8))
	grid.add_room_rect(Rect2i(1, 1, 16, 6))
	board = AssignmentBoard.new(grid)
	construction = Construction.new(grid, board, stock)
	production = Production.new(construction, board, grid, stock, colony)
	walkers = {}
	for i in colony.colonists.size():
		var walker := Wanderer.new(grid, Vector2i(1 + i, 6))
		walkers[colony.colonists[i].id] = walker
		board.register(colony.colonists[i].id, walker)


## A hydroponics bay finished at once and broken down.
func _broken_bay(origin := Vector2i(14, 2)) -> Facility:
	var bay := construction.place(BAY, origin)
	bay.built = true
	for cell in bay.cells():
		grid.set_blocked(cell, true)
	assert_true(production.break_down(bay.id))
	return bay


func _ids() -> Array:
	return colony.colonists.map(func(c: Colonist) -> int: return c.id)


## Walks the repairer until they stand at the work cell, without timing any work.
func _walk_to_work(bay: Facility) -> Wanderer:
	production.assign_repairers()
	var walker: Wanderer = walkers[production.repairer_of(bay.id)]
	for i in 400:
		if walker.is_working():
			break
		walker.advance(0.1)
	assert_true(walker.is_working(), "the repairer got there")
	return walker


## Runs everyone for `seconds` of game time as main does each frame.
func _run(seconds: float, step := 0.5) -> void:
	for i in int(seconds / step):
		for walker in walkers.values():
			walker.advance(step)
		production.advance(step)
		production.assign_producers()
		production.assign_repairers()


# --- A1: ordering (R1) ---

func test_ordering_a_repair_takes_ten_and_leaves_it_broken():
	var bay := _broken_bay()
	var level := construction.development_level()
	assert_true(production.repair(bay.id))
	assert_eq(stock.amount(MATERIALS), 10, "30 - 10 to place - 10 to repair")
	assert_true(bay.broken, "broken until the work is done")
	assert_true(bay.repair_ordered)
	assert_eq(construction.development_level(), level, "still not counted")
	production.assign_producers()
	assert_eq(production.producer_of(bay.id), -1, "nobody produces there")


func test_no_order_without_ten_materials_or_twice_or_for_a_working_facility():
	var bay := _broken_bay()
	stock.take(MATERIALS, 11)  # 9 left
	assert_false(production.can_repair(bay.id))
	assert_false(production.repair(bay.id))
	assert_false(bay.repair_ordered)
	assert_eq(stock.amount(MATERIALS), 9)
	stock.add(MATERIALS, 11)  # 20
	assert_true(production.repair(bay.id))
	assert_false(production.can_repair(bay.id), "one order at a time")
	assert_false(production.repair(bay.id))
	assert_eq(stock.amount(MATERIALS), 10, "the second press takes nothing")
	var working := construction.place(BAY, Vector2i(10, 2))
	working.built = true
	stock.add(MATERIALS, 10)  # enough, so only "not broken" can refuse
	assert_false(production.repair(working.id), "not broken")
	assert_false(production.repair(999), "unknown")
	assert_false(working.repair_ordered)
	assert_eq(stock.amount(MATERIALS), 10, "nothing taken")


func test_nobody_is_sent_without_an_order():
	var bay := _broken_bay()
	production.assign_repairers()
	assert_eq(production.repairer_of(bay.id), -1)


# --- A2: dispatch (R2) ---

func test_the_nearest_idle_colonist_takes_the_repair_alone():
	var bay := _broken_bay()  # top right; the colonist at (3, 6) is nearest
	production.repair(bay.id)
	production.assign_repairers()
	production.assign_repairers()
	var ids := _ids()
	assert_eq(production.repairer_of(bay.id), ids[2])
	var task: Assignment = walkers[ids[2]].tasks.current
	assert_true(task.repairing)
	assert_false(task.producing)
	assert_eq(task.priority, 3, "Q2")
	assert_eq(task.facility_id, bay.id)
	var with_repair := ids.filter(func(id: int) -> bool:
		var current: Assignment = walkers[id].tasks.current
		return current != null and current.repairing)
	assert_eq(with_repair.size(), 1, "one repairer at a time (Q3)")
	assert_true(walkers[ids[2]].tasks.queued().is_empty(), "never queued")


func test_someone_busy_with_work_as_urgent_does_not_take_it():
	var bay := _broken_bay()
	production.repair(bay.id)
	var ids := _ids()
	board.create(ids[2], Vector2i(8, 6), 3)  # as urgent as the repair
	board.create(ids[1], Vector2i(8, 5), 4)
	production.assign_repairers()
	assert_eq(production.repairer_of(bay.id), ids[0], "the farther idle one goes")
	walkers[ids[0]].cancel(walkers[ids[0]].tasks.current.id)
	board.create(ids[0], Vector2i(8, 4), 5)
	production.assign_repairers()
	assert_eq(production.repairer_of(bay.id), -1, "nobody is free")


func test_a_producer_puts_production_down_for_the_repair():
	var fab := construction.place(FacilityCatalog.Kind.FABRICATOR, Vector2i(2, 1))
	fab.built = true
	for cell in fab.cells():
		grid.set_blocked(cell, true)
	var ids := _ids()
	board.create(ids[0], Vector2i(8, 6), 4)
	board.create(ids[1], Vector2i(8, 5), 4)
	production.assign_producers()
	assert_eq(production.producer_of(fab.id), ids[2], "the only free one produces (priority 2)")
	var bay := _broken_bay()
	production.repair(bay.id)
	production.assign_repairers()
	assert_eq(production.repairer_of(bay.id), ids[2], "production is less urgent than a repair")
	assert_eq(production.producer_of(fab.id), -1)


func test_dispatch_uses_the_repairs_own_priority():
	var bay := _broken_bay()
	production.repair(bay.id)
	assert_true(production.set_repair_priority(bay.id, 5))
	var ids := _ids()
	for i in ids.size():
		board.create(ids[i], Vector2i(8, 4 + i), 4)
	production.assign_repairers()
	var repairer := production.repairer_of(bay.id)
	assert_ne(repairer, -1, "a priority 4 order gives way to a priority 5 repair")
	assert_eq(walkers[repairer].tasks.current.priority, 5)


func test_the_more_urgent_repair_is_handed_out_first():
	stock.add(MATERIALS, 30)
	var first := _broken_bay(Vector2i(4, 2))  # smaller id and nearer
	var second := _broken_bay(Vector2i(14, 2))
	production.repair(first.id)
	production.repair(second.id)
	production.set_repair_priority(second.id, 4)
	var ids := _ids()
	board.create(ids[1], Vector2i(8, 6), 5)
	board.create(ids[2], Vector2i(8, 5), 5)
	production.assign_repairers()
	assert_eq(production.repairer_of(second.id), ids[0], "the one free colonist goes to the urgent one")
	assert_eq(production.repairer_of(first.id), -1)


func test_stress_does_not_keep_anyone_from_repairing():
	var bay := _broken_bay()
	for colonist in colony.colonists:
		colonist.psychology.stress = 90.0
	production.repair(bay.id)
	production.assign_repairers()
	var repairer := production.repairer_of(bay.id)
	assert_ne(repairer, -1, "taken although above STRESS_RESUME")
	production.assign_producers()  # lets stressed producers go
	assert_eq(production.repairer_of(bay.id), repairer, "and kept although above STRESS_STOP (Q5)")


func test_changing_the_repair_priority_keeps_the_repairer():
	var bay := _broken_bay()
	assert_false(production.set_repair_priority(bay.id, 4), "no order yet")
	production.repair(bay.id)
	production.assign_repairers()
	var repairer := production.repairer_of(bay.id)
	assert_true(production.set_repair_priority(bay.id, 5))
	assert_eq(bay.repair_priority, 5)
	assert_eq(production.repairer_of(bay.id), repairer)
	assert_eq(walkers[repairer].tasks.current.priority, 5)
	assert_false(production.set_repair_priority(bay.id, 0))
	assert_false(production.set_repair_priority(bay.id, 6))
	assert_false(production.set_repair_priority(999, 3))
	assert_eq(bay.repair_priority, 5)


func test_every_new_order_starts_at_the_default_priority():
	var bay := _broken_bay()
	production.repair(bay.id)
	production.set_repair_priority(bay.id, 5)
	_walk_to_work(bay)
	production.advance(30.0)
	assert_false(bay.broken)
	assert_true(production.break_down(bay.id))
	production.repair(bay.id)
	assert_eq(bay.repair_priority, 3, "back to the default, not the 5 of the last order")
	production.assign_repairers()
	assert_eq(walkers[production.repairer_of(bay.id)].tasks.current.priority, 3)


func test_lowered_below_waiting_work_the_repairer_puts_it_down():
	var bay := _broken_bay()
	production.repair(bay.id)
	production.assign_repairers()
	var repairer := production.repairer_of(bay.id)
	board.create(repairer, Vector2i(8, 6), 2)  # waits behind the repair
	assert_true(production.set_repair_priority(bay.id, 1))
	assert_false(walkers[repairer].tasks.current.repairing, "puts it down for the waiting order")
	assert_eq(production.repairer_of(bay.id), -1)
	production.assign_repairers()
	assert_ne(production.repairer_of(bay.id), -1, "an idle colonist takes it")
	assert_ne(production.repairer_of(bay.id), repairer)


func test_a_more_urgent_order_takes_the_repairer_at_once_then_another_comes():
	var bay := _broken_bay()
	production.repair(bay.id)
	production.assign_repairers()
	var repairer := production.repairer_of(bay.id)
	board.create(repairer, Vector2i(8, 6), 5)
	assert_eq(production.repairer_of(bay.id), -1, "put down in the same call (SC4)")
	assert_true(walkers[repairer].tasks.queued().all(
			func(t: Assignment) -> bool: return not t.repairing), "and not kept in line")
	production.assign_repairers()
	assert_ne(production.repairer_of(bay.id), -1)
	assert_ne(production.repairer_of(bay.id), repairer)


# --- A3: the work (R3) ---

func test_work_counts_only_at_the_work_cell():
	var bay := _broken_bay()
	production.repair(bay.id)
	production.assign_repairers()
	production.advance(10.0)  # still on the way
	assert_eq(bay.repair_done, 0.0)
	assert_eq(production.repair_progress_of(bay.id), 0.0)


func test_thirty_seconds_of_work_repairs_it():
	var bay := _broken_bay()
	var level := construction.development_level()
	production.repair(bay.id)
	var walker := _walk_to_work(bay)
	production.advance(29.0)
	assert_true(bay.broken, "not yet at 29 s")
	assert_almost_eq(production.repair_progress_of(bay.id), 29.0 / 30.0, 0.001)
	production.advance(1.0)
	assert_false(bay.broken, "repaired at 30 s (Q1)")
	assert_false(bay.repair_ordered)
	assert_eq(bay.repair_done, 0.0)
	assert_eq(production.repairer_of(bay.id), -1, "the repairer is done")
	assert_true(walker.tasks.current == null or not walker.tasks.current.repairing)
	assert_eq(construction.development_level(), level + FacilityCatalog.cost_of(BAY), "counts again")
	var food := stock.amount(FOOD)
	_run(200.0)
	assert_gt(stock.amount(FOOD), food, "produces again")
	assert_eq(production.repairer_of(bay.id), -1, "nobody is sent to a working facility")


func test_a_facility_paused_before_it_broke_stays_paused():
	var bay := construction.place(BAY, Vector2i(14, 2))
	bay.built = true
	for cell in bay.cells():
		grid.set_blocked(cell, true)
	production.set_paused(bay.id, true)
	assert_true(production.break_down(bay.id))
	production.repair(bay.id)
	_walk_to_work(bay)
	production.advance(30.0)
	assert_false(bay.broken)
	assert_true(bay.paused)
	production.assign_producers()
	assert_eq(production.producer_of(bay.id), -1)


func test_the_work_is_kept_when_the_repairer_leaves():
	var bay := _broken_bay()
	production.repair(bay.id)
	_walk_to_work(bay)
	production.advance(10.0)
	var first := production.repairer_of(bay.id)
	board.create(first, Vector2i(8, 6), 5)  # called away
	production.advance(5.0)
	assert_eq(bay.repair_done, 10.0, "nothing counts while nobody is there")
	var second := _walk_to_work(bay)
	assert_ne(second, walkers[first])
	production.advance(19.0)
	assert_true(bay.broken, "10 + 19 < 30")
	production.advance(1.0)
	assert_false(bay.broken, "10 + 20 = 30")


func test_repair_progress_is_zero_without_an_order():
	var bay := _broken_bay()
	assert_eq(production.repair_progress_of(bay.id), 0.0)
	assert_eq(production.repair_progress_of(999), 0.0)


# --- A4: cancelling, demolishing, nothing left behind (R4) ---

## Every repair job anyone holds points at a broken facility with an order,
## and no repair job waits in anyone's line.
func _assert_no_stale_repair_jobs(step: String) -> void:
	for colonist_id in walkers:
		var walker: Wanderer = walkers[colonist_id]
		var task: Assignment = walker.tasks.current
		if task and task.repairing:
			var facility := construction.find(task.facility_id)
			assert_not_null(facility, step + ": the facility exists")
			if facility:
				assert_true(facility.broken and facility.repair_ordered, step + ": still to repair")
		assert_true(walker.tasks.queued().all(func(t: Assignment) -> bool: return not t.repairing),
				step + ": none queued")


func test_cancelling_gives_back_ten_and_drops_the_work():
	var bay := _broken_bay()
	production.repair(bay.id)
	var walker := _walk_to_work(bay)
	production.advance(10.0)
	assert_true(production.cancel_repair(bay.id))
	assert_eq(stock.amount(MATERIALS), 20, "30 - 10 to place; the 10 for the repair is back")
	assert_true(walker.tasks.current == null or not walker.tasks.current.repairing,
			"the repairer puts it down in the same call")
	assert_true(bay.broken)
	assert_false(bay.repair_ordered)
	assert_eq(bay.repair_done, 0.0, "the work done is lost")
	assert_true(production.can_repair(bay.id), "can be ordered again")
	production.assign_repairers()
	assert_eq(production.repairer_of(bay.id), -1, "nobody is sent")
	production.repair(bay.id)
	_walk_to_work(bay)
	production.advance(29.0)
	assert_true(bay.broken, "a new order starts from nothing")


func test_cancelling_before_anyone_comes_also_gives_back_ten():
	var bay := _broken_bay()
	production.repair(bay.id)
	assert_true(production.cancel_repair(bay.id))
	assert_eq(stock.amount(MATERIALS), 20)


func test_nothing_to_cancel_without_an_order():
	var bay := _broken_bay()
	assert_false(production.cancel_repair(bay.id), "broken, no order")
	assert_false(production.cancel_repair(999), "unknown")
	production.repair(bay.id)
	_walk_to_work(bay)
	production.advance(30.0)
	assert_false(production.cancel_repair(bay.id), "repaired")
	assert_eq(stock.amount(MATERIALS), 10, "nothing came back")


func test_demolishing_while_repairing_gives_nothing_back_and_lets_go():
	var bay := _broken_bay()
	production.repair(bay.id)
	var walker := _walk_to_work(bay)
	assert_true(production.demolish(bay.id))
	assert_null(construction.find(bay.id))
	assert_eq(stock.amount(MATERIALS), 10, "neither the bay nor the repair is refunded")
	assert_true(walker.tasks.current == null or not walker.tasks.current.repairing,
			"the repairer puts it down in the same call")
	_assert_no_stale_repair_jobs("after demolishing")


func test_a_repair_job_whose_facility_went_another_way_is_dropped():
	stock.add(MATERIALS, 30)  # a second bay and three orders
	var bay := _broken_bay()
	production.repair(bay.id)
	var walker := _walk_to_work(bay)
	assert_true(construction.demolish(bay.id))  # not through Production
	production.assign_repairers()
	assert_true(walker.tasks.current == null or not walker.tasks.current.repairing, "gone")
	var other := _broken_bay(Vector2i(4, 2))
	production.repair(other.id)
	walker = _walk_to_work(other)
	other.broken = false  # repaired some other way
	production.assign_repairers()
	assert_true(walker.tasks.current == null or not walker.tasks.current.repairing, "not broken")
	other.repair_ordered = false  # finish that repair off
	assert_true(production.break_down(other.id))
	assert_true(production.repair(other.id), "a real new order")
	walker = _walk_to_work(other)
	other.repair_ordered = false  # called off some other way
	production.assign_repairers()
	assert_true(walker.tasks.current == null or not walker.tasks.current.repairing, "not ordered")


func test_no_repair_job_is_left_behind_at_any_step():
	stock.add(MATERIALS, 30)
	var first := _broken_bay(Vector2i(4, 2))
	var second := _broken_bay(Vector2i(14, 2))
	production.repair(first.id)
	production.repair(second.id)
	_assert_no_stale_repair_jobs("ordered")
	production.assign_repairers()
	_assert_no_stale_repair_jobs("handed out")
	var ids := _ids()
	board.create(production.repairer_of(first.id), Vector2i(8, 6), 5)
	_assert_no_stale_repair_jobs("taken away")
	production.set_repair_priority(second.id, 5)
	_assert_no_stale_repair_jobs("priority changed")
	_run(5.0)
	_assert_no_stale_repair_jobs("running")
	production.cancel_repair(first.id)
	_assert_no_stale_repair_jobs("cancelled")
	production.demolish(second.id)
	_assert_no_stale_repair_jobs("demolished")
	production.repair(first.id)
	_run(120.0)
	assert_false(first.broken, "repaired in the end")
	_assert_no_stale_repair_jobs("repaired")
	for id in ids:
		var current: Assignment = walkers[id].tasks.current
		assert_true(current == null or not current.repairing, "nobody still repairs")
