extends GutTest

# A8 of docs/specs/features/013-toolbar.md: a progress bar on every blueprint
# (R9), as long as its build progress, redrawn as it changes and gone once the
# blueprint is finished or cancelled.

const MainScene := preload("res://scenes/main.tscn")
const STALL := FacilityCatalog.Kind.HYGIENE_STALL

var main: Node
var map: Node2D


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()  # past the start screen (feature 007, R1)
	main.clock.paused = true
	map = main.station_map


## Floor cells far from every colonist where a stall fits.
func _spots(count: int) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for cell in main.grid.walkable_cells():
		if spots.size() == count:
			break
		var far: bool = main.wanderers.values().all(
				func(w: Wanderer) -> bool: return Vector2(w.cell).distance_to(Vector2(cell)) >= 3.0)
		var apart := spots.all(func(s: Vector2i) -> bool: return Vector2(s).distance_to(Vector2(cell)) >= 2.0)
		if far and apart and main.construction.can_place(STALL, cell):
			spots.append(cell)
	assert_eq(spots.size(), count, "free spots")
	return spots


func _redraw() -> void:
	await wait_process_frames(2)


func test_every_blueprint_gets_a_bar_even_at_nothing_built():
	var spots := _spots(2)
	var a: Facility = main.construction.place(STALL, spots[0])
	var b: Facility = main.construction.place(STALL, spots[1])
	await _redraw()
	assert_eq(map.progress_bars(), [{"id": a.id, "progress": 0.0}, {"id": b.id, "progress": 0.0}])


func test_the_bar_follows_the_build_progress():
	var stall: Facility = main.construction.place(STALL, _spots(1)[0])
	await _redraw()
	var draws := [0]
	map.get_child(0).draw.connect(func() -> void: draws[0] += 1)
	stall.work_done = FacilityCatalog.build_seconds(STALL) * 0.25
	await _redraw()
	assert_gt(draws[0], 0, "redrawn when the progress changed")
	assert_almost_eq(map.progress_bars()[0].progress, 0.25, 0.001)
	assert_almost_eq(map.progress_bars()[0].progress, main.construction.progress_of(stall.id), 0.001)


func test_a_finished_or_cancelled_blueprint_has_no_bar():
	var spots := _spots(2)
	var done: Facility = main.construction.place(STALL, spots[0])
	var gone: Facility = main.construction.place(STALL, spots[1])
	await _redraw()
	assert_eq(map.progress_bars().size(), 2)
	done.built = true
	for cell in done.cells():
		main.grid.set_blocked(cell, true)
	main.construction.cancel(gone.id)
	await _redraw()
	assert_eq(map.progress_bars(), [])


func test_colonists_building_make_the_bar_grow():
	var stall: Facility = main.construction.place(STALL, _spots(1)[0])
	main.clock.paused = false
	main.clock.speed = DayClock.MAX_SPEED
	for i in 300:
		main._process(0.1)
		if main.construction.progress_of(stall.id) > 0.0:
			break
	await _redraw()
	assert_gt(map.progress_bars()[0].progress, 0.0, "the bar grew while they built")
