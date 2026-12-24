extends GutTest

# A3 of docs/specs/features/013-toolbar.md (wiring): the toolbar's tools in
# the game (R1), dragging a box with one (R2) and the red box (R4).

const MainScene := preload("res://scenes/main.tscn")
const Tool := FacilityTool.Tool
const STALL := FacilityCatalog.Kind.HYGIENE_STALL
const MATERIALS := Stockpile.Kind.MATERIALS

var main: Node
var hud: CanvasLayer
var bar: Control


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)
	main.clock.paused = true
	hud = main.get_node("Hud")
	bar = main.tool_bar


func _mouse(cell: Vector2i, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = main.station_map.to_global(main.station_map.cell_to_pixel(Vector2(cell)))
	main._unhandled_input(event)


func _move(cell: Vector2i) -> void:
	var event := InputEventMouseMotion.new()
	event.position = main.station_map.to_global(main.station_map.cell_to_pixel(Vector2(cell)))
	main._unhandled_input(event)


func _drag(from: Vector2i, to: Vector2i) -> void:
	_mouse(from, true)
	_move(to)
	_mouse(to, false)


func _esc() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	main._unhandled_input(event)


## Cells far from every colonist where `kind` fits, `count` of them in one
## row, `step` cells apart.
func _free_row(count: int, kind := STALL, step := 2) -> Array[Vector2i]:
	for cell in main.grid.walkable_cells():
		var row: Array[Vector2i] = []
		for i in count:
			row.append(cell + Vector2i(i * step, 0))
		var clear := row.all(func(c: Vector2i) -> bool:
			for walker in main.wanderers.values():
				if Vector2(walker.cell).distance_to(Vector2(c)) < 3.0:
					return false
			return main.construction.can_place(kind, c))
		if clear:
			return row
	fail_test("no free row")
	return []


func _built_stalls(count: int) -> Array[Facility]:
	var stalls: Array[Facility] = []
	for cell in _free_row(count):
		var stall: Facility = main.construction.place(STALL, cell)
		stall.built = true
		for c in stall.cells():
			main.grid.set_blocked(c, true)
		stalls.append(stall)
	return stalls


# --- R1: choosing and leaving ---

func test_the_toolbar_has_the_five_tools_and_priority_three():
	for tool in [Tool.DEMOLISH, Tool.CANCEL, Tool.REPAIR, Tool.CANCEL_REPAIR, Tool.PRIORITY]:
		assert_true(bar.button_of(tool).toggle_mode)
	assert_eq(bar.priority(), 3)
	assert_eq(main.current_tool(), FacilityTool.NONE)


func test_choosing_a_tool_folds_the_build_menu_and_stops_placing():
	main.build_menu.toggle()
	main._start_placing(STALL)
	main.build_menu.toggle()
	bar.choose(Tool.DEMOLISH)
	assert_eq(main.current_tool(), Tool.DEMOLISH)
	assert_eq(main.placing_kind(), -1)
	assert_false(main.build_menu.get_node("%CategoryList").visible)


func test_placing_leaves_the_tool():
	bar.choose(Tool.DEMOLISH)
	main._start_placing(STALL)
	assert_eq(main.current_tool(), FacilityTool.NONE)
	assert_false(bar.button_of(Tool.DEMOLISH).button_pressed)


func test_only_one_tool_at_a_time():
	bar.choose(Tool.DEMOLISH)
	bar.choose(Tool.REPAIR)
	assert_eq(main.current_tool(), Tool.REPAIR)
	assert_false(bar.button_of(Tool.DEMOLISH).button_pressed)


func test_pressing_the_tool_again_leaves_it():
	bar.choose(Tool.DEMOLISH)
	bar.button_of(Tool.DEMOLISH).button_pressed = false
	assert_eq(main.current_tool(), FacilityTool.NONE)


func test_esc_and_right_click_leave_the_tool():
	bar.choose(Tool.DEMOLISH)
	_esc()
	assert_eq(main.current_tool(), FacilityTool.NONE)
	assert_false(bar.button_of(Tool.DEMOLISH).button_pressed)
	bar.choose(Tool.DEMOLISH)
	_mouse(Vector2i(28, 15), true, MOUSE_BUTTON_RIGHT)
	assert_eq(main.current_tool(), FacilityTool.NONE)


# --- R2: the box ---

func test_dragging_applies_to_the_box_and_keeps_the_tool():
	var stalls := _built_stalls(3)
	bar.choose(Tool.DEMOLISH)
	_drag(stalls[0].origin, stalls[1].origin)
	assert_null(main.construction.find(stalls[0].id))
	assert_null(main.construction.find(stalls[1].id))
	assert_not_null(main.construction.find(stalls[2].id), "outside the box")
	assert_eq(main.current_tool(), Tool.DEMOLISH)


func test_dragging_backwards_covers_the_same_box():
	var stalls := _built_stalls(2)
	bar.choose(Tool.DEMOLISH)
	_drag(stalls[1].origin, stalls[0].origin)
	assert_eq(main.construction.facilities(), [])


func test_a_single_click_applies_to_one_cell():
	var stalls := _built_stalls(2)
	bar.choose(Tool.DEMOLISH)
	_mouse(stalls[0].origin, true)
	_mouse(stalls[0].origin, false)
	assert_null(main.construction.find(stalls[0].id))
	assert_not_null(main.construction.find(stalls[1].id))


func test_the_box_shows_while_dragging_only():
	bar.choose(Tool.DEMOLISH)
	_mouse(Vector2i(10, 10), true)
	_move(Vector2i(12, 11))
	assert_eq(main.station_map.tool_box(), {"rect": Rect2i(10, 10, 3, 2), "warning": false})
	_mouse(Vector2i(12, 11), false)
	assert_eq(main.station_map.tool_box(), {})


func test_a_left_click_with_a_tool_opens_no_info_panel():
	var stalls := _built_stalls(1)
	bar.choose(Tool.PRIORITY)
	_mouse(stalls[0].origin, true)
	_mouse(stalls[0].origin, false)
	assert_false(hud.get_node("%InfoPanel").visible)


func test_the_priority_tool_uses_the_picker():
	var cell := _free_row(1)[0]
	var blueprint: Facility = main.construction.place(STALL, cell)
	bar.picker().select(bar.picker().get_item_index(5))
	bar.choose(Tool.PRIORITY)
	_drag(cell, cell)
	assert_eq(blueprint.priority, 5)


# --- R4: the red box ---

func test_the_box_is_red_when_a_repair_cannot_be_paid_and_nothing_is_repaired():
	var bays: Array[Facility] = []
	for cell in _free_row(2, FacilityCatalog.Kind.FABRICATOR, 3):
		var bay: Facility = main.construction.place(FacilityCatalog.Kind.FABRICATOR, cell)
		bay.built = true
		for c in bay.cells():
			main.grid.set_blocked(c, true)
		assert_true(main.production.break_down(bay.id))
		bays.append(bay)
	assert_eq(bays.size(), 2, "two broken facilities to box")
	var stock: Stockpile = main.stockpile
	stock.take(MATERIALS, stock.amount(MATERIALS))
	stock.add(MATERIALS, Production.REPAIR_COST)  # enough for one, not two
	bar.choose(Tool.REPAIR)
	_mouse(bays[0].origin, true)
	_move(bays[1].origin)
	assert_true(main.station_map.tool_box().warning)
	_mouse(bays[1].origin, false)
	assert_false(bays[0].repair_ordered)
	assert_false(bays[1].repair_ordered)
	assert_eq(stock.amount(MATERIALS), Production.REPAIR_COST)
