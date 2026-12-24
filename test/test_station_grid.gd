extends GutTest

# A5 and A11 of docs/specs/features/001-base-skeleton.md; A3 of 021-floor-cracks.md

const NEIGHBOURS := [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]


func _is_four_way_step(a: Vector2i, b: Vector2i) -> bool:
	var d := (b - a).abs()
	return d.x + d.y == 1


func _assert_valid_path(grid: StationGrid, path: Array[Vector2i], from: Vector2i, to: Vector2i):
	assert_gt(path.size(), 0, "path should exist")
	if path.is_empty():
		return
	assert_eq(path.front(), from)
	assert_eq(path.back(), to)
	for i in path.size():
		assert_true(grid.is_floor(path[i]), "path leaves the floor at %s" % path[i])
		if i > 0:
			assert_true(_is_four_way_step(path[i - 1], path[i]), "jump between %s and %s" % [path[i - 1], path[i]])


## A grid that is floor everywhere.
func _open_grid(size: Vector2i) -> StationGrid:
	var grid := StationGrid.new(size)
	grid.add_room_rect(Rect2i(Vector2i.ZERO, size))
	return grid


# 5x5 floor, wall down column 2 except the bottom row:
#   . . # . .
#   . . # . .
#   . . # . .
#   . . # . .
#   . . . . .
func _grid_with_wall_column() -> StationGrid:
	var grid := _open_grid(Vector2i(5, 5))
	for y in 4:
		grid.set_wall(Vector2i(2, y))
	return grid


# --- A5: pathfinding ---

func test_path_goes_around_a_wall():
	var grid := _grid_with_wall_column()
	var path := grid.find_path(Vector2i(0, 0), Vector2i(4, 0))
	_assert_valid_path(grid, path, Vector2i(0, 0), Vector2i(4, 0))
	assert_has(path, Vector2i(2, 4), "the only gap is at the bottom")


func test_path_to_the_same_cell_has_length_one():
	var grid := _open_grid(Vector2i(3, 3))
	assert_eq(grid.find_path(Vector2i(1, 1), Vector2i(1, 1)), [Vector2i(1, 1)] as Array[Vector2i])


func test_no_path_into_a_wall():
	var grid := _grid_with_wall_column()
	assert_eq(grid.find_path(Vector2i(0, 0), Vector2i(2, 0)).size(), 0)


func test_no_path_when_sealed_off():
	var grid := _grid_with_wall_column()
	grid.set_wall(Vector2i(2, 4))
	assert_eq(grid.find_path(Vector2i(0, 0), Vector2i(4, 0)).size(), 0)


func test_no_path_outside_the_grid():
	var grid := _open_grid(Vector2i(3, 3))
	assert_eq(grid.find_path(Vector2i(0, 0), Vector2i(5, 5)).size(), 0)


func test_outside_the_grid_is_space():
	var grid := _open_grid(Vector2i(3, 3))
	assert_eq(grid.kind_of(Vector2i(-1, 0)), StationGrid.Cell.SPACE)
	assert_eq(grid.kind_of(Vector2i(3, 1)), StationGrid.Cell.SPACE)
	assert_false(grid.is_floor(Vector2i(-1, 0)))


func test_a_new_grid_is_all_space():
	var grid := StationGrid.new(Vector2i(4, 3))
	assert_eq(grid.floor_cells().size(), 0)
	assert_eq(grid.kind_of(Vector2i(1, 1)), StationGrid.Cell.SPACE)


# --- A11: rooms ---

func test_ellipse_room_is_floor_inside_but_not_in_its_corners():
	var grid := StationGrid.new(Vector2i(12, 8))
	grid.add_room_ellipse(Rect2i(1, 1, 10, 6))
	assert_true(grid.is_floor(Vector2i(5, 3)), "centre is floor")
	assert_true(grid.is_floor(Vector2i(1, 3)), "left tip is floor")
	assert_false(grid.is_floor(Vector2i(1, 1)), "rect corner is outside the ellipse")
	assert_eq(grid.kind_of(Vector2i(0, 0)), StationGrid.Cell.SPACE)


func test_walls_hug_the_floor_and_nothing_else():
	var grid := StationGrid.new(Vector2i(12, 8))
	grid.add_room_ellipse(Rect2i(1, 1, 10, 6))
	_assert_walls_hug_floor(grid)


func test_default_hall_walls_hug_the_floor():
	_assert_walls_hug_floor(StationGrid.make_hall())


func _assert_walls_hug_floor(grid: StationGrid) -> void:
	for x in grid.size.x:
		for y in grid.size.y:
			var cell := Vector2i(x, y)
			var next_to_floor := false
			for d in NEIGHBOURS:
				if grid.is_floor(cell + d):
					next_to_floor = true
			match grid.kind_of(cell):
				StationGrid.Cell.WALL:
					assert_true(next_to_floor, "wall at %s touches no floor" % cell)
				StationGrid.Cell.SPACE:
					assert_false(next_to_floor, "floor at the edge of space near %s" % cell)


func test_two_rooms_joined_by_a_corridor_are_reachable():
	var grid := StationGrid.new(Vector2i(24, 10))
	grid.add_room_ellipse(Rect2i(1, 1, 8, 8))
	grid.add_room_rect(Rect2i(15, 2, 8, 6))
	assert_eq(grid.find_path(Vector2i(5, 5), Vector2i(18, 5)).size(), 0, "not joined yet")
	grid.add_room_rect(Rect2i(8, 5, 8, 1))  # corridor
	_assert_valid_path(grid, grid.find_path(Vector2i(5, 5), Vector2i(18, 5)), Vector2i(5, 5), Vector2i(18, 5))


func test_corridor_through_a_wall_turns_it_into_floor():
	var grid := StationGrid.new(Vector2i(12, 6))
	grid.add_room_rect(Rect2i(1, 1, 4, 4))
	assert_eq(grid.kind_of(Vector2i(5, 2)), StationGrid.Cell.WALL)
	grid.add_room_rect(Rect2i(5, 2, 3, 1))
	assert_true(grid.is_floor(Vector2i(5, 2)))


func test_default_hall_is_an_ellipse():
	var grid := StationGrid.make_hall()
	var centre := StationGrid.DEFAULT_HALL_SIZE / 2
	var top := Vector2i(centre.x, 2)
	var bottom := Vector2i(centre.x, StationGrid.DEFAULT_HALL_SIZE.y - 3)
	assert_true(grid.is_floor(centre))
	assert_eq(grid.kind_of(Vector2i(0, 0)), StationGrid.Cell.SPACE)
	assert_eq(grid.kind_of(Vector2i(1, 1)), StationGrid.Cell.SPACE)
	_assert_valid_path(grid, grid.find_path(top, bottom), top, bottom)


# --- 004 A1: cells blocked by facilities (set_blocked, would_split) ---

func test_a_blocked_cell_stays_floor_but_paths_go_around_it():
	var grid := _open_grid(Vector2i(3, 3))
	grid.set_blocked(Vector2i(1, 0), true)
	grid.set_blocked(Vector2i(1, 1), true)
	assert_eq(grid.kind_of(Vector2i(1, 0)), StationGrid.Cell.FLOOR)
	assert_true(grid.is_blocked(Vector2i(1, 0)))
	assert_false(grid.is_walkable(Vector2i(1, 0)))
	var path := grid.find_path(Vector2i(0, 0), Vector2i(2, 0))
	_assert_valid_path(grid, path, Vector2i(0, 0), Vector2i(2, 0))
	assert_has(path, Vector2i(1, 2), "the only way round is the bottom row")


func test_no_path_into_a_blocked_cell():
	var grid := _open_grid(Vector2i(3, 3))
	grid.set_blocked(Vector2i(1, 1), true)
	assert_eq(grid.find_path(Vector2i(0, 0), Vector2i(1, 1)).size(), 0)


func test_unblocking_lets_paths_through_again():
	var grid := _open_grid(Vector2i(3, 1))
	grid.set_blocked(Vector2i(1, 0), true)
	assert_eq(grid.find_path(Vector2i(0, 0), Vector2i(2, 0)).size(), 0)
	grid.set_blocked(Vector2i(1, 0), false)
	assert_eq(grid.find_path(Vector2i(0, 0), Vector2i(2, 0)).size(), 3)


func test_only_floor_can_be_blocked():
	var grid := _grid_with_wall_column()
	grid.set_blocked(Vector2i(2, 0), true)
	grid.set_blocked(Vector2i(-1, 0), true)
	assert_false(grid.is_blocked(Vector2i(2, 0)))
	assert_false(grid.is_blocked(Vector2i(-1, 0)))
	assert_true(grid.is_wall(Vector2i(2, 0)))


func test_blocking_the_only_gap_would_split_the_floor():
	var grid := _grid_with_wall_column()
	var gap: Array[Vector2i] = [Vector2i(2, 4)]
	assert_true(grid.would_split(gap))


func test_blocking_inside_an_open_room_does_not_split_the_floor():
	var grid := _open_grid(Vector2i(5, 5))
	var middle: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 3)]
	assert_false(grid.would_split(middle))


func test_cells_already_blocked_count_when_checking_a_split():
	# 5x5 open floor with a wall row at y = 2 except x = 1 and x = 3.
	var grid := _open_grid(Vector2i(5, 5))
	for x in [0, 2, 4]:
		grid.set_wall(Vector2i(x, 2))
	var left: Array[Vector2i] = [Vector2i(1, 2)]
	var right: Array[Vector2i] = [Vector2i(3, 2)]
	assert_false(grid.would_split(left), "the right gap still joins top and bottom")
	grid.set_blocked(Vector2i(3, 2), true)
	assert_true(grid.would_split(left))
	assert_false(grid.would_split(right), "already blocked, nothing changes")


func test_floor_already_split_elsewhere_does_not_block_placing():
	var grid := StationGrid.new(Vector2i(14, 6))
	grid.add_room_rect(Rect2i(1, 1, 4, 4))
	grid.add_room_rect(Rect2i(9, 1, 4, 4))
	var corner: Array[Vector2i] = [Vector2i(1, 1)]
	assert_false(grid.would_split(corner), "the two rooms were never joined")


func test_walkable_cells_leave_out_blocked_ones():
	var grid := _open_grid(Vector2i(3, 1))
	grid.set_blocked(Vector2i(2, 0), true)
	assert_eq(grid.walkable_cells(), [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i])


func test_nearest_walkable_crosses_blocked_floor_but_not_walls():
	var grid := _open_grid(Vector2i(5, 1))
	grid.set_wall(Vector2i(0, 0))
	grid.set_blocked(Vector2i(1, 0), true)
	grid.set_blocked(Vector2i(2, 0), true)
	assert_eq(grid.nearest_walkable(Vector2i(1, 0)), Vector2i(3, 0))
	assert_eq(grid.nearest_walkable(Vector2i(4, 0)), Vector2i(4, 0), "already walkable")


# --- feature 021, R3: cracked floor (A3 of 021-floor-cracks.md) ---

func test_a_cracked_cell_is_floor_but_not_walkable():
	var grid := _open_grid(Vector2i(3, 1))
	grid.set_cracked(Vector2i(1, 0), true)
	assert_true(grid.is_floor(Vector2i(1, 0)))
	assert_true(grid.is_cracked(Vector2i(1, 0)))
	assert_false(grid.is_walkable(Vector2i(1, 0)))
	assert_eq(grid.walkable_cells(), [Vector2i(0, 0), Vector2i(2, 0)] as Array[Vector2i])
	assert_true(grid.find_path(Vector2i(0, 0), Vector2i(2, 0)).is_empty(), "no way past it")


func test_cracked_cells_lists_only_the_cracks_row_by_row():
	var grid := _open_grid(Vector2i(4, 3))
	grid.set_cracked(Vector2i(3, 2), true)
	grid.set_cracked(Vector2i(2, 0), true)
	grid.set_cracked(Vector2i(0, 2), true)
	assert_eq(grid.cracked_cells(), [Vector2i(2, 0), Vector2i(0, 2), Vector2i(3, 2)] as Array[Vector2i])
	grid.set_cracked(Vector2i(2, 0), false)
	assert_eq(grid.cracked_cells(), [Vector2i(0, 2), Vector2i(3, 2)] as Array[Vector2i])


func test_mending_a_crack_opens_the_way_again():
	var grid := _open_grid(Vector2i(3, 1))
	grid.set_cracked(Vector2i(1, 0), true)
	grid.set_cracked(Vector2i(1, 0), false)
	assert_true(grid.is_walkable(Vector2i(1, 0)))
	assert_eq(grid.find_path(Vector2i(0, 0), Vector2i(2, 0)).size(), 3)


func test_walls_and_space_do_not_crack():
	var grid := _open_grid(Vector2i(3, 1))
	grid.set_wall(Vector2i(0, 0))
	grid.set_cracked(Vector2i(0, 0), true)
	grid.set_cracked(Vector2i(-1, 0), true)
	assert_false(grid.is_cracked(Vector2i(0, 0)))
	assert_false(grid.is_cracked(Vector2i(-1, 0)))


func test_unblocking_a_cracked_cell_leaves_it_cracked():
	var grid := _open_grid(Vector2i(3, 1))
	grid.set_cracked(Vector2i(1, 0), true)
	grid.set_blocked(Vector2i(1, 0), true)
	grid.set_blocked(Vector2i(1, 0), false)
	assert_false(grid.is_walkable(Vector2i(1, 0)), "demolishing does not mend it")
	assert_true(grid.find_path(Vector2i(0, 0), Vector2i(2, 0)).is_empty())


func test_cracks_may_split_the_floor():
	var grid := _open_grid(Vector2i(5, 1))
	grid.set_cracked(Vector2i(2, 0), true)
	assert_true(grid.find_path(Vector2i(0, 0), Vector2i(4, 0)).is_empty(), "cut in two for now")
	var far_end: Array[Vector2i] = [Vector2i(4, 0)]
	assert_false(grid.would_split(far_end), "building at the far end cuts nothing more")
	assert_eq(grid.nearest_walkable(Vector2i(2, 0)), Vector2i(1, 0))


func test_walling_in_a_crack_counts_as_a_split():
	# Building on (1, 0) would leave the crack at (0, 0) with no walkable side,
	# so nobody could ever mend it (S3 of 021).
	var grid := _open_grid(Vector2i(3, 1))
	grid.set_cracked(Vector2i(0, 0), true)
	var middle: Array[Vector2i] = [Vector2i(1, 0)]
	assert_true(grid.would_split(middle))


# --- steps_between: how far a walk is ---

func test_steps_between_counts_moves_not_cells():
	var grid := _open_grid(Vector2i(5, 1))
	assert_eq(grid.steps_between(Vector2i(0, 0), Vector2i(4, 0)), 4.0)


func test_steps_between_goes_round_what_blocks_the_way():
	var grid := _open_grid(Vector2i(3, 2))
	grid.set_blocked(Vector2i(1, 0), true)
	assert_eq(grid.steps_between(Vector2i(0, 0), Vector2i(2, 0)), 4.0)


func test_steps_between_a_cell_and_itself_is_zero_even_off_the_floor():
	var grid := StationGrid.new(Vector2i(3, 1))
	assert_eq(grid.steps_between(Vector2i(1, 0), Vector2i(1, 0)), 0.0)


func test_steps_between_is_inf_without_a_way():
	var grid := StationGrid.new(Vector2i(5, 1))
	grid.add_room_rect(Rect2i(0, 0, 1, 1))
	grid.add_room_rect(Rect2i(4, 0, 1, 1))
	assert_eq(grid.steps_between(Vector2i(0, 0), Vector2i(4, 0)), INF)
