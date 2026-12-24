extends GutTest

# A1 of docs/specs/features/008-events.md: when events come (R2, R9).

var colony: Colony
var stock: Stockpile
var station: Station
var construction: Construction
var production: Production
var director: EventDirector


## A built fabricator, so every event can happen (009 A1).
func before_each():
	colony = Colony.new()
	stock = Stockpile.new()
	station = Station.new()
	var grid := StationGrid.new(Vector2i(8, 8))
	grid.add_room_rect(Rect2i(1, 1, 6, 6))
	var board := AssignmentBoard.new(grid)
	construction = Construction.new(grid, board, stock)
	production = Production.new(construction, board, grid, stock, colony)
	construction.place(FacilityCatalog.Kind.FABRICATOR, Vector2i(2, 2)).built = true
	director = _director_with_seed(5)


func _all(r: RandomNumberGenerator) -> Array[Event]:
	return EventCatalog.all(colony, stock, r, station, construction, production)


func _director_with_seed(seed_value: int) -> EventDirector:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return EventDirector.new(func(r: RandomNumberGenerator) -> Array[Event]:
		return _all(r), rng)


func test_no_event_on_day_one():
	assert_eq(director.event_time(1), -1.0)
	assert_null(director.advance(1, 0.999))


func test_from_day_two_one_event_each_day_inside_the_day():
	for day in range(2, 31):
		var at := director.event_time(day)
		assert_between(at, 0.0, 0.999, "day %d" % day)


func test_each_day_brings_exactly_one_event_when_time_runs():
	var per_day := {}
	for day in range(1, 31):
		for step in 101:
			var fraction := minf(step / 100.0, 0.9999)
			if director.advance(day, fraction):
				per_day[day] = per_day.get(day, 0) + 1
	for day in range(1, 31):
		assert_eq(per_day.get(day, 0), 1 if day >= 2 else 0, "day %d" % day)


func test_an_event_never_comes_early():
	var at := director.event_time(2)
	assert_null(director.advance(2, at - 0.001))
	assert_not_null(director.advance(2, at))
	assert_null(director.advance(2, 0.999), "only one a day")


func test_an_event_due_too_late_for_any_frame_comes_at_the_next_day_start():
	var at := director.event_time(2)
	director.advance(2, at - 0.0001)
	assert_not_null(director.advance(3, 0.0))


func test_the_same_seed_gives_the_same_times():
	var other := _director_with_seed(5)
	for day in range(1, 31):
		assert_eq(director.event_time(day), other.event_time(day))
	for i in 20:
		assert_eq(director.pick().title, other.pick().title, "and the same events")


func test_a_skipped_day_brings_no_event():
	director.advance(2, 0.0)
	director.skip(2)
	assert_null(director.advance(2, 0.999))
	assert_null(director.advance(3, 0.0), "nothing left over from the skipped day")


func test_skipping_before_any_frame_of_the_day_still_drops_it():
	director.skip(4)
	assert_null(director.advance(4, 0.999))


# 009 A1: resource and negative events share the one slot, with even odds.
func test_a_pick_is_half_positive_half_negative_then_even_within_a_side():
	var all := _all(RandomNumberGenerator.new())
	var titles := all.map(func(e: Event) -> String: return e.title)
	assert_eq(titles.size(), 6, "two resource and four negative events")
	var counts := {}
	var negatives := 0
	for i in 6000:
		var event := director.pick()
		assert_true(event.title in titles, event.title)
		counts[event.title] = counts.get(event.title, 0) + 1
		if event.category == Event.Category.NEGATIVE:
			negatives += 1
	assert_almost_eq(negatives / 6000.0, 0.5, 0.03, "023: half of the events are negative")
	for event in all:
		var share := 0.5 / (4 if event.category == Event.Category.NEGATIVE else 2)
		assert_almost_eq(counts.get(event.title, 0) / 6000.0, share, 0.03, event.title)


func test_with_only_one_side_possible_it_is_picked_from_that_side():
	var only_negative := EventDirector.new(func(r: RandomNumberGenerator) -> Array[Event]:
		return _all(r).filter(func(e: Event) -> bool: return e.category == Event.Category.NEGATIVE))
	for i in 50:
		assert_eq(only_negative.pick().category, Event.Category.NEGATIVE)
	var nothing := EventDirector.new(func(_r: RandomNumberGenerator) -> Array[Event]: return [] as Array[Event])
	assert_null(nothing.pick())


func test_resolve_uses_the_director_dice():
	var event := EventCatalog.recruit(colony)
	var result := director.resolve(event, 1)  # 拒絕
	assert_true(result.ok)
	assert_eq(colony.colonists.size(), 3)
