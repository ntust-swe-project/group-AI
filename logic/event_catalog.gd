class_name EventCatalog
extends RefCounted

## The events that can happen (feature 008): the two resource events, taking
## in a newcomer (R6) and a drifting supply pod (R7); and (feature 009) the
## negative ones, each with a free 不處理 that always takes the loss (R2). Each
## call makes a fresh Event bound to the colony and stock as they are now; one
## that cannot happen now is null. Pure logic.

const RECRUIT_HEALTHY_CHANCE := 80  # Q4
const WEAK_NEED := 40.0  # a weak newcomer's Hunger and Thirst (Q4)
const POD_SEND_CHANCE := 70  # Q6
const POD_REMOTE_CHANCE := 50  # Q6
const POD_REMOTE_COST := 5  # materials (Q6)
const POD_STAMINA_COST := 30.0  # Q6
const POD_STRESS_COST := 20.0  # Q6
const POD_LOOT := {Stockpile.Kind.MATERIALS: 10, Stockpile.Kind.FOOD: 3, Stockpile.Kind.WATER: 3}  # Q6
# Feature 009, Q1, Q2: a production facility breaks down.
const BREAKDOWN_FIX_CHANCE := 70
const BREAKDOWN_FIX_COST := 5  # materials
const BREAKDOWN_SEND_CHANCE := 60
const BREAKDOWN_STAMINA_COST := 30.0
const BREAKDOWN_STRESS_COST := 20.0
# Feature 009, Q3, Q6: a solar storm; shields do not take it.
const STORM_SHELTER_CHANCE := 80
const STORM_SHELTER_STRESS := 15.0
const STORM_BRACE_CHANCE := 70
const STORM_BRACE_COST := 10  # materials
const STORM_FAILED_DAMAGE := 5
const STORM_LEFT_DAMAGE := 10
# Feature 009, Q4: a leak loses half of what is held (rounded up).
const LEAK_SEND_CHANCE := 60
const LEAK_STAMINA_COST := 20.0
const LEAK_STRESS_COST := 10.0
const LEAK_SEAL_CHANCE := 80
const LEAK_SEAL_COST := 5  # materials
# Feature 009, Q5.
const SICK_CARE_CHANCE := 70
const SICK_CARE_FOOD := 2
const SICK_CARE_WATER := 2
const SICK_STAMINA_LOSS := 50.0
const SICK_MOOD_LOSS := 30.0


## R2 (009 R1): every event that can happen now, one of each kind. Without
## the station or production there is no solar storm or breakdown.
static func all(colony: Colony, stockpile: Stockpile, rng: RandomNumberGenerator, station: Station = null,
		construction: Construction = null, production: Production = null) -> Array[Event]:
	var events: Array[Event] = [recruit(colony), supply_pod(colony, stockpile)]
	var negative: Array[Event] = [leak(colony, stockpile, rng), sickness(colony, stockpile, rng)]
	if construction and production:
		negative.append(breakdown(colony, stockpile, construction, production, rng))
	if station:
		negative.append(solar_storm(colony, stockpile, station))
	for event in negative:
		if event:
			events.append(event)
	return events


## R6: someone asks to join. Taking them in has no cost, but they may come weak.
static func recruit(colony: Colony) -> Event:
	var event := Event.new(Event.Category.RESOURCE, "有人請求加入",
			"一艘救生艇靠上了氣閘，裡面的人請求留下來。多一個人手，也多一張嘴。")
	event.add_choice("收留", [
		{"chance": RECRUIT_HEALTHY_CHANCE, "text": "新來的人狀況不錯，馬上能幫忙。",
			"apply": func() -> Colonist: return colony.add_colonist()},
		{"chance": 100 - RECRUIT_HEALTHY_CHANCE, "text": "新來的人又餓又渴，得先照顧他。",
			"apply": func() -> Colonist: return _weak(colony.add_colonist())},
	] as Array[Dictionary])
	event.add_choice("拒絕", [{"chance": 100, "text": "救生艇離開了。"}] as Array[Dictionary])
	return event


## R7: a supply pod drifts by. The player picks who goes out for it among
## those able to work (R12); the trip costs their Stamina and Stress whether or
## not they come back with anything.
static func supply_pod(colony: Colony, stockpile: Stockpile) -> Event:
	var able := func() -> Array[Colonist]:
		var result: Array[Colonist] = []
		result.assign(colony.colonists.filter(func(c: Colonist) -> bool: return not c.incapacitated))
		return result
	var text := "一個補給艙從站外漂過。可以派人出艙去撈，也可以試著用機械臂遙控回收。" if not able.call().is_empty() \
			else "一個補給艙從站外漂過。沒有人能出艙，只能試著用機械臂遙控回收。"
	var event := Event.new(Event.Category.RESOURCE, "漂流補給艙", text)
	var loot := func() -> void:
		for kind in POD_LOOT:
			stockpile.add(kind, POD_LOOT[kind])
	var loot_text := "撈回來了：材料 %d、食物 %d、水 %d。" % [
			POD_LOOT[Stockpile.Kind.MATERIALS], POD_LOOT[Stockpile.Kind.FOOD], POD_LOOT[Stockpile.Kind.WATER]]
	var after := func(sent: Colonist) -> Dictionary:
		return {&"stamina": maxf(sent.physiology.stamina - POD_STAMINA_COST, Physiology.EMPTY),
				&"stress": minf(sent.psychology.stress + POD_STRESS_COST, Psychology.MAX)}
	event.add_target_choice("派人去回收（體力 −%d、壓力 +%d）" % [POD_STAMINA_COST, POD_STRESS_COST], [
		{"chance": POD_SEND_CHANCE, "text": "{name}" + loot_text, "apply": func(_sent: Colonist) -> void: loot.call()},
		{"chance": 100 - POD_SEND_CHANCE, "text": "{name}空手而回，白白累了一趟。"},
	] as Array[Dictionary], able,
		func(sent: Colonist) -> void:
			var values: Dictionary = after.call(sent)
			sent.physiology.stamina = values[&"stamina"]
			sent.psychology.stress = values[&"stress"],
		after)
	event.add_choice("遙控回收（材料 %d）" % POD_REMOTE_COST, [
		{"chance": POD_REMOTE_CHANCE, "text": loot_text, "apply": loot},
		{"chance": 100 - POD_REMOTE_CHANCE, "text": "機械臂沒抓住，補給艙飄走了。"},
	] as Array[Dictionary],
		func() -> void: stockpile.take(Stockpile.Kind.MATERIALS, POD_REMOTE_COST),
		func() -> bool: return stockpile.amount(Stockpile.Kind.MATERIALS) >= POD_REMOTE_COST)
	event.add_choice("放棄", [{"chance": 100, "text": "補給艙漸漸飄遠了。"}] as Array[Dictionary])
	return event


static func _weak(colonist: Colonist) -> Colonist:
	colonist.physiology.hunger = WEAK_NEED
	colonist.physiology.thirst = WEAK_NEED
	return colonist


## Feature 009, R5: food or water (one held now, picked at random) leaks; the
## loss is fixed when the event comes. Null when neither is held.
static func leak(colony: Colony, stockpile: Stockpile, rng: RandomNumberGenerator) -> Event:
	var kinds: Array[Stockpile.Kind] = []
	for held in [Stockpile.Kind.FOOD, Stockpile.Kind.WATER]:
		if stockpile.amount(held) > 0:
			kinds.append(held)
	if kinds.is_empty():
		return null
	var kind := kinds[rng.randi_range(0, kinds.size() - 1)]
	var loss := ceili(stockpile.amount(kind) / 2.0)
	var what := "食物" if kind == Stockpile.Kind.FOOD else "水"
	var event := Event.new(Event.Category.NEGATIVE, "儲藏艙外洩",
			"存放%s的儲藏艙裂了一道縫，正在外洩。不處理的話會損失 %d 份%s。" % [what, loss, what])
	var lose := func() -> void: stockpile.take(kind, mini(loss, stockpile.amount(kind)))
	var lost_text := "損失了 %d 份%s。" % [loss, what]
	event.add_target_choice("派人搶救（體力 −%d、壓力 +%d）" % [LEAK_STAMINA_COST, LEAK_STRESS_COST], [
		{"chance": LEAK_SEND_CHANCE, "text": "{name}搶在外洩前把%s搬走了，一份也沒少。" % what},
		{"chance": 100 - LEAK_SEND_CHANCE, "text": "{name}來不及搬，" + lost_text,
			"apply": func(_sent: Colonist) -> void: lose.call()},
	] as Array[Dictionary], func() -> Array[Colonist]: return _able(colony),
		func(sent: Colonist) -> void: _strain(sent, LEAK_STAMINA_COST, LEAK_STRESS_COST),
		func(sent: Colonist) -> Dictionary: return _strained(sent, LEAK_STAMINA_COST, LEAK_STRESS_COST))
	event.add_choice("花材料封堵（材料 %d）" % LEAK_SEAL_COST, [
		{"chance": LEAK_SEAL_CHANCE, "text": "縫封住了，%s保住了。" % what},
		{"chance": 100 - LEAK_SEAL_CHANCE, "text": "沒封住，" + lost_text, "apply": lose},
	] as Array[Dictionary],
		func() -> void: stockpile.take(Stockpile.Kind.MATERIALS, LEAK_SEAL_COST),
		func() -> bool: return stockpile.amount(Stockpile.Kind.MATERIALS) >= LEAK_SEAL_COST)
	event.add_choice("不處理", [{"chance": 100, "text": lost_text, "apply": lose}] as Array[Dictionary])
	return event


## Feature 009, R6: one colonist able to work, picked at random, falls ill.
## Null when nobody can work.
static func sickness(colony: Colony, stockpile: Stockpile, rng: RandomNumberGenerator) -> Event:
	var able := _able(colony)
	if able.is_empty():
		return null
	var sick := able[rng.randi_range(0, able.size() - 1)]
	var event := Event.new(Event.Category.NEGATIVE, "殖民者生病",
			"%s發起高燒，倒在床上。照顧要花食物和水，也不一定好得了。" % sick.name)
	var worsen := func() -> void:
		sick.physiology.stamina = maxf(sick.physiology.stamina - SICK_STAMINA_LOSS, Physiology.EMPTY)
		sick.psychology.mood = maxf(sick.psychology.mood - SICK_MOOD_LOSS, Psychology.MIN)
	var worse_text := "%s的體力和心情都垮了。" % sick.name
	event.add_choice("照顧他（食物 %d、水 %d）" % [SICK_CARE_FOOD, SICK_CARE_WATER], [
		{"chance": SICK_CARE_CHANCE, "text": "%s退燒了，很快就能回去工作。" % sick.name},
		{"chance": 100 - SICK_CARE_CHANCE, "text": "照顧了也沒用，" + worse_text, "apply": worsen},
	] as Array[Dictionary],
		func() -> void:
			stockpile.take(Stockpile.Kind.FOOD, SICK_CARE_FOOD)
			stockpile.take(Stockpile.Kind.WATER, SICK_CARE_WATER),
		func() -> bool:
			return stockpile.amount(Stockpile.Kind.FOOD) >= SICK_CARE_FOOD \
					and stockpile.amount(Stockpile.Kind.WATER) >= SICK_CARE_WATER)
	event.add_choice("不處理", [{"chance": 100, "text": "只能硬撐，" + worse_text, "apply": worsen}] as Array[Dictionary])
	return event


## Those able to work: who can be sent or fall ill (008 R7; 009 R5, R6).
static func _able(colony: Colony) -> Array[Colonist]:
	var result: Array[Colonist] = []
	result.assign(colony.colonists.filter(func(c: Colonist) -> bool: return not c.incapacitated))
	return result


## A sent colonist's Stamina and Stress after paying a trip's cost (008 R12's `after`).
static func _strained(sent: Colonist, stamina_cost: float, stress_cost: float) -> Dictionary:
	return {&"stamina": maxf(sent.physiology.stamina - stamina_cost, Physiology.EMPTY),
			&"stress": minf(sent.psychology.stress + stress_cost, Psychology.MAX)}


static func _strain(sent: Colonist, stamina_cost: float, stress_cost: float) -> void:
	var values := _strained(sent, stamina_cost, stress_cost)
	sent.physiology.stamina = values[&"stamina"]
	sent.psychology.stress = values[&"stress"]


## Feature 009, R3: a built production facility, picked at random, breaks
## down. Unless it is fixed, it is scrapped as if demolished (005 R8): its
## producer lets go and nothing is refunded. Null when none is built.
static func breakdown(colony: Colony, stockpile: Stockpile, construction: Construction, production: Production,
		rng: RandomNumberGenerator) -> Event:
	var built := construction.facilities().filter(
		func(f: Facility) -> bool: return FacilityCatalog.product_of(f.kind) != -1)
	if built.is_empty():
		return null
	var broken: Facility = built[rng.randi_range(0, built.size() - 1)]
	var what := FacilityCatalog.display_name(broken.kind)
	var event := Event.new(Event.Category.NEGATIVE, "設備故障",
			"%s冒出黑煙停了下來。不趕快修的話就得報廢。" % what)
	var scrap := func() -> void: production.demolish(broken.id)
	event.add_choice("花材料搶修（材料 %d）" % BREAKDOWN_FIX_COST, [
		{"chance": BREAKDOWN_FIX_CHANCE, "text": "修好了，%s恢復運轉。" % what},
		{"chance": 100 - BREAKDOWN_FIX_CHANCE, "text": "沒修好，%s報廢了。" % what, "apply": scrap},
	] as Array[Dictionary],
		func() -> void: stockpile.take(Stockpile.Kind.MATERIALS, BREAKDOWN_FIX_COST),
		func() -> bool: return stockpile.amount(Stockpile.Kind.MATERIALS) >= BREAKDOWN_FIX_COST)
	event.add_target_choice("派人搶修（體力 −%d、壓力 +%d）" % [BREAKDOWN_STAMINA_COST, BREAKDOWN_STRESS_COST], [
		{"chance": BREAKDOWN_SEND_CHANCE, "text": "{name}修好了%s。" % what},
		{"chance": 100 - BREAKDOWN_SEND_CHANCE, "text": "{name}修不好，%s報廢了。" % what,
			"apply": func(_sent: Colonist) -> void: scrap.call()},
	] as Array[Dictionary], func() -> Array[Colonist]: return _able(colony),
		func(sent: Colonist) -> void: _strain(sent, BREAKDOWN_STAMINA_COST, BREAKDOWN_STRESS_COST),
		func(sent: Colonist) -> Dictionary: return _strained(sent, BREAKDOWN_STAMINA_COST, BREAKDOWN_STRESS_COST))
	event.add_choice("不處理", [{"chance": 100, "text": "%s報廢了。" % what, "apply": scrap}] as Array[Dictionary])
	return event


## Feature 009, R4: a solar storm. Sheltering raises the Stress of everyone
## able to work; bracing costs materials; either may still let the storm
## through. Damage goes through Station.damage (007 R2); shields do not help.
static func solar_storm(colony: Colony, stockpile: Stockpile, station: Station) -> Event:
	var event := Event.new(Event.Category.NEGATIVE, "太陽風暴",
			"偵測到一波太陽風暴正朝太空站襲來。")
	var hit := func(damage: int) -> Callable: return func() -> void: station.damage(damage)
	var failed_text := "風暴還是打穿了防線，太空站完整度 −%d。" % STORM_FAILED_DAMAGE
	event.add_choice("全員避難（每人壓力 +%d）" % STORM_SHELTER_STRESS, [
		{"chance": STORM_SHELTER_CHANCE, "text": "大家躲進艙內，風暴過去了，站體沒有受損。"},
		{"chance": 100 - STORM_SHELTER_CHANCE, "text": failed_text, "apply": hit.call(STORM_FAILED_DAMAGE)},
	] as Array[Dictionary],
		func() -> void:
			for colonist in _able(colony):
				colonist.psychology.stress = minf(colonist.psychology.stress + STORM_SHELTER_STRESS, Psychology.MAX))
	event.add_choice("加固外殼（材料 %d）" % STORM_BRACE_COST, [
		{"chance": STORM_BRACE_CHANCE, "text": "加固的外殼撐住了，站體沒有受損。"},
		{"chance": 100 - STORM_BRACE_CHANCE, "text": failed_text, "apply": hit.call(STORM_FAILED_DAMAGE)},
	] as Array[Dictionary],
		func() -> void: stockpile.take(Stockpile.Kind.MATERIALS, STORM_BRACE_COST),
		func() -> bool: return stockpile.amount(Stockpile.Kind.MATERIALS) >= STORM_BRACE_COST)
	event.add_choice("不處理", [{"chance": 100, "text": "風暴直接掃過太空站，完整度 −%d。" % STORM_LEFT_DAMAGE,
		"apply": hit.call(STORM_LEFT_DAMAGE)}] as Array[Dictionary])
	return event
