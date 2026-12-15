extends GutTest

# A5, A6 of docs/specs/features/008-events.md in scenes/main.tscn: the game
# stands still while an event is on screen (R3, R4), a newcomer joins the map
# (R6), the order with meteors (R8) and the debug button (R9).

const MainScene := preload("res://scenes/main.tscn")
const DAY := DayClock.SECONDS_PER_DAY

var main: Node
var hud: Node
var panel: Control


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	hud = main.get_node("Hud")
	panel = main.get_node("Overlay/EventPanel")


func _press(button: String) -> void:
	hud.get_node("%" + button).pressed.emit()


func _choice(prefix: String) -> Button:
	for button in panel.get_node("%Choices").get_children():
		if button.text.begins_with(prefix):
			return button
	fail_test("no choice " + prefix)
	return null


func _show(event: Event) -> void:
	main._show_event(event)


## Recruit pinned to its healthy outcome.
func _sure_recruit() -> Event:
	var event := EventCatalog.recruit(main.colony)
	event.choices[0].outcomes[0].chance = 100
	event.choices[0].outcomes[1].chance = 0
	return event


func _state() -> Array:
	return [main.clock.day, main.clock.fraction_of_day(), main.station.integrity,
		main.colony.colonists.map(func(c: Colonist) -> float: return c.physiology.hunger)]


# --- A5: the game stands still while an event is open (R3, R4) ---

func test_the_debug_button_shows_an_event_with_its_choices():
	main.start_game()
	_press("TriggerEventButton")
	assert_true(panel.visible)
	assert_true(panel.get_node("%Title").text in ["有人請求加入", "漂流補給艙"])
	assert_between(panel.get_node("%Choices").get_child_count(), 2, 3)
	assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_STOP, "nothing underneath can be clicked")


func test_nothing_moves_from_the_event_until_continue():
	main.start_game()
	gut.simulate(main, 5, 1.0)
	_show(_sure_recruit())
	var before := _state()
	gut.simulate(main, 20, DAY * 0.05)
	assert_eq(_state(), before, "frozen while choosing")
	_choice("拒絕").pressed.emit()
	assert_true(panel.get_node("%Result").visible)
	assert_true(panel.get_node("%ContinueButton").visible)
	assert_false(panel.get_node("%Choices").visible)
	gut.simulate(main, 20, DAY * 0.05)
	assert_eq(_state(), before, "still frozen on the result")
	panel.get_node("%ContinueButton").pressed.emit()
	assert_false(panel.visible)
	gut.simulate(main, 1, 1.0)
	assert_gt(main.clock.fraction_of_day(), before[1], "time runs again")


func test_building_and_production_wait_for_the_event_too():
	main.start_game()
	var bay: Facility = main.construction.place(FacilityCatalog.Kind.HYDROPONICS_BAY,
			StationGrid.DEFAULT_HALL_SIZE / 2 + Vector2i(4, 4))
	for i in 20:
		gut.simulate(main, 5, 0.5)
		if main.construction.progress_of(bay.id) > 0.0:
			break
	assert_gt(main.construction.progress_of(bay.id), 0.0)
	_show(_sure_recruit())
	var progress: float = main.construction.progress_of(bay.id)
	gut.simulate(main, 20, 1.0)
	assert_eq(main.construction.progress_of(bay.id), progress)


func test_a_choice_that_cannot_be_paid_is_greyed_out():
	main.start_game()
	main.stockpile.take(Stockpile.Kind.MATERIALS, 30)
	_show(EventCatalog.supply_pod(main.colony, main.stockpile, RandomNumberGenerator.new()))
	assert_true(_choice("遙控").disabled)
	assert_false(_choice("放棄").disabled)


func test_a_taken_in_newcomer_joins_the_map_walks_and_takes_orders():
	main.start_game()
	_show(_sure_recruit())
	_choice("收留").pressed.emit()
	assert_eq(main.colony.colonists.size(), 4)
	var newcomer: Colonist = main.colony.colonists.back()
	assert_true(main.wanderers.has(newcomer.id))
	assert_eq(main.get_tree().get_nodes_in_group("colonist_views").size(), 4)
	assert_true(main.board.walkers().has(newcomer.id), "can be given orders")
	panel.get_node("%ContinueButton").pressed.emit()
	var start: Vector2 = main.wanderers[newcomer.id].position()
	var moved := false
	for i in 30:
		gut.simulate(main, 1, 0.2)
		moved = moved or main.wanderers[newcomer.id].position() != start
	assert_true(moved)


func test_the_pod_haul_shows_on_the_hud():
	main.start_game()
	var event := EventCatalog.supply_pod(main.colony, main.stockpile, RandomNumberGenerator.new())
	event.choices[0].outcomes[0].chance = 100
	event.choices[0].outcomes[1].chance = 0
	_show(event)
	_choice("派").pressed.emit()
	assert_string_contains(hud.get_node("%ResourceLabel").text, "材料 40")


# --- A6: order and when no event may come (R8, R9) ---

func test_a_wave_that_breaks_the_station_keeps_the_day_event_away():
	main.start_game()
	_press("NextDayButton")
	_press("NextDayButton")
	assert_eq(main.clock.day, 3)
	var wave: float = main.crisis.wave_times(3)[0]
	var due: float = maxf(wave, main.events.event_time(3))
	main.station.integrity = 2  # the first wave of day 3 (one meteor) breaks it
	main.clock.advance(due * DAY + 0.01)
	gut.simulate(main, 1, 0.0001)
	assert_not_null(main.summary)
	assert_false(panel.visible, "the run is over before the event")


func test_the_day_event_comes_when_its_time_comes():
	main.start_game()
	_press("NextDayButton")
	var at: float = main.events.event_time(2)
	main.clock.advance(at * DAY + 0.01)
	gut.simulate(main, 1, 0.0001)
	assert_true(panel.visible)


func test_a_skipped_day_brings_no_event():
	main.start_game()
	_press("NextDayButton")
	gut.simulate(main, 1, 0.0001)  # a frame of day 2, before its event
	assert_false(panel.visible)
	_press("NextDayButton")  # day 2 skipped before its event
	gut.simulate(main, 1, 0.0001)
	assert_eq(main.clock.day, 3)
	assert_false(panel.visible, "day 2's event is not carried over")


func test_the_debug_buttons_wait_while_an_event_is_open():
	main.start_game()
	_show(_sure_recruit())
	var title: String = panel.get_node("%Title").text
	_press("NextDayButton")
	_press("TriggerEventButton")
	_press("AddMaterialsButton")
	assert_eq(main.clock.day, 1)
	assert_eq(panel.get_node("%Title").text, title)
	assert_eq(main.stockpile.amount(Stockpile.Kind.MATERIALS), 30)


func test_no_event_before_the_start_or_after_the_end():
	_press("TriggerEventButton")
	assert_false(panel.visible)
	main.start_game()
	main.station.damage(100)
	gut.simulate(main, 1, 0.1)
	assert_not_null(main.summary)
	_press("TriggerEventButton")
	assert_false(panel.visible)
