extends GutTest

# A1, A2 of docs/specs/features/013-toolbar.md: which facilities each toolbar
# tool acts on inside a box (R2, R3), what applying it does, and the repair
# that the stock cannot cover (R4).

const MATERIALS := Stockpile.Kind.MATERIALS
const Tool := FacilityTool.Tool
const ALL := Rect2i(0, 0, 18, 8)

var stock: Stockpile
var grid: StationGrid
var board: AssignmentBoard
var construction: Construction
var production: Production
var tool: FacilityTool
# One of each state, as A1 lists them.
var blueprint: Facility
var stall: Facility
var pod: Facility
var working: Facility
var paused: Facility
var broken: Facility
var repairing: Facility


func before_each():
	stock = Stockpile.new()
	stock.add(MATERIALS, 200)
	grid = StationGrid.new(Vector2i(18, 8))
	grid.add_room_rect(Rect2i(1, 1, 16, 6))
	board = AssignmentBoard.new(grid)
	construction = Construction.new(grid, board, stock)
	production = Production.new(construction, board, grid, stock)
	tool = FacilityTool.new(construction, production, stock)
	blueprint = construction.place(FacilityCatalog.Kind.HYGIENE_STALL, Vector2i(2, 2))
	stall = _built(FacilityCatalog.Kind.HYGIENE_STALL, Vector2i(4, 2))
	pod = _built(FacilityCatalog.Kind.SLEEP_POD, Vector2i(6, 2))
	working = _built(FacilityCatalog.Kind.HYDROPONICS_BAY, Vector2i(8, 2))
	paused = _built(FacilityCatalog.Kind.WATER_RECYCLER, Vector2i(11, 2))
	assert_true(production.set_paused(paused.id, true))
	broken = _built(FacilityCatalog.Kind.FABRICATOR, Vector2i(8, 5))
	assert_true(production.break_down(broken.id))
	repairing = _built(FacilityCatalog.Kind.HYDROPONICS_BAY, Vector2i(11, 5))
	assert_true(production.break_down(repairing.id))
	assert_true(production.repair(repairing.id))


func _built(kind: FacilityCatalog.Kind, origin: Vector2i) -> Facility:
	var facility := construction.place(kind, origin)
	assert_not_null(facility, "placed at %s" % origin)
	facility.built = true
	for cell in facility.cells():
		grid.set_blocked(cell, true)
	return facility


func _ids(facilities: Array[Facility]) -> Array:
	return facilities.map(func(f: Facility) -> int: return f.id)


# --- A1: targets ---

func test_each_tool_picks_exactly_the_facilities_r3_lists():
	assert_eq(_ids(tool.targets(Tool.DEMOLISH, ALL)),
			_ids([stall, pod, working, paused, broken, repairing] as Array[Facility]))
	assert_eq(_ids(tool.targets(Tool.CANCEL, ALL)), _ids([blueprint, repairing] as Array[Facility]))
	assert_eq(_ids(tool.targets(Tool.REPAIR, ALL)), [broken.id])
	assert_eq(_ids(tool.targets(Tool.PRIORITY, ALL)),
			_ids([blueprint, working, paused, repairing] as Array[Facility]))


func test_one_cell_inside_the_box_is_enough():
	# The sleep pod covers (6, 2) and (6, 3); a box on its lower cell finds it (I1).
	assert_eq(_ids(tool.targets(Tool.DEMOLISH, FacilityTool.box(Vector2i(6, 3), Vector2i(6, 3)))), [pod.id])


func test_facilities_outside_the_box_are_left_out():
	assert_eq(tool.targets(Tool.DEMOLISH, FacilityTool.box(Vector2i(1, 1), Vector2i(3, 6))), [])


func test_a_box_is_the_same_whichever_corner_it_starts_from():
	var expected := Rect2i(2, 1, 4, 5)
	assert_eq(FacilityTool.box(Vector2i(2, 1), Vector2i(5, 5)), expected)
	assert_eq(FacilityTool.box(Vector2i(5, 5), Vector2i(2, 1)), expected)
	assert_eq(FacilityTool.box(Vector2i(4, 4), Vector2i(4, 4)), Rect2i(4, 4, 1, 1))


# --- A2: applying ---

func test_demolish_removes_every_built_facility_with_nothing_back():
	var before := stock.amount(MATERIALS)
	assert_eq(tool.apply(Tool.DEMOLISH, ALL), 6)
	assert_eq(construction.facilities(), [])
	assert_eq(_ids(construction.blueprints()), [blueprint.id], "blueprints stay")
	assert_eq(stock.amount(MATERIALS), before)


func test_cancel_removes_blueprints_and_refunds_them():
	var before := stock.amount(MATERIALS)
	assert_eq(tool.apply(Tool.CANCEL, _box_of(blueprint)), 1)
	assert_eq(construction.blueprints(), [])
	assert_eq(construction.facilities().size(), 6, "built facilities stay")
	assert_eq(stock.amount(MATERIALS), before + FacilityCatalog.cost_of(blueprint.kind))


func test_repair_orders_each_broken_facility_for_its_cost():
	var before := stock.amount(MATERIALS)
	assert_eq(tool.apply(Tool.REPAIR, ALL), 1)
	assert_true(broken.repair_ordered)
	assert_true(broken.broken, "still broken until a repairer is done (011 R1)")
	assert_eq(stock.amount(MATERIALS), before - Production.REPAIR_COST)


func test_repairing_several_takes_the_cost_of_each():
	var second := _built(FacilityCatalog.Kind.HYDROPONICS_BAY, Vector2i(14, 2))
	assert_true(production.break_down(second.id))
	var before := stock.amount(MATERIALS)
	assert_eq(tool.apply(Tool.REPAIR, ALL), 2)
	assert_true(broken.repair_ordered)
	assert_true(second.repair_ordered)
	assert_eq(stock.amount(MATERIALS), before - 2 * Production.REPAIR_COST)


func test_cancel_repair_calls_orders_off_and_refunds_them():
	var before := stock.amount(MATERIALS)
	assert_eq(tool.apply(Tool.CANCEL, _box_of(repairing)), 1)
	assert_false(repairing.repair_ordered)
	assert_eq(stock.amount(MATERIALS), before + Production.REPAIR_COST)


func test_priority_goes_to_the_kind_of_priority_each_facility_has():
	assert_eq(tool.apply(Tool.PRIORITY, ALL, 5), 4)
	assert_eq(blueprint.priority, 5, "build priority")
	assert_eq(working.production_priority, 5, "production priority")
	assert_eq(paused.production_priority, 5, "paused still has a production priority")
	assert_eq(repairing.repair_priority, 5, "repair priority")
	assert_eq(broken.production_priority, Production.DEFAULT_PRIORITY, "broken without an order is left alone")


func test_priority_defaults_to_three():
	assert_eq(FacilityTool.DEFAULT_PRIORITY, 3)
	tool.apply(Tool.PRIORITY, ALL)
	assert_eq(working.production_priority, 3)


func test_a_repair_the_stock_cannot_cover_changes_nothing():
	var second := _built(FacilityCatalog.Kind.HYDROPONICS_BAY, Vector2i(14, 2))
	assert_true(production.break_down(second.id))
	stock.take(MATERIALS, stock.amount(MATERIALS) - (2 * Production.REPAIR_COST - 1))
	assert_eq(tool.repair_cost(ALL), 2 * Production.REPAIR_COST)
	assert_false(tool.can_apply(Tool.REPAIR, ALL))
	assert_eq(tool.apply(Tool.REPAIR, ALL), 0)
	assert_false(broken.repair_ordered)
	assert_false(second.repair_ordered)
	assert_eq(stock.amount(MATERIALS), 2 * Production.REPAIR_COST - 1)


func test_a_repair_the_stock_just_covers_goes_ahead():
	stock.take(MATERIALS, stock.amount(MATERIALS) - Production.REPAIR_COST)
	assert_true(tool.can_apply(Tool.REPAIR, ALL))
	assert_eq(tool.apply(Tool.REPAIR, ALL), 1)
	assert_eq(stock.amount(MATERIALS), 0)


func test_only_repair_can_be_refused():
	stock.take(MATERIALS, stock.amount(MATERIALS))
	for each in [Tool.DEMOLISH, Tool.CANCEL, Tool.PRIORITY]:
		assert_true(tool.can_apply(each, ALL))


# --- Feature 019, A4: one 取消 for blueprints and repairs ---

## The cells `facility` covers, as a box.
func _box_of(facility: Facility) -> Rect2i:
	var low := facility.cells()[0]
	var high := low
	for cell in facility.cells():
		low = low.min(cell)
		high = high.max(cell)
	return FacilityTool.box(low, high)


func test_cancel_takes_back_a_blueprint_and_a_repair_in_one_box_and_nothing_else():
	var before := stock.amount(MATERIALS)
	var untouched := [stall, pod, working, paused, broken]
	assert_eq(tool.apply(Tool.CANCEL, ALL), 2)
	assert_eq(construction.blueprints(), [], "the blueprint is gone")
	assert_false(repairing.repair_ordered, "the repair is called off")
	assert_true(repairing.broken, "still broken")
	assert_eq(stock.amount(MATERIALS),
			before + FacilityCatalog.cost_of(blueprint.kind) + Production.REPAIR_COST, "both refunded in full")
	for facility in untouched:
		assert_has(construction.facilities(), facility, "%d stays" % facility.id)
	assert_false(broken.repair_ordered, "a broken facility with no order is left alone")
	assert_false(paused.broken)



# --- Feature 021, A5: the tools on cracked cells (R5) ---

var floor_damage: FloorDamage
var floor_tool: FacilityTool


## Cracks (3, 5), (4, 5) and (14, 5), all clear of the facilities above, and
## gives a toolbar that also acts on cracks.
func _with_cracks() -> void:
	floor_damage = FloorDamage.new(grid, construction, production, Station.new(), stock, board)
	floor_tool = FacilityTool.new(construction, production, stock, floor_damage)
	floor_damage.strike(Rect2i(3, 5, 2, 1))
	floor_damage.strike(Rect2i(14, 5, 1, 1))


func test_repair_orders_cracked_cells_with_the_facilities_at_one_material_each():
	_with_cracks()
	var before := stock.amount(MATERIALS)
	assert_eq(floor_tool.repair_cost(ALL), Production.REPAIR_COST + 3 * FloorDamage.MEND_COST)
	assert_eq(floor_tool.apply(Tool.REPAIR, ALL), 4, "the broken fabricator and three cells")
	assert_eq(stock.amount(MATERIALS), before - Production.REPAIR_COST - 3)
	assert_true(floor_damage.is_ordered(Vector2i(3, 5)))
	assert_eq(floor_damage.priority_of(Vector2i(3, 5)), FloorDamage.MEND_PRIORITY)
	assert_eq(floor_tool.repair_cost(ALL), 0, "ordered cells are not paid again")
	assert_eq(floor_tool.apply(Tool.REPAIR, ALL), 0)
	assert_eq(stock.amount(MATERIALS), before - Production.REPAIR_COST - 3)


func test_only_the_cracks_inside_the_box_are_ordered():
	_with_cracks()
	assert_eq(floor_tool.apply(Tool.REPAIR, FacilityTool.box(Vector2i(14, 4), Vector2i(15, 6))), 1)
	assert_true(floor_damage.is_ordered(Vector2i(14, 5)))
	assert_false(floor_damage.is_ordered(Vector2i(3, 5)))


func test_a_box_the_stock_cannot_cover_with_its_cracks_changes_nothing():
	_with_cracks()
	stock.take(MATERIALS, stock.amount(MATERIALS) - (Production.REPAIR_COST + 2))
	assert_false(floor_tool.can_apply(Tool.REPAIR, ALL), "10 + 3 needed, 12 there")
	assert_eq(floor_tool.apply(Tool.REPAIR, ALL), 0)
	assert_eq(stock.amount(MATERIALS), Production.REPAIR_COST + 2)
	assert_false(broken.repair_ordered)
	assert_false(floor_damage.is_ordered(Vector2i(3, 5)))


func test_cancel_calls_off_crack_orders_and_refunds_them():
	_with_cracks()
	floor_tool.apply(Tool.REPAIR, FacilityTool.box(Vector2i(3, 5), Vector2i(4, 5)))
	var before := stock.amount(MATERIALS)
	assert_eq(floor_tool.apply(Tool.CANCEL, FacilityTool.box(Vector2i(3, 5), Vector2i(4, 5))), 2)
	assert_false(floor_damage.is_ordered(Vector2i(3, 5)))
	assert_true(grid.is_cracked(Vector2i(3, 5)), "still cracked")
	assert_eq(stock.amount(MATERIALS), before + 2 * FloorDamage.MEND_COST)


func test_priority_reaches_ordered_cracks():
	_with_cracks()
	floor_tool.apply(Tool.REPAIR, FacilityTool.box(Vector2i(3, 5), Vector2i(4, 5)))
	floor_tool.apply(Tool.PRIORITY, ALL, 5)
	assert_eq(floor_damage.priority_of(Vector2i(3, 5)), 5)
	assert_eq(floor_damage.priority_of(Vector2i(14, 5)), 0, "not ordered, left alone")
