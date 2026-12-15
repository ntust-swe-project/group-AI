class_name EventCatalog
extends RefCounted

## The events that can happen (feature 008): for now the two resource events,
## taking in a newcomer (R6) and a drifting supply pod (R7). Each call makes a
## fresh Event bound to the colony and stock as they are now. Pure logic.

const RECRUIT_HEALTHY_CHANCE := 80  # Q4
const WEAK_NEED := 40.0  # a weak newcomer's Hunger and Thirst (Q4)
const POD_SEND_CHANCE := 70  # Q6
const POD_REMOTE_CHANCE := 50  # Q6
const POD_REMOTE_COST := 5  # materials (Q6)
const POD_STAMINA_COST := 30.0  # Q6
const POD_STRESS_COST := 20.0  # Q6
const POD_LOOT := {Stockpile.Kind.MATERIALS: 10, Stockpile.Kind.FOOD: 3, Stockpile.Kind.WATER: 3}  # Q6


## R2: every event that can happen now, one of each kind.
static func all(colony: Colony, stockpile: Stockpile, rng: RandomNumberGenerator) -> Array[Event]:
	return [recruit(colony), supply_pod(colony, stockpile, rng)] as Array[Event]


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


## R7: a supply pod drifts by. One colonist able to work, picked at random, is
## named; sending them costs their Stamina and Stress whether or not they come
## back with anything.
static func supply_pod(colony: Colony, stockpile: Stockpile, rng: RandomNumberGenerator) -> Event:
	var able: Array[Colonist] = colony.colonists.filter(func(c: Colonist) -> bool: return not c.incapacitated)
	var sent: Colonist = able[rng.randi_range(0, able.size() - 1)] if not able.is_empty() else null
	var who := sent.name if sent else ""
	var text := "一個補給艙從站外漂過。%s可以出艙去撈，也可以試著用機械臂遙控回收。" % who if sent \
			else "一個補給艙從站外漂過。沒有人能出艙，只能試著用機械臂遙控回收。"
	var event := Event.new(Event.Category.RESOURCE, "漂流補給艙", text)
	var loot := func() -> void:
		for kind in POD_LOOT:
			stockpile.add(kind, POD_LOOT[kind])
	var loot_text := "撈回來了：材料 %d、食物 %d、水 %d。" % [
			POD_LOOT[Stockpile.Kind.MATERIALS], POD_LOOT[Stockpile.Kind.FOOD], POD_LOOT[Stockpile.Kind.WATER]]
	event.add_choice("派%s去回收" % (who if sent else "人"), [
		{"chance": POD_SEND_CHANCE, "text": loot_text, "apply": loot},
		{"chance": 100 - POD_SEND_CHANCE, "text": "%s空手而回，白白累了一趟。" % who},
	] as Array[Dictionary],
		func() -> void:
			sent.physiology.stamina = maxf(sent.physiology.stamina - POD_STAMINA_COST, Physiology.EMPTY)
			sent.psychology.stress = minf(sent.psychology.stress + POD_STRESS_COST, Psychology.MAX),
		func() -> bool: return sent != null and not sent.incapacitated and colony.colonists.has(sent))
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
