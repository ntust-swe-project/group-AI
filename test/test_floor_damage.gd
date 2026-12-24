extends GutTest

# A1-A4 of docs/specs/features/021-floor-cracks.md: a meteor cracks the floor
# of its square and breaks the facilities it touches (R1, R2); cracked floor
# cannot be walked or built on (R3); a blueprint over a crack is stalled (R4).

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
	stock = Stockpile.new()  # 30 materials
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
	damage = FloorDamage.new(grid, construction, production, station)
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
