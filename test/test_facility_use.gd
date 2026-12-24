extends GutTest

# A1, A2, A3, A5, A6, A10 of docs/specs/features/006-facility-use.md: Relief and
# Stamina are refilled at hygiene stalls and sleep pods, one user at a time.

const STALL := FacilityCatalog.Kind.HYGIENE_STALL
const POD := FacilityCatalog.Kind.SLEEP_POD

var grid: StationGrid
var board: AssignmentBoard
var colony: Colony
var construction: Construction
var use: FacilityUse
var care: ColonistCare
var ann: Colonist
var bob: Colonist
var walkers := {}  # colonist id -> Wanderer


# One room (cells 1..12 x 1..4), food and water on the top row as in
# test_colonist_care. No facility until a test builds one.
func before_each():
	grid = StationGrid.new(Vector2i(14, 6))
	grid.add_room_rect(Rect2i(1, 1, 12, 4))
	board = AssignmentBoard.new(grid)
	colony = Colony.new()
	construction = Construction.new(grid, board)
	use = FacilityUse.new(construction, grid, board)
	var points := SupplyPoints.new({&"hunger": Vector2i(2, 1), &"thirst": Vector2i(4, 1)})
	care = ColonistCare.new(board, points, colony, null, use)
	ann = colony.colonists[0]
	bob = colony.colonists[1]
	walkers = {}


func _add(colonist: Colonist, cell: Vector2i) -> Wanderer:
	var walker := Wanderer.new(grid, cell)
	board.register(colonist.id, walker)
	care.register(colonist, walker)
	walkers[colonist.id] = walker
	return walker


## Places `kind` and finishes it at once, as test_production does.
func _built(kind: FacilityCatalog.Kind, origin: Vector2i) -> Facility:
	var facility := construction.place(kind, origin)
	facility.built = true
	for cell in facility.cells():
		grid.set_blocked(cell, true)
	return facility


func _tasks(colonist: Colonist) -> Array[Assignment]:
	var walker: Wanderer = walkers[colonist.id]
	var all := walker.tasks.queued()
	if walker.tasks.current:
		all.push_front(walker.tasks.current)
	return all


func _use_task(colonist: Colonist, need: StringName) -> Assignment:
	for task in _tasks(colonist):
		if task.need == need:
			return task
	return null


func _advance(seconds: float) -> void:
	care.advance(seconds)
	_assert_no_zombies()


## A6: at most one user per facility; every stall or pod task points at a
## facility that exists and is built.
func _assert_no_zombies() -> void:
	var users := {}
	for colonist_id in walkers:
		if not board.walkers().has(colonist_id):
			continue
		var walker: Wanderer = walkers[colonist_id]
		var all := walker.tasks.queued()
		if walker.tasks.current:
			all.push_front(walker.tasks.current)
		for task in all:
			if task.use_facility_id == Assignment.NO_FACILITY:
				continue
			var facility := construction.find(task.use_facility_id)
			assert_true(facility != null and facility.built, "task %d points at a built facility" % task.id)
		var current := walker.tasks.current
		if current and current.use_facility_id != Assignment.NO_FACILITY and not current.on_hold:
			users[current.use_facility_id] = users.get(current.use_facility_id, 0) + 1
	for facility_id in users:
		assert_lte(users[facility_id], 1, "facility %d has one user at most" % facility_id)


# --- A1: no facility, no refill (R1, R2) ---

func test_without_a_stall_low_relief_asks_for_nothing_and_breaks_down():
	_add(ann, Vector2i(11, 4))
	ann.physiology.relief = 20.0
	_advance(0.0)
	assert_null(_use_task(ann, &"relief"), "no stall, no task")
	ann.physiology.relief = 0.0
	_advance(0.0)
	assert_true(ann.incapacitated)


func test_without_a_pod_low_stamina_asks_for_nothing_and_breaks_down():
	_add(ann, Vector2i(11, 4))
	ann.physiology.stamina = 20.0
	_advance(0.0)
	assert_null(_use_task(ann, &"stamina"), "no pod, no task")
	ann.physiology.stamina = 0.0
	_advance(0.0)
	assert_true(ann.incapacitated)


func test_a_facility_finished_later_is_used_on_the_next_advance():
	_add(ann, Vector2i(11, 4))
	ann.physiology.relief = 20.0
	_advance(0.0)
	var stall := _built(STALL, Vector2i(6, 1))
	_advance(0.0)
	var task := _use_task(ann, &"relief")
	assert_not_null(task)
	assert_eq(task.use_facility_id, stall.id)
	assert_eq(task.priority, ColonistCare.SUPPLY_PRIORITY)


func test_a_blueprint_is_not_used():
	_add(ann, Vector2i(11, 4))
	construction.place(STALL, Vector2i(6, 1))
	ann.physiology.relief = 20.0
	_advance(0.0)
	assert_null(_use_task(ann, &"relief"))


func test_the_old_toilet_and_rest_area_cells_take_blueprints():
	var hall := StationGrid.make_hall()
	var hall_construction := Construction.new(hall, AssignmentBoard.new(hall))
	hall_construction.reserve_cells(SupplyPoints.new().cells())
	# The 36 x 20 hall's cells for them (feature 015).
	assert_true(hall_construction.can_place(STALL, Vector2i(27, 10)), "where the toilet was")
	assert_true(hall_construction.can_place(STALL, Vector2i(18, 5)), "where the rest area was")
	assert_false(hall_construction.can_place(STALL, SupplyPoints.HALL_CELLS[&"thirst"]), "water is still kept clear")


# --- A2: which stall, and five seconds (R3, R5) ---

func test_the_nearest_stall_stands_next_to_it():
	_built(STALL, Vector2i(3, 2))
	var near := _built(STALL, Vector2i(10, 2))
	_add(ann, Vector2i(11, 4))
	ann.physiology.relief = 20.0
	_advance(0.0)
	var task := _use_task(ann, &"relief")
	assert_eq(task.use_facility_id, near.id)
	var gap: Vector2i = task.cell - near.origin
	assert_eq(absi(gap.x) + absi(gap.y), 1, "stands on a side of the stall")


func test_a_busy_near_stall_sends_her_to_a_free_far_one():
	var far := _built(STALL, Vector2i(3, 2))
	var near := _built(STALL, Vector2i(10, 2))
	_add(bob, Vector2i(10, 3))
	bob.physiology.relief = 20.0
	_advance(0.0)
	assert_eq(use.user_of(near.id), bob.id, "Bob uses the near one")
	_add(ann, Vector2i(11, 4))
	ann.physiology.relief = 20.0
	_advance(0.0)
	assert_eq(_use_task(ann, &"relief").use_facility_id, far.id)


func test_with_every_stall_busy_she_goes_to_the_nearest():
	var near := _built(STALL, Vector2i(10, 2))
	_add(bob, Vector2i(10, 3))
	bob.physiology.relief = 20.0
	_advance(0.0)
	var far := _built(STALL, Vector2i(3, 2))
	var carl: Colonist = colony.colonists[2]
	_add(carl, Vector2i(3, 3))
	carl.physiology.relief = 20.0
	_advance(0.0)
	assert_eq(use.user_of(far.id), carl.id)
	_add(ann, Vector2i(11, 4))
	ann.physiology.relief = 20.0
	_advance(0.0)
	assert_eq(_use_task(ann, &"relief").use_facility_id, near.id)


func test_using_a_stall_takes_five_seconds_and_refills_relief():
	_built(STALL, Vector2i(6, 1))
	_add(ann, Vector2i(6, 2))
	ann.physiology.relief = 20.0
	_advance(0.0)
	_advance(4.9)
	assert_lt(ann.physiology.relief, Physiology.LOW, "not yet")
	_advance(0.2)
	assert_eq(ann.physiology.relief, Physiology.FULL)
	assert_null(_use_task(ann, &"relief"), "done and gone")


# --- A3: one at a time, first asked first (R4) ---

func _two_at_one_stall() -> Facility:
	var stall := _built(STALL, Vector2i(6, 1))
	_add(ann, Vector2i(5, 1))
	_add(bob, Vector2i(7, 1))
	ann.physiology.relief = 20.0
	bob.physiology.relief = 20.0
	_advance(0.0)
	return stall


func test_the_first_to_ask_uses_it_and_the_other_waits():
	var stall := _two_at_one_stall()
	assert_lt(_use_task(ann, &"relief").id, _use_task(bob, &"relief").id, "Ann asked first")
	assert_eq(use.user_of(stall.id), ann.id)
	assert_eq(use.waiting_at(stall.id), [bob.id] as Array[int])
	_advance(4.0)
	assert_true(_use_task(bob, &"relief").on_hold, "Bob still waits")
	_advance(1.1)
	assert_eq(ann.physiology.relief, Physiology.FULL)
	assert_eq(use.user_of(stall.id), bob.id, "Bob's turn as soon as Ann is done")
	_advance(5.1)
	assert_eq(bob.physiology.relief, Physiology.FULL)


func test_waiting_in_line_is_work():
	_two_at_one_stall()
	_advance(3.0)
	assert_lt(bob.physiology.stamina, Physiology.FULL)
	assert_gt(bob.psychology.stress, 0.0)


func test_a_user_called_away_lets_the_next_one_in():
	var stall := _two_at_one_stall()
	var order := board.create(ann.id, Vector2i(11, 4), 5)  # above supply's 4 (023 R5)
	assert_same(walkers[ann.id].tasks.current, order)
	_advance(0.0)
	assert_eq(use.user_of(stall.id), bob.id)
	assert_true(_use_task(ann, &"relief").on_hold, "Ann's use waits its turn again")


func test_someone_waiting_goes_to_drink_first_then_comes_back():
	var stall := _two_at_one_stall()
	bob.physiology.thirst = 20.0
	_advance(0.0)
	assert_eq(walkers[bob.id].tasks.current.need, &"thirst", "does not stand in line thirsty")
	assert_true(_use_task(bob, &"relief").on_hold, "the stall waits in his queue")
	for i in 200:
		_advance(0.1)
	# Both were refilled and have been falling again since.
	assert_gt(bob.physiology.thirst, 90.0, "drank")
	assert_gt(bob.physiology.relief, 90.0, "came back and used the stall")
	assert_null(_use_task(bob, &"relief"))
	assert_eq(use.user_of(stall.id), FacilityUse.NO_ONE)


func test_someone_waiting_does_not_leave_for_another_line():
	var stall := _two_at_one_stall()
	_built(POD, Vector2i(10, 1))
	_built(POD, Vector2i(11, 1))
	walkers[ann.id].tasks.current.priority = 3  # Ann keeps the stall
	bob.physiology.stamina = 20.0
	_advance(0.0)
	assert_eq(walkers[bob.id].tasks.current.need, &"relief", "stays in the stall's line")
	assert_eq(use.waiting_at(stall.id), [bob.id] as Array[int])


func test_stepping_aside_skips_another_line_queued_first():
	# Bob's queue: a sleep (another line) before a drink. He goes to drink.
	var stall := _two_at_one_stall()
	_built(POD, Vector2i(10, 1))
	var carl: Colonist = colony.colonists[2]
	_add(carl, Vector2i(9, 1))
	carl.physiology.stamina = 20.0
	_advance(0.0)  # Carl takes the only pod
	bob.physiology.stamina = 20.0
	_advance(0.0)
	bob.physiology.thirst = 20.0
	_advance(0.0)
	assert_eq(walkers[bob.id].tasks.current.need, &"thirst", "not the pod's line")
	assert_true(use.waiting_at(stall.id).is_empty(), "stepped out of the stall's line to drink")
	assert_not_null(_use_task(bob, &"relief"), "still holds his place for the stall")


func test_with_only_other_lines_and_routine_orders_he_keeps_his_place():
	# Both lines busy, an order queued: stepping aside must reach the order,
	# never bounce between the two lines.
	var stall := _two_at_one_stall()
	_built(POD, Vector2i(10, 1))
	var carl: Colonist = colony.colonists[2]
	_add(carl, Vector2i(9, 1))
	carl.physiology.stamina = 20.0
	_advance(0.0)
	bob.physiology.stamina = 20.0
	_advance(0.0)
	var order := board.create(bob.id, Vector2i(11, 4), 2)
	_advance(0.0)
	assert_same(walkers[bob.id].tasks.current, order)
	for i in 5:
		_advance(0.1)
		assert_true(walkers[bob.id].tasks.current == order, "keeps going to the order")


func test_the_line_counts_everyone_headed_there_but_the_user():
	var stall := _two_at_one_stall()
	assert_eq(use.line_length(stall.id), 1, "Bob waits by it; Ann uses it")
	var carl: Colonist = colony.colonists[2]
	_add(carl, Vector2i(12, 4))
	carl.physiology.relief = 20.0
	_advance(0.0)
	assert_eq(use.line_length(stall.id), 2, "Carl is on his way")
	bob.physiology.thirst = 20.0
	_advance(0.0)
	assert_eq(walkers[bob.id].tasks.current.need, &"thirst")
	assert_eq(use.line_length(stall.id), 2, "Bob, off drinking, still holds a place")


func test_the_user_is_not_pulled_out_by_other_work():
	# Only waiting steps aside; once her turn has started she finishes.
	var stall := _built(STALL, Vector2i(6, 1))
	_add(ann, Vector2i(5, 1))
	ann.physiology.relief = 20.0
	_advance(0.0)
	ann.physiology.thirst = 20.0
	_advance(1.0)
	assert_eq(use.user_of(stall.id), ann.id)


# --- A5: demolishing (R8) ---

func test_demolishing_cancels_the_user_and_the_waiting_in_that_call():
	var stall := _two_at_one_stall()
	assert_true(construction.demolish(stall.id))
	assert_null(_use_task(ann, &"relief"))
	assert_null(_use_task(bob, &"relief"))
	_assert_no_zombies()


func test_after_demolishing_they_go_to_another_stall():
	var stall := _two_at_one_stall()
	var other := _built(STALL, Vector2i(11, 3))
	construction.demolish(stall.id)
	_advance(0.0)
	assert_eq(_use_task(ann, &"relief").use_facility_id, other.id)
	assert_eq(_use_task(bob, &"relief").use_facility_id, other.id)


func test_demolishing_leaves_other_tasks_alone():
	var stall := _two_at_one_stall()
	ann.physiology.thirst = 20.0
	_advance(0.0)
	construction.demolish(stall.id)
	assert_not_null(_use_task(ann, &"thirst"))


# --- A6: a breakdown leaves nothing behind ---

func test_a_user_who_breaks_down_frees_the_stall():
	var stall := _two_at_one_stall()
	ann.psychology.stress = 100.0
	_advance(0.0)
	assert_true(ann.incapacitated)
	assert_eq(use.user_of(stall.id), bob.id)


# --- A10: tired colonists asking at once spread over the free ones (R3, 2026-12-17 fix) ---

## Three pods along the top wall; the one at (10, 1) is nearest to everyone.
func _three_pods() -> Array[Facility]:
	return [_built(POD, Vector2i(2, 1)), _built(POD, Vector2i(6, 1)), _built(POD, Vector2i(10, 1))] as Array[Facility]


func test_three_tired_colonists_take_three_pods():
	var pods := _three_pods()
	var carl: Colonist = colony.colonists[2]
	for pair in [[ann, Vector2i(11, 4)], [bob, Vector2i(12, 4)], [carl, Vector2i(12, 3)]]:
		_add(pair[0], pair[1])
		pair[0].physiology.stamina = 20.0
	_advance(0.0)
	var picked := [ann, bob, carl].map(
		func(c: Colonist) -> int: return _use_task(c, &"stamina").use_facility_id)
	picked.sort()
	var ids := pods.map(func(f: Facility) -> int: return f.id)
	ids.sort()
	assert_eq(picked, ids, "one pod each, not all at the nearest")
	for second in 30:
		_advance(1.0)
	for pod in pods:
		assert_ne(use.user_of(pod.id), FacilityUse.NO_ONE, "every pod has a sleeper")
		assert_eq(use.line_length(pod.id), 0, "and nobody waits")
	for second in 90:
		_advance(1.0)
	for colonist in [ann, bob, carl]:
		assert_false(colonist.incapacitated)
		assert_gt(colonist.physiology.stamina, 90.0, "%s slept" % colonist.name)


func test_two_colonists_needing_a_stall_take_two_stalls():
	var near := _built(STALL, Vector2i(10, 2))
	var far := _built(STALL, Vector2i(3, 2))
	_add(ann, Vector2i(11, 4))
	_add(bob, Vector2i(12, 4))
	ann.physiology.relief = 20.0
	bob.physiology.relief = 20.0
	_advance(0.0)
	assert_eq(_use_task(ann, &"relief").use_facility_id, near.id, "the first to ask gets the near one")
	assert_eq(_use_task(bob, &"relief").use_facility_id, far.id, "the other goes to the free far one")
	for second in 12:
		_advance(0.5)
		if use.user_of(far.id) == bob.id:
			break
	assert_eq(use.user_of(far.id), bob.id, "Bob uses the far one")
	assert_eq(use.line_length(near.id) + use.line_length(far.id), 0, "nobody waits")
	_advance(6.0)
	assert_eq(ann.physiology.relief, Physiology.FULL)
	assert_eq(bob.physiology.relief, Physiology.FULL)


func test_someone_off_doing_other_work_first_still_occupies_the_pod():
	var pods := _three_pods()
	_add(bob, Vector2i(11, 4))
	bob.physiology.stamina = 20.0
	_advance(0.0)
	assert_eq(_use_task(bob, &"stamina").use_facility_id, pods[2].id)
	board.create(bob.id, Vector2i(12, 4), 4)  # pushed aside: the pod task waits in his queue
	assert_eq(use.line_length(pods[2].id), 1)
	_add(ann, Vector2i(11, 3))
	ann.physiology.stamina = 20.0
	_advance(0.0)
	assert_ne(_use_task(ann, &"stamina").use_facility_id, pods[2].id, "Bob still counts")


func test_a_fourth_with_every_pod_occupied_queues_at_the_nearest():
	var pods := _three_pods()
	var carl: Colonist = colony.colonists[2]
	var dee := colony.add_colonist()
	for pair in [[ann, Vector2i(1, 4)], [bob, Vector2i(5, 4)], [carl, Vector2i(9, 4)]]:
		_add(pair[0], pair[1])
		pair[0].physiology.stamina = 20.0
	_advance(0.0)
	_add(dee, Vector2i(12, 4))
	dee.physiology.stamina = 20.0
	_advance(0.0)
	assert_eq(_use_task(dee, &"stamina").use_facility_id, pods[2].id, "all occupied: the nearest")
	for second in 20:
		_advance(1.0)
	assert_eq(use.user_of(pods[2].id), carl.id, "Carl sleeps there")
	assert_eq(use.waiting_at(pods[2].id), [dee.id] as Array[int], "and Dee waits her turn by it")
