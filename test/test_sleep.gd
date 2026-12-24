extends GutTest

# A4 of docs/specs/features/006-facility-use.md: sleeping in a sleep pod (R6, R7).

const POD := FacilityCatalog.Kind.SLEEP_POD

var grid: StationGrid
var board: AssignmentBoard
var colony: Colony
var construction: Construction
var care: ColonistCare
var ann: Colonist
var walker: Wanderer


# The pod covers (6, 1) and (6, 2); Ann starts at its side.
func before_each():
	grid = StationGrid.new(Vector2i(14, 6))
	grid.add_room_rect(Rect2i(1, 1, 12, 4))
	board = AssignmentBoard.new(grid)
	colony = Colony.new()
	construction = Construction.new(grid, board)
	var points := SupplyPoints.new({&"hunger": Vector2i(2, 1), &"thirst": Vector2i(4, 1)})
	care = ColonistCare.new(board, points, colony, null, FacilityUse.new(construction, grid, board))
	var pod := construction.place(POD, Vector2i(6, 1))
	pod.built = true
	for cell in pod.cells():
		grid.set_blocked(cell, true)
	ann = colony.colonists[0]
	walker = Wanderer.new(grid, Vector2i(5, 1))
	board.register(ann.id, walker)
	care.register(ann, walker)


func _sleep_task() -> Assignment:
	var all := walker.tasks.queued()
	if walker.tasks.current:
		all.push_front(walker.tasks.current)
	for task in all:
		if task.is_sleep():
			return task
	return null


func _fall_asleep(stamina: float) -> void:
	ann.physiology.stamina = stamina
	care.advance(0.0)
	assert_true(_sleep_task() != null and not _sleep_task().on_hold, "asleep")


func test_empty_to_full_takes_a_third_of_a_day():
	assert_almost_eq(FacilityUse.sleep_per_second() * DayClock.SECONDS_PER_DAY / 3.0, Physiology.FULL, 0.001)


func test_sleeping_refills_stamina_over_time_then_wakes():
	_fall_asleep(20.0)
	care.advance(40.0)
	assert_almost_eq(ann.physiology.stamina, 60.0, 0.01, "climbs while asleep")
	assert_not_null(_sleep_task(), "still asleep")
	care.advance(39.0)
	assert_not_null(_sleep_task(), "79 of 80 points")
	care.advance(1.1)
	assert_eq(ann.physiology.stamina, Physiology.FULL)
	assert_null(_sleep_task(), "woke up, done and gone")


func test_sleeping_is_not_work():
	_fall_asleep(20.0)
	ann.psychology.stress = 50.0
	care.advance(10.0)
	assert_lt(ann.psychology.stress, 50.0, "Stress eases")
	assert_almost_eq(ann.physiology.stamina, 30.0, 0.01, "nothing wears it down")


func test_walking_to_the_pod_is_work():
	walker = Wanderer.new(grid, Vector2i(12, 4))
	board.register(ann.id, walker)
	care.register(ann, walker)
	ann.physiology.stamina = 20.0
	care.advance(0.0)
	care.advance(1.0)
	assert_lt(ann.physiology.stamina, 20.0)


func test_waiting_by_a_busy_pod_is_not_work():
	_fall_asleep(20.0)
	var bob: Colonist = colony.colonists[1]
	var bobs := Wanderer.new(grid, Vector2i(7, 1))
	board.register(bob.id, bobs)
	care.register(bob, bobs)
	bob.physiology.stamina = 20.0
	bob.psychology.stress = 50.0
	care.advance(0.0)
	assert_true(bobs.tasks.current.on_hold, "Bob waits: Ann is asleep")
	care.advance(10.0)
	assert_eq(bob.physiology.stamina, 20.0, "waiting does not wear him down")
	assert_lt(bob.psychology.stress, 50.0)


func test_an_urgent_order_wakes_her_and_she_keeps_what_she_gained():
	_fall_asleep(20.0)
	care.advance(30.0)
	var order := board.create(ann.id, Vector2i(11, 4), 5)  # above supply's 4 (023 R5)
	assert_same(walker.tasks.current, order, "woken up")
	care.advance(0.0)
	assert_almost_eq(ann.physiology.stamina, 50.0, 0.01, "kept")
	var sleep := _sleep_task()
	assert_not_null(sleep, "back in the queue")
	assert_true(sleep.on_hold, "waits its turn again")


func test_after_the_order_she_goes_back_to_sleep():
	_fall_asleep(20.0)
	care.advance(30.0)
	board.create(ann.id, Vector2i(11, 4), 5)  # above supply's 4 (023 R5)
	for i in 300:
		care.advance(0.1)
	assert_not_null(_sleep_task())
	assert_same(walker.tasks.current, _sleep_task(), "back to the pod")
	assert_false(_sleep_task().on_hold, "asleep again")
	for i in 1000:
		care.advance(0.1)
	assert_eq(ann.physiology.stamina, Physiology.FULL)
	assert_null(_sleep_task())


func test_a_routine_order_does_not_wake_her():
	_fall_asleep(20.0)
	var sleep := walker.tasks.current
	board.create(ann.id, Vector2i(11, 4), 2)
	assert_same(walker.tasks.current, sleep)
