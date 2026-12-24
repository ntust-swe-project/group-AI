extends GutTest

# A2-A4 of docs/specs/features/007-crisis-ending.md: meteor waves (R3, R4,
# R12) and the shield (R5).

const SHIELD := FacilityCatalog.Kind.SHIELD
const ONE_BUILDER := 0.2 * DayClock.SECONDS_PER_DAY  # Q4

var grid: StationGrid
var board: AssignmentBoard
var stock: Stockpile
var construction: Construction
var station: Station
var crisis: Crisis
var walkers := {}  # colonist id -> Wanderer


# One open room, cells 1..12 x 1..4.
func before_each():
	grid = StationGrid.new(Vector2i(14, 6))
	grid.add_room_rect(Rect2i(1, 1, 12, 4))
	board = AssignmentBoard.new(grid)
	stock = Stockpile.new()
	construction = Construction.new(grid, board, stock)
	station = Station.new()
	crisis = _crisis_with_seed(7)
	walkers = {}


func _crisis_with_seed(seed_value: int) -> Crisis:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return Crisis.new(station, construction, grid, rng)


## What main.gd does each frame for building: move everyone, build, hand out jobs.
func _run(total: float, step := 0.5) -> void:
	var left := total
	while left > 0.0:
		for walker in walkers.values():
			walker.advance(minf(step, left))
		construction.advance(minf(step, left))
		construction.assign_builders()
		left -= step


## Places shields at `origins` and has one colonist build them all.
func _build_shields(origins: Array[Vector2i]) -> Array[Facility]:
	var walker := Wanderer.new(grid, Vector2i(1, 1))
	walkers[1] = walker
	board.register(1, walker)
	var shields: Array[Facility] = []
	for origin in origins:
		shields.append(construction.place(SHIELD, origin))
	construction.assign_builders()
	_run(origins.size() * (ONE_BUILDER + 30.0))
	for shield in shields:
		assert_true(shield.built, "shield %d is built" % shield.id)
	return shields


func _shields() -> Array[Facility]:
	return construction.facilities().filter(func(f: Facility) -> bool: return f.kind == SHIELD)


# --- A2: when the waves come (R3, R12) ---

func test_no_waves_on_days_one_and_two():
	assert_eq(crisis.wave_times(1).size(), 0)
	assert_eq(crisis.advance(1, 0.99).size(), 0)
	assert_eq(crisis.wave_times(2).size(), 0)
	assert_eq(crisis.advance(2, 0.99).size(), 0)
	assert_eq(crisis.flush(2).size(), 0)
	assert_eq(station.integrity, 100)


func test_from_day_three_one_wave_in_each_equal_part_of_the_day():
	for day in range(3, 31):
		var times := crisis.wave_times(day)
		assert_eq(times.size(), Crisis.WAVES_PER_DAY, "day %d" % day)
		for part in Crisis.WAVES_PER_DAY:
			var parts := float(Crisis.WAVES_PER_DAY)
			assert_between(times[part], part / parts, (part + 1) / parts - 0.0001, "day %d, wave %d" % [day, part])


func test_each_day_brings_exactly_its_waves_when_time_runs():
	station.integrity = 100000  # stays whole: no wave comes once it breaks
	var per_day := {}
	for day in range(1, 31):
		for step in 100:
			var fraction := step / 100.0
			for wave in crisis.advance(day, fraction):
				assert_true(wave.at <= fraction or wave.day < day, "a wave never comes early")
				per_day[wave.day] = per_day.get(wave.day, 0) + 1
	for wave in crisis.flush(30):
		per_day[wave.day] = per_day.get(wave.day, 0) + 1
	for day in range(1, 31):
		assert_eq(per_day.get(day, 0), Crisis.WAVES_PER_DAY if day >= 3 else 0, "day %d" % day)


func test_a_wave_left_at_the_end_of_a_day_comes_at_the_start_of_the_next():
	var last: float = crisis.wave_times(3).back()
	crisis.advance(3, last - 0.0001)
	var came := crisis.advance(4, 0.0)
	assert_eq(came.size(), 1)
	assert_eq(came[0].day, 3)


func test_looking_up_wave_times_changes_nothing():
	crisis.advance(3, 0.0)
	var due: float = crisis.wave_times(3)[0]
	crisis.wave_times(4)
	crisis.wave_times(30)
	assert_eq(station.integrity, 100)
	assert_eq(crisis.wave_times(3)[0], due, "the times stay the same")
	assert_eq(crisis.advance(3, due).size(), 1, "day 3 is still being played")


func test_the_same_seed_gives_the_same_waves():
	var other := _crisis_with_seed(7)
	for day in range(3, 31):
		assert_eq(crisis.wave_times(day), other.wave_times(day))
	assert_eq(crisis.flush(30)[0].cells, other.flush(30)[0].cells)


func test_skipping_a_day_brings_its_waves_that_have_not_come_yet():
	var times := crisis.wave_times(3)
	assert_eq(crisis.advance(3, times[0]).size(), 1)
	var rest := crisis.flush(3)
	assert_eq(rest.size(), Crisis.WAVES_PER_DAY - 1)
	for i in rest.size():
		assert_eq(rest[i].at, times[i + 1])
	assert_eq(crisis.advance(3, 0.999).size(), 0, "nothing comes twice")


func test_skipping_a_day_before_any_frame_of_it_still_brings_all_its_waves():
	assert_eq(crisis.flush(3).size(), Crisis.WAVES_PER_DAY)


# --- A3: what a wave does (R2, R4, R5) ---

func test_meteors_per_wave_grow_with_the_day():
	# 023 R4: 1, 2, 4, 6, 8, 10, one step every 5 days from day 3.
	assert_eq(Crisis.meteors_on(3), 1)
	assert_eq(Crisis.meteors_on(7), 1)
	assert_eq(Crisis.meteors_on(8), 2)
	assert_eq(Crisis.meteors_on(12), 2)
	assert_eq(Crisis.meteors_on(13), 4)
	assert_eq(Crisis.meteors_on(18), 6)
	assert_eq(Crisis.meteors_on(23), 8)
	assert_eq(Crisis.meteors_on(28), 10)
	assert_eq(Crisis.meteors_on(30), 10)


func test_without_a_shield_each_meteor_costs_two_integrity():
	var waves := crisis.flush(13)  # 4 meteors a wave (023 R4)
	assert_eq(waves.size(), Crisis.WAVES_PER_DAY)
	for wave in waves:
		assert_false(wave.blocked)
		assert_eq(wave.cells.size(), 4)
	assert_eq(station.integrity, 100 - Crisis.WAVES_PER_DAY * 4 * 2)


func test_meteors_land_on_station_floor():
	var floor := grid.floor_cells()
	for wave in crisis.flush(30):
		for cell in wave.cells:
			assert_has(floor, cell)


func test_a_built_shield_takes_a_whole_wave_and_is_used_up():
	var shields := _build_shields([Vector2i(3, 2), Vector2i(7, 2)] as Array[Vector2i])
	var times := crisis.wave_times(13)  # 4 meteors a wave (023 R4)
	var first := crisis.advance(13, times[0])
	assert_eq(first.size(), 1)
	assert_true(first[0].blocked)
	assert_eq(first[0].cells.size(), 4, "a blocked wave still marks where it landed")
	assert_eq(station.integrity, 100)
	assert_eq(_shields(), [shields[1]] as Array[Facility], "the shield with the smallest id goes first")
	assert_true(grid.is_walkable(Vector2i(3, 2)), "its cells are floor again")
	var rest := crisis.flush(13)
	assert_true(rest[0].blocked, "the second shield takes the next wave")
	assert_eq(_shields().size(), 0)
	assert_eq(station.integrity, 100)
	var next := crisis.flush(14)  # no shield left: day 14's waves all hit
	assert_false(next[0].blocked)
	assert_eq(station.integrity, 100 - Crisis.WAVES_PER_DAY * 4 * 2)


func test_a_shield_blueprint_does_not_block():
	construction.place(SHIELD, Vector2i(3, 2))
	var waves := crisis.flush(3)
	assert_false(waves[0].blocked)
	assert_eq(station.integrity, 100 - Crisis.WAVES_PER_DAY * 2)
	assert_eq(construction.blueprints().size(), 1)


func test_no_wave_comes_once_the_station_is_destroyed():
	station.damage(99)
	_build_shields([Vector2i(3, 2)] as Array[Vector2i])
	var came := crisis.flush(3)
	assert_eq(came.size(), 2, "the shield takes the first, the second breaks the station, no third")
	assert_true(came[0].blocked)
	assert_eq(station.integrity, 0)
	assert_eq(crisis.flush(4).size(), 0)
	assert_eq(crisis.advance(5, 0.99).size(), 0)


func test_the_wave_that_breaks_the_station_is_the_last():
	station.damage(96)
	var came := crisis.flush(13)  # three waves of 4 meteors: the first takes 8 (023 R4)
	assert_eq(came.size(), 1)
	assert_eq(station.integrity, 0)


func test_integrity_stops_at_zero():
	for day in range(3, 31):
		crisis.flush(day)
	assert_eq(station.integrity, 0)
	assert_true(station.is_destroyed())


# --- A4: the shield in the catalog and in building (R5) ---

func test_the_defence_category_lists_the_shield():
	assert_eq(FacilityCatalog.CATEGORIES, ["生活", "生產", "防禦"] as Array[String])
	assert_eq(FacilityCatalog.kinds_in("防禦"), [SHIELD] as Array[FacilityCatalog.Kind])
	assert_eq(FacilityCatalog.display_name(SHIELD), "防護罩")
	assert_eq(FacilityCatalog.size_of(SHIELD), Vector2i(2, 2))
	assert_eq(FacilityCatalog.cost_of(SHIELD), 10)  # 023 R3 (was 15)
	assert_almost_eq(FacilityCatalog.build_seconds(SHIELD), 0.2 * DayClock.SECONDS_PER_DAY, 0.001)
	assert_eq(FacilityCatalog.product_of(SHIELD), -1)
	assert_eq(FacilityCatalog.serves(SHIELD), &"")


func test_placing_a_shield_costs_ten_materials():
	var before := stock.amount(Stockpile.Kind.MATERIALS)
	assert_not_null(construction.place(SHIELD, Vector2i(3, 2)))
	assert_eq(stock.amount(Stockpile.Kind.MATERIALS), before - 10)  # 023 R3 (was 15)


func test_a_built_shield_counts_toward_development_until_used_up():
	_build_shields([Vector2i(3, 2)] as Array[Vector2i])
	assert_eq(construction.development_level(), 10)  # its cost (023 R3)
	crisis.flush(3)
	assert_eq(construction.development_level(), 0)


func test_a_shield_can_be_demolished_like_any_facility():
	var shield: Facility = _build_shields([Vector2i(3, 2)] as Array[Vector2i])[0]
	assert_true(construction.demolish(shield.id))
	assert_eq(_shields().size(), 0)
