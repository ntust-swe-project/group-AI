extends GutTest

# T6 — day counter and speed controls (A8). Looks are checked by hand.

const MainScene := preload("res://scenes/main.tscn")

var main: Node
var hud: Node


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)
	hud = main.get_node("Hud")


func _text(path: String) -> String:
	return hud.get_node(path).text


func test_shows_day_one_of_thirty_at_start():
	assert_eq(_text("%DayLabel"), "第 1 天 / 30")


func test_day_label_follows_the_clock():
	main.clock.advance(DayClock.SECONDS_PER_DAY * 4)
	gut.simulate(main, 1, 0.0)
	assert_eq(_text("%DayLabel"), "第 5 天 / 30")


func test_day_label_says_when_the_run_is_over():
	main.clock.advance(DayClock.SECONDS_PER_DAY * 30)
	gut.simulate(main, 1, 0.0)
	assert_eq(_text("%DayLabel"), "第 30 天 / 30（結束）")


# --- feature 008, A9: the station clock (R11) ---

func test_the_clock_starts_each_day_at_midnight():
	gut.simulate(main, 1, 0.0)
	assert_eq(_text("%ClockLabel"), "00:00")


func test_the_clock_follows_the_day():
	main.clock.advance(DayClock.SECONDS_PER_DAY * 0.45)
	gut.simulate(main, 1, 0.0)
	assert_eq(_text("%DayLabel"), "第 1 天 / 30")
	assert_eq(_text("%ClockLabel"), "10:48")


func test_the_clock_reads_whole_minutes():
	for case in [[0.0, "00:00"], [0.25, "06:00"], [0.5, "12:00"], [0.45, "10:48"],
			[1.0 / 1440.0, "00:01"], [0.9999, "23:59"], [0.99999999, "23:59"]]:
		assert_eq(hud.clock_text(case[0]), case[1], str(case[0]))


func test_the_last_instant_of_a_day_is_23_59_and_the_next_day_starts_at_00_00():
	main.clock.advance(DayClock.SECONDS_PER_DAY - 0.01)
	gut.simulate(main, 1, 0.0)
	assert_eq(_text("%ClockLabel"), "23:59")
	main.clock.advance(0.02)
	gut.simulate(main, 1, 0.0)
	assert_eq(_text("%DayLabel"), "第 2 天 / 30")
	assert_eq(_text("%ClockLabel"), "00:00")


func test_the_clock_stands_still_while_an_event_is_open():
	main.clock.advance(DayClock.SECONDS_PER_DAY * 0.2)
	gut.simulate(main, 1, 0.0)
	main._show_event(EventCatalog.recruit(main.colony))
	var shown := _text("%ClockLabel")
	gut.simulate(main, 20, DayClock.SECONDS_PER_DAY * 0.05)
	assert_eq(_text("%ClockLabel"), shown)


func test_the_clock_goes_once_the_run_is_over():
	main.clock.advance(DayClock.SECONDS_PER_DAY * 30)
	gut.simulate(main, 1, 0.0)
	assert_eq(_text("%DayLabel"), "第 30 天 / 30（結束）")
	assert_eq(_text("%ClockLabel"), "")


func test_shows_normal_speed_at_start():
	assert_eq(_text("%SpeedLabel"), "1.0×")


func test_faster_button_speeds_up():
	hud.get_node("%FasterButton").pressed.emit()
	assert_eq(main.clock.speed, 1.5)
	assert_eq(_text("%SpeedLabel"), "1.5×")


func test_slower_button_slows_down():
	hud.get_node("%SlowerButton").pressed.emit()
	assert_eq(main.clock.speed, 0.5)
	assert_eq(_text("%SpeedLabel"), "0.5×")


func test_pause_button_toggles_pause():
	var button: Button = hud.get_node("%PauseButton")
	assert_eq(button.text, "暫停")
	button.pressed.emit()
	assert_true(main.clock.paused)
	assert_eq(button.text, "繼續")
	button.pressed.emit()
	assert_false(main.clock.paused)
	assert_eq(button.text, "暫停")
