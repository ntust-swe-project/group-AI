extends GutTest

# A2 and A3 of docs/specs/features/016-settings.md: the start screen's three
# buttons (R1), the settings panel and its four settings (R4-R8), saving
# (R9), keeping clicks off the start screen (R10), the starting speed and the
# volume taking effect, and both 退出 buttons (R2, R3). Feature 017, R5:
# the volume is two, 音樂 and 音效, each on its own bus.
# The test run reads and writes its own settings file (test/hooks/pre_run.gd).

const MainScene := preload("res://scenes/main.tscn")

var main: Node
var start_panel: Control
var panel: Control


func before_each():
	_remove_settings_file()
	main = add_child_autofree(MainScene.instantiate())
	start_panel = main.get_node("Overlay/StartPanel")
	panel = main.get_node("Overlay/SettingsPanel")


func after_each():
	_remove_settings_file()
	SettingsApply.apply_volume(GameSettings.new())


func _remove_settings_file() -> void:
	# Never the player's own file, should a run ever skip test/hooks/pre_run.gd.
	if GameSettings.file_path != GameSettings.DEFAULT_PATH and FileAccess.file_exists(GameSettings.file_path):
		DirAccess.remove_absolute(GameSettings.file_path)


func _open() -> void:
	start_panel.get_node("%SettingsButton").pressed.emit()


func test_the_tests_do_not_use_the_players_file():
	assert_ne(GameSettings.file_path, GameSettings.DEFAULT_PATH)


func test_the_start_screen_has_start_settings_and_quit_in_order():
	var names := []
	for child in start_panel.get_node("Panel/Box").get_children():
		if child is Button:
			names.append([str(child.name), child.text])
	assert_eq(names, [["StartButton", "開始遊戲"], ["SettingsButton", "設定"], ["QuitButton", "退出"]])


func test_settings_opens_the_panel_with_the_current_values():
	assert_false(panel.visible, "closed at first")
	_open()
	assert_true(panel.visible)
	assert_eq(panel.get_node("%ModeOption").selected, 0, "視窗")
	assert_eq(panel.get_node("%ResolutionOption").get_item_text(panel.get_node("%ResolutionOption").selected), "1920 × 1080")
	assert_false(panel.get_node("%ResolutionOption").disabled)
	assert_eq(panel.get_node("%SpeedOption").get_item_text(panel.get_node("%SpeedOption").selected), "1.0×")
	assert_eq(panel.get_node("%MusicSlider").value, 80.0)
	assert_eq(panel.get_node("%MusicValue").text, "80")
	assert_eq(panel.get_node("%SfxSlider").value, 80.0)
	assert_eq(panel.get_node("%SfxValue").text, "80")


func test_the_panel_offers_every_choice():
	assert_eq(panel.get_node("%ModeOption").item_count, 2)
	assert_eq(panel.get_node("%ResolutionOption").item_count, 3)
	assert_eq(panel.get_node("%SpeedOption").item_count, 8)
	assert_eq(panel.get_node("%MusicSlider").min_value, 0.0)
	assert_eq(panel.get_node("%MusicSlider").max_value, 100.0)
	assert_eq(panel.get_node("%SfxSlider").min_value, 0.0)
	assert_eq(panel.get_node("%SfxSlider").max_value, 100.0)


func test_full_screen_greys_out_the_resolution_and_is_saved():
	_open()
	panel.get_node("%ModeOption").select(1)
	panel.get_node("%ModeOption").item_selected.emit(1)
	assert_true(main.settings.fullscreen)
	assert_true(panel.get_node("%ResolutionOption").disabled, "no window size in full screen")
	assert_true(GameSettings.load_from().fullscreen, "saved")


func test_every_change_is_saved():
	_open()
	panel.get_node("%ResolutionOption").item_selected.emit(0)
	panel.get_node("%SpeedOption").item_selected.emit(3)
	panel.get_node("%MusicSlider").value = 35
	panel.get_node("%SfxSlider").value = 65
	var read := GameSettings.load_from()
	assert_eq(read.window_size(), Vector2i(1280, 720))
	assert_eq(read.start_speed, 2.0)
	assert_eq(read.music_volume, 35)
	assert_eq(read.sfx_volume, 65)
	assert_eq(panel.get_node("%MusicValue").text, "35")


func test_back_closes_the_panel():
	_open()
	panel.get_node("%BackButton").pressed.emit()
	assert_false(panel.visible)
	assert_true(start_panel.visible, "back on the start screen")


func test_the_panel_keeps_clicks_off_the_start_screen():
	assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_gt(panel.get_index(), start_panel.get_index(), "drawn over the start screen")


func test_the_starting_speed_is_the_clocks_speed():
	_open()
	panel.get_node("%SpeedOption").item_selected.emit(GameSettings.speeds().find(2.0))
	panel.get_node("%BackButton").pressed.emit()
	start_panel.get_node("%StartButton").pressed.emit()
	assert_eq(main.clock.speed, 2.0)


func test_a_saved_speed_is_used_by_the_next_game():
	var saved := GameSettings.new()
	saved.start_speed = 3.0
	saved.save_to()
	var next: Node = add_child_autofree(MainScene.instantiate())
	next.start_game()
	assert_eq(next.clock.speed, 3.0)


func test_each_volume_sets_its_own_bus():
	_open()
	var music := AudioServer.get_bus_index(&"Music")
	var sfx := AudioServer.get_bus_index(&"SFX")
	panel.get_node("%MusicSlider").value = 50
	panel.get_node("%SfxSlider").value = 20
	assert_almost_eq(AudioServer.get_bus_volume_linear(music), 0.5, 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_linear(sfx), 0.2, 0.001)
	assert_false(AudioServer.is_bus_mute(music))
	assert_almost_eq(AudioServer.get_bus_volume_linear(0), 1.0, 0.001, "Master is left alone")
	panel.get_node("%MusicSlider").value = 0
	assert_true(AudioServer.is_bus_mute(music), "0 is silent")
	assert_false(AudioServer.is_bus_mute(sfx), "the other bus plays on")
	panel.get_node("%SfxSlider").value = 0
	assert_true(AudioServer.is_bus_mute(sfx))


func test_both_quit_buttons_quit():
	var summary_panel: Control = main.get_node("Overlay/SummaryPanel")
	var quit_button: Button = summary_panel.get_node("%QuitButton")
	assert_eq(quit_button.text, "退出")
	assert_gt(quit_button.get_index(), summary_panel.get_node("%PlayAgainButton").get_index(), "under 再玩一次")
	assert_true(start_panel.quit_requested.is_connected(main.quit))
	assert_true(summary_panel.quit_requested.is_connected(main.quit))
	# Pressing them for real would end the test run: cut them loose first.
	start_panel.quit_requested.disconnect(main.quit)
	summary_panel.quit_requested.disconnect(main.quit)
	watch_signals(start_panel)
	watch_signals(summary_panel)
	start_panel.get_node("%QuitButton").pressed.emit()
	quit_button.pressed.emit()
	assert_signal_emitted(start_panel, "quit_requested")
	assert_signal_emitted(summary_panel, "quit_requested")


func test_sizes_that_do_not_fit_cannot_be_picked():
	panel.open(main.settings, [0, 1] as Array[int])  # a 1080p screen (I2)
	var option: OptionButton = panel.get_node("%ResolutionOption")
	assert_false(option.is_item_disabled(0))
	assert_false(option.is_item_disabled(1))
	assert_true(option.is_item_disabled(2), "1920 x 1080 does not fit")
	assert_eq(option.get_item_text(option.selected), "1600 × 900", "the largest that fits")
	assert_eq(main.settings.resolution, 2, "the picked size is not changed")


func test_in_headless_runs_every_size_fits():
	assert_eq(SettingsApply.fitting(), [0, 1, 2] as Array[int])
