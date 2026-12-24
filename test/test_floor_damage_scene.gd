extends GutTest

# A8 of docs/specs/features/021-floor-cracks.md (wiring): in the main scene a
# wave that is not blocked sends each big meteor to its landing cell, and the
# floor cracks when it gets there, not before (R1); a blocked wave, one while
# invincible, or one whose meteor arrives after the run is over cracks nothing
# (A1, I2); a crack being mended shows a progress bar and the colonist panel
# lists the job without 取消 (R9); the toolbar orders mending (R5).

const MainScene := preload("res://scenes/main.tscn")
const MATERIALS := Stockpile.Kind.MATERIALS

var main: Node
var map: Node2D
var hud: CanvasLayer


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()
	main.clock.paused = true
	map = main.station_map
	hud = main.get_node("Hud")
	main.stockpile.add(MATERIALS, 50)


## A floor cell four cells or more from everyone, with floor to its right and
## below, so its square has floor to crack.
func _clear_spot() -> Vector2i:
	for cell in main.grid.walkable_cells():
		if not map.supply_points.cells().has(cell) and main.wanderers.values().all(
				func(w: Wanderer) -> bool: return Vector2(w.cell).distance_to(Vector2(cell)) >= 4.0) \
				and main.grid.is_walkable(cell + Vector2i(1, 1)):
			return cell
	return Vector2i(-1, -1)


func _land_meteors() -> void:
	gut.simulate(map.strikes, 1, MeteorStrikes.STRIKE_SECONDS + 0.01)


func _wave(cell: Vector2i, blocked := false) -> Array[Dictionary]:
	return [{"day": main.clock.day, "at": 0.0, "cells": [cell] as Array[Vector2i], "blocked": blocked}]


func test_a_wave_cracks_the_floor_when_its_big_meteor_arrives_not_before():
	var cell := _clear_spot()
	assert_ne(cell, Vector2i(-1, -1))
	main._mark_waves(_wave(cell))
	assert_eq(map.strikes.strikes().size(), 1)
	assert_eq(map.strikes.strikes()[0].target, (Vector2(cell) + Vector2(0.5, 0.5)) * map.CELL_SIZE,
			"flies to its landing cell (Q11)")
	assert_false(main.grid.is_cracked(cell), "not before it arrives")
	gut.simulate(map.strikes, 1, MeteorStrikes.STRIKE_SECONDS / 2.0)
	assert_false(main.grid.is_cracked(cell), "still flying")
	gut.simulate(map.strikes, 1, MeteorStrikes.STRIKE_SECONDS / 2.0 + 0.01)
	assert_true(main.grid.is_cracked(cell), "cracked once it is there")
	assert_true(main.grid.is_cracked(cell + Vector2i(1, 1)), "its square with it")
	assert_false(main.grid.is_walkable(cell))


func test_waves_of_the_game_itself_crack_the_floor():
	main._on_next_day_requested()
	main._on_next_day_requested()
	main._on_next_day_requested()  # day 3's waves land
	assert_gt(map.strikes.strikes().size(), 0)
	assert_eq(main.floor_damage.cracked_cells().size(), 0, "nothing while they fly")
	_land_meteors()
	assert_gt(main.floor_damage.cracked_cells().size(), 0, "cracks where they came down")
	for cell in main.floor_damage.cracked_cells():
		assert_false(map.supply_points.cells().has(cell), "supply points never crack (I4)")


func test_a_blocked_wave_cracks_nothing():
	var cell := _clear_spot()
	main._mark_waves(_wave(cell, true))
	assert_eq(map.strikes.strikes().size(), 1, "its big meteor still flies (020 R5)")
	_land_meteors()
	assert_false(main.grid.is_cracked(cell))


func test_nothing_cracks_while_invincible():
	main.crisis.invincible = true
	var cell := _clear_spot()
	main._mark_waves(_wave(cell))
	_land_meteors()
	assert_false(main.grid.is_cracked(cell), "I2")


func test_a_meteor_arriving_after_the_run_is_over_cracks_nothing():
	var cell := _clear_spot()
	main._mark_waves(_wave(cell))
	main.summary = Summary.new()
	_land_meteors()
	assert_false(main.grid.is_cracked(cell))


func test_ordering_mending_shows_a_progress_bar_and_the_job_without_a_cancel():
	var cell := _clear_spot()
	main.floor_damage.strike(Rect2i(cell, Vector2i.ONE))
	var before: int = main.stockpile.amount(MATERIALS)
	assert_gt(main.tools.apply(FacilityTool.Tool.REPAIR, Rect2i(cell, Vector2i.ONE), 3), 0, "the toolbar orders it")
	assert_eq(main.stockpile.amount(MATERIALS), before - FloorDamage.MEND_COST)
	assert_true(main.floor_damage.is_ordered(cell))
	assert_true(map.crack_marks()[0].ordered, "drawn as ordered")
	main.clock.paused = false
	var id := -1
	for i in 600:
		main._process(0.1)
		if main.floor_damage.progress_of(cell) > 0.0:
			id = main.floor_damage.mender_of(cell)
			break
	assert_ne(id, -1, "a mender reached it in the game loop")
	assert_gt(map.crack_marks()[0].progress, 0.0, "its bar shows progress")
	var colonist: Colonist = main.colony.colonists.filter(func(c): return c.id == id)[0]
	hud.show_colonist(colonist, main.wanderers[id].tasks)
	hud._process(0.0)
	assert_string_contains(hud.info_tasks_text(), "修補地板 · 優先度 3")
	assert_eq(hud.get_node("%InfoTasks").find_children("*", "Button", true, false).size(), 0, "no 取消")
	for i in 400:
		if not main.grid.is_cracked(cell):
			break
		main._process(0.1)
	assert_false(main.grid.is_cracked(cell), "mended")
	assert_eq(map.crack_marks().size(), 0, "nothing drawn there any more")


func test_floor_damage_is_logic_not_a_node():
	assert_false(main.floor_damage is Node)
	assert_false(main.tools is Node)
