extends GutTest

# A3 of docs/specs/features/020-backdrop.md: the backdrop is under the map and
# fills the 1920x1080 view; the map draws no stars of its own; the backdrop
# moves on while the game is paused (R1, R2, R7, R9).

const MainScene := preload("res://scenes/main.tscn")

var main: Node


func before_each():
	main = add_child_autofree(MainScene.instantiate())


func test_the_backdrop_is_drawn_under_the_map():
	var backdrop: Backdrop = main.backdrop
	assert_eq(backdrop.get_parent(), main)
	assert_lt(backdrop.get_index(), main.station_map.get_index(), "drawn before the map")
	assert_eq(backdrop.z_index, main.station_map.z_index)


func test_the_backdrop_fills_the_view():
	var backdrop: Backdrop = main.backdrop
	assert_eq(backdrop.sky.size, Vector2(1920, 1080))
	assert_eq(backdrop.position, Vector2.ZERO)


func test_the_map_draws_no_stars():
	# Drawn commands cannot be read back, so check the map's script: no star
	# colour, no sky of its own; space colour only for the holes (R9).
	var source := FileAccess.get_file_as_string("res://scenes/station_map.gd")
	assert_false(source.contains("STAR"), "station_map.gd mentions no star colour")
	assert_false(source.contains("_draw_space"), "station_map.gd draws no sky")
	assert_eq(source.count("SPACE_COLOR"), 2, "defined once, used once: the holes")


func test_the_backdrop_moves_on_while_paused():
	main.start_game()
	main.clock.paused = true
	var before: Array = main.backdrop.sky.stars()
	await wait_process_frames(5)
	assert_ne(main.backdrop.sky.stars(), before)


func test_the_planet_and_the_nebula_are_off_the_station():
	var backdrop: Backdrop = main.backdrop
	var circles: Array = [backdrop.planet()]
	circles.append_array(backdrop.nebula())
	for point in backdrop.ring():  # the ring reaches past the planet; give it its own width
		for side in [Vector2.ZERO, Vector2.ONE, -Vector2.ONE]:
			var edge: Vector2 = point + side * Backdrop.RING_WIDTH / 2.0
			assert_eq(main.grid.kind_of(_cell_at(edge)), StationGrid.Cell.SPACE,
					"the ring at %s is over the station" % edge)
	for circle in circles:
		for i in 72:
			for share in [0.25, 0.5, 0.75, 1.0]:
				var point: Vector2 = circle[0] + Vector2.from_angle(TAU * i / 72) * circle[1] * share
				assert_eq(main.grid.kind_of(_cell_at(point)), StationGrid.Cell.SPACE,
						"%s at %s is over the station" % [circle, point])


func _cell_at(screen_point: Vector2) -> Vector2i:
	var map_point: Vector2 = main.station_map.to_local(screen_point)
	return Vector2i((map_point / main.station_map.CELL_SIZE).floor())
