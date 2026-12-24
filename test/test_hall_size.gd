extends GutTest

# A1-A3 of docs/specs/features/015-hall-size.md: a 36 x 20 hall (R1) with the
# supply points moved into it (R4), drawn scaled so a cell is 46 px (R2),
# centred and clear of the time bar and the toolbar (R3), and still clicked
# where the mouse is (R5).

const MainScene := preload("res://scenes/main.tscn")

var main: Node


func before_each():
	main = add_child_autofree(MainScene.instantiate())


func test_the_hall_is_36_by_20():
	assert_eq(main.grid.size, Vector2i(36, 20))
	assert_true(main.grid.is_floor(Vector2i(18, 10)), "the centre is floor")
	for corner in [Vector2i(0, 0), Vector2i(35, 0), Vector2i(0, 19), Vector2i(35, 19)]:
		assert_eq(main.grid.kind_of(corner), StationGrid.Cell.SPACE, "%s is space" % corner)


func test_the_supply_points_are_in_the_new_hall():
	var points: SupplyPoints = main.station_map.supply_points
	assert_eq(points.cell_for(&"hunger"), Vector2i(9, 10))
	assert_eq(points.cell_for(&"thirst"), Vector2i(18, 10))
	for need in SupplyPoints.NEEDS:
		assert_true(main.grid.is_floor(points.cell_for(need)), "%s stands on floor" % need)


func test_a_cell_is_46_px_on_screen():
	var corner: Vector2 = main.station_map.to_global(Vector2.ZERO)
	var next: Vector2 = main.station_map.to_global(Vector2.ONE * main.station_map.CELL_SIZE)
	assert_almost_eq(next.x - corner.x, 46.0, 0.01)
	assert_almost_eq(next.y - corner.y, 46.0, 0.01)
	assert_eq(main.station_map.screen_size(), Vector2(36, 20) * 46.0)


func test_the_map_is_centred():
	var view: Vector2 = main.get_viewport_rect().size
	var top_left: Vector2 = main.station_map.position
	var bottom_right: Vector2 = top_left + main.station_map.screen_size()
	assert_almost_eq(top_left.x, view.x - bottom_right.x, 1.0, "as much room left as right")
	assert_almost_eq(top_left.y, view.y - bottom_right.y, 1.0, "as much room above as below")


func test_no_floor_is_under_the_time_bar_or_the_toolbar():
	await wait_process_frames(2)
	var hud: Node = main.get_node("Hud")
	var bars: Array[Rect2] = [hud.get_node("%TimeBarPanel").get_global_rect(), hud.get_node("%ToolBar").get_global_rect()]
	assert_gt(bars[1].size.y, 0.0, "the toolbar has been laid out")
	for cell in main.grid.floor_cells():
		var on_screen := Rect2(main.station_map.to_global(Vector2(cell) * main.station_map.CELL_SIZE), Vector2.ONE * 46.0)
		for bar in bars:
			assert_false(on_screen.intersects(bar), "floor %s is clear of %s" % [cell, bar])


func test_a_point_on_screen_finds_the_cell_under_it():
	for cell in [Vector2i(1, 10), Vector2i(18, 1), Vector2i(18, 10), Vector2i(34, 10), Vector2i(18, 18)]:
		for inside in [Vector2(0.1, 0.1), Vector2(0.5, 0.5), Vector2(0.9, 0.9)]:
			var point: Vector2 = main.station_map.to_global((Vector2(cell) + inside) * main.station_map.CELL_SIZE)
			assert_eq(main._cell_at(main.station_map.to_local(point)), cell, "%s at %s" % [cell, inside])
