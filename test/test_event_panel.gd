extends GutTest

# A5, A6 of docs/specs/features/008-events.md in scenes/main.tscn: the game
# stands still while an event is on screen (R3, R4), a newcomer joins the map
# (R6), the order with meteors (R8) and the debug button (R9).

const Stock005 := preload("res://test/stock_005.gd")
const MainScene := preload("res://scenes/main.tscn")
const DAY := DayClock.SECONDS_PER_DAY

var main: Node
var hud: Node
var panel: Control


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	Stock005.pin(main.stockpile)  # 6 food, 8 water, 30 materials (005 Q1)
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
	var titles := EventCatalog.all(main.colony, main.stockpile, RandomNumberGenerator.new(), main.station,
		main.construction, main.production).map(func(e: Event) -> String: return e.title)
	assert_true(panel.get_node("%Title").text in titles)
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
	_show(EventCatalog.supply_pod(main.colony, main.stockpile))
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
	_show(_sure_pod())
	_choice("派人").pressed.emit()
	_target(main.colony.colonists[0].name).pressed.emit()
	assert_string_contains(hud.get_node("%MaterialsLabel").text, "材料 40")


# --- A10: picking who goes for the pod (R7, R12) ---

## The pod with its 派人 choice pinned to a haul.
func _sure_pod() -> Event:
	var event := EventCatalog.supply_pod(main.colony, main.stockpile)
	event.choices[0].outcomes[0].chance = 100
	event.choices[0].outcomes[1].chance = 0
	return event


func _target(name_prefix: String) -> Button:
	for button in panel.get_node("%Targets").get_children():
		if button.text.begins_with(name_prefix):
			return button
	fail_test("no one called " + name_prefix)
	return null


func _target_names() -> Array:
	return panel.get_node("%Targets").get_children().map(func(b: Button) -> String: return b.text)


func test_send_lists_those_able_to_work_with_a_way_back():
	main.start_game()
	var colonists: Array[Colonist] = main.colony.colonists
	colonists[1].physiology.hunger = Physiology.EMPTY
	gut.simulate(main, 1, 0.01)  # breaks down: incapacitated
	assert_true(colonists[1].incapacitated)
	_show(_sure_pod())
	_choice("派人").pressed.emit()
	assert_false(panel.get_node("%Choices").visible)
	assert_true(panel.get_node("%Targets").visible)
	assert_true(panel.get_node("%BackButton").visible)
	assert_eq(_target_names(), [colonists[0].name, colonists[2].name])


func test_back_returns_to_the_choices_and_costs_nothing():
	main.start_game()
	_show(_sure_pod())
	_choice("派人").pressed.emit()
	panel.get_node("%BackButton").pressed.emit()
	assert_true(panel.get_node("%Choices").visible)
	assert_false(panel.get_node("%Targets").visible)
	assert_false(panel.get_node("%BackButton").visible)
	assert_false(panel.get_node("%Result").visible)
	assert_eq(main.stockpile.amount(Stockpile.Kind.MATERIALS), 30)
	for colonist in main.colony.colonists:
		assert_eq(colonist.physiology.stamina, Physiology.FULL)
	_choice("放棄").pressed.emit()
	assert_true(panel.get_node("%Result").visible, "another choice can still be made")


func test_resting_on_a_name_previews_their_needs():
	main.start_game()
	var sent: Colonist = main.colony.colonists[2]
	sent.physiology.hunger = 64.0
	sent.psychology.stress = 15.0
	_show(_sure_pod())
	_choice("派人").pressed.emit()
	var preview: Label = panel.get_node("%Preview")
	assert_eq(preview.text, "")
	_target(sent.name).mouse_entered.emit()
	for part in [sent.name, "吃 64", "喝 100", "體溫 100", "排泄 100", "體力 100", "壓力 15", "心情 100",
			"體力 100→70", "壓力 15→35"]:
		assert_string_contains(preview.text, part)
	assert_false(preview.text.contains("⚠"))
	_target(sent.name).mouse_exited.emit()
	assert_eq(preview.text, "")


func test_the_preview_numbers_agree_with_the_warning():
	main.start_game()
	var sent: Colonist = main.colony.colonists[0]
	sent.physiology.stamina = 30.4  # 0.4 after the trip: not broken down
	sent.psychology.stress = 79.6  # 99.6 after: not full
	_show(_sure_pod())
	_choice("派人").pressed.emit()
	assert_false(_target(sent.name).text.contains("⚠"))
	_target(sent.name).mouse_entered.emit()
	var text: String = panel.get_node("%Preview").text
	assert_string_contains(text, "體力 30→1")
	assert_string_contains(text, "壓力 80→99")
	assert_eq(panel.shown_value(&"stamina", 0.0), 0)
	assert_eq(panel.shown_value(&"stress", 100.0), 100)
	assert_eq(panel.shown_value(&"mood", 0.3), 1)
	assert_eq(panel.shown_value(&"hunger", 64.4), 64)


func test_someone_the_trip_would_break_is_marked_in_red_and_can_still_go():
	main.start_game()
	var sent: Colonist = main.colony.colonists[0]
	sent.physiology.stamina = 25.0
	_show(_sure_pod())
	_choice("派人").pressed.emit()
	var button := _target(sent.name)
	assert_eq(button.text, sent.name + "　⚠ 會失能")
	assert_true(button.has_theme_color_override(&"font_color"))
	assert_false(_target(main.colony.colonists[1].name).text.contains("⚠"))
	assert_false(_target(main.colony.colonists[1].name).has_theme_color_override(&"font_color"))
	button.mouse_entered.emit()
	assert_string_contains(panel.get_node("%Preview").text, "⚠ 會失能")
	assert_false(button.disabled)
	button.pressed.emit()
	assert_true(panel.get_node("%Result").visible)
	assert_eq(sent.physiology.stamina, Physiology.EMPTY)
	panel.get_node("%ContinueButton").pressed.emit()
	gut.simulate(main, 1, 0.01)
	assert_true(sent.incapacitated, "the trip broke them down")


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


# --- 009: negative events in the main scene (A1, A3, A4 of
# docs/specs/features/009-negative-events.md) ---

## A fabricator placed and finished at once.
func _built_fabricator() -> Facility:
	var fab: Facility = main.construction.place(FacilityCatalog.Kind.FABRICATOR,
			StationGrid.DEFAULT_HALL_SIZE / 2 + Vector2i(4, 4))
	fab.built = true
	for cell in fab.cells():
		main.grid.set_blocked(cell, true)
	return fab


func test_the_day_pick_can_bring_a_breakdown_and_a_storm():
	main.start_game()
	_built_fabricator()
	var titles := {}
	for i in 300:
		titles[main.events.pick().title] = true
	assert_true(titles.has("設備故障"))
	assert_true(titles.has("太陽風暴"))


func test_a_storm_that_breaks_the_station_ends_the_run_after_continue():
	main.start_game()
	main.station.damage(95)
	_show(EventCatalog.solar_storm(main.colony, main.stockpile, main.station))
	_choice("不處理").pressed.emit()
	assert_eq(main.station.integrity, 0)
	assert_eq(hud.get_node("%IntegrityLabel").text, "完整度 0")
	gut.simulate(main, 5, 0.1)
	assert_null(main.summary, "not before 繼續")
	panel.get_node("%ContinueButton").pressed.emit()
	gut.simulate(main, 1, 0.1)
	assert_not_null(main.summary)
	assert_eq(main.get_node("Overlay/SummaryPanel").get_node("%Headline").text, "失敗：太空站毀損")


func test_a_broken_facility_stays_on_the_map_and_nobody_works_it():
	main.start_game()
	var fab := _built_fabricator()
	_show(EventCatalog.breakdown(main.construction, main.production, RandomNumberGenerator.new()))
	assert_eq(panel.get_node("%Choices").get_child_count(), 1, "only 確認")
	await wait_process_frames(2)
	assert_eq(main.station_map.fill_color_of(fab.id), main.station_map.FACILITY_COLOR,
			"not marked while the event is open (009 Q7)")
	_choice("確認").pressed.emit()
	assert_true(fab.broken)
	await wait_process_frames(2)
	assert_eq(main.station_map.fill_color_of(fab.id), main.station_map.BROKEN_COLOR)
	panel.get_node("%ContinueButton").pressed.emit()
	gut.simulate(main, 20, 0.5)
	assert_same(main.construction.find(fab.id), fab)
	assert_true(main.station_map.drawn_facilities().any(func(d: Dictionary) -> bool: return d.id == fab.id))
	assert_eq(main.production.producer_of(fab.id), -1)
