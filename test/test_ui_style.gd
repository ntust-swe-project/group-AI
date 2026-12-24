extends GutTest

# A1 and A2 of docs/specs/features/019-ui-style.md: the sci-fi console style,
# the font, the titles, the chosen tool and the main buttons. Written by the agent.

const MainScene := preload("res://scenes/main.tscn")
## The HUD's five styled controls (012 R9) and the four overlay screens.
const HUD_PARTS := ["TimeBarPanel", "InfoPanel", "DebugBarPanel", "BuildMenu", "ToolBar"]
const OVERLAYS := ["StartPanel", "SettingsPanel", "EventPanel", "SummaryPanel"]
## Each panel's title label (the summary's is its headline). The start screen
## has no panel; its big title is feature 024's.
const TITLES := {
	"SettingsPanel": "Title",
	"EventPanel": "Title",
	"SummaryPanel": "Headline",
}

var main: Node
var theme: Theme


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	theme = UiTheme.build()


func _font_file(font: Font) -> String:
	var base := font
	while base is FontVariation:
		base = (base as FontVariation).base_font
	return base.resource_path if base else ""


func _weight(font: Font) -> int:
	var axis := TextServerManager.get_primary_interface().name_to_tag(UiTheme.WEIGHT_AXIS)
	return int((font as FontVariation).variation_opentype.get(axis, 0))


# --- A1: the theme ---

func test_panels_are_opaque_with_cut_corners_and_a_palette_edge():
	for type in ["PanelContainer", "Panel"]:
		var box := theme.get_stylebox("panel", type) as StyleBoxFlat
		assert_eq(box.bg_color, Palette.PANEL, "%s fill" % type)
		assert_eq(box.bg_color.a, 1.0, "%s is opaque" % type)
		assert_eq(box.border_color, Palette.PANEL_EDGE, "%s edge" % type)
		assert_eq(box.corner_detail, UiTheme.CORNER_CUT, "%s corners are cut" % type)
		assert_gt(box.corner_radius_top_left, 0, "%s corners are cut by some pixels" % type)


func test_buttons_take_their_colours_from_the_palette_and_have_cut_corners():
	var normal := theme.get_stylebox("normal", "Button") as StyleBoxFlat
	assert_eq(normal.bg_color, Palette.BUTTON)
	assert_eq(normal.border_color, Palette.BUTTON_EDGE)
	assert_eq(normal.corner_detail, UiTheme.CORNER_CUT)
	var hover := theme.get_stylebox("hover", "Button") as StyleBoxFlat
	assert_eq(hover.bg_color, Palette.BUTTON_HOVER)
	assert_eq(hover.border_color, Palette.ACCENT, "the edge lights up under the mouse")
	assert_eq(theme.get_color("font_color", "Button"), Palette.TEXT)


func test_the_default_font_is_noto_sans_tc_at_regular_weight():
	assert_eq(_font_file(theme.default_font), UiTheme.FONT_PATH)
	assert_eq(_weight(theme.default_font), UiTheme.TEXT_WEIGHT)


func test_a_title_is_bold_over_an_accent_line():
	var font := theme.get_font("font", UiTheme.TITLE)
	assert_eq(_font_file(font), UiTheme.FONT_PATH)
	assert_eq(_weight(font), UiTheme.TITLE_WEIGHT)
	var line := theme.get_stylebox("normal", UiTheme.TITLE) as StyleBoxFlat
	assert_false(line.draw_center, "only the line is drawn")
	assert_eq(line.border_color, Palette.ACCENT)
	assert_gt(line.border_width_bottom, 0)
	assert_eq(line.border_width_top, 0)


func test_the_start_screen_has_the_big_title():
	# 024, R2: the heaviest weight and no line, laid straight on the picture.
	var title: Label = main.get_node("Overlay/StartPanel/%Title")
	assert_eq(title.theme_type_variation, UiTheme.BIG_TITLE)
	var font := title.get_theme_font("font")
	assert_eq(_font_file(font), UiTheme.FONT_PATH)
	assert_eq(_weight(font), UiTheme.BIG_TITLE_WEIGHT)
	assert_eq(title.get_theme_color("font_color"), Palette.TEXT)
	assert_true(title.get_theme_stylebox("normal") is StyleBoxEmpty, "no line under it")


func test_a_chosen_tool_is_filled_with_the_accent():
	assert_eq(theme.get_type_variation_base(UiTheme.TOOL_BUTTON), &"Button")
	for state in ["pressed", "hover_pressed"]:
		var box := theme.get_stylebox(state, UiTheme.TOOL_BUTTON) as StyleBoxFlat
		assert_true(box.bg_color in [Palette.ACCENT, Palette.ACCENT_HOVER], "%s is lit" % state)
	assert_eq(theme.get_color("font_pressed_color", UiTheme.TOOL_BUTTON), Palette.ACCENT_TEXT)


func test_a_main_button_wears_the_accent():
	assert_eq(theme.get_type_variation_base(UiTheme.ACCENT_BUTTON), &"Button")
	var box := theme.get_stylebox("normal", UiTheme.ACCENT_BUTTON) as StyleBoxFlat
	assert_eq(box.bg_color, Palette.ACCENT)
	assert_eq(theme.get_color("font_color", UiTheme.ACCENT_BUTTON), Palette.ACCENT_TEXT)


# --- A1: where the theme is used ---

func test_the_hud_and_every_overlay_use_the_font():
	for part in HUD_PARTS:
		var node: Control = main.get_node("Hud/%" + part)
		assert_eq(_font_file(node.get_theme_default_font()), UiTheme.FONT_PATH, "%s font" % part)
	for overlay in OVERLAYS:
		var node: Control = main.get_node("Overlay/" + overlay)
		assert_eq(_font_file(node.get_theme_default_font()), UiTheme.FONT_PATH, "%s font" % overlay)


func test_every_overlay_title_uses_the_title_style():
	for overlay in TITLES:
		var label: Label = main.get_node("Overlay/" + overlay).find_child(TITLES[overlay], true, false)
		assert_not_null(label, "%s has its title" % overlay)
		if label == null:
			continue
		assert_eq(label.theme_type_variation, UiTheme.TITLE, "%s title" % overlay)
		assert_eq(_weight(label.get_theme_font("font")), UiTheme.TITLE_WEIGHT, "%s title is bold" % overlay)


func test_start_and_play_again_are_main_buttons():
	assert_eq(main.get_node("Overlay/StartPanel/%StartButton").theme_type_variation, UiTheme.ACCENT_BUTTON)
	assert_eq(main.get_node("Overlay/SummaryPanel/%PlayAgainButton").theme_type_variation, UiTheme.ACCENT_BUTTON)


func test_every_tool_and_build_wear_the_chosen_tool_style():
	main.start_game()
	for tool in FacilityTool.Tool.values():
		assert_eq(main.tool_bar.button_of(tool).theme_type_variation, UiTheme.TOOL_BUTTON)
	var build: Button = main.build_menu.get_node("%BuildButton")
	assert_eq(build.theme_type_variation, UiTheme.TOOL_BUTTON)


func test_build_is_held_down_exactly_while_its_menu_is_open():
	main.start_game()
	var build: Button = main.build_menu.get_node("%BuildButton")
	assert_true(build.toggle_mode, "it can be held down")
	assert_false(build.button_pressed)
	main.build_menu.toggle()
	assert_true(build.button_pressed, "open")
	main.build_menu.toggle()
	assert_false(build.button_pressed, "folded by pressing it again")
	main.build_menu.toggle()
	main.build_menu.close()
	assert_false(build.button_pressed, "closed")
	main.build_menu.toggle()
	main.tool_bar.choose(FacilityTool.Tool.DEMOLISH)  # choosing a tool folds the menu (013 R1)
	assert_false(build.button_pressed, "folded by a tool")


# --- A2: text on the map ---

func test_colonist_names_use_the_font():
	main.start_game()
	var views := get_tree().get_nodes_in_group("colonist_views")
	assert_gt(views.size(), 0, "there are colonists on the map")
	for view in views:
		var label: Label = view.get_node("NameLabel")
		assert_eq(_font_file(label.get_theme_font("font")), UiTheme.FONT_PATH)


func test_the_map_draws_priority_numbers_in_the_font():
	# Limit: the numbers are drawn with draw_string, which leaves nothing to
	# inspect afterwards, so this reads the script: it catches a revert to the
	# default font, not a font taken from somewhere else. A7 checks it on screen.
	var source := FileAccess.get_file_as_string("res://scenes/station_map.gd")
	assert_string_contains(source, "var font := UiTheme.font()")
	assert_false(source.contains("ThemeDB.fallback_font"), "no text on the map uses the default font")


# --- A8: the event's choices sit at the bottom ---

func _lowest_visible(box: VBoxContainer) -> Control:
	var lowest: Control = null
	for child in box.get_children():
		if child is Control and child.visible:
			lowest = child
	return lowest


func _assert_at_the_bottom(panel: Control, state: String) -> void:
	await wait_process_frames(3)
	var box: VBoxContainer = panel.get_node("Panel/Box")
	var lowest := _lowest_visible(box)
	var text: Label = panel.get_node("%Text")
	assert_ne(lowest, text, "%s: something sits under the text" % state)
	assert_almost_eq(lowest.position.y + lowest.size.y, box.size.y, 1.0,
		"%s: %s touches the bottom" % [state, lowest.name])
	assert_true(text.visible and text.position.y < lowest.position.y, "%s: the text is above it" % state)


func test_the_event_choices_sit_at_the_bottom_in_every_state():
	main.start_game()
	var panel: Control = main.get_node("Overlay/EventPanel")
	panel.show_event(EventCatalog.supply_pod(main.colony, main.stockpile))
	await _assert_at_the_bottom(panel, "choices")
	panel.get_node("%Choices").get_child(0).pressed.emit()  # 派人去回收: pick who
	await _assert_at_the_bottom(panel, "targets")
	panel.show_result("結果")
	await _assert_at_the_bottom(panel, "result")


func test_the_event_choices_and_targets_are_12_px_apart():
	var panel: Control = main.get_node("Overlay/EventPanel")
	for list in ["%Choices", "%Targets"]:
		assert_eq((panel.get_node(list) as VBoxContainer).get_theme_constant("separation"), 12, list)


# --- A4: the toolbar after 取消 is one tool ---

func test_the_toolbar_reads_build_demolish_cancel_repair_priority():
	main.start_game()
	var texts := []
	for child in main.tool_bar.row().get_children():
		if child == main.build_menu:
			texts.append(main.build_menu.get_node("%BuildButton").text)
		elif child is Button and not child is OptionButton:
			texts.append(child.text)
	assert_eq(texts, ["建造", "拆除", "取消", "修理", "優先度"])
	assert_eq(FacilityTool.Tool.size(), 4, "no separate cancel-repair tool")
