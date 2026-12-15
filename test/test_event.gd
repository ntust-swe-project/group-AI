extends GutTest

# A2-A4 of docs/specs/features/008-events.md: choices, costs and chances (R1,
# R4), taking in a newcomer (R6) and the supply pod (R7).

const MATERIALS := Stockpile.Kind.MATERIALS

var rng: RandomNumberGenerator
var colony: Colony
var stock: Stockpile


func before_each():
	rng = RandomNumberGenerator.new()
	rng.seed = 11
	colony = Colony.new()  # three colonists
	stock = Stockpile.new()  # 30 materials, 6 food, 8 water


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


# --- A4: the supply pod (R7) ---

func _named(event: Event) -> Colonist:
	for colonist in colony.colonists:
		if event.text.begins_with("一個補給艙") and event.text.contains(colonist.name):
			return colonist
	return null


func test_the_pod_names_someone_able_to_work():
	colony.colonists[0].incapacitated = true
	colony.colonists[1].incapacitated = true
	for i in 20:
		var event := EventCatalog.supply_pod(colony, stock, rng)
		assert_same(_named(event), colony.colonists[2])


func test_sending_someone_costs_their_stamina_and_stress_win_or_lose():
	var event := EventCatalog.supply_pod(colony, stock, rng)
	var sent := _named(event)
	var send := _choice_index(event, "派")
	event.choices[send].outcomes[0].chance = 0  # they come back empty-handed
	event.choices[send].outcomes[1].chance = 100
	event.resolve(send, rng)
	assert_eq(sent.physiology.stamina, Physiology.FULL - 30.0)
	assert_eq(sent.psychology.stress, 20.0)
	assert_eq(stock.amount(MATERIALS), 30)


func test_a_successful_haul_adds_materials_food_and_water():
	var event := EventCatalog.supply_pod(colony, stock, rng)
	var send := _choice_index(event, "派")
	event.choices[send].outcomes[0].chance = 100
	event.choices[send].outcomes[1].chance = 0
	event.resolve(send, rng)
	assert_eq(stock.amount(MATERIALS), 40)
	assert_eq(stock.amount(Stockpile.Kind.FOOD), 9)
	assert_eq(stock.amount(Stockpile.Kind.WATER), 11)


func test_remote_recovery_costs_five_materials_even_when_it_misses():
	var event := EventCatalog.supply_pod(colony, stock, rng)
	var remote := _choice_index(event, "遙控")
	event.choices[remote].outcomes[0].chance = 0
	event.choices[remote].outcomes[1].chance = 100
	event.resolve(remote, rng)
	assert_eq(stock.amount(MATERIALS), 25)
	assert_eq(stock.amount(Stockpile.Kind.FOOD), 6)


func test_a_successful_remote_recovery_adds_the_same_haul():
	var event := EventCatalog.supply_pod(colony, stock, rng)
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
		var event := EventCatalog.supply_pod(colony, stock, rng)
		var before := stock.amount(MATERIALS)
		event.resolve(_choice_index(event, "遙控"), rng)
		if stock.amount(MATERIALS) > before - 5:
			hauls += 1
		stock.add(MATERIALS, 5)  # keep it affordable
	assert_almost_eq(hauls / 1000.0, 0.5, 0.05)


func test_the_pod_chances_are_seventy_and_fifty():
	var event := EventCatalog.supply_pod(colony, stock, rng)
	assert_eq(event.choices[_choice_index(event, "派")].outcomes[0].chance, 70)
	assert_eq(event.choices[_choice_index(event, "遙控")].outcomes[0].chance, 50)


func test_remote_recovery_needs_five_materials():
	stock.take(MATERIALS, 26)
	var event := EventCatalog.supply_pod(colony, stock, rng)
	assert_false(event.can_pick(_choice_index(event, "遙控")))
	assert_true(event.can_pick(_choice_index(event, "放棄")))


func test_with_nobody_able_to_work_no_one_can_be_sent():
	for colonist in colony.colonists:
		colonist.incapacitated = true
	var event := EventCatalog.supply_pod(colony, stock, rng)
	assert_false(event.can_pick(_choice_index(event, "派")))
	assert_true(event.can_pick(_choice_index(event, "遙控")))
	assert_eq(event.choices[_choice_index(event, "派")].label, "派人去回收")
	assert_string_contains(event.text, "沒有人能出艙")


func test_sending_stamina_never_goes_below_empty():
	var event := EventCatalog.supply_pod(colony, stock, rng)
	var sent := _named(event)
	sent.physiology.stamina = 10.0
	sent.psychology.stress = 95.0
	event.resolve(_choice_index(event, "派"), rng)
	assert_eq(sent.physiology.stamina, Physiology.EMPTY)
	assert_eq(sent.psychology.stress, Psychology.MAX)


func test_giving_up_changes_nothing():
	var event := EventCatalog.supply_pod(colony, stock, rng)
	event.resolve(_choice_index(event, "放棄"), rng)
	assert_eq(stock.amount(MATERIALS), 30)
	for colonist in colony.colonists:
		assert_eq(colonist.physiology.stamina, Physiology.FULL)
