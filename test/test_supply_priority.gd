extends GutTest

# A6 of docs/specs/features/023-production-rate.md: supply work (priority 4)
# cuts into a job of priority 3, so a producer whose facility is set to 3 goes
# to drink instead of working until they break down (R5).

const MainScene := preload("res://scenes/main.tscn")
const FAB := FacilityCatalog.Kind.FABRICATOR

var main: Node


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)
	main.clock.paused = true


## A floor cell at least 3 cells from every colonist where `kind` fits.
func _free_spot(kind: FacilityCatalog.Kind) -> Vector2i:
	for cell in main.grid.walkable_cells():
		var clear := true
		for walker in main.wanderers.values():
			if Vector2(walker.cell).distance_to(Vector2(cell)) < 3.0:
				clear = false
		if clear and main.construction.can_place(kind, cell):
			return cell
	fail_test("no free spot")
	return Vector2i.ZERO


## A finished facility, faked the way Construction finishes one.
func _built(kind: FacilityCatalog.Kind) -> Facility:
	var facility: Facility = main.construction.place(kind, _free_spot(kind))
	facility.built = true
	for cell in facility.cells():
		main.grid.set_blocked(cell, true)
	return facility


func _step(seconds: float) -> void:
	main.clock.paused = false
	gut.simulate(main, 1, seconds)
	main.clock.paused = true


func test_supply_work_is_priority_4():
	assert_eq(ColonistCare.SUPPLY_PRIORITY, 4)


func test_a_producer_at_priority_3_stops_to_drink():
	var fab := _built(FAB)
	assert_true(main.production.set_priority(fab.id, 3))
	var guard := 0
	while main.production.producer_of(fab.id) == -1 and guard < 200:
		_step(0.25)
		guard += 1
	var producer_id: int = main.production.producer_of(fab.id)
	assert_ne(producer_id, -1, "someone took the job")
	var colonist: Colonist
	for c in main.colony.colonists:
		if c.id == producer_id:
			colonist = c
	colonist.physiology.thirst = 25.0  # under LOW (30): asks for water
	_step(0.05)
	var task: Assignment = main.wanderers[producer_id].tasks.current
	assert_not_null(task)
	assert_eq(task.need, &"thirst", "the supply cuts into the priority-3 job")
	assert_ne(main.production.producer_of(fab.id), producer_id, "the job was put down")
	guard = 0
	while colonist.physiology.thirst < 90.0 and guard < 400:
		_step(0.25)
		guard += 1
	assert_gt(colonist.physiology.thirst, 90.0, "drank instead of working on")
	assert_false(colonist.incapacitated)
