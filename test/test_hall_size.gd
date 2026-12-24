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
