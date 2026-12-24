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
