extends GutTest

func test_unknown_facility_has_no_priority():
    var grid = StationGrid.new(Vector2i(14, 6))
    var board = AssignmentBoard.new(grid)
    var construction = Construction.new(grid, board)
    assert_eq(construction.priority_of(999), 0)

func test_unknown_facility_has_no_progress():
    var grid = StationGrid.new(Vector2i(14, 6))
    var board = AssignmentBoard.new(grid)
    var construction = Construction.new(grid, board)
    assert_eq(construction.progress_of(999), 0.0)

func test_done_facility_has_full_progress():
    var grid = StationGrid.new(Vector2i(14, 6))
    grid.add_room_rect(Rect2i(1, 1, 6, 4))
    var board = AssignmentBoard.new(grid)
    var construction = Construction.new(grid, board)
    var facility = construction.place(FacilityCatalog.Kind.HYGIENE_STALL, Vector2i(3, 2))
    facility.built = true
    assert_eq(construction.progress_of(facility.id), 1.0)