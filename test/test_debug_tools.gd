extends GutTest

# A11 of docs/specs/features/007-crisis-ending.md: the debug buttons 無敵 and
# 材料 +100 (R14).

const MainScene := preload("res://scenes/main.tscn")

var main: Node
var hud: Node


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	hud = main.get_node("Hud")


func _press(button: String) -> void:
	hud.get_node("%" + button).pressed.emit()


func _materials() -> int:
	return main.stockpile.amount(Stockpile.Kind.MATERIALS)


## Skips to day 4: day 3's three waves, one meteor each, come on the way.
func _skip_through_day_three() -> void:
	for i in 3:
		_press("NextDayButton")


# --- 無敵 ---

func test_invincible_waves_still_come_and_are_marked_but_cost_nothing():
	main.start_game()
	_press("InvincibleButton")
	assert_eq(hud.get_node("%InvincibleButton").text, "無敵：開")
	_skip_through_day_three()
	assert_eq(main.clock.day, 4)
	assert_eq(main.station.integrity, 100)
	assert_eq(main.station_map.impacts().size(), Crisis.WAVES_PER_DAY)


func test_invincible_still_uses_up_a_shield():
	var grid := StationGrid.new(Vector2i(14, 6))
	grid.add_room_rect(Rect2i(1, 1, 12, 4))
	var board := AssignmentBoard.new(grid)
	var construction := Construction.new(grid, board)
	var walker := Wanderer.new(grid, Vector2i(1, 1))
	board.register(1, walker)
	var shield := construction.place(FacilityCatalog.Kind.SHIELD, Vector2i(3, 2))
	construction.assign_builders()
	for i in 300:
		walker.advance(0.5)
		construction.advance(0.5)
		construction.assign_builders()
	assert_true(shield.built)
	var station := Station.new()
	var crisis := Crisis.new(station, construction, grid)
	crisis.invincible = true
	var came := crisis.flush(3)
	assert_true(came[0].blocked)
	assert_null(construction.find(shield.id))
	assert_eq(station.integrity, 100)


func test_turning_invincible_off_lets_waves_cost_again():
	main.start_game()
	_press("InvincibleButton")
	_press("InvincibleButton")
	assert_eq(hud.get_node("%InvincibleButton").text, "無敵：關")
	_skip_through_day_three()
	assert_eq(main.station.integrity, 100 - Crisis.WAVES_PER_DAY * 2)


func test_invincible_lets_skipping_reach_a_win():
	main.start_game()
	_press("InvincibleButton")
	for i in DayClock.FINAL_DAY:
		_press("NextDayButton")
	gut.simulate(main, 1, 0.1)
	assert_not_null(main.summary)
	assert_true(main.summary.won)
	assert_eq(main.get_node("Overlay/SummaryPanel/%Headline").text, "勝利：撐過 30 天")


# --- 材料 +100 ---

func test_add_materials_adds_one_hundred():
	main.start_game()
	var before := _materials()
	_press("AddMaterialsButton")
	assert_eq(_materials(), before + 100)
	assert_string_contains(hud.get_node("%MaterialsLabel").text, "材料 %d" % (before + 100))


# --- before the start and after the end ---

func test_neither_button_does_anything_before_the_start():
	var before := _materials()
	_press("InvincibleButton")
	_press("AddMaterialsButton")
	assert_false(main.crisis.invincible)
	assert_eq(hud.get_node("%InvincibleButton").text, "無敵：關")
	assert_eq(_materials(), before)


func test_neither_button_does_anything_after_the_end():
	main.start_game()
	main.station.damage(100)
	gut.simulate(main, 1, 0.1)
	assert_not_null(main.summary)
	var before := _materials()
	_press("InvincibleButton")
	_press("AddMaterialsButton")
	assert_false(main.crisis.invincible)
	assert_eq(_materials(), before)
