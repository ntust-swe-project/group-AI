extends GutTest

# A1-A6 of docs/specs/features/009-negative-events.md: the storage leak (R5)
# and a sick colonist (R6), which touch only the stock and needs (T1); the
# breakdown (R3) and the solar storm (R4), which scrap a facility or lower
# integrity (T2, R7); and when each can happen (R1).

const FOOD := Stockpile.Kind.FOOD
const WATER := Stockpile.Kind.WATER
const MATERIALS := Stockpile.Kind.MATERIALS

var rng: RandomNumberGenerator
var colony: Colony
var stock: Stockpile
var station: Station
var grid: StationGrid
var board: AssignmentBoard
var construction: Construction
var production: Production
var walkers := {}  # colonist id -> Wanderer


func before_each():
	rng = RandomNumberGenerator.new()
	rng.seed = 23
	colony = Colony.new()  # three colonists
	stock = Stockpile.new()  # 6 food, 8 water, 30 materials
	station = Station.new()
	# One open room, cells 1..16 x 1..6, with the colonists in it.
	grid = StationGrid.new(Vector2i(18, 8))
	grid.add_room_rect(Rect2i(1, 1, 16, 6))
	board = AssignmentBoard.new(grid)
	construction = Construction.new(grid, board, stock)
	production = Production.new(construction, board, grid, stock, colony)
	walkers = {}
	for i in colony.colonists.size():
		var walker := Wanderer.new(grid, Vector2i(1 + i, 6))
		walkers[colony.colonists[i].id] = walker
		board.register(colony.colonists[i].id, walker)


## Places `kind` and finishes it at once, as test_production does.
func _built(kind: FacilityCatalog.Kind, origin: Vector2i) -> Facility:
	var facility := construction.place(kind, origin)
	facility.built = true
	for cell in facility.cells():
		grid.set_blocked(cell, true)
	return facility


func _all() -> Array[Event]:
	return EventCatalog.all(colony, stock, rng, station, construction, production)


func _choice_index(event: Event, prefix: String) -> int:
	for i in event.choices.size():
		if event.choices[i].label.begins_with(prefix):
			return i
	fail_test("no choice " + prefix)
	return -1


## Pins a choice's roll: to its first outcome (`first`) or its second.
func _pin(event: Event, index: int, first: bool) -> void:
	event.choices[index].outcomes[0].chance = 100 if first else 0
	event.choices[index].outcomes[1].chance = 0 if first else 100


func _titles(events: Array[Event]) -> Array:
	return events.map(func(e: Event) -> String: return e.title)


## Empties one kind of stock.
func _empty(kind: Stockpile.Kind) -> void:
	stock.take(kind, stock.amount(kind))


## The leak event on `kind`: the other kind is emptied so it is the only pick.
func _leak_of(kind: Stockpile.Kind) -> Event:
	var other := WATER if kind == FOOD else FOOD
	var held := stock.amount(other)
	_empty(other)
	var event := EventCatalog.leak(colony, stock, rng)
	stock.add(other, held)
	return event


# --- A1: when they can happen (R1, R5, R6) ---

func test_all_four_negative_events_join_the_resource_events():
	_built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	var titles := _titles(_all())
	assert_eq(titles, ["有人請求加入", "漂流補給艙", "儲藏艙外洩", "殖民者生病", "設備故障", "太陽風暴"])
	for event in _all().slice(2):
		assert_eq(event.category, Event.Category.NEGATIVE)


func test_no_breakdown_without_a_built_production_facility():
	stock.add(MATERIALS, 100)
	construction.place(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))  # a blueprint
	_built(FacilityCatalog.Kind.SLEEP_POD, Vector2i(8, 2))
	_built(FacilityCatalog.Kind.HYGIENE_STALL, Vector2i(10, 2))
	_built(FacilityCatalog.Kind.SHIELD, Vector2i(12, 2))
	assert_null(EventCatalog.breakdown(colony, stock, construction, production, rng))
	assert_false("設備故障" in _titles(_all()))


func test_no_leak_when_there_is_no_food_or_water():
	_empty(FOOD)
	_empty(WATER)
	assert_null(EventCatalog.leak(colony, stock, rng))
	assert_false("儲藏艙外洩" in _titles(EventCatalog.all(colony, stock, rng)))


func test_no_sickness_when_nobody_can_work():
	for colonist in colony.colonists:
		colonist.incapacitated = true
	assert_null(EventCatalog.sickness(colony, stock, rng))
	assert_false("殖民者生病" in _titles(EventCatalog.all(colony, stock, rng)))


# --- A2: every negative event has a free 不處理 that always loses (R2) ---

func test_each_has_exactly_one_free_leave_it_choice():
	_built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	for event in _all().slice(2):
		var free: Array = event.choices.filter(func(c: Dictionary) -> bool: return c.label == "不處理")
		assert_eq(free.size(), 1, event.title)
		assert_false((free[0].pay as Callable).is_valid(), "不處理 costs nothing")
		assert_eq(free[0].outcomes.size(), 1)
		assert_eq(free[0].outcomes[0].chance, 100, "and always takes the loss")


# --- A5: the storage leak (R5) ---

func test_a_leak_only_picks_a_kind_that_is_held():
	_empty(FOOD)
	for i in 50:
		assert_string_contains(EventCatalog.leak(colony, stock, rng).text, "存放水的")


func test_a_leak_names_half_of_what_is_held_rounded_up():
	var event := _leak_of(WATER)  # 8 water
	assert_string_contains(event.text, "損失 4 份水")
	stock.take(WATER, 1)  # 7 water
	assert_string_contains(_leak_of(WATER).text, "損失 4 份水")


func test_leaving_a_leak_loses_what_the_text_said():
	var event := _leak_of(FOOD)  # 6 food: loses 3
	var result := event.resolve(_choice_index(event, "不處理"), rng)
	assert_true(result.ok)
	assert_eq(stock.amount(FOOD), 3)
	assert_eq(stock.amount(WATER), 8, "the other kind is untouched")
	assert_eq(result.text, "損失了 3 份食物。")


func test_a_leak_never_takes_the_stock_below_zero():
	var event := _leak_of(FOOD)  # names 3 food
	stock.take(FOOD, 5)  # 1 left
	event.resolve(_choice_index(event, "不處理"), rng)
	assert_eq(stock.amount(FOOD), 0)


func test_sending_someone_costs_them_and_saves_the_stock_on_success():
	var event := _leak_of(WATER)
	var send := _choice_index(event, "派人搶救")
	assert_eq(event.choices[send].label, "派人搶救（體力 −20、壓力 +10）")
	_pin(event, send, true)
	var sent := colony.colonists[1]
	var result := event.resolve(send, rng, sent)
	assert_true(result.ok)
	assert_eq(stock.amount(WATER), 8)
	assert_eq(sent.physiology.stamina, Physiology.FULL - 20.0)
	assert_eq(sent.psychology.stress, 10.0)
	assert_eq(colony.colonists[0].physiology.stamina, Physiology.FULL, "only the one picked pays")
	assert_string_starts_with(result.text, sent.name)


func test_sending_someone_who_fails_still_costs_them_and_loses_the_stock():
	var event := _leak_of(WATER)
	var send := _choice_index(event, "派人搶救")
	_pin(event, send, false)
	var sent := colony.colonists[0]
	var result := event.resolve(send, rng, sent)
	assert_eq(stock.amount(WATER), 4)
	assert_eq(sent.physiology.stamina, Physiology.FULL - 20.0)
	assert_eq(result.text, sent.name + "來不及搬，損失了 4 份水。")


func test_only_those_able_to_work_can_be_sent_to_a_leak():
	colony.colonists[2].incapacitated = true
	var event := _leak_of(FOOD)
	var send := _choice_index(event, "派人搶救")
	assert_eq(event.targets_of(send), [colony.colonists[0], colony.colonists[1]] as Array[Colonist])
	colony.colonists[0].incapacitated = true
	colony.colonists[1].incapacitated = true
	assert_false(event.can_pick(send), "nobody to send")


func test_the_send_choice_previews_its_cost_and_warns_of_a_breakdown():
	var event := _leak_of(WATER)
	var send := _choice_index(event, "派人搶救")
	var sent := colony.colonists[0]
	var preview := event.preview(send, sent)
	assert_eq(preview.after, {&"stamina": Physiology.FULL - 20.0, &"stress": 10.0})
	assert_false(preview.breaks)
	sent.physiology.stamina = 20.0  # 20 - 20 = 0: an empty body need (003 R8)
	assert_true(event.preview(send, sent).breaks)
	sent.physiology.stamina = 20.5
	assert_false(event.preview(send, sent).breaks)


func test_sealing_costs_five_materials_win_or_lose():
	var event := _leak_of(FOOD)
	var seal := _choice_index(event, "花材料封堵")
	assert_eq(event.choices[seal].label, "花材料封堵（材料 5）")
	_pin(event, seal, true)
	event.resolve(seal, rng)
	assert_eq(stock.amount(MATERIALS), 25)
	assert_eq(stock.amount(FOOD), 6, "sealed: nothing lost")
	event = _leak_of(FOOD)
	_pin(event, seal, false)
	event.resolve(seal, rng)
	assert_eq(stock.amount(MATERIALS), 20)
	assert_eq(stock.amount(FOOD), 3)


func test_sealing_needs_five_materials():
	stock.take(MATERIALS, 26)
	var event := _leak_of(FOOD)
	var seal := _choice_index(event, "花材料封堵")
	assert_false(event.can_pick(seal))
	assert_false(event.resolve(seal, rng).ok)
	assert_eq(stock.amount(MATERIALS), 4)
	assert_eq(stock.amount(FOOD), 6)


func test_leak_choices_save_the_stock_as_often_as_their_chance():
	var saved := {"派人搶救": 0, "花材料封堵": 0}
	for i in 1000:
		for prefix in saved:
			stock.add(MATERIALS, 5)
			var event := _leak_of(WATER)
			var index := _choice_index(event, prefix)
			var before := stock.amount(WATER)
			event.resolve(index, rng, colony.colonists[0] if event.needs_target(index) else null)
			if stock.amount(WATER) == before:
				saved[prefix] += 1
			stock.add(WATER, before - stock.amount(WATER))
			colony.colonists[0].physiology.stamina = Physiology.FULL
			colony.colonists[0].psychology.stress = Psychology.MIN
	assert_almost_eq(saved["派人搶救"] / 1000.0, 0.6, 0.05)
	assert_almost_eq(saved["花材料封堵"] / 1000.0, 0.8, 0.05)


# --- A6: a sick colonist (R6) ---

## The sickness event with `who` as the only one able to fall ill.
func _sickness_of(who: Colonist) -> Event:
	for colonist in colony.colonists:
		colonist.incapacitated = colonist != who
	var event := EventCatalog.sickness(colony, stock, rng)
	for colonist in colony.colonists:
		colonist.incapacitated = false
	return event


func _needs(colonist: Colonist) -> Array:
	var values := []
	for need in FailureCondition.BODY_NEEDS:
		values.append(colonist.physiology.get(need))
	for need in FailureCondition.MIND_NEEDS:
		values.append(colonist.psychology.get(need))
	return values


func test_the_one_who_falls_ill_is_able_to_work_and_named():
	colony.colonists[0].incapacitated = true
	for i in 50:
		var event := EventCatalog.sickness(colony, stock, rng)
		assert_false(event.text.begins_with(colony.colonists[0].name), "never someone who cannot work")
		assert_true(event.text.begins_with(colony.colonists[1].name) or event.text.begins_with(colony.colonists[2].name))


func test_care_that_works_leaves_the_needs_as_they_were():
	var sick := colony.colonists[1]
	var event := _sickness_of(sick)
	var care := _choice_index(event, "照顧")
	assert_eq(event.choices[care].label, "照顧他（食物 2、水 2）")
	_pin(event, care, true)
	var before := _needs(sick)
	assert_true(event.resolve(care, rng).ok)
	assert_eq(_needs(sick), before)
	assert_eq(stock.amount(FOOD), 4)
	assert_eq(stock.amount(WATER), 6)


func test_care_that_fails_still_costs_and_the_sick_one_gets_worse():
	var sick := colony.colonists[2]
	var event := _sickness_of(sick)
	var care := _choice_index(event, "照顧")
	_pin(event, care, false)
	event.resolve(care, rng)
	assert_eq(stock.amount(FOOD), 4)
	assert_eq(stock.amount(WATER), 6)
	assert_eq(sick.physiology.stamina, Physiology.FULL - 50.0)
	assert_eq(sick.psychology.mood, Psychology.MAX - 30.0)
	assert_eq(colony.colonists[0].physiology.stamina, Physiology.FULL, "only the sick one")


func test_leaving_the_sick_one_always_makes_them_worse_for_free():
	var sick := colony.colonists[0]
	var event := _sickness_of(sick)
	event.resolve(_choice_index(event, "不處理"), rng)
	assert_eq(sick.physiology.stamina, Physiology.FULL - 50.0)
	assert_eq(sick.psychology.mood, Psychology.MAX - 30.0)
	assert_eq(stock.amount(FOOD), 6)
	assert_eq(stock.amount(WATER), 8)


func test_care_needs_two_water():
	stock.take(WATER, 7)
	var event := _sickness_of(colony.colonists[0])
	var care := _choice_index(event, "照顧")
	assert_false(event.can_pick(care))
	assert_false(event.resolve(care, rng).ok)
	assert_eq(stock.amount(FOOD), 6)
	assert_eq(stock.amount(WATER), 1)


func test_care_needs_two_food():
	stock.take(FOOD, 5)
	var event := _sickness_of(colony.colonists[0])
	var care := _choice_index(event, "照顧")
	assert_false(event.can_pick(care))
	assert_false(event.resolve(care, rng).ok)
	assert_eq(stock.amount(FOOD), 1)
	assert_eq(stock.amount(WATER), 8)
	stock.add(FOOD, 1)
	assert_true(event.can_pick(care), "two of each is enough")


func test_care_works_seven_times_in_ten():
	var cured := 0
	var sick := colony.colonists[0]
	for i in 1000:
		stock.add(FOOD, 2)
		stock.add(WATER, 2)
		var event := _sickness_of(sick)
		event.resolve(_choice_index(event, "照顧"), rng)
		if sick.physiology.stamina == Physiology.FULL:
			cured += 1
		sick.physiology.stamina = Physiology.FULL
		sick.psychology.mood = Psychology.MAX
	assert_almost_eq(cured / 1000.0, 0.7, 0.05)


func test_needs_never_drop_below_empty():
	var sick := colony.colonists[0]
	sick.physiology.stamina = 20.0
	sick.psychology.mood = 10.0
	var event := _sickness_of(sick)
	event.resolve(_choice_index(event, "不處理"), rng)
	assert_eq(sick.physiology.stamina, Physiology.EMPTY)
	assert_eq(sick.psychology.mood, Psychology.MIN)


func test_getting_worse_down_to_empty_breaks_them_down():
	var grid := StationGrid.new(Vector2i(6, 6))
	grid.add_room_rect(Rect2i(1, 1, 4, 4))
	var board := AssignmentBoard.new(grid)
	var care := ColonistCare.new(board, SupplyPoints.new({}), colony)
	var sick := colony.colonists[0]
	var walker := Wanderer.new(grid, Vector2i(2, 2))
	board.register(sick.id, walker)
	care.register(sick, walker)
	sick.physiology.stamina = 40.0
	var event := _sickness_of(sick)
	event.resolve(_choice_index(event, "不處理"), rng)
	care.advance(0.0)
	assert_true(sick.incapacitated, "003 R8: an empty body need breaks the colonist down")


# --- A3: a breakdown (R3, R7) ---

## The breakdown of the one production facility built.
func _breakdown() -> Event:
	return EventCatalog.breakdown(colony, stock, construction, production, rng)


func test_a_breakdown_names_a_built_production_facility():
	_built(FacilityCatalog.Kind.SLEEP_POD, Vector2i(8, 2))
	_built(FacilityCatalog.Kind.WATER_RECYCLER, Vector2i(4, 2))
	for i in 30:
		assert_string_starts_with(_breakdown().text, "水回收機")


func test_the_facility_named_is_the_one_scrapped_and_any_can_be_picked():
	var bay := _built(FacilityCatalog.Kind.HYDROPONICS_BAY, Vector2i(4, 2))
	var fab := _built(FacilityCatalog.Kind.FABRICATOR, Vector2i(8, 2))
	var scrapped := {}
	for i in 40:
		var event := _breakdown()
		var named := bay if event.text.begins_with("水耕艙") else fab
		event.resolve(_choice_index(event, "不處理"), rng)
		assert_null(construction.find(named.id), "the one named is gone")
		assert_eq(construction.facilities().size(), 1, "and only that one")
		scrapped[named.kind] = true
		stock.add(MATERIALS, FacilityCatalog.cost_of(named.kind))
		var placed := _built(named.kind, named.origin)
		if named == bay:
			bay = placed
		else:
			fab = placed
	assert_eq(scrapped.size(), 2, "either can break down")


func test_the_breakdown_choices_and_their_costs():
	_built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	var labels := _breakdown().choices.map(func(c: Dictionary) -> String: return c.label)
	assert_eq(labels, ["花材料搶修（材料 5）", "派人搶修（體力 −30、壓力 +20）", "不處理"])


func test_a_fixed_facility_stays_and_keeps_producing():
	var bay := _built(FacilityCatalog.Kind.HYDROPONICS_BAY, Vector2i(4, 2))
	var event := _breakdown()
	var fix := _choice_index(event, "花材料搶修")
	_pin(event, fix, true)
	var result := event.resolve(fix, rng)
	assert_eq(result.text, "修好了，水耕艙恢復運轉。")
	assert_eq(stock.amount(MATERIALS), 15, "30 - 10 to place - 5 to fix")
	assert_same(construction.find(bay.id), bay)
	var food := stock.amount(FOOD)
	for i in 400:
		for walker in walkers.values():
			walker.advance(0.5)
		production.assign_producers()
		production.advance(0.5)
	assert_gt(stock.amount(FOOD), food)


func test_a_scrapped_facility_is_gone_with_nothing_refunded():
	var fab := _built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	_built(FacilityCatalog.Kind.SLEEP_POD, Vector2i(8, 2))
	var level := construction.development_level()
	production.assign_producers()
	var producer := production.producer_of(fab.id)
	assert_ne(producer, -1, "someone works it before it breaks")
	var event := _breakdown()
	var fix := _choice_index(event, "花材料搶修")
	_pin(event, fix, false)
	var result := event.resolve(fix, rng)
	assert_eq(result.text, "沒修好，製造站報廢了。")
	assert_null(construction.find(fab.id))
	assert_eq(construction.development_level(), level - FacilityCatalog.cost_of(FacilityCatalog.Kind.FABRICATOR))
	assert_eq(stock.amount(MATERIALS), 5, "30 - 10 - 10 to place, - 5 to fix, nothing back")
	var task: Assignment = walkers[producer].tasks.current
	assert_true(task == null or not task.producing, "the producer let go")
	for cell in fab.cells():
		assert_false(grid.is_blocked(cell), "its cells are free again")


func test_leaving_a_breakdown_always_scraps_it_for_free():
	var fab := _built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	var event := _breakdown()
	var result := event.resolve(_choice_index(event, "不處理"), rng)
	assert_eq(result.text, "製造站報廢了。")
	assert_null(construction.find(fab.id))
	assert_eq(stock.amount(MATERIALS), 20)


func test_sending_someone_to_fix_costs_them_win_or_lose():
	var fab := _built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	var event := _breakdown()
	var send := _choice_index(event, "派人搶修")
	var sent := colony.colonists[2]
	assert_eq(event.preview(send, sent).after, {&"stamina": Physiology.FULL - 30.0, &"stress": 20.0})
	_pin(event, send, false)
	var result := event.resolve(send, rng, sent)
	assert_eq(result.text, sent.name + "修不好，製造站報廢了。")
	assert_null(construction.find(fab.id))
	assert_eq(sent.physiology.stamina, Physiology.FULL - 30.0)
	assert_eq(sent.psychology.stress, 20.0)
	assert_eq(colony.colonists[0].physiology.stamina, Physiology.FULL, "only the one picked pays")


func test_only_those_able_to_work_can_be_sent_to_fix():
	_built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	colony.colonists[1].incapacitated = true
	var event := _breakdown()
	var send := _choice_index(event, "派人搶修")
	assert_eq(event.targets_of(send), [colony.colonists[0], colony.colonists[2]] as Array[Colonist])


func test_fixing_needs_five_materials():
	_built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
	stock.take(MATERIALS, 16)  # 4 left
	var event := _breakdown()
	assert_false(event.can_pick(_choice_index(event, "花材料搶修")))
	assert_true(event.can_pick(_choice_index(event, "不處理")))


func test_breakdown_fixes_come_as_often_as_their_chance():
	var fixed := {"花材料搶修": 0, "派人搶修": 0}
	for i in 1000:
		for prefix in fixed:
			stock.add(MATERIALS, 15)
			var facility := _built(FacilityCatalog.Kind.FABRICATOR, Vector2i(4, 2))
			var event := _breakdown()
			var index := _choice_index(event, prefix)
			event.resolve(index, rng, colony.colonists[0] if event.needs_target(index) else null)
			if construction.find(facility.id):
				fixed[prefix] += 1
				production.demolish(facility.id)
			colony.colonists[0].physiology.stamina = Physiology.FULL
			colony.colonists[0].psychology.stress = Psychology.MIN
	assert_almost_eq(fixed["花材料搶修"] / 1000.0, 0.7, 0.05)
	assert_almost_eq(fixed["派人搶修"] / 1000.0, 0.6, 0.05)


# --- A4: a solar storm (R4) ---

func _storm() -> Event:
	return EventCatalog.solar_storm(colony, stock, station)


func test_the_storm_choices_and_their_costs():
	var labels := _storm().choices.map(func(c: Dictionary) -> String: return c.label)
	assert_eq(labels, ["全員避難（每人壓力 +15）", "加固外殼（材料 10）", "不處理"])


func test_sheltering_stresses_only_those_able_to_work_win_or_lose():
	colony.colonists[1].incapacitated = true
	colony.colonists[2].psychology.stress = 95.0
	var event := _storm()
	var shelter := _choice_index(event, "全員避難")
	_pin(event, shelter, false)
	var result := event.resolve(shelter, rng)
	assert_eq(colony.colonists[0].psychology.stress, 15.0)
	assert_eq(colony.colonists[1].psychology.stress, Psychology.MIN, "not someone who cannot work")
	assert_eq(colony.colonists[2].psychology.stress, Psychology.MAX, "never above full")
	assert_eq(station.integrity, Station.FULL_INTEGRITY - 5)
	assert_eq(result.text, "風暴還是打穿了防線，太空站完整度 −5。")


func test_a_shelter_that_holds_costs_no_integrity():
	var event := _storm()
	var shelter := _choice_index(event, "全員避難")
	_pin(event, shelter, true)
	event.resolve(shelter, rng)
	assert_eq(station.integrity, Station.FULL_INTEGRITY)
	assert_eq(colony.colonists[0].psychology.stress, 15.0)


func test_bracing_costs_ten_materials_win_or_lose():
	var event := _storm()
	var brace := _choice_index(event, "加固外殼")
	_pin(event, brace, true)
	event.resolve(brace, rng)
	assert_eq(stock.amount(MATERIALS), 20)
	assert_eq(station.integrity, Station.FULL_INTEGRITY)
	_pin(event, brace, false)
	event.resolve(brace, rng)
	assert_eq(stock.amount(MATERIALS), 10)
	assert_eq(station.integrity, Station.FULL_INTEGRITY - 5)
	assert_eq(colony.colonists[0].psychology.stress, Psychology.MIN, "bracing stresses nobody")


func test_bracing_needs_ten_materials():
	stock.take(MATERIALS, 21)
	var event := _storm()
	var brace := _choice_index(event, "加固外殼")
	assert_false(event.can_pick(brace))
	assert_false(event.resolve(brace, rng).ok)
	assert_eq(stock.amount(MATERIALS), 9)


func test_leaving_the_storm_always_costs_ten_integrity():
	var event := _storm()
	var result := event.resolve(_choice_index(event, "不處理"), rng)
	assert_eq(station.integrity, Station.FULL_INTEGRITY - 10)
	assert_eq(result.text, "風暴直接掃過太空站，完整度 −10。")


func test_the_storm_never_takes_integrity_below_zero():
	station.damage(97)
	var event := _storm()
	event.resolve(_choice_index(event, "不處理"), rng)
	assert_eq(station.integrity, 0)
	assert_true(station.is_destroyed())


func test_storm_choices_hold_as_often_as_their_chance():
	var held := {"全員避難": 0, "加固外殼": 0}
	for i in 1000:
		for prefix in held:
			stock.add(MATERIALS, 10)
			var before := station.integrity
			var event := _storm()
			event.resolve(_choice_index(event, prefix), rng)
			if station.integrity == before:
				held[prefix] += 1
			station = Station.new()
	assert_almost_eq(held["全員避難"] / 1000.0, 0.8, 0.05)
	assert_almost_eq(held["加固外殼"] / 1000.0, 0.7, 0.05)
