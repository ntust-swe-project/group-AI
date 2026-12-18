extends GutTest

# A5 of docs/specs/features/011-repair.md (wiring): the facility panel while a
# facility is broken, under repair and repaired; the repair priority; 取消修理;
# the repair job in a colonist's list; main handing out repairers (R2, R4, R5).

const MainScene := preload("res://scenes/main.tscn")
const FAB := FacilityCatalog.Kind.FABRICATOR
const MATERIALS := Stockpile.Kind.MATERIALS

var main: Node
var hud: CanvasLayer


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)
	main.clock.paused = true
	hud = main.get_node("Hud")
	main.stockpile.add(MATERIALS, 50)


## A fabricator, finished and broken down, at least 4 cells from everyone.
func _broken_fabricator() -> Facility:
	var spot := Vector2i.ZERO
	for cell in main.grid.walkable_cells():
		if main.construction.can_place(FAB, cell) and main.wanderers.values().all(
				func(w: Wanderer) -> bool: return Vector2(w.cell).distance_to(Vector2(cell)) >= 4.0):
			spot = cell
			break
	var fab: Facility = main.construction.place(FAB, spot)
	fab.built = true
	for cell in fab.cells():
		main.grid.set_blocked(cell, true)
	assert_true(main.production.break_down(fab.id))
	return fab


func _node(name: String) -> Control:
	return hud.get_node("%" + name)


## Shows a broken fabricator and presses 修理.
func _ordered() -> Facility:
	return _order(_broken_fabricator())


func _order(fab: Facility) -> Facility:
	hud.show_facility(fab.id)
	_node("FacilityRepair").pressed.emit()
	assert_true(fab.repair_ordered)
	return fab


func test_ordering_shows_progress_priority_and_cancel():
	var fab := _broken_fabricator()
	var materials: int = main.stockpile.amount(MATERIALS)
	_order(fab)
	assert_eq(main.stockpile.amount(MATERIALS), materials - 10)
	assert_eq(_node("FacilityState").text, "修理中 0%")
	assert_false(_node("FacilityRepair").visible, "ordered once")
	assert_true(_node("FacilityCancelRepair").visible)
	assert_eq((_node("FacilityCancelRepair") as Button).text, "取消修理")
	assert_true(_node("PriorityRow").visible)
	var picker: OptionButton = _node("FacilityPriority")
	assert_eq(picker.get_selected_id(), 3, "the repair's priority, not production's 2")
	assert_false(_node("FacilityPause").visible)
	assert_true(_node("FacilityDemolish").visible)
	assert_false(_node("FacilityCancel").visible, "that one is for blueprints")
	assert_true(fab.broken)


func test_the_progress_follows_the_work():
	var fab := _ordered()
	fab.repair_done = Production.REPAIR_SECONDS / 2.0
	await wait_process_frames(2)
	assert_eq(_node("FacilityState").text, "修理中 50%")


func test_picking_a_priority_changes_the_repair_priority_only():
	var fab := _ordered()
	var picker: OptionButton = _node("FacilityPriority")
	picker.select(picker.get_item_index(5))
	picker.item_selected.emit(picker.get_item_index(5))
	assert_eq(fab.repair_priority, 5)
	assert_eq(fab.production_priority, Production.DEFAULT_PRIORITY, "production's is untouched")


func test_cancel_repair_gives_ten_back_and_shows_broken_again():
	var fab := _broken_fabricator()
	var materials: int = main.stockpile.amount(MATERIALS)
	_order(fab)
	_node("FacilityCancelRepair").pressed.emit()
	assert_false(fab.repair_ordered)
	assert_eq(main.stockpile.amount(MATERIALS), materials)
	assert_string_contains(_node("MaterialsLabel").text, "材料 %d" % materials)
	assert_eq(_node("FacilityState").text, "故障")
	assert_true(_node("FacilityRepair").visible)
	assert_false((_node("FacilityRepair") as Button).disabled)
	assert_false(_node("FacilityCancelRepair").visible)
	assert_false(_node("PriorityRow").visible)


func test_the_panel_lays_out_again_when_the_order_changes_elsewhere():
	var fab := _broken_fabricator()
	hud.show_facility(fab.id)
	main.production.repair(fab.id)
	await wait_process_frames(2)
	assert_eq(_node("FacilityState").text, "修理中 0%")
	assert_true(_node("FacilityCancelRepair").visible)
	main.production.cancel_repair(fab.id)
	await wait_process_frames(2)
	assert_eq(_node("FacilityState").text, "故障")
	assert_false(_node("FacilityCancelRepair").visible)


func test_main_hands_out_a_repairer_and_the_repair_finishes():
	var fab := _ordered()
	main.clock.paused = false
	main._process(0.1)
	var repairer: int = main.production.repairer_of(fab.id)
	assert_ne(repairer, -1, "handed out in the frame")
	main.clock.speed = DayClock.MAX_SPEED
	for i in 600:
		if not fab.broken:
			break
		main._process(0.1)
	assert_false(fab.broken, "repaired in the game loop")
	await wait_process_frames(2)
	assert_string_starts_with(_node("FacilityState").text, "生產 材料")
	assert_false(_node("FacilityCancelRepair").visible)
	assert_true(_node("FacilityPause").visible)


func test_the_repair_job_is_listed_without_a_cancel_button():
	var fab := _ordered()
	main.clock.paused = false
	main._process(0.1)
	var id: int = main.production.repairer_of(fab.id)
	assert_ne(id, -1)
	var colonist: Colonist = main.colony.colonists.filter(func(c): return c.id == id)[0]
	hud.show_colonist(colonist, main.wanderers[id].tasks)
	hud._process(0.0)
	assert_string_contains(hud.info_tasks_text(), "修理 製造站 · 優先度 3")
	assert_eq(_node("InfoTasks").find_children("*", "Button", true, false).size(), 0)
