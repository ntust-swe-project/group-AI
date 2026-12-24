extends GutTest

# A1, A2 of docs/specs/features/014-cover-art.md: the start and summary
# screens show the one space-colony cover (R1-R3, R5), full-screen, kept in
# proportion and cropped, behind a light scrim and the panel; both still keep
# clicks off the HUD (R4).

const MainScene := preload("res://scenes/main.tscn")

var main: Node
var start_panel: Control
var summary_panel: Control


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	start_panel = main.get_node("Overlay/StartPanel")
	summary_panel = main.get_node("Overlay/SummaryPanel")


func _assert_cover(screen: Control, alpha: float) -> void:
	var cover: TextureRect = screen.get_node("%Cover")
	assert_same(cover.texture, Art.cover(), "the one cover image")
	assert_eq(cover.expand_mode, TextureRect.EXPAND_IGNORE_SIZE)
	assert_eq(cover.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED, "kept in proportion, cropped")
	assert_eq(cover.anchor_right, 1.0)
	assert_eq(cover.anchor_bottom, 1.0)
	var backdrop: ColorRect = screen.get_node("Backdrop")
	assert_lt(cover.get_index(), backdrop.get_index(), "behind the scrim")
	assert_lt(backdrop.get_index(), screen.get_node("Panel").get_index(), "the scrim behind the panel")
	assert_almost_eq(backdrop.color.a, alpha, 0.001)


func test_the_cover_is_1920_by_1080():
	assert_eq(Art.cover().get_size(), Vector2(1920, 1080))


func test_the_start_screen_shows_the_cover():
	_assert_cover(start_panel, 0.25)


func test_the_summary_screen_shows_the_same_cover():
	_assert_cover(summary_panel, 0.5)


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
		assert_ne(screen.get_node("Backdrop").mouse_filter, Control.MOUSE_FILTER_IGNORE)
