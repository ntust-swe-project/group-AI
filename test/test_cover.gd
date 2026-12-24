extends GutTest

# docs/specs/features/024-cover-endings.md, which took over 014: the start
# screen lays its title and buttons over a picture (A1, A3); the summary screen
# shows a picture of its own for each ending, its panel on the right, clear of
# the station (A1, A2, A4). Both pictures are full-screen, kept in proportion and
# cropped, with no scrim; both screens keep clicks off the HUD (A4).

const MainScene := preload("res://scenes/main.tscn")
const StartPanelScene := preload("res://scenes/start_panel.tscn")
const COVER_SIZE := Vector2(1920, 1080)
const Reason := FailureCondition.Reason
## 024, A4: the station in the pictures ends left of this.
const PANEL_LEFT_LIMIT := 1100.0
## 024, A3: the picture keeps clear above and below these for the text and buttons.
const HEADING_BOTTOM_LIMIT := 390.0
const BUTTONS_TOP_LIMIT := 940.0

var main: Node
var start_panel: Control
var summary_panel: Control


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	start_panel = main.get_node("Overlay/StartPanel")
	summary_panel = main.get_node("Overlay/SummaryPanel")


func _assert_full_screen(cover: TextureRect) -> void:
	assert_eq(cover.expand_mode, TextureRect.EXPAND_IGNORE_SIZE)
	assert_eq(cover.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED, "kept in proportion, cropped")
	assert_eq(cover.anchor_right, 1.0)
	assert_eq(cover.anchor_bottom, 1.0)


func _ending_shown() -> Texture2D:
	return summary_panel.get_node("%Cover").texture


func test_the_start_screen_shows_its_picture_with_no_scrim():
	var cover: TextureRect = start_panel.get_node("%Cover")
	assert_same(cover.texture, Art.start_cover())
	_assert_full_screen(cover)
	var parts := start_panel.get_children().map(func(node: Node) -> String: return node.name)
	assert_eq(parts, ["Cover", "Title", "Goal", "Buttons"], "the picture at the back, no scrim or panel over it")


func test_the_start_screen_keeps_its_words_above_the_dome():
	await wait_process_frames(2)
	var title: Label = start_panel.get_node("%Title")
	var goal: Label = start_panel.get_node("%Goal")
	assert_eq(title.text, "太空站")
	assert_eq(goal.text, "撐過 30 天的危機")
	for label in [title, goal]:
		var rect: Rect2 = label.get_global_rect()
		assert_true(main.get_viewport_rect().encloses(rect), "%s is on screen: %s" % [label.name, rect])
		assert_lte(rect.end.y, HEADING_BOTTOM_LIMIT, "%s is above the dome" % label.name)
		assert_eq(label.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER)
		assert_almost_eq(rect.get_center().x, main.get_viewport_rect().get_center().x, 20.0, "in the middle")


func test_the_start_screen_words_stand_out_from_the_picture():
	# 012 R10's 4.5:1, measured against the picture itself; a few stars may shine through.
	await wait_process_frames(2)
	var picture := Image.new()
	assert_eq(picture.load_svg_from_string(FileAccess.get_file_as_string("res://art/cover/start.svg")), OK)
	for label in [start_panel.get_node("%Title"), start_panel.get_node("%Goal")]:
		var color: Color = label.get_theme_color("font_color")
		var area := Rect2i(560, int(label.get_global_rect().position.y), 800, int(label.size.y))
		var points := 0
		var weak := 0
		for x in range(area.position.x, area.end.x, 10):
			for y in range(area.position.y, area.end.y, 10):
				points += 1
				if Palette.contrast(color, picture.get_pixel(x, y)) < 4.5:
					weak += 1
		assert_gt(points, 0)
		assert_lt(float(weak) / points, 0.01, "%s: %d of %d points are too close in colour" % [label.name, weak, points])


func test_the_start_screen_buttons_are_one_row_under_the_station():
	await wait_process_frames(2)
	var rects: Array = ["%SettingsButton", "%StartButton", "%QuitButton"].map(
			func(button: String) -> Rect2: return start_panel.get_node(button).get_global_rect())
	for rect in rects:
		assert_true(main.get_viewport_rect().encloses(rect), "on screen: %s" % rect)
		assert_gte(rect.position.y, BUTTONS_TOP_LIMIT, "under the colonists")
		assert_almost_eq(rect.get_center().y, rects[1].get_center().y, 1.0, "in one row")
	assert_lt(rects[0].end.x, rects[1].position.x, "設定 left of 開始遊戲")
	assert_lt(rects[1].end.x, rects[2].position.x, "退出 right of it")
	assert_almost_eq(rects[1].get_center().x, main.get_viewport_rect().get_center().x, 1.0, "開始遊戲 in the middle")
	for other in [rects[0], rects[2]]:
		assert_gt(rects[1].get_area(), other.get_area(), "開始遊戲 is the largest")


func test_the_settings_panel_opens_between_the_words_and_the_buttons():
	start_panel.get_node("%SettingsButton").pressed.emit()
	await wait_process_frames(2)
	var rect: Rect2 = main.get_node("Overlay/SettingsPanel/Panel").get_global_rect()
	assert_gte(rect.position.y, HEADING_BOTTOM_LIMIT, "below the goal")
	assert_lte(rect.end.y, BUTTONS_TOP_LIMIT, "above the buttons")
	assert_almost_eq(rect.get_center().x, main.get_viewport_rect().get_center().x, 1.0, "in the middle")


func test_a_mouse_click_reaches_each_start_screen_button():
	# On its own in a viewport: in the whole game 退出 would end the test run.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(COVER_SIZE)
	add_child_autofree(viewport)
	var panel: Control = StartPanelScene.instantiate()
	viewport.add_child(panel)
	watch_signals(panel)
	await wait_process_frames(2)
	var signals := {"%SettingsButton": "settings_requested", "%QuitButton": "quit_requested",
			"%StartButton": "start_requested"}  # last: it hides the screen
	for button in signals:
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = panel.get_node(button).get_global_rect().get_center()
			viewport.push_input(click)
		assert_signal_emit_count(panel, signals[button], 1, button)


func test_the_cover_fills_the_screen():
	await wait_process_frames(2)
	var cover: TextureRect = start_panel.get_node("%Cover")
	assert_eq(cover.get_global_rect().size, main.get_viewport_rect().size)


func test_start_still_starts_the_game():
	start_panel.get_node("%StartButton").pressed.emit()
	assert_true(main.has_started())
	assert_false(start_panel.visible)


func test_both_screens_still_keep_clicks_off_the_hud():
	for screen in [start_panel, summary_panel]:
		assert_eq(screen.mouse_filter, Control.MOUSE_FILTER_STOP)


# --- 024: one picture per ending ---

func test_the_start_cover_and_every_ending_have_a_picture_of_their_own():
	var pictures := [Art.start_cover()]
	for reason in Reason.values():
		pictures.append(Art.ending_cover(reason))
	assert_eq(pictures.size(), 4, "the start screen and three endings")
	for i in pictures.size():
		assert_not_null(pictures[i])
		assert_eq(pictures[i].get_size(), COVER_SIZE)
		assert_eq(pictures.find(pictures[i]), i, "picture %d is not used twice" % i)


func test_a_win_shows_the_victory_picture():
	main.start_game()
	for i in DayClock.FINAL_DAY:
		main.clock.skip_day()
	gut.simulate(main, 1, 0.1)
	assert_true(main.summary.won)
	assert_same(_ending_shown(), Art.ending_cover(Reason.NONE))
	assert_string_ends_with(_ending_shown().resource_path, "victory.svg")


func test_a_destroyed_station_shows_its_picture():
	main.start_game()
	main.station.damage(100)
	gut.simulate(main, 1, 0.1)
	assert_same(_ending_shown(), Art.ending_cover(Reason.STATION_DESTROYED))
	assert_string_ends_with(_ending_shown().resource_path, "station_destroyed.svg")


func test_collapsed_colonists_show_their_picture():
	main.start_game()
	for colonist in main.colony.colonists:
		colonist.incapacitated = true
	gut.simulate(main, 1, 0.1)
	assert_same(_ending_shown(), Art.ending_cover(Reason.COLONISTS_COLLAPSED))
	assert_string_ends_with(_ending_shown().resource_path, "colonists_collapsed.svg")


func test_the_picture_changes_with_the_next_ending():
	var summary := Summary.new()
	summary.reason = Reason.STATION_DESTROYED
	summary_panel.show_summary(summary)
	assert_same(_ending_shown(), Art.ending_cover(Reason.STATION_DESTROYED))
	summary = Summary.new()
	summary.won = true
	summary_panel.show_summary(summary)
	assert_same(_ending_shown(), Art.ending_cover(Reason.NONE))


func test_the_ending_fills_the_screen_with_no_scrim():
	var cover: TextureRect = summary_panel.get_node("%Cover")
	_assert_full_screen(cover)
	assert_lt(cover.get_index(), summary_panel.get_node("Panel").get_index(), "behind the panel")
	assert_eq(summary_panel.find_children("*", "ColorRect", true, false), [], "no scrim")


func test_the_summary_panel_keeps_clear_of_the_station_with_the_widest_lines():
	var summary := Summary.new()
	summary.reason = Reason.COLONISTS_COLLAPSED
	var full := {&"hunger": 100.0, &"thirst": 100.0, &"body_temp": 100.0, &"relief": 100.0, &"stamina": 100.0}
	for i in 3:
		summary.colonists.append({"name": "Christopher", "dead": false, "incapacitated": true,
				"body": full, "mind": {&"stress": 100.0, &"mood": 100.0}})
	summary_panel.show_summary(summary)
	await wait_process_frames(2)
	var rect: Rect2 = summary_panel.get_node("Panel").get_global_rect()
	assert_gte(rect.position.x, PANEL_LEFT_LIMIT, "clear of the station")
	assert_true(main.get_viewport_rect().encloses(rect), "all of it on screen: %s" % rect)
