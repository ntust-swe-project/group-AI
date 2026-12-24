extends GutTest

# A6 of docs/specs/features/001-base-skeleton.md (SYSTEM.md S1): logic classes
# must run without the scene tree, so none of them may be a Node.
# Held as Variant: with a static type, GDScript rejects `is Node` at parse time.


func _assert_pure(instance: Variant) -> void:
	assert_false(instance is Node)
	assert_true(instance is RefCounted)


func test_day_clock_is_not_a_node():
	_assert_pure(DayClock.new())


func test_colony_is_not_a_node():
	_assert_pure(Colony.new())


func test_colonist_is_not_a_node():
	_assert_pure(Colonist.new(1, "Ann"))


func test_station_grid_is_not_a_node():
	_assert_pure(StationGrid.new(Vector2i(3, 3)))


func test_feature_002_classes_are_not_nodes():
	_assert_pure(Assignment.new(1, Vector2i.ZERO, 1))
	_assert_pure(TaskQueue.new())
	_assert_pure(AssignmentBoard.new(StationGrid.new(Vector2i(3, 3))))
	_assert_pure(Wanderer.new(StationGrid.new(Vector2i(3, 3)), Vector2i.ZERO))


func test_feature_003_classes_are_not_nodes():
	# A8 of docs/specs/features/003-colonist-needs.md
	var grid := StationGrid.new(Vector2i(3, 3))
	_assert_pure(Physiology.new())
	_assert_pure(Psychology.new())
	_assert_pure(SupplyPoints.new())
	_assert_pure(ColonistCare.new(AssignmentBoard.new(grid), SupplyPoints.new(), Colony.new()))


func test_feature_004_classes_are_not_nodes():
	var grid := StationGrid.new(Vector2i(3, 3))
	_assert_pure(FacilityCatalog.new())
	_assert_pure(Facility.new(1, FacilityCatalog.Kind.HYGIENE_STALL, Vector2i.ZERO))
	_assert_pure(Construction.new(grid, AssignmentBoard.new(grid)))


func test_feature_005_classes_are_not_nodes():
	_assert_pure(Stockpile.new())
	var grid := StationGrid.new(Vector2i(3, 3))
	var board := AssignmentBoard.new(grid)
	var stock := Stockpile.new()
	_assert_pure(Production.new(Construction.new(grid, board, stock), board, grid, stock))


func test_feature_006_classes_are_not_nodes():
	# A7 of docs/specs/features/006-facility-use.md
	var grid := StationGrid.new(Vector2i(3, 3))
	var board := AssignmentBoard.new(grid)
	_assert_pure(FacilityUse.new(Construction.new(grid, board), grid, board))


func test_feature_007_classes_are_not_nodes():
	# A7 of docs/specs/features/007-crisis-ending.md
	var grid := StationGrid.new(Vector2i(3, 3))
	var station := Station.new()
	_assert_pure(station)
	_assert_pure(Crisis.new(station, Construction.new(grid, AssignmentBoard.new(grid)), grid))
	_assert_pure(FailureCondition.new())
	_assert_pure(Summary.new())


func test_feature_008_classes_are_not_nodes():
	# A7 of docs/specs/features/008-events.md
	var colony := Colony.new()
	var stock := Stockpile.new()
	_assert_pure(Event.new(Event.Category.RESOURCE, "t", "t"))
	_assert_pure(EventCatalog.new())
	_assert_pure(EventDirector.new(func(r): return EventCatalog.all(colony, stock, r)))


func test_feature_011_repair_is_not_a_node():
	# A6 of docs/specs/features/011-repair.md
	var grid := StationGrid.new(Vector2i(6, 6))
	grid.add_room_rect(Rect2i(1, 1, 4, 4))
	var board := AssignmentBoard.new(grid)
	board.register(1, Wanderer.new(grid, Vector2i(4, 4)))
	var stock := Stockpile.new()
	var construction := Construction.new(grid, board, stock)
	var production := Production.new(construction, board, grid, stock)
	var fab := construction.place(FacilityCatalog.Kind.FABRICATOR, Vector2i(1, 1))
	fab.built = true
	production.break_down(fab.id)
	production.repair(fab.id)
	production.assign_repairers()
	_assert_pure(production)
	_assert_pure(fab)
	_assert_pure(board.walkers()[1].tasks.current)
	assert_true(board.walkers()[1].tasks.current.repairing)


func test_feature_009_events_are_not_nodes():
	# A7 of docs/specs/features/009-negative-events.md
	var rng := RandomNumberGenerator.new()
	_assert_pure(EventCatalog.leak(Colony.new(), Stockpile.new(), rng))
	_assert_pure(EventCatalog.sickness(Colony.new(), Stockpile.new(), rng))
	_assert_pure(EventCatalog.solar_storm(Colony.new(), Stockpile.new(), Station.new()))
	var grid := StationGrid.new(Vector2i(6, 6))
	grid.add_room_rect(Rect2i(1, 1, 4, 4))
	var board := AssignmentBoard.new(grid)
	var stock := Stockpile.new()
	var construction := Construction.new(grid, board, stock)
	construction.place(FacilityCatalog.Kind.FABRICATOR, Vector2i(1, 1)).built = true
	_assert_pure(EventCatalog.breakdown(construction, Production.new(construction, board, grid, stock), rng))


func test_feature_013_tool_is_not_a_node():
	# A5 of docs/specs/features/013-toolbar.md (R7)
	var grid := StationGrid.new(Vector2i(3, 3))
	var board := AssignmentBoard.new(grid)
	var stock := Stockpile.new()
	var construction := Construction.new(grid, board, stock)
	_assert_pure(FacilityTool.new(construction, Production.new(construction, board, grid, stock), stock))


func test_feature_016_settings_are_not_a_node():
	# A1 of docs/specs/features/016-settings.md
	_assert_pure(GameSettings.new())


func test_feature_017_music_director_is_not_a_node():
	# A1 of docs/specs/features/017-audio.md
	_assert_pure(MusicDirector.new())


func test_feature_020_space_sky_is_not_a_node():
	# A1 of docs/specs/features/020-backdrop.md
	_assert_pure(SpaceSky.new(Vector2(1920, 1080)))


func test_feature_021_floor_damage_is_not_a_node():
	# A8 of docs/specs/features/021-floor-cracks.md
	var grid := StationGrid.new(Vector2i(3, 3))
	var board := AssignmentBoard.new(grid)
	var construction := Construction.new(grid, board)
	var stock := Stockpile.new()
	var production := Production.new(construction, board, grid, stock)
	_assert_pure(FloorDamage.new(grid, construction, production, Station.new(), stock, board))
