extends GutTest

# Wiring of feature 007 in scenes/main.tscn: the start screen (A1), the end
# freezing everything (A6), and what A8-A10 check by hand: integrity on the
# HUD, meteor marks, the summary and 再玩一次.

const MainScene := preload("res://scenes/main.tscn")
const SHIELD := FacilityCatalog.Kind.SHIELD

var main: Node
var hud: Node
var start_panel: Control
var summary_panel: Control


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	hud = main.get_node("Hud")
	start_panel = main.get_node("Overlay/StartPanel")
	summary_panel = main.get_node("Overlay/SummaryPanel")


func _next_day() -> void:
	hud.get_node("%NextDayButton").pressed.emit()


func _hunger_of_all() -> Array:
	return main.colony.colonists.map(func(c: Colonist) -> float: return c.physiology.hunger)


# --- A1: the start screen (R1) ---

func test_the_start_screen_shows_first_and_nothing_moves_under_it():
	assert_true(start_panel.visible)
	assert_false(summary_panel.visible)
	assert_eq(start_panel.mouse_filter, Control.MOUSE_FILTER_STOP, "it keeps clicks off the HUD and map")
	var hunger := _hunger_of_all()
	gut.simulate(main, 10, DayClock.SECONDS_PER_DAY * 0.1)
	assert_eq(main.clock.day, 1)
	assert_eq(_hunger_of_all(), hunger)
	_next_day()
	assert_eq(main.clock.day, 1, "the debug button waits for the start too")


func test_starting_hides_the_screen_and_time_runs():
	start_panel.get_node("%StartButton").pressed.emit()
	assert_false(start_panel.visible)
	assert_true(main.has_started())
	gut.simulate(main, 1, DayClock.SECONDS_PER_DAY)
	assert_eq(main.clock.day, 2)


# --- A8: integrity and meteor marks (R4-R6, R11, R12) ---

func test_the_hud_shows_integrity():
	main.start_game()
	assert_eq(hud.get_node("%IntegrityLabel").text, "完整度 100")
	main.station.damage(6)
	gut.simulate(main, 1, 0.1)
	assert_eq(hud.get_node("%IntegrityLabel").text, "完整度 94")


func test_skipping_day_three_brings_its_waves_and_marks_them_red():
	main.start_game()
	_next_day()
	_next_day()
	assert_eq(main.clock.day, 3)
	assert_eq(main.station.integrity, 100, "no waves on days 1 and 2")
	_next_day()
	assert_eq(main.clock.day, 4)
	assert_eq(main.station.integrity, 100 - Crisis.WAVES_PER_DAY * 2)
	var marks: Array = main.station_map.impacts()
	assert_eq(marks.size(), Crisis.WAVES_PER_DAY)
	for mark in marks:
		assert_false(mark.blocked)
		assert_true(mark.rect.size.x <= 3 and mark.rect.size.y <= 3)


func test_a_built_shield_takes_a_wave_and_its_mark_is_blue():
	main.start_game()
	main.stockpile.add(Stockpile.Kind.MATERIALS, 15)
	var shield: Facility = main.construction.place(SHIELD, StationGrid.DEFAULT_HALL_SIZE / 2 + Vector2i(4, 4))
	assert_not_null(shield)
	for i in 60:
		gut.simulate(main, 10, 0.5)
		if shield.built:
			break
	assert_true(shield.built)
	_next_day()
	_next_day()
	_next_day()
	assert_eq(main.station.integrity, 100 - (Crisis.WAVES_PER_DAY - 1) * 2, "the first wave of day 3 was taken")
	assert_null(main.construction.find(shield.id), "the shield is used up")
	var blocked: Array = main.station_map.impacts().filter(func(m): return m.blocked)
	assert_eq(blocked.size(), 1)


func test_marks_fade_after_two_seconds():
	main.start_game()
	main.station_map.show_impact([Vector2i(10, 10)] as Array[Vector2i], false)
	assert_eq(main.station_map.impacts().size(), 1)
	gut.simulate(main.station_map, 25, 0.1)
	assert_eq(main.station_map.impacts().size(), 0)


func test_a_mark_is_cut_at_the_edge_of_the_map():
	var corner: Vector2i = StationGrid.DEFAULT_HALL_SIZE - Vector2i(2, 1)
	main.station_map.show_impact([corner] as Array[Vector2i], true)
	assert_eq(main.station_map.impacts()[0].rect, Rect2i(corner, Vector2i(2, 1)))


# --- A6, A9, A10: the end (R7-R10) ---

func test_a_destroyed_station_ends_the_run_and_everything_stops():
	main.start_game()
	# A fabricator at work, so production would show if it went on.
	var fabricator: Facility = main.construction.place(FacilityCatalog.Kind.FABRICATOR,
			StationGrid.DEFAULT_HALL_SIZE / 2 + Vector2i(4, 4))
	for i in 60:
		gut.simulate(main, 10, 0.5)
		if fabricator.built and main.production.producer_of(fabricator.id) != -1:
			break
	assert_ne(main.production.producer_of(fabricator.id), -1, "someone is producing")
	main.station.damage(100)
	gut.simulate(main, 1, 0.1)
	assert_not_null(main.summary)
	assert_true(summary_panel.visible)
	assert_eq(summary_panel.get_node("%Headline").text, "失敗：太空站毀損")
	assert_string_contains(summary_panel.get_node("%Stats").text, "存活天數：0 天（第 1 天結束）")
	assert_false(summary_panel.get_node("%Colonists").visible)
	var day: int = main.clock.day
	var hunger := _hunger_of_all()
	var materials: int = main.stockpile.amount(Stockpile.Kind.MATERIALS)
	var progress: float = main.production.progress_of(fabricator.id)
	gut.simulate(main, 20, DayClock.SECONDS_PER_DAY * 0.2)
	_next_day()
	assert_eq(main.clock.day, day)
	assert_eq(_hunger_of_all(), hunger)
	assert_eq(main.stockpile.amount(Stockpile.Kind.MATERIALS), materials)
	assert_eq(main.production.progress_of(fabricator.id), progress)


func test_after_a_collapse_on_day_three_no_wave_comes():
	main.start_game()
	_next_day()
	_next_day()
	for colonist in main.colony.colonists:
		colonist.incapacitated = true
	gut.simulate(main, 1, 0.1)
	assert_eq(summary_panel.get_node("%Headline").text, "失敗：殖民者崩潰")
	gut.simulate(main, 30, DayClock.SECONDS_PER_DAY * 0.1)  # three days' worth of frames
	assert_eq(main.clock.day, 3)
	assert_eq(main.station.integrity, 100, "day 3's waves never come")


func test_the_skip_that_breaks_the_station_ends_on_that_day():
	main.start_game()
	for i in 9:
		_next_day()
	assert_eq(main.clock.day, 10)
	main.station.integrity = 4
	_next_day()
	assert_eq(main.clock.day, 10, "the day is not skipped once the run is over")
	assert_string_contains(summary_panel.get_node("%Stats").text, "存活天數：9 天（第 10 天結束）")


func test_skipping_days_until_the_station_breaks_shows_the_loss():
	main.start_game()
	for i in 30:
		if main.summary:
			break
		_next_day()
	assert_not_null(main.summary)
	assert_false(main.summary.won)
	assert_eq(summary_panel.get_node("%Headline").text, "失敗：太空站毀損")


func test_everyone_down_is_a_colonist_collapse_with_each_one_listed():
	main.start_game()
	var dead: Colonist = main.colony.colonists[0]
	dead.incapacitated = true
	dead.physiology.hunger = 0.0
	dead.physiology.thirst = 0.0
	gut.simulate(main, 1, 0.1)
	assert_eq(main.colony.colonists.size(), 2, "one died")
	assert_null(main.summary)
	for colonist in main.colony.colonists:
		colonist.incapacitated = true
	gut.simulate(main, 1, 0.1)
	assert_eq(summary_panel.get_node("%Headline").text, "失敗：殖民者崩潰")
	var colonists: Label = summary_panel.get_node("%Colonists")
	assert_true(colonists.visible)
	assert_eq(colonists.text.split("\n").size(), 3)
	assert_string_contains(colonists.text, dead.name + "（死亡）")


func test_surviving_day_thirty_is_a_win():
	main.start_game()
	for i in DayClock.FINAL_DAY:
		main.clock.skip_day()  # past the crisis: only the last day's waves still come
	gut.simulate(main, 1, 0.1)
	assert_true(main.summary.won)
	assert_eq(summary_panel.get_node("%Headline").text, "勝利：撐過 30 天")
	assert_eq(main.station.integrity, 100 - Crisis.WAVES_PER_DAY * 10 * 2, "day 30's waves came before the win was judged")


func test_play_again_asks_for_a_new_run():
	assert_eq(summary_panel.play_again_requested.get_connections().size(), 1, "main reloads the scene")
	# Pressed on a panel of its own: under GUT there is no current scene to reload.
	var panel: Control = add_child_autofree(preload("res://scenes/summary_panel.tscn").instantiate())
	watch_signals(panel)
	panel.get_node("%PlayAgainButton").pressed.emit()
	assert_signal_emitted(panel, "play_again_requested")
