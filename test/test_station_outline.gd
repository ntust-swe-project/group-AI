extends GutTest

# The outer wall of feature 007 (organiser request 2026-12-17): the station's
# edge against space is traced from the grid and its corners are rounded,
# without ever covering a floor cell. Written by the agent.


## A 5x5 grid with one floor cell in the middle: the station (floor + its
## wall ring) is the 3x3 block from (1, 1) to (3, 3).
func _small_station() -> StationGrid:
	var grid := StationGrid.new(Vector2i(5, 5))
	grid.add_room_rect(Rect2i(2, 2, 1, 1))
	return grid


## Four corridors round a courtyard: the cells next to the corridors become
## wall, and the 4x4 middle from (4, 4) to (7, 7) stays space, a hole.
func _ring_station() -> StationGrid:
	var grid := StationGrid.new(Vector2i(12, 12))
	grid.add_room_rect(Rect2i(2, 2, 8, 1))
	grid.add_room_rect(Rect2i(2, 9, 8, 1))
	grid.add_room_rect(Rect2i(2, 2, 1, 8))
	grid.add_room_rect(Rect2i(9, 2, 1, 8))
	return grid


func _square() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)])


func test_a_square_station_traces_to_its_four_corners():
	var loops := StationOutline.trace(_small_station())
	assert_eq(loops.size(), 1, "one piece of station, one loop")
	var corners := Array(loops[0])
	assert_eq(corners.size(), 4, "straight runs are merged: only the corners stay")
	for corner in [Vector2(1, 1), Vector2(4, 1), Vector2(4, 4), Vector2(1, 4)]:
		assert_has(corners, corner)


func test_an_empty_grid_has_no_outline():
	assert_eq(StationOutline.trace(StationGrid.new(Vector2i(4, 4))).size(), 0)


func test_a_hole_is_traced_as_its_own_loop_running_the_other_way():
	var loops := StationOutline.trace(_ring_station())
	assert_eq(loops.size(), 2, "the outside and the courtyard")
	var holes := loops.filter(func(loop): return StationOutline.is_hole(loop))
	assert_eq(holes.size(), 1, "only the courtyard is a hole")
	var corners := Array(holes[0])
	assert_eq(corners.size(), 4)
	for corner in [Vector2(4, 4), Vector2(8, 4), Vector2(8, 8), Vector2(4, 8)]:
		assert_has(corners, corner)


func test_pieces_touching_at_a_corner_trace_as_two_loops():
	# Two wall cells meet only at the point (2, 2): two squares, not one figure 8.
	var grid := StationGrid.new(Vector2i(5, 5))
	grid.set_wall(Vector2i(1, 1))
	grid.set_wall(Vector2i(2, 2))
	var loops := StationOutline.trace(grid)
	assert_eq(loops.size(), 2)
	for loop in loops:
		assert_eq(loop.size(), 4, "each piece is its own square")
		assert_false(StationOutline.is_hole(loop))


func test_each_corner_becomes_a_short_arc():
	var rounded := StationOutline.round_corners(_square(), 0.5)
	assert_eq(rounded.size(), 4 * (StationOutline.ARC_STEPS + 1))
	# The first corner's arc runs from half a cell before it to half a cell after.
	assert_eq(rounded[0], Vector2(0, 0.5))
	assert_eq(rounded[StationOutline.ARC_STEPS], Vector2(0.5, 0))


func test_straight_runs_are_kept():
	# The sides of the square stay on their lines: only the corners move.
	for point in StationOutline.round_corners(_square(), 0.5):
		var on_a_side := is_zero_approx(point.x) or is_equal_approx(point.x, 4.0) \
				or is_zero_approx(point.y) or is_equal_approx(point.y, 4.0)
		var near_a_corner := point.distance_to(_nearest_corner(point)) <= 0.5
		assert_true(on_a_side or near_a_corner, "point %s left the square's sides" % point)


func test_the_radius_never_passes_the_middle_of_a_short_edge():
	# A 1-cell step cannot take a radius over half a cell from either end.
	var rounded := StationOutline.round_corners(_square(), 10.0)
	assert_eq(rounded[0], Vector2(0, 2))


func test_the_rounded_edge_never_covers_floor():
	var grid := StationGrid.make_hall()
	assert_eq(StationOutline.outline(grid).size(), 1, "the hall is one piece")
	_assert_off_the_floor(grid)


func test_the_rounded_edge_of_a_hole_never_covers_floor():
	_assert_off_the_floor(_ring_station())


func test_the_rounded_hall_can_be_filled():
	# draw_colored_polygon() draws nothing for a polygon it cannot triangulate.
	var loops := StationOutline.outline(StationGrid.make_hall())
	assert_gt(Geometry2D.triangulate_polygon(loops[0]).size(), 0)


## Every point of every rounded loop, and the middle of every piece between
## two points, lies off the floor.
func _assert_off_the_floor(grid: StationGrid) -> void:
	for loop in StationOutline.outline(grid):
		for i in loop.size():
			var middle := loop[i].lerp(loop[(i + 1) % loop.size()], 0.5)
			for point in [loop[i], middle]:
				var cell := Vector2i(point.floor())
				assert_ne(grid.kind_of(cell), StationGrid.Cell.FLOOR, "point %s lies on floor" % point)


func _nearest_corner(point: Vector2) -> Vector2:
	var best := Vector2.ZERO
	for corner in _square():
		if point.distance_to(corner) < point.distance_to(best):
			best = corner
	return best
