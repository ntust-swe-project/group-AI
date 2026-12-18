extends GutTest

# A3, A4 and R7 of docs/specs/features/012-basic-art.md. Written by the agent (Q3).

const ColonistView := preload("res://scenes/colonist_view.gd")
const MainScene := preload("res://scenes/main.tscn")
const STALL := FacilityCatalog.Kind.HYGIENE_STALL
const POD := FacilityCatalog.Kind.SLEEP_POD
const HERE := Vector2i(5, 2)  # where the colonist stands
const FAR := Vector2i(10, 3)  # a cell they would have to walk to

var grid: StationGrid
var ann: Colonist
var walker: Wanderer


# One open room, cells 1..12 x 1..4, as in the logic tests.
func before_each():
	grid = StationGrid.new(Vector2i(14, 6))
	grid.add_room_rect(Rect2i(1, 1, 12, 4))
	ann = Colonist.new(1, "Ann")
	walker = Wanderer.new(grid, HERE)


func _mark() -> ColonistView.Mark:
	return ColonistView.mark_for(ann, walker)


func _build_job(cell: Vector2i) -> Assignment:
	var job := Assignment.new(1, cell, 3)
	job.facility_id = 7
	return job


func _production_job(cell: Vector2i) -> Assignment:
	var job := _build_job(cell)
	job.producing = true
	return job


## Supply work at a facility, as FacilityUse makes it (feature 006).
func _facility_use(cell: Vector2i, need: StringName, waiting: bool) -> Assignment:
	var job := Assignment.new(1, cell, 3, need)
	job.use_facility_id = 7
	job.on_hold = waiting
	return job


# --- A3: which mark ---

func test_no_task_shows_nothing():
	assert_eq(_mark(), ColonistView.Mark.NONE)


func test_no_walker_shows_nothing():
	assert_eq(ColonistView.mark_for(ann, null), ColonistView.Mark.NONE)


func test_incapacitated_shows_down_even_at_a_build_job():
	walker.assign(_build_job(HERE))
	ann.incapacitated = true
	assert_eq(_mark(), ColonistView.Mark.DOWN)


func test_incapacitated_without_a_walker_shows_down():
	ann.incapacitated = true
	assert_eq(ColonistView.mark_for(ann, null), ColonistView.Mark.DOWN)


func test_asleep_at_the_pod_shows_sleeping():
	walker.assign(_facility_use(HERE, &"stamina", false))
	assert_eq(_mark(), ColonistView.Mark.SLEEPING)


func test_queueing_for_a_pod_shows_nothing():
	walker.assign(_facility_use(HERE, &"stamina", true))
	assert_eq(_mark(), ColonistView.Mark.NONE)


func test_at_a_build_job_shows_working():
	walker.assign(_build_job(HERE))
	assert_eq(_mark(), ColonistView.Mark.WORKING)


func test_at_a_production_job_shows_working():
	walker.assign(_production_job(HERE))
	assert_eq(_mark(), ColonistView.Mark.WORKING)


func test_walking_to_a_build_job_shows_nothing():
	walker.assign(_build_job(FAR))
	assert_false(walker.is_at_task(), "still walking")
	assert_eq(_mark(), ColonistView.Mark.NONE)


func test_walking_to_a_pod_shows_nothing():
	walker.assign(_facility_use(FAR, &"stamina", false))
	assert_eq(_mark(), ColonistView.Mark.NONE)


func test_fetching_supplies_shows_nothing():
	walker.assign(Assignment.new(1, HERE, 3, &"hunger"))
	assert_true(walker.is_at_task(), "standing at the supply point")
	assert_eq(_mark(), ColonistView.Mark.NONE)


func test_waiting_for_stock_shows_nothing():
	var job := Assignment.new(1, HERE, 3, &"thirst")
	job.on_hold = true
	walker.assign(job)
	assert_eq(_mark(), ColonistView.Mark.NONE)


func test_using_a_hygiene_stall_shows_nothing():
	walker.assign(_facility_use(HERE, &"relief", false))
	assert_eq(_mark(), ColonistView.Mark.NONE)


func test_a_player_order_shows_nothing():
	walker.assign(Assignment.new(1, HERE, 3))
	assert_eq(_mark(), ColonistView.Mark.NONE)


# The same marks when the logic hands out the jobs itself.

func test_a_builder_from_construction_shows_working_once_there():
	var board := AssignmentBoard.new(grid)
	var construction := Construction.new(grid, board)
	board.register(ann.id, walker)
	construction.place(STALL, Vector2i(8, 2))
	construction.assign_builders()
	assert_true(walker.tasks.current != null and walker.tasks.current.is_build(), "got the build job")
	for step in 40:
		if walker.is_at_task():
			break
		walker.advance(0.25)
	assert_true(walker.is_at_task(), "reached the work cell")
	assert_eq(_mark(), ColonistView.Mark.WORKING)


func test_a_sleeper_from_colonist_care_shows_sleeping():
	var board := AssignmentBoard.new(grid)
	var colony := Colony.new()
	var construction := Construction.new(grid, board)
	var points := SupplyPoints.new({&"hunger": Vector2i(2, 1), &"thirst": Vector2i(4, 1)})
	var care := ColonistCare.new(board, points, colony, null, FacilityUse.new(construction, grid, board))
	var pod := construction.place(POD, Vector2i(6, 1))  # covers (6, 1) and (6, 2), beside HERE
	pod.built = true
	for cell in pod.cells():
		grid.set_blocked(cell, true)
	ann = colony.colonists[0]
	board.register(ann.id, walker)
	care.register(ann, walker)
	ann.physiology.stamina = 20.0
	care.advance(0.0)
	for step in 40:
		if walker.is_at_task():
			break
		care.advance(0.25)
	assert_true(walker.tasks.current != null and walker.tasks.current.is_sleep(), "has a sleep job")
	assert_eq(_mark(), ColonistView.Mark.SLEEPING)


# --- A4: shirt colours ---

func test_the_first_six_shirts_differ():
	for a in range(1, 7):
		for b in range(a + 1, 7):
			assert_ne(Palette.shirt_for(a), Palette.shirt_for(b), "colonists %d and %d" % [a, b])


func test_the_seventh_wears_the_first_colour_again():
	assert_eq(Palette.shirt_for(7), Palette.shirt_for(1))


func test_no_shirt_is_grey():
	for id in range(1, 7):
		assert_ne(Palette.shirt_for(id), Palette.DOWN, "colonist %d" % id)


# --- main scene ---

var main: Node


func _start_main() -> void:
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)


func _views() -> Array:
	return main.get_tree().get_nodes_in_group("colonist_views")


func _view_of(colonist: Colonist) -> Node2D:
	for view in _views():
		if view.colonist == colonist:
			return view
	return null


func _selected_views() -> Array:
	return _views().filter(func(view): return view.selected)


func _click(map_point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = main.station_map.to_global(map_point)
	main._unhandled_input(event)


## A floor cell centre at least 3 cells from every colonist.
func _empty_floor_point() -> Vector2:
	var cell_size: float = main.station_map.CELL_SIZE
	for cell in main.grid.floor_cells():
		var point: Vector2 = main.station_map.cell_to_pixel(Vector2(cell))
		if _views().all(func(view): return view.position.distance_to(point) >= cell_size * 3):
			return point
	fail_test("no empty floor found")
	return Vector2.ZERO


func test_each_colonist_wears_their_own_shirt_all_game():
	_start_main()
	var before := {}
	for colonist in main.colony.colonists:
		before[colonist.id] = _view_of(colonist).body_color()
		assert_eq(before[colonist.id], Palette.shirt_for(colonist.id), colonist.name)
	gut.simulate(main, 30, 0.1)
	for colonist in main.colony.colonists:
		assert_eq(_view_of(colonist).body_color(), before[colonist.id], "%s after a while" % colonist.name)


func test_views_get_their_walker():
	_start_main()
	for view in _views():
		assert_same(view.walker, main.wanderers[view.colonist.id])


# --- R10: text on the map ---

func test_names_have_a_floor_coloured_outline():
	# Found in S3: a name under a colonist beside a facility lies on its dark
	# image. The outline keeps [NAME, FLOOR] true wherever the name lands.
	_start_main()
	assert_has(Palette.TEXT_PAIRS, [Palette.NAME, Palette.FLOOR])
	for view in _views():
		var label: Label = view.get_node("NameLabel")
		assert_eq(label.get_theme_color("font_color"), Palette.NAME)
		assert_eq(label.get_theme_color("font_outline_color"), Palette.FLOOR)
		assert_gt(label.get_theme_constant("outline_size"), 0, "the outline is drawn")


func test_priority_numbers_have_a_floor_coloured_outline():
	# Same for a task number on a supply point's dark image. This checks the
	# setting only; that it is drawn is checked on a screenshot.
	_start_main()
	assert_has(Palette.TEXT_PAIRS, [main.station_map.MARK_COLOR, main.station_map.MARK_HALO_COLOR])
	assert_gt(main.station_map.MARK_HALO_SIZE, 0)


# --- R7: the selection ring ---

func test_nobody_is_selected_at_start():
	_start_main()
	assert_eq(_selected_views().size(), 0)


func test_clicking_a_colonist_selects_only_them():
	_start_main()
	main.clock.paused = true
	var view: Node2D = _views()[0]
	_click(view.position)
	assert_eq(_selected_views(), [view])


func test_clicking_empty_floor_clears_the_selection():
	_start_main()
	main.clock.paused = true
	_click(_views()[0].position)
	_click(_empty_floor_point())
	assert_eq(_selected_views().size(), 0)


func test_clicking_another_colonist_moves_the_selection():
	_start_main()
	main.clock.paused = true
	var first: Node2D = _views()[0]
	var second: Node2D = _views()[1]
	_click(first.position)
	_click(second.position)
	assert_eq(_selected_views(), [second])


func test_no_view_stays_selected_when_the_selected_colonist_dies():
	_start_main()
	var ann_view := _view_of(main.colony.colonists[0])
	var ann_now: Colonist = ann_view.colonist
	main.clock.paused = true
	_click(ann_view.position)
	main.clock.paused = false
	ann_now.physiology.hunger = 0.0
	ann_now.physiology.thirst = 0.0
	gut.simulate(main, 1, 0.1)
	assert_false(main.colony.colonists.has(ann_now), "died")
	assert_eq(_selected_views().size(), 0)
