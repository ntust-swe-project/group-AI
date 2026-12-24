extends GutTest

# A2-A4 of docs/specs/features/008-events.md: choices, costs and chances (R1,
# R4), taking in a newcomer (R6) and the supply pod (R7).

const Stock005 := preload("res://test/stock_005.gd")
const MATERIALS := Stockpile.Kind.MATERIALS

var rng: RandomNumberGenerator
var colony: Colony
var stock: Stockpile


func before_each():
	rng = RandomNumberGenerator.new()
	rng.seed = 11
	colony = Colony.new()  # three colonists
	stock = Stock005.pin(Stockpile.new())  # 6 food, 8 water, 30 materials (005 Q1)


## An event with one choice: pays `cost` materials, then `outcomes`.
func _paid_event(cost: int, outcomes: Array[Dictionary]) -> Event:
	var event := Event.new(Event.Category.RESOURCE, "t", "t")
	event.add_choice("pay", outcomes,
		func() -> void: stock.take(MATERIALS, cost),
		func() -> bool: return stock.amount(MATERIALS) >= cost)
	return event


func _choice_index(event: Event, prefix: String) -> int:
	for i in event.choices.size():
		if event.choices[i].label.begins_with(prefix):
			return i
	fail_test("no choice " + prefix)
	return -1


# --- A2: the framework (R1, R4) ---

func test_the_cost_is_paid_even_when_the_outcome_fails():
	var gained := [0]
	var event := _paid_event(5, [
		{"chance": 0, "text": "won", "apply": func() -> void: gained[0] += 1},
		{"chance": 100, "text": "lost"},
	] as Array[Dictionary])
	var result := event.resolve(0, rng)
	assert_true(result.ok)
	assert_eq(result.outcome, 1)
	assert_eq(result.text, "lost")
	assert_eq(stock.amount(MATERIALS), 25)
	assert_eq(gained[0], 0, "a 0% outcome never comes")


func test_a_certain_outcome_always_comes():
	var gained := [0]
	var event := _paid_event(0, [
		{"chance": 100, "text": "won", "apply": func() -> void: gained[0] += 1},
		{"chance": 0, "text": "lost"},
	] as Array[Dictionary])
	for i in 50:
		assert_eq(event.resolve(0, rng).outcome, 0)
	assert_eq(gained[0], 50)


func test_outcomes_come_about_as_often_as_their_chance():
	var counts := [0, 0, 0]
	var outcomes := [{"chance": 70}, {"chance": 20}, {"chance": 10}]
	for i in 1000:
		counts[Event.roll(outcomes, rng)] += 1
	assert_almost_eq(counts[0] / 1000.0, 0.70, 0.05)
	assert_almost_eq(counts[1] / 1000.0, 0.20, 0.05)
	assert_almost_eq(counts[2] / 1000.0, 0.10, 0.05)


func test_a_choice_that_cannot_be_paid_changes_nothing():
	stock.take(MATERIALS, 28)
	var gained := [0]
	var event := _paid_event(5, [{"chance": 100, "text": "won", "apply": func() -> void: gained[0] += 1}] as Array[Dictionary])
	assert_false(event.can_pick(0))
	var result := event.resolve(0, rng)
	assert_false(result.ok)
	assert_eq(stock.amount(MATERIALS), 2)
	assert_eq(gained[0], 0)


func test_an_effect_can_hand_back_what_it_made():
	var event := _paid_event(0, [{"chance": 100, "text": "", "apply": func() -> int: return 42}] as Array[Dictionary])
	assert_eq(event.resolve(0, rng).value, 42)


# --- A3: taking in a newcomer (R6) ---

func test_taking_in_a_healthy_newcomer():
	var event := EventCatalog.recruit(colony)
	assert_eq(event.category, Event.Category.RESOURCE)
	event.choices[0].outcomes[0].chance = 100  # pin the roll to the healthy outcome
	event.choices[0].outcomes[1].chance = 0
	var result := event.resolve(_choice_index(event, "收留"), rng)
	assert_eq(colony.colonists.size(), 4)
	var newcomer: Colonist = result.value
	assert_same(newcomer, colony.colonists.back())
	for need in FailureCondition.BODY_NEEDS:
		assert_eq(newcomer.physiology.get(need), Physiology.FULL, String(need))
	assert_eq(newcomer.psychology.stress, Psychology.MIN)
	assert_eq(newcomer.psychology.mood, Psychology.MAX)


func test_taking_in_a_weak_newcomer():
	var event := EventCatalog.recruit(colony)
	event.choices[0].outcomes[0].chance = 0
	event.choices[0].outcomes[1].chance = 100
	var newcomer: Colonist = event.resolve(_choice_index(event, "收留"), rng).value
	assert_eq(newcomer.physiology.hunger, 40.0)
	assert_eq(newcomer.physiology.thirst, 40.0)
	assert_eq(newcomer.physiology.relief, Physiology.FULL)


func test_taking_in_is_healthy_four_times_in_five():
	var healthy := 0
	for i in 500:
		var event := EventCatalog.recruit(colony)
		var newcomer: Colonist = event.resolve(0, rng).value
		if newcomer.physiology.hunger == Physiology.FULL:
			healthy += 1
	assert_almost_eq(healthy / 500.0, 0.8, 0.05)


func test_turning_them_away_changes_nothing():
	var event := EventCatalog.recruit(colony)
	var result := event.resolve(_choice_index(event, "拒絕"), rng)
	assert_true(result.ok)
	assert_null(result.value)
	assert_eq(colony.colonists.size(), 3)


# --- A4: the supply pod (R7, R12) ---

func _pod() -> Event:
	return EventCatalog.supply_pod(colony, stock)


## The pod's 派人 choice pinned to a haul (true) or to coming back empty.
func _send(event: Event, haul: bool) -> int:
	var send := _choice_index(event, "派人")
	event.choices[send].outcomes[0].chance = 100 if haul else 0
	event.choices[send].outcomes[1].chance = 0 if haul else 100
	return send


func test_only_those_able_to_work_can_be_sent():
	colony.colonists[0].incapacitated = true
	var event := _pod()
	var send := _choice_index(event, "派人")
	assert_true(event.needs_target(send))
	assert_eq(event.targets_of(send), [colony.colonists[1], colony.colonists[2]] as Array[Colonist])
	assert_false(event.needs_target(_choice_index(event, "遙控")))


func test_the_send_choice_shows_its_cost():
	assert_eq(_pod().choices[0].label, "派人去回收（體力 −30、壓力 +20）")


func test_sending_costs_the_one_picked_win_or_lose():
	var event := _pod()
	var sent := colony.colonists[1]
	var result := event.resolve(_send(event, false), rng, sent)
	assert_true(result.ok)
	assert_eq(sent.physiology.stamina, Physiology.FULL - 30.0)
	assert_eq(sent.psychology.stress, 20.0)
	assert_eq(colony.colonists[0].physiology.stamina, Physiology.FULL, "only the one picked pays")
	assert_eq(stock.amount(MATERIALS), 30)
	assert_eq(result.text, sent.name + "空手而回，白白累了一趟。")


func test_a_successful_haul_adds_materials_food_and_water():
	var event := _pod()
	var sent := colony.colonists[0]
	var result := event.resolve(_send(event, true), rng, sent)
	assert_eq(stock.amount(MATERIALS), 40)
	assert_eq(stock.amount(Stockpile.Kind.FOOD), 9)
	assert_eq(stock.amount(Stockpile.Kind.WATER), 11)
	assert_eq(sent.physiology.stamina, Physiology.FULL - 30.0, "pays on a win too")
	assert_string_starts_with(result.text, sent.name + "撈回來了")


func test_sending_without_a_pick_or_someone_unable_changes_nothing():
	var event := _pod()
	var send := _send(event, true)
	colony.colonists[2].incapacitated = true
	for target in [null, colony.colonists[2], Colonist.new(99, "外人")]:
		assert_false(event.resolve(send, rng, target).ok)
	assert_eq(stock.amount(MATERIALS), 30)
	assert_eq(colony.colonists[2].physiology.stamina, Physiology.FULL)


func test_sending_succeeds_seven_times_in_ten():
	var hauls := 0
	for i in 1000:
		var event := _pod()
		var before := stock.amount(MATERIALS)
		var sent := colony.colonists[i % 3]
		sent.physiology.stamina = Physiology.FULL
		sent.psychology.stress = 0.0
		event.resolve(_choice_index(event, "派人"), rng, sent)
		if stock.amount(MATERIALS) > before:
			hauls += 1
	assert_almost_eq(hauls / 1000.0, 0.7, 0.05)


func test_remote_recovery_costs_five_materials_even_when_it_misses():
	var event := _pod()
	var remote := _choice_index(event, "遙控")
	event.choices[remote].outcomes[0].chance = 0
	event.choices[remote].outcomes[1].chance = 100
	event.resolve(remote, rng)
	assert_eq(stock.amount(MATERIALS), 25)
	assert_eq(stock.amount(Stockpile.Kind.FOOD), 6)


func test_a_successful_remote_recovery_adds_the_same_haul():
	var event := _pod()
	var remote := _choice_index(event, "遙控")
	event.choices[remote].outcomes[0].chance = 100
	event.choices[remote].outcomes[1].chance = 0
	event.resolve(remote, rng)
	assert_eq(stock.amount(MATERIALS), 30 - 5 + 10)
	assert_eq(stock.amount(Stockpile.Kind.FOOD), 9)
	assert_eq(stock.amount(Stockpile.Kind.WATER), 11)


func test_a_choice_comes_out_as_often_as_its_chance():
	var hauls := 0
	for i in 1000:
		var event := _pod()
		var before := stock.amount(MATERIALS)
		event.resolve(_choice_index(event, "遙控"), rng)
		if stock.amount(MATERIALS) > before - 5:
			hauls += 1
		stock.add(MATERIALS, 5)  # keep it affordable
	assert_almost_eq(hauls / 1000.0, 0.5, 0.05)


func test_the_pod_chances_are_seventy_and_fifty():
	var event := _pod()
	assert_eq(event.choices[_choice_index(event, "派人")].outcomes[0].chance, 70)
	assert_eq(event.choices[_choice_index(event, "遙控")].outcomes[0].chance, 50)


func test_remote_recovery_needs_five_materials():
	stock.take(MATERIALS, 26)
	var event := _pod()
	assert_false(event.can_pick(_choice_index(event, "遙控")))
	assert_true(event.can_pick(_choice_index(event, "放棄")))


func test_with_nobody_able_to_work_no_one_can_be_sent():
	for colonist in colony.colonists:
		colonist.incapacitated = true
	var event := _pod()
	assert_false(event.can_pick(_choice_index(event, "派人")))
	assert_true(event.can_pick(_choice_index(event, "遙控")))
	assert_string_contains(event.text, "沒有人能出艙")


func test_sending_never_goes_past_empty_or_full():
	var event := _pod()
	var sent := colony.colonists[0]
	sent.physiology.stamina = 10.0
	sent.psychology.stress = 95.0
	event.resolve(_choice_index(event, "派人"), rng, sent)
	assert_eq(sent.physiology.stamina, Physiology.EMPTY)
	assert_eq(sent.psychology.stress, Psychology.MAX)


func test_giving_up_changes_nothing():
	var event := _pod()
	event.resolve(_choice_index(event, "放棄"), rng)
	assert_eq(stock.amount(MATERIALS), 30)
	for colonist in colony.colonists:
		assert_eq(colonist.physiology.stamina, Physiology.FULL)


# --- R12: what sending someone would do to them ---

func test_the_preview_shows_all_seven_needs_and_the_two_that_change():
	var event := _pod()
	var sent := colony.colonists[0]
	sent.physiology.hunger = 55.0
	sent.psychology.stress = 10.0
	var preview := event.preview(_choice_index(event, "派人"), sent)
	assert_eq(preview.now.size(), 7)
	assert_eq(preview.now[&"hunger"], 55.0)
	assert_eq(preview.after, {&"stamina": Physiology.FULL - 30.0, &"stress": 30.0})
	assert_false(preview.breaks)
	assert_eq(sent.physiology.stamina, Physiology.FULL, "a preview changes nothing")


func test_a_trip_that_empties_stamina_or_fills_stress_would_break_them():
	var event := _pod()
	var send := _choice_index(event, "派人")
	var sent := colony.colonists[0]
	sent.physiology.stamina = 30.0
	assert_true(event.preview(send, sent).breaks, "stamina 30 - 30 = 0")
	sent.physiology.stamina = 31.0
	assert_false(event.preview(send, sent).breaks)
	sent.psychology.stress = 80.0
	assert_true(event.preview(send, sent).breaks, "stress 80 + 20 = 100")
	sent.psychology.stress = 79.0
	sent.physiology.hunger = Physiology.EMPTY
	assert_true(event.preview(send, sent).breaks, "already broken down elsewhere")
