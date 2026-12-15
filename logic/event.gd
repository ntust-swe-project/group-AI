class_name Event
extends RefCounted

## A point where the player decides (feature 008, R1; SYSTEM.md §2): a
## situation and two or three choices. A choice's cost is paid as soon as it
## is picked, whatever comes of it; then one of its outcomes is rolled by
## chance. Even the right choice may fall through. Pure logic.
##
## Costs and effects are Callables bound to what the event is about (a named
## colonist, the stockpile), so the framework need not know every effect.

enum Category { RESOURCE, NEGATIVE, ENDING }

var category: Category
var title: String
var text: String
## {label, can_pick: Callable, pay: Callable, outcomes: [{chance, apply, text}]}.
## `chance` is a whole percent; a choice's chances add up to 100. `can_pick`
## and `pay` may be empty Callables (always pickable, free). `apply` returns
## anything the caller must act on, such as a new Colonist, or null.
var choices: Array[Dictionary] = []


func _init(event_category: Category, event_title: String, event_text: String) -> void:
	category = event_category
	title = event_title
	text = event_text


## Adds a choice; `outcomes` are {chance, apply, text}.
func add_choice(label: String, outcomes: Array[Dictionary], pay := Callable(), can_pick := Callable()) -> void:
	choices.append({"label": label, "can_pick": can_pick, "pay": pay, "outcomes": outcomes})


## R4: false when its cost cannot be paid now (or there is no such choice).
func can_pick(index: int) -> bool:
	if index < 0 or index >= choices.size():
		return false
	var check: Callable = choices[index].can_pick
	return not check.is_valid() or check.call()


## R4: pays the cost, rolls an outcome and applies it. Returns {ok, outcome,
## text, value}: `outcome` is the index rolled, `value` what its effect
## returned. A choice that cannot be picked changes nothing: ok is false.
func resolve(index: int, rng: RandomNumberGenerator) -> Dictionary:
	if not can_pick(index):
		return {"ok": false, "outcome": -1, "text": "", "value": null}
	var choice := choices[index]
	var pay: Callable = choice.pay
	if pay.is_valid():
		pay.call()
	var outcome := roll(choice.outcomes, rng)
	var picked: Dictionary = choice.outcomes[outcome]
	var apply: Callable = picked.get("apply", Callable())
	var value: Variant = apply.call() if apply.is_valid() else null
	return {"ok": true, "outcome": outcome, "text": picked.text, "value": value}


## The index of the outcome a roll of 1..100 lands in: a 100% outcome always
## comes, a 0% one never.
static func roll(outcomes: Array, rng: RandomNumberGenerator) -> int:
	var dice := rng.randi_range(1, 100)
	var total := 0
	for i in outcomes.size():
		total += outcomes[i].chance
		if dice <= total:
			return i
	return outcomes.size() - 1
