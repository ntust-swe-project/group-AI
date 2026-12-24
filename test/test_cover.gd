extends GutTest

# A1, A2 of docs/specs/features/014-cover-art.md: the start screen shows the
# space-colony cover (R1, R2, R5), full-screen, kept in proportion and cropped,
# behind a light scrim and the panel; both screens still keep clicks off the
# HUD (R4).
# A1, A2, A4 of docs/specs/features/024-cover-endings.md: the summary screen
# shows a picture of its own for each ending, with no scrim, and its panel
# stands on the right, clear of the station.

const MainScene := preload("res://scenes/main.tscn")
const COVER_SIZE := Vector2(1920, 1080)
const Reason := FailureCondition.Reason
## 024, A4: the station in the pictures ends left of this.
const PANEL_LEFT_LIMIT := 1100.0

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


func test_the_cover_is_1920_by_1080():
	assert_eq(Art.cover().get_size(), Vector2(1920, 1080))


func test_the_start_screen_shows_the_cover():
	var cover: TextureRect = start_panel.get_node("%Cover")
	assert_same(cover.texture, Art.cover())
	_assert_full_screen(cover)
	var backdrop: ColorRect = start_panel.get_node("Backdrop")
	assert_lt(cover.get_index(), backdrop.get_index(), "behind the scrim")
	assert_lt(backdrop.get_index(), start_panel.get_node("Panel").get_index(), "the scrim behind the panel")
	assert_almost_eq(backdrop.color.a, 0.25, 0.001)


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
	assert_ne(start_panel.get_node("Backdrop").mouse_filter, Control.MOUSE_FILTER_IGNORE)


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
