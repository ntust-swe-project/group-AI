extends GutTest

# docs/specs/features/018-cursor.md: A1 (the arrow and the hand) and A3
# (hotspots, 64 px); A4's list of files is checked here too.

const MainScene := preload("res://scenes/main.tscn")
const CURSOR_DIR := "res://ui/cursors"

var main: Node


func before_each():
	main = add_child_autofree(MainScene.instantiate())


func _buttons(node: Node, found: Array[BaseButton] = []) -> Array[BaseButton]:
	if node is BaseButton:
		found.append(node)
	for child in node.get_children():
		_buttons(child, found)
	return found


func _all_cursors() -> Array[Texture2D]:
	var all: Array[Texture2D] = [Cursors.ARROW, Cursors.HAND, Cursors.PLACING]
	for tool in Cursors.TOOLS:
		all.append(Cursors.TOOLS[tool])
	return all


func test_the_arrow_is_the_sci_fi_pointer():
	assert_eq(Cursors.current(), Cursors.ARROW)
	assert_eq(Cursors.ARROW.resource_path, "res://ui/cursors/pointer_scifi_a.png")
	assert_eq(Cursors.HAND.resource_path, "res://ui/cursors/hand_point.png")


func test_every_button_shows_the_hand():
	var buttons := _buttons(main)
	assert_gt(buttons.size(), 20, "toolbar, build menu, HUD, start, settings, summary")
	for button in buttons:
		assert_eq(button.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, str(button.get_path()))


func test_a_button_added_later_shows_the_hand_too():
	var button := Button.new()
	main.get_node("Hud").add_child(button)
	assert_eq(button.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)


func test_every_cursor_is_64_px():
	for image in _all_cursors():
		assert_eq(image.get_size(), Vector2(64, 64), image.resource_path)


func test_arrows_point_with_their_tip():
	for image: Texture2D in [Cursors.ARROW, Cursors.HAND, Cursors.TOOLS[FacilityTool.Tool.CANCEL_REPAIR]]:
		var spot := Cursors.hotspot_of(image)
		assert_lt(spot.x + spot.y, 30.0, "%s: near the top left" % image.resource_path)
		var pixel: Color = image.get_image().get_pixelv(Vector2i(spot))
		assert_gt(pixel.a, 0.5, "%s: on the picture" % image.resource_path)
		assert_gt(pixel.r, 0.8, "%s: inside the outline" % image.resource_path)


func test_tool_pictures_act_on_their_middle():
	assert_eq(Cursors.hotspot_of(Cursors.PLACING), Vector2(32, 32))
	for tool in [FacilityTool.Tool.DEMOLISH, FacilityTool.Tool.CANCEL, FacilityTool.Tool.REPAIR, FacilityTool.Tool.PRIORITY]:
		assert_eq(Cursors.hotspot_of(Cursors.TOOLS[tool]), Vector2(32, 32), str(tool))


func test_every_tool_has_a_cursor():
	for tool in FacilityTool.Tool.values():
		assert_true(Cursors.TOOLS.has(tool), str(tool))


func test_credits_list_every_cursor_file():
	var credits := FileAccess.get_file_as_string("res://ui/CREDITS.md")
	var files := Array(DirAccess.get_files_at(CURSOR_DIR)).filter(func(f): return f.ends_with(".png"))
	assert_eq(files.size(), 8)
	for file in files:
		assert_string_contains(credits, "`%s`" % file)
	assert_string_contains(credits, "CC0")


# --- A2: placing and tools (R3) ---

func _key_esc() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	main._unhandled_input(event)


func _right_click() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	event.position = main.station_map.to_global(main.station_map.cell_to_pixel(Vector2(28, 15)))
	main._unhandled_input(event)


func test_each_tool_shows_its_picture_and_leaving_it_the_arrow():
	main.start_game()
	var expected := {
		FacilityTool.Tool.DEMOLISH: "tool_pickaxe", FacilityTool.Tool.CANCEL: "cross_large",
		FacilityTool.Tool.REPAIR: "tool_wrench", FacilityTool.Tool.CANCEL_REPAIR: "cursor_disabled",
		FacilityTool.Tool.PRIORITY: "mark_exclamation",
	}
	for tool in expected:
		main.tool_bar.choose(tool)
		assert_eq(Cursors.current().resource_path, "res://ui/cursors/%s.png" % expected[tool], str(tool))
	main.tool_bar.button_of(FacilityTool.Tool.PRIORITY).button_pressed = false
	assert_eq(Cursors.current(), Cursors.ARROW, "pressed again")


func test_esc_and_right_click_bring_the_arrow_back():
	main.start_game()
	main.tool_bar.choose(FacilityTool.Tool.REPAIR)
	_key_esc()
	assert_eq(Cursors.current(), Cursors.ARROW, "Esc leaves the tool")
	main.tool_bar.choose(FacilityTool.Tool.REPAIR)
	_right_click()
	assert_eq(Cursors.current(), Cursors.ARROW, "right click leaves the tool")
	main._start_placing(FacilityCatalog.Kind.HYGIENE_STALL)
	_key_esc()
	assert_eq(Cursors.current(), Cursors.ARROW, "Esc stops placing")
	main._start_placing(FacilityCatalog.Kind.HYGIENE_STALL)
	_right_click()
	assert_eq(Cursors.current(), Cursors.ARROW, "right click stops placing")


func test_placing_shows_the_hammer():
	main.start_game()
	main.tool_bar.choose(FacilityTool.Tool.DEMOLISH)
	main._start_placing(FacilityCatalog.Kind.HYGIENE_STALL)
	assert_eq(Cursors.current(), Cursors.PLACING, "placing leaves the tool")
	main.tool_bar.choose(FacilityTool.Tool.DEMOLISH)
	assert_eq(Cursors.current(), Cursors.TOOLS[FacilityTool.Tool.DEMOLISH], "a tool stops placing")


func test_an_event_brings_the_arrow_back():
	main.start_game()
	main._start_placing(FacilityCatalog.Kind.HYGIENE_STALL)
	main._on_trigger_event_requested()
	assert_eq(Cursors.current(), Cursors.ARROW)


func test_the_end_of_a_run_brings_the_arrow_back():
	main.start_game()
	main.tool_bar.choose(FacilityTool.Tool.CANCEL)
	main.station.damage(1000)
	main._check_ending()
	assert_true(main.summary_panel.visible, "the run is over")
	assert_eq(Cursors.current(), Cursors.ARROW)


func test_leaving_the_scene_gives_the_system_cursors_back():
	main.get_parent().remove_child(main)
	assert_null(Cursors.current())
	add_child(main)  # back for autofree
