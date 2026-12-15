extends GutTest

# A8, A9 of docs/specs/features/006-facility-use.md (wiring): main hands
# FacilityUse to ColonistCare; the queue names the stall or pod; the facility
# panel shows who uses it and how many wait (R1, R2, R9).

const MainScene := preload("res://scenes/main.tscn")
const STALL := FacilityCatalog.Kind.HYGIENE_STALL
const POD := FacilityCatalog.Kind.SLEEP_POD

var main: Node
var hud: CanvasLayer


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)
	main.clock.paused = true
	hud = main.get_node("Hud")


func _click(cell: Vector2i) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = main.station_map.to_global(main.station_map.cell_to_pixel(Vector2(cell)))
	main._unhandled_input(event)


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


func _first_colonist() -> Colonist:
	return main.colony.colonists[0]


func _step(seconds: float) -> void:
	main.clock.paused = false
	gut.simulate(main, 1, seconds)
	main.clock.paused = true


func test_main_sends_a_low_colonist_to_a_built_stall():
	var stall := _built(STALL)
	var ann := _first_colonist()
	ann.physiology.relief = 20.0
	_step(0.01)
	var task: Assignment = main.wanderers[ann.id].tasks.current
	assert_not_null(task)
	assert_eq(task.use_facility_id, stall.id)


func test_main_sends_a_tired_colonist_to_a_built_pod():
	var pod := _built(POD)
	var ann := _first_colonist()
	ann.physiology.stamina = 20.0
	_step(0.01)
	var task: Assignment = main.wanderers[ann.id].tasks.current
	assert_not_null(task)
	assert_eq(task.use_facility_id, pod.id)


func test_without_a_stall_nothing_is_asked():
	var ann := _first_colonist()
	ann.physiology.relief = 20.0
	_step(0.01)
	assert_null(main.wanderers[ann.id].tasks.current, "no toilet to go to any more")


func test_the_queue_names_the_stall_and_the_pod():
	_built(STALL)
	_built(POD)
	var ann := _first_colonist()
	ann.physiology.relief = 20.0
	ann.physiology.stamina = 20.0
	_step(0.01)
	hud.show_colonist(ann, main.wanderers[ann.id].tasks)
	gut.simulate(main, 1, 0.0)
	var text: String = hud.info_tasks_text()
	assert_string_contains(text, "前往衛生艙 · 優先度 3")
	assert_string_contains(text, "前往睡眠艙 · 優先度 3")
	await get_tree().process_frame  # let the old task rows free before GUT counts orphans


func test_the_stall_panel_shows_its_user_and_the_line():
	var stall := _built(STALL)
	_click(stall.origin)
	assert_eq(hud.get_node("%InfoTitle").text, "設施")
	assert_eq(hud.get_node("%FacilityState").text, "使用中：無 · 排隊 0 人")
	assert_true(hud.get_node("%FacilityDemolish").visible)
	assert_false(hud.get_node("%PriorityRow").visible, "no priority: nobody is sent to it")
	# Put two colonists by it, both in need: one uses it, the other waits.
	var spots: Array[Vector2i] = []
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if main.grid.is_walkable(stall.origin + side):
			spots.append(stall.origin + side)
	var first: Colonist = main.colony.colonists[0]
	var second: Colonist = main.colony.colonists[1]
	for pair in [[first, spots[0]], [second, spots[1]]]:
		main.wanderers[pair[0].id].move_to(pair[1])
		pair[0].physiology.relief = 20.0
	main.care.advance(0.0)
	gut.simulate(main, 1, 0.0)
	assert_eq(hud.get_node("%FacilityState").text, "使用中：%s · 排隊 1 人" % first.name)


func test_the_map_no_longer_marks_a_toilet_or_rest_area():
	var labels: Dictionary = main.station_map.supply_labels()
	assert_false(labels.values().has("廁"))
	assert_false(labels.values().has("休"))
