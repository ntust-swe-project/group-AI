extends GutTest

# A5, R9 and T5 of docs/specs/features/012-basic-art.md. Written by the agent (Q3).

const MainScene := preload("res://scenes/main.tscn")
## The top HUD controls that must share one style (R9), by unique name.
const STYLED := ["TimeBarPanel", "InfoPanel", "DebugBarPanel", "BuildMenu", "ToolBar"]

var main: Node
var hud: CanvasLayer


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)
	main.clock.paused = true
	hud = main.get_node("Hud")


# --- the warning range (A5) ---

func test_body_needs_warn_only_below_30():
	assert_true(NeedBars.is_warning(&"hunger", 29.9))
	assert_false(NeedBars.is_warning(&"hunger", 30.0), "exactly 30 is not a warning")
	assert_false(NeedBars.is_warning(&"hunger", 30.1))
	assert_false(NeedBars.is_warning(&"hunger", 71.0), "high is fine for a body need")
	for need in [&"thirst", &"body_temp", &"relief", &"stamina"]:
		assert_true(NeedBars.is_warning(need, 29.0), "%s at 29 warns" % need)
		assert_false(NeedBars.is_warning(need, 30.0), "%s at 30 does not" % need)


func test_mood_warns_below_30():
	assert_true(NeedBars.is_warning(&"mood", 29.0))
	assert_false(NeedBars.is_warning(&"mood", 30.0))


func test_stress_warns_only_above_70():
	assert_false(NeedBars.is_warning(&"stress", 70.0), "exactly 70 is not a warning")
	assert_true(NeedBars.is_warning(&"stress", 70.1))
	assert_false(NeedBars.is_warning(&"stress", 29.0), "low stress is fine")


# --- bar length (A5) ---

func test_bar_length_is_proportional_to_the_value():
	assert_eq(NeedBars.bar_fraction(0.0), 0.0)
	assert_almost_eq(NeedBars.bar_fraction(50.0), 0.5, 0.0001)
	assert_eq(NeedBars.bar_fraction(100.0), 1.0)
	assert_eq(NeedBars.bar_fraction(-5.0), 0.0, "clamped below 0")
	assert_eq(NeedBars.bar_fraction(130.0), 1.0, "clamped above 100")


# --- the panel (A5): text unchanged, warning in the bar column ---

func _show_first() -> Colonist:
	var colonist: Colonist = main.colony.colonists[0]
	hud.show_colonist(colonist, main.wanderers[colonist.id].tasks)
	return colonist


func _lines(unique_name: String) -> PackedStringArray:
	return hud.get_node("%" + unique_name).text.split("\n")


func _rows(unique_name: String) -> Array:
	return hud.get_node("%" + unique_name + "Bars").rows()


## The bar row beside the line that starts with `name`.
func _row_for(unique_name: String, name: String) -> Dictionary:
	var lines := _lines(unique_name)
	for i in lines.size():
		if lines[i].begins_with(name + " "):
			return _rows(unique_name)[i]
	fail_test("no line for " + name)
	return {}


func test_low_thirst_warns_and_keeps_its_text():
	var colonist := _show_first()
	colonist.physiology.thirst = 20.0
	hud._process(0.0)
	assert_has(_lines("InfoBody"), "喝 20")
	assert_true(_row_for("InfoBody", "喝").warning)
	assert_almost_eq(_row_for("InfoBody", "喝").value, 20.0, 0.0001)


func test_thirst_at_30_does_not_warn():
	var colonist := _show_first()
	colonist.physiology.thirst = 30.0
	hud._process(0.0)
	assert_has(_lines("InfoBody"), "喝 30")
	assert_false(_row_for("InfoBody", "喝").warning)


func test_stress_just_over_70_is_shown_as_71_and_warns():
	var colonist := _show_first()
	colonist.psychology.stress = 70.4
	hud._process(0.0)
	assert_has(_lines("InfoMind"), "壓力 71")
	assert_true(_row_for("InfoMind", "壓力").warning)


func test_stress_at_70_is_shown_as_70_without_a_warning():
	var colonist := _show_first()
	colonist.psychology.stress = 70.0
	hud._process(0.0)
	assert_has(_lines("InfoMind"), "壓力 70")
	assert_false(_row_for("InfoMind", "壓力").warning)


func test_one_bar_per_text_line():
	_show_first()
	hud._process(0.0)
	for section in ["InfoBody", "InfoMind"]:
		assert_eq(_rows(section).size(), _lines(section).size(), "%s: rows match lines" % section)


func test_the_bars_hide_with_the_needs_for_a_facility():
	_show_first()
	assert_true(hud.get_node("%InfoBodyBars").is_visible_in_tree())
	var stall: Facility = main.construction.place(FacilityCatalog.Kind.HYGIENE_STALL, _free_cell())
	hud.show_facility(stall.id)
	assert_false(hud.get_node("%InfoBodyBars").is_visible_in_tree())
	assert_false(hud.get_node("%InfoMindBars").is_visible_in_tree())


func _free_cell() -> Vector2i:
	for cell in main.grid.walkable_cells():
		if main.construction.can_place(FacilityCatalog.Kind.HYGIENE_STALL, cell):
			return cell
	fail_test("no free cell")
	return Vector2i.ZERO


# --- one UI style (R9) ---

func test_the_top_controls_share_one_theme():
	var first: Theme = hud.get_node("%" + STYLED[0]).theme
	assert_not_null(first)
	for unique_name in STYLED:
		assert_same(hud.get_node("%" + unique_name).theme, first, "%s uses the shared theme" % unique_name)


func test_panels_and_buttons_are_opaque():
	for unique_name in ["TimeBarPanel", "InfoPanel", "DebugBarPanel", "ToolBar"]:
		var box: StyleBox = hud.get_node("%" + unique_name).get_theme_stylebox("panel")
		assert_true(box is StyleBoxFlat, "%s has a flat panel" % unique_name)
		if box is StyleBoxFlat:
			assert_eq(box.bg_color.a, 1.0, "%s panel is opaque" % unique_name)
	var build: Button = hud.get_node("%BuildMenu").get_node("%BuildButton")
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box: StyleBox = build.get_theme_stylebox(state)
		assert_true(box is StyleBoxFlat and box.bg_color.a == 1.0, "button %s is opaque" % state)


func test_the_overlay_panels_use_the_ui_style():
	# T5 (I11): the start, event and summary screens, not only the HUD.
	for panel_name in ["StartPanel", "EventPanel", "SummaryPanel"]:
		var panel: Control = main.get_node("Overlay/" + panel_name)
		assert_not_null(panel.theme, "%s has the UI style" % panel_name)
		var buttons := panel.find_children("*", "Button", true, false)
		var labels := panel.find_children("*", "Label", true, false)
		assert_gt(buttons.size(), 0, "%s has a button" % panel_name)
		assert_gt(labels.size(), 0, "%s has a label" % panel_name)
		if buttons.is_empty() or labels.is_empty():
			continue
		# Feature 019, I1: skip 開始遊戲 and 再玩一次, which wear the accent.
		var plain := buttons.filter(func(b: Button) -> bool: return b.theme_type_variation == &"")
		var button: Button = plain[0]
		var box: StyleBox = button.get_theme_stylebox("normal")
		assert_true(box is StyleBoxFlat and box.bg_color == Palette.BUTTON, "%s buttons are styled" % panel_name)
		var label: Label = labels[0]
		assert_eq(label.get_theme_color("font_color"), Palette.TEXT, "%s text uses the palette" % panel_name)


func test_each_overlay_panel_holds_its_content_in_an_opaque_base_panel():
	# R9, found in S3: the summary screen had text straight on the backdrop. The
	# start screen lays its title on the picture instead (feature 024, R2).
	for panel_name in ["EventPanel", "SummaryPanel"]:
		var panel: Control = main.get_node("Overlay/" + panel_name)
		var base := panel.get_node_or_null("Panel") as PanelContainer
		assert_not_null(base, "%s has a base panel" % panel_name)
		if base == null:
			continue
		var box := base.get_theme_stylebox("panel") as StyleBoxFlat
		assert_not_null(box, "%s base panel is flat" % panel_name)
		if box:
			assert_eq(box.bg_color, Palette.PANEL, "%s base panel is opaque" % panel_name)
			assert_eq(box.corner_radius_top_left, UiTheme.PANEL_RADIUS, "%s has round corners" % panel_name)
		for type in ["Label", "Button"]:
			for node in panel.find_children("*", type, true, false):
				assert_true(base.is_ancestor_of(node), "%s: %s is on the base panel" % [panel_name, node.name])


func test_a_name_the_trip_would_break_is_readable_in_every_button_state():
	# A6, found in S3: the red was 3.59:1 on the hovered button.
	var sent: Colonist = main.colony.colonists[0]
	sent.physiology.stamina = 25.0  # the trip costs more
	var panel: Control = main.get_node("Overlay/EventPanel")
	panel.show_event(EventCatalog.supply_pod(main.colony, main.stockpile))
	panel.get_node("%Choices").get_child(0).pressed.emit()
	var button: Button = null
	for target in panel.get_node("%Targets").get_children():
		if target.text.begins_with(sent.name):
			button = target
	assert_not_null(button)
	if button == null:
		return
	assert_string_contains(button.text, "會失能")
	var font_of := {"normal": "font_color", "hover": "font_hover_color", "pressed": "font_pressed_color"}
	for state in font_of:
		var text := button.get_theme_color(font_of[state])
		var ground: Color = (button.get_theme_stylebox(state) as StyleBoxFlat).bg_color
		assert_ne(text, Palette.TEXT, "%s: the name is red" % state)
		assert_true(Palette.contrast(text, ground) >= 4.5,
			"%s: contrast %.2f, below 4.5" % [state, Palette.contrast(text, ground)])
		assert_has(Palette.TEXT_PAIRS, [text, ground], "%s: the pair is in the palette's list" % state)


func test_the_resource_bar_has_four_icons():
	var icons := []
	for node in hud.get_node("%ResourceBar").find_children("*", "", true, false):
		if node is ResourceIcon:
			icons.append(node.kind)
	assert_eq(icons.size(), 4)
	for kind in ResourceIcon.Kind.values():
		assert_has(icons, kind)


func test_facility_buttons_have_an_image_and_the_same_text():
	var menu: Control = hud.get_node("%BuildMenu")
	for category in FacilityCatalog.CATEGORIES:
		menu.open_category(category)
		var buttons: Array = menu.get_node("%KindList").get_children()
		var kinds := FacilityCatalog.kinds_in(category)
		assert_eq(buttons.size(), kinds.size())
		for i in kinds.size():
			assert_eq(buttons[i].icon, Art.facility(kinds[i]))
			assert_eq(buttons[i].text, "%s（%d）" % [FacilityCatalog.display_name(kinds[i]), FacilityCatalog.cost_of(kinds[i])])
	await get_tree().process_frame  # let the replaced buttons free before GUT counts orphans
