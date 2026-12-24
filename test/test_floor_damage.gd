extends GutTest

# A1-A7 of docs/specs/features/021-floor-cracks.md: a meteor cracks the floor
# of its square and breaks the facilities it touches (R1, R2); cracked floor
# cannot be walked or built on (R3); a blueprint over a crack is stalled (R4);
# cracks are ordered (R5), mended by one colonist (R6, R7), and a strike all
# mended gives its integrity back (R8). The toolbar side of A5 is in
# test_facility_tool.

const Stock005 := preload("res://test/stock_005.gd")
const BAY := FacilityCatalog.Kind.HYDROPONICS_BAY
const STALL := FacilityCatalog.Kind.HYGIENE_STALL
const POD := FacilityCatalog.Kind.SLEEP_POD
const SHIELD := FacilityCatalog.Kind.SHIELD

var colony: Colony
var stock: Stockpile
var station: Station
var grid: StationGrid
var board: AssignmentBoard
var construction: Construction
var production: Production
var use: FacilityUse
var care: ColonistCare
var damage: FloorDamage
var walkers := {}  # colonist id -> Wanderer


# One open room, cells 1..16 x 1..6, walled round; food and water points at
# (1, 1) and (2, 1), kept clear as main does. Nobody is on the map until a test
# adds them.
func before_each():
	colony = Colony.new()  # three colonists
	stock = Stock005.pin(Stockpile.new())  # 6 food, 8 water, 30 materials (005 Q1)
	station = Station.new()
	grid = StationGrid.new(Vector2i(18, 8))
	grid.add_room_rect(Rect2i(1, 1, 16, 6))
	board = AssignmentBoard.new(grid)
	construction = Construction.new(grid, board, stock)
	var points := SupplyPoints.new({&"hunger": Vector2i(1, 1), &"thirst": Vector2i(2, 1)})
	construction.reserve_cells([Vector2i(1, 1), Vector2i(2, 1)])
	production = Production.new(construction, board, grid, stock, colony)
	use = FacilityUse.new(construction, grid, board)
	care = ColonistCare.new(board, points, colony, null, use)
	damage = FloorDamage.new(grid, construction, production, station, stock, board)
	walkers = {}


func _add(index: int, cell: Vector2i) -> Wanderer:
	var colonist := colony.colonists[index]
	var walker := Wanderer.new(grid, cell)
	board.register(colonist.id, walker)
	care.register(colonist, walker)
	walkers[colonist.id] = walker
	return walker


## Places `kind` and finishes it at once, as test_repair does.
func _built(kind: FacilityCatalog.Kind, origin: Vector2i) -> Facility:
	var facility := construction.place(kind, origin)
	facility.built = true
	for cell in facility.cells():
		grid.set_blocked(cell, true)
	return facility


func _cells(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	return cells


## The task for `need`, current or queued, or null.
func _task_for(walker: Wanderer, need: StringName) -> Assignment:
	var tasks := walker.tasks.queued()
	if walker.tasks.current:
		tasks.push_front(walker.tasks.current)
	for task in tasks:
		if task.need == need:
			return task
	return null


# --- A1: what a strike cracks and breaks (R1, R2) ---

func test_whether_a_wave_strikes_at_all():
	assert_true(FloorDamage.strikes_on(false, false))
	assert_false(FloorDamage.strikes_on(true, false), "a shield took the wave")
	assert_false(FloorDamage.strikes_on(false, true), "invincible (I2)")


func test_a_strike_cracks_every_floor_cell_of_its_square():
	var record := damage.strike(Rect2i(4, 2, 4, 4))
	assert_eq(record.cells.size(), 16)
	for cell in _cells(Rect2i(4, 2, 4, 4)):
		assert_true(grid.is_cracked(cell), "%s cracked" % cell)
	assert_false(grid.is_cracked(Vector2i(3, 2)), "the cell beside it is not")
	assert_eq(damage.cracked_cells().size(), 16)


func test_walls_and_cells_off_the_grid_do_not_crack():
	# Cells 14..17 x 4..7: floor only at 14..16 x 4..6; (17, *) and (*, 7) are wall.
	var record := damage.strike(Rect2i(14, 4, 4, 4))
	assert_eq(record.cells.size(), 9)
	assert_false(grid.is_cracked(Vector2i(17, 5)), "wall")
	assert_true(grid.is_wall(Vector2i(17, 5)), "still a wall")
	damage.strike(Rect2i(16, 6, 4, 4))  # mostly off the 18 x 8 grid
	assert_true(grid.is_cracked(Vector2i(16, 6)))


func test_supply_point_cells_never_crack():
	var record := damage.strike(Rect2i(1, 1, 4, 4))
	assert_false(grid.is_cracked(Vector2i(1, 1)), "food point (I4)")
	assert_false(grid.is_cracked(Vector2i(2, 1)), "water point (I4)")
	assert_eq(record.cells.size(), 14)


func test_a_built_facility_breaks_and_its_cells_do_not_crack():
	var bay := _built(BAY, Vector2i(7, 4))  # cells 7..8 x 4..5; only (7, 4) is in the square
	var level := construction.development_level()
	var record := damage.strike(Rect2i(4, 1, 4, 4))
	assert_true(bay.broken)
	assert_false(grid.is_cracked(Vector2i(7, 4)), "under the bay")
	assert_eq(record.facility_ids.size(), 1)
	assert_eq(record.facility_ids[0], bay.id)
	assert_eq(record.cells.size(), 15)
	assert_lt(construction.development_level(), level, "broken ones do not count (009 R8)")


func test_hygiene_stalls_and_sleep_pods_break_too():
	var stall := _built(STALL, Vector2i(4, 2))
	var pod := _built(POD, Vector2i(6, 2))
	damage.strike(Rect2i(4, 2, 4, 4))
	assert_true(stall.broken)
	assert_true(pod.broken)


func test_a_shield_is_not_broken():
	var shield := _built(SHIELD, Vector2i(4, 2))
	var record := damage.strike(Rect2i(4, 2, 4, 4))
	assert_false(shield.broken)
	assert_true(record.facility_ids.is_empty())
	assert_false(grid.is_cracked(Vector2i(4, 2)), "it still covers its cells")


func test_an_already_broken_facility_keeps_its_repair_order():
	var bay := _built(BAY, Vector2i(4, 2))
	production.break_down(bay.id)
	assert_true(production.repair(bay.id))
	bay.repair_done = 12.0
	var record := damage.strike(Rect2i(4, 2, 4, 4))
	assert_true(bay.broken)
	assert_true(bay.repair_ordered)
	assert_eq(bay.repair_done, 12.0)
	assert_eq(record.facility_ids.size(), 1, "still one of the things it hit")
	assert_eq(record.facility_ids[0], bay.id)


func test_blueprint_cells_crack():
	var blueprint := construction.place(BAY, Vector2i(4, 2))
	damage.strike(Rect2i(4, 2, 4, 4))
	assert_true(grid.is_cracked(Vector2i(4, 2)))
	assert_not_null(construction.find(blueprint.id), "the blueprint stays (Q2)")


func test_a_cell_hit_twice_is_one_crack_and_counts_for_both_strikes():
	damage.strike(Rect2i(4, 2, 4, 4))
	var second := damage.strike(Rect2i(6, 2, 4, 4))
	assert_eq(second.cells.size(), 16, "the overlap counts again (R8)")
	assert_eq(damage.cracked_cells().size(), 24)


func test_striking_takes_no_integrity():
	damage.strike(Rect2i(4, 2, 4, 4))
	assert_eq(station.integrity, Station.FULL_INTEGRITY, "the wave took it already (007 R4)")


# --- A2: a broken stall or pod is not used (R2) ---

func test_a_stall_user_stops_and_a_broken_stall_is_not_used():
	var stall := _built(STALL, Vector2i(8, 2))
	var ann := _add(0, Vector2i(8, 4))
	colony.colonists[0].physiology.relief = 20.0
	care.advance(0.0)
	assert_not_null(_task_for(ann, &"relief"))
	damage.strike(Rect2i(8, 2, 1, 1))
	assert_true(stall.broken)
	assert_null(_task_for(ann, &"relief"), "her use is cancelled")
	care.advance(0.0)
	assert_null(_task_for(ann, &"relief"), "nothing else to use")


func test_the_one_using_it_and_the_one_waiting_both_stop():
	var stall := _built(STALL, Vector2i(8, 2))
	var ann := _add(0, Vector2i(8, 3))
	var bob := _add(1, Vector2i(7, 2))
	colony.colonists[0].physiology.relief = 20.0
	care.advance(0.0)
	colony.colonists[1].physiology.relief = 20.0
	care.advance(0.0)
	assert_eq(use.user_of(stall.id), colony.colonists[0].id, "ann uses it")
	assert_eq(use.waiting_at(stall.id), [colony.colonists[1].id] as Array[int], "bob waits by it")
	damage.strike(Rect2i(8, 2, 1, 1))
	assert_null(_task_for(ann, &"relief"), "the user stops")
	assert_null(_task_for(bob, &"relief"), "the one waiting gives up")
	assert_eq(use.line_length(stall.id), 0)


func test_with_another_stall_she_goes_there():
	_built(STALL, Vector2i(8, 2))
	var far := _built(STALL, Vector2i(14, 2))
	var ann := _add(0, Vector2i(8, 4))
	colony.colonists[0].physiology.relief = 20.0
	care.advance(0.0)
	damage.strike(Rect2i(8, 2, 1, 1))
	care.advance(0.0)
	assert_eq(_task_for(ann, &"relief").use_facility_id, far.id)


func test_a_sleeper_in_a_broken_pod_wakes():
	_built(POD, Vector2i(8, 2))
	var ann := _add(0, Vector2i(8, 4))
	colony.colonists[0].physiology.stamina = 20.0
	for i in 40:
		care.advance(0.25)
	var task := ann.tasks.current
	assert_true(task != null and task.is_sleep() and not task.on_hold, "asleep")
	damage.strike(Rect2i(8, 2, 1, 1))
	assert_true(ann.tasks.current == null or not ann.tasks.current.is_sleep(), "awake")
	care.advance(0.0)
	assert_null(_task_for(ann, &"stamina"), "she does not go back to the broken pod")


func test_a_repaired_stall_is_used_again():
	var stall := _built(STALL, Vector2i(8, 2))
	var ann := _add(0, Vector2i(8, 4))
	_add(1, Vector2i(12, 5))  # a second colonist; whoever is nearer does the repair
	damage.strike(Rect2i(8, 2, 1, 1))
	assert_true(production.repair(stall.id))
	for i in 200:
		care.advance(0.5)
		production.advance(0.5)
		production.assign_repairers()
		if not stall.broken:
			break
	assert_false(stall.broken, "repaired as in 011")
	colony.colonists[0].physiology.relief = 20.0
	care.advance(0.0)
	var task := _task_for(ann, &"relief")
	assert_not_null(task)
	assert_eq(task.use_facility_id, stall.id)


# --- A3: cracked floor is not walkable (R3) ---

func test_cracked_floor_cannot_be_walked_or_built_on():
	damage.strike(Rect2i(4, 2, 4, 4))
	assert_false(grid.is_walkable(Vector2i(5, 3)))
	assert_true(grid.is_floor(Vector2i(5, 3)), "still floor")
	assert_false(construction.can_place(STALL, Vector2i(5, 3)))
	assert_true(grid.find_path(Vector2i(3, 3), Vector2i(5, 3)).is_empty())


func test_someone_on_a_crack_moves_to_the_nearest_walkable_floor():
	var ann := _add(0, Vector2i(5, 3))
	damage.strike(Rect2i(4, 2, 4, 4))
	assert_true(grid.is_walkable(ann.cell))
	assert_eq((ann.cell - Vector2i(5, 3)).abs().x + (ann.cell - Vector2i(5, 3)).abs().y, 2,
			"two steps to the edge of the square")


func test_a_route_through_a_crack_goes_round_it():
	var ann := _add(0, Vector2i(2, 2))
	var task := board.create(colony.colonists[0].id, Vector2i(14, 2), 3)
	assert_not_null(task)
	ann.advance(0.1)
	damage.strike(Rect2i(6, 1, 4, 4))  # cuts the top four rows; rows 5 and 6 stay open
	for i in 200:
		ann.advance(0.1)
		assert_false(grid.is_cracked(ann.cell), "never steps on a crack")
		if ann.cell == Vector2i(14, 2):
			break
	assert_eq(ann.cell, Vector2i(14, 2), "got there round the crack")


func test_a_station_cut_in_two_cannot_send_people_across():
	_add(0, Vector2i(2, 5))
	damage.strike(Rect2i(8, 1, 4, 4))
	damage.strike(Rect2i(8, 3, 4, 4))  # columns 8..11 cracked top to bottom
	assert_null(board.create(colony.colonists[0].id, Vector2i(14, 3), 3), "cannot get there")
	var blueprint := construction.place(STALL, Vector2i(14, 3))
	assert_not_null(blueprint, "placing on the far side still works")
	construction.assign_builders()
	assert_true(construction.builders_of(blueprint.id).is_empty(), "nobody can reach it")


# --- A4: a blueprint over a crack is stalled (R4) ---

func test_a_cracked_blueprint_is_put_down_and_kept():
	var blueprint := construction.place(STALL, Vector2i(8, 3))
	_add(0, Vector2i(6, 3))
	construction.assign_builders()
	var builder: Wanderer = walkers[construction.builders_of(blueprint.id)[0]]
	for i in 10:
		builder.advance(0.5)
		construction.advance(0.5)
	var done := blueprint.work_done
	assert_gt(done, 0.0, "some work done")
	damage.strike(Rect2i(8, 3, 1, 1))
	assert_true(construction.is_stalled(blueprint))
	assert_true(construction.builders_of(blueprint.id).is_empty(), "the builder put it down")
	construction.assign_builders()
	assert_true(construction.builders_of(blueprint.id).is_empty(), "nobody is sent")
	construction.advance(5.0)
	assert_eq(blueprint.work_done, done, "progress kept, none added")


func test_once_mended_the_blueprint_is_built_as_usual():
	var blueprint := construction.place(STALL, Vector2i(8, 3))
	_add(0, Vector2i(6, 3))
	damage.strike(Rect2i(8, 3, 1, 1))
	grid.set_cracked(Vector2i(8, 3), false)  # T2 mends; here the grid is mended by hand
	construction.refresh_routes()
	assert_false(construction.is_stalled(blueprint))
	for i in 400:
		construction.assign_builders()
		for walker in walkers.values():
			walker.advance(0.5)
		construction.advance(0.5)
		if blueprint.built:
			break
	assert_true(blueprint.built)


# --- helpers for A5-A7 ---

## Runs everyone for `seconds` of game time as main does each frame.
func _run(seconds: float, step := 0.5) -> void:
	for i in int(seconds / step):
		for walker in walkers.values():
			walker.advance(step)
		damage.advance(step)
		production.advance(step)
		damage.assign_menders()
		production.assign_repairers()


## Walks the mender of `cell` until they stand at the work cell, no work timed.
func _walk_to_work(cell: Vector2i) -> Wanderer:
	damage.assign_menders()
	var walker: Wanderer = walkers[damage.mender_of(cell)]
	for i in 400:
		if walker.is_working():
			break
		walker.advance(0.1)
	assert_true(walker.is_working(), "the mender got there")
	return walker


## No colonist holds a mending job for a cell that has no order (A6).
func _assert_no_stale_menders() -> void:
	for walker in walkers.values():
		var task: Assignment = walker.tasks.current
		if task and task.mending:
			assert_true(damage.is_ordered(task.mend_cell), "mending %s has an order" % task.mend_cell)


# --- A5: ordering, cancelling, priority (R5) ---

func test_ordering_takes_one_material_per_cracked_cell():
	damage.strike(Rect2i(4, 2, 2, 1))
	var cells: Array[Vector2i] = [Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)]
	assert_eq(damage.order_cost(cells), 2, "(6, 2) is not cracked")
	assert_eq(damage.order(cells), 2)
	assert_eq(stock.amount(Stockpile.Kind.MATERIALS), 28)
	assert_eq(damage.order(cells), 0, "already ordered")
	assert_eq(stock.amount(Stockpile.Kind.MATERIALS), 28)
	assert_eq(damage.priority_of(Vector2i(4, 2)), 3)


func test_an_order_the_stock_cannot_cover_changes_nothing():
	damage.strike(Rect2i(4, 2, 2, 1))
	stock.take(Stockpile.Kind.MATERIALS, 29)
	var cells: Array[Vector2i] = [Vector2i(4, 2), Vector2i(5, 2)]
	assert_eq(damage.order(cells), 0)
	assert_eq(stock.amount(Stockpile.Kind.MATERIALS), 1)
	assert_false(damage.is_ordered(Vector2i(4, 2)))


func test_cancelling_refunds_drops_the_mender_and_loses_the_work():
	_add(0, Vector2i(2, 2))
	damage.strike(Rect2i(4, 2, 1, 1))
	var cells: Array[Vector2i] = [Vector2i(4, 2)]
	damage.order(cells)
	var mender := _walk_to_work(Vector2i(4, 2))
	_run(5.0)
	assert_gt(damage.progress_of(Vector2i(4, 2)), 0.0)
	assert_eq(damage.cancel(cells), 1)
	assert_eq(stock.amount(Stockpile.Kind.MATERIALS), 30, "all back")
	assert_null(mender.tasks.current, "the mender put it down")
	assert_eq(damage.progress_of(Vector2i(4, 2)), 0.0)
	assert_true(grid.is_cracked(Vector2i(4, 2)))
	damage.order(cells)
	assert_eq(damage.progress_of(Vector2i(4, 2)), 0.0, "a new order starts from nothing")
	_assert_no_stale_menders()


func test_changing_the_priority_keeps_the_mender():
	_add(0, Vector2i(2, 2))
	_add(1, Vector2i(3, 3))
	damage.strike(Rect2i(4, 2, 1, 1))
	var cells: Array[Vector2i] = [Vector2i(4, 2)]
	damage.order(cells)
	damage.assign_menders()
	var first := damage.mender_of(Vector2i(4, 2))
	assert_eq(damage.set_priority(cells, 5), 1)
	damage.assign_menders()
	assert_eq(damage.mender_of(Vector2i(4, 2)), first)
	assert_eq(walkers[first].tasks.current.priority, 5)
	assert_eq(damage.set_priority(cells, 9), 0, "outside 1-5")


# --- A6: who mends, and the work (R6, R7) ---

func test_the_nearest_free_colonist_mends_one_at_a_time():
	_add(0, Vector2i(14, 5))
	var near := _add(1, Vector2i(6, 3))
	_add(2, Vector2i(15, 6))
	damage.strike(Rect2i(4, 2, 1, 1))
	damage.order([Vector2i(4, 2)] as Array[Vector2i])
	damage.assign_menders()
	damage.assign_menders()
	assert_eq(damage.mender_of(Vector2i(4, 2)), colony.colonists[1].id)
	assert_eq(near.tasks.current.priority, FloorDamage.MEND_PRIORITY)
	var menders := walkers.values().filter(func(w: Wanderer) -> bool:
		return w.tasks.current != null and w.tasks.current.mending)
	assert_eq(menders.size(), 1, "one person per cell")


func test_stress_does_not_matter_but_more_urgent_work_does():
	var ann := _add(0, Vector2i(3, 3))
	_add(1, Vector2i(14, 5))
	colony.colonists[1].psychology.stress = 95.0
	assert_not_null(board.create(colony.colonists[0].id, Vector2i(2, 5), 4), "ann is busy with a 4")
	damage.strike(Rect2i(4, 2, 1, 1))
	damage.order([Vector2i(4, 2)] as Array[Vector2i])
	damage.assign_menders()
	assert_eq(damage.mender_of(Vector2i(4, 2)), colony.colonists[1].id, "the stressed one, far away")
	assert_false(ann.tasks.current.mending)


func test_fifteen_seconds_beside_it_mend_the_cell():
	_add(0, Vector2i(2, 2))
	damage.strike(Rect2i(4, 2, 1, 1))
	damage.order([Vector2i(4, 2)] as Array[Vector2i])
	var mender := _walk_to_work(Vector2i(4, 2))
	_run(14.5)
	assert_true(grid.is_cracked(Vector2i(4, 2)), "not yet at 14.5 s")
	_run(0.5)
	assert_false(grid.is_cracked(Vector2i(4, 2)), "mended at 15 s")
	assert_true(grid.is_walkable(Vector2i(4, 2)))
	assert_false(damage.is_ordered(Vector2i(4, 2)))
	assert_true(mender.tasks.current == null or not mender.tasks.current.mending, "done")
	_assert_no_stale_menders()


func test_walking_there_does_not_count_and_leaving_keeps_the_work():
	_add(0, Vector2i(14, 5))
	damage.strike(Rect2i(4, 2, 1, 1))
	damage.order([Vector2i(4, 2)] as Array[Vector2i])
	damage.assign_menders()
	var mender: Wanderer = walkers[colony.colonists[0].id]
	mender.advance(1.0)
	damage.advance(1.0)
	assert_eq(damage.progress_of(Vector2i(4, 2)), 0.0, "still walking")
	_walk_to_work(Vector2i(4, 2))
	damage.advance(6.0)
	var done := damage.progress_of(Vector2i(4, 2))
	assert_almost_eq(done, 6.0 / 15.0, 0.001)
	assert_not_null(board.create(colony.colonists[0].id, Vector2i(14, 5), 5), "called away by a 5")
	assert_false(mender.tasks.current.mending, "the 5 takes over at once")
	assert_false(mender.tasks.queued().any(func(t: Assignment) -> bool: return t.mending),
			"the mending job is dropped, not queued (R6)")
	assert_eq(damage.mender_of(Vector2i(4, 2)), -1)
	damage.advance(3.0)
	assert_almost_eq(damage.progress_of(Vector2i(4, 2)), done, 0.001, "kept, none added")
	_assert_no_stale_menders()


# --- A7: integrity back once a strike is mended (R8) ---

func test_integrity_comes_back_when_the_last_crack_of_a_strike_is_mended():
	_add(0, Vector2i(2, 2))
	station.damage(10)
	damage.strike(Rect2i(4, 2, 2, 1))
	damage.order([Vector2i(4, 2), Vector2i(5, 2)] as Array[Vector2i])
	_run(20.0)
	assert_true(grid.is_cracked(Vector2i(4, 2)) != grid.is_cracked(Vector2i(5, 2)), "one of two mended")
	assert_eq(station.integrity, 90, "not until both are")
	_run(40.0)
	assert_eq(damage.cracked_cells().size(), 0)
	assert_eq(station.integrity, 92)


func test_a_broken_facility_holds_the_integrity_back_until_repaired():
	_add(0, Vector2i(2, 2))
	station.damage(10)
	var bay := _built(BAY, Vector2i(5, 2))
	damage.strike(Rect2i(4, 2, 2, 1))  # (4, 2) cracks, the bay breaks
	damage.order([Vector2i(4, 2)] as Array[Vector2i])
	_run(30.0)
	assert_false(grid.is_cracked(Vector2i(4, 2)))
	assert_eq(station.integrity, 90, "the bay is still broken")
	assert_true(production.repair(bay.id))
	_run(60.0)
	assert_false(bay.broken)
	assert_eq(station.integrity, 92)


func test_a_demolished_facility_counts_as_mended():
	station.damage(10)
	var bay := _built(BAY, Vector2i(4, 2))
	damage.strike(Rect2i(4, 2, 1, 1))
	assert_eq(station.integrity, 90)
	assert_true(production.demolish(bay.id))
	damage.advance(0.0)
	assert_eq(station.integrity, 92)


func test_overlapping_strikes_each_give_back_once_mended():
	_add(0, Vector2i(2, 2))
	station.damage(10)
	damage.strike(Rect2i(4, 2, 2, 1))
	damage.strike(Rect2i(5, 2, 2, 1))  # (5, 2) is in both
	damage.order([Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)] as Array[Vector2i])
	_run(90.0)
	assert_eq(damage.cracked_cells().size(), 0)
	assert_eq(station.integrity, 94, "2 for each strike")


func test_a_strike_that_damaged_nothing_gives_back_at_once():
	station.damage(10)
	_built(SHIELD, Vector2i(4, 2))
	var record := damage.strike(Rect2i(1, 1, 1, 1))  # the food point
	assert_true(record.cells.is_empty() and record.facility_ids.is_empty())
	assert_eq(station.integrity, 92)
	damage.strike(Rect2i(4, 2, 2, 2))  # only the shield (not broken, 021 I-decision)
	assert_eq(station.integrity, 94)


func test_integrity_never_comes_back_above_full():
	station.damage(1)
	damage.strike(Rect2i(1, 1, 1, 1))
	assert_eq(station.integrity, Station.FULL_INTEGRITY)


func test_only_someone_doing_something_less_urgent_takes_it():
	var two := _add(0, Vector2i(3, 3))
	var three := _add(1, Vector2i(5, 3))
	assert_not_null(board.create(colony.colonists[0].id, Vector2i(2, 5), 2))
	assert_not_null(board.create(colony.colonists[1].id, Vector2i(6, 5), 3))
	damage.strike(Rect2i(4, 2, 1, 1))
	damage.order([Vector2i(4, 2)] as Array[Vector2i])
	damage.assign_menders()
	assert_eq(damage.mender_of(Vector2i(4, 2)), colony.colonists[0].id, "a 2 gives way to the 3")
	assert_true(two.tasks.current.mending)
	assert_false(three.tasks.current.mending, "a 3 does not")


func test_lowering_the_priority_lets_the_mender_go_to_something_more_urgent():
	_add(0, Vector2i(2, 2))
	damage.strike(Rect2i(4, 2, 1, 1))
	var cells: Array[Vector2i] = [Vector2i(4, 2)]
	damage.order(cells)
	var mender := _walk_to_work(Vector2i(4, 2))
	assert_not_null(board.create(colony.colonists[0].id, Vector2i(2, 5), 2))
	assert_true(mender.tasks.current.mending, "a 2 waits behind the 3")
	assert_eq(mender.tasks.next_priority(), 2)
	damage.set_priority(cells, 1)
	assert_false(mender.tasks.current.mending, "the 2 waiting goes first now")
	assert_eq(damage.mender_of(Vector2i(4, 2)), -1)


func test_a_crack_under_a_blueprint_by_the_wall_can_still_be_mended():
	# A 2x2 bay blueprint in the top-left corner beside the food and water points
	# would leave (3, 1) reachable only from its own cells.
	_add(0, Vector2i(8, 4))
	var blueprint := construction.place(BAY, Vector2i(3, 1))
	assert_not_null(blueprint)
	var bay := _built(BAY, Vector2i(5, 1))  # walls off (4, 1)'s right side
	damage.strike(Rect2i(4, 1, 1, 1))  # cracks (4, 1), under the blueprint
	assert_true(grid.is_cracked(Vector2i(4, 1)))
	damage.order([Vector2i(4, 1)] as Array[Vector2i])
	_run(40.0)
	assert_false(grid.is_cracked(Vector2i(4, 1)), "mended from a blueprint cell beside it")
	assert_false(construction.is_stalled(blueprint))
	assert_not_null(bay)
	stock.add(Stockpile.Kind.MATERIALS, 50)
	for i in 600:
		if blueprint.built:
			break
		construction.assign_builders()
		construction.advance(0.5)
		_run(0.5)
	assert_true(blueprint.built, "and then built as usual (A4)")


func test_a_facility_may_not_wall_in_a_crack():
	# S3 of 021: a crack with no walkable side could never be mended, nor its
	# meteor's integrity given back.
	damage.strike(Rect2i(16, 6, 1, 1))  # the hall's bottom-right corner
	assert_true(grid.is_cracked(Vector2i(16, 6)))
	assert_true(construction.can_place(STALL, Vector2i(15, 6)), "one side closed is fine")
	assert_not_null(_built(STALL, Vector2i(15, 6)))
	assert_false(construction.can_place(STALL, Vector2i(16, 5)), "not the last open side")
	damage.order([Vector2i(16, 6)] as Array[Vector2i])
	_add(0, Vector2i(10, 3))
	_run(40.0)
	assert_false(grid.is_cracked(Vector2i(16, 6)), "mended from its last open side")
