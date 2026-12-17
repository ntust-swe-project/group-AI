class_name Event
extends RefCounted

## A point where the player decides (feature 008, R1; SYSTEM.md §2): a
## situation and two or three choices. A choice's cost is paid as soon as it
## is picked, whatever comes of it; then one of its outcomes is rolled by
## chance. Even the right choice may fall through. Pure logic.
##
## Costs and effects are Callables bound to what the event is about (the
## colony, the stockpile), so the framework need not know every effect. A
## choice may be made for one colonist the player picks (R7, R12): its cost,
## effects and texts then apply to that colonist.

enum Category { RESOURCE, NEGATIVE, ENDING }

var category: Category
var title: String
var text: String
## {label, can_pick: Callable, pay: Callable, outcomes: [{chance, apply, text}],
## targets: Callable, after: Callable}. `chance` is a whole percent; a
## choice's chances add up to 100. `can_pick` and `pay` may be empty Callables
## (always pickable, free). `apply` returns anything the caller must act on,
## such as a new Colonist, or null. `targets` is empty unless the choice is
## made for a colonist; then it lists who can be picked, `pay` and `apply`
## take the one picked, `{name}` in an outcome's text is their name, and
## `after(colonist)` gives {need: value} for the needs the cost will change.
var choices: Array[Dictionary] = []


func _init(event_category: Category, event_title: String, event_text: String) -> void:
	category = event_category
	title = event_title
	text = event_text


## Adds a choice; `outcomes` are {chance, apply, text}.
func add_choice(label: String, outcomes: Array[Dictionary], pay := Callable(), can_pick := Callable()) -> void:
	choices.append({"label": label, "can_pick": can_pick, "pay": pay, "outcomes": outcomes,
			"targets": Callable(), "after": Callable()})


## Adds a choice made for one colonist the player picks from `targets` (R7).
func add_target_choice(label: String, outcomes: Array[Dictionary], targets: Callable, pay: Callable,
		after: Callable) -> void:
	choices.append({"label": label, "can_pick": Callable(), "pay": pay, "outcomes": outcomes,
			"targets": targets, "after": after})


## True when the player must pick a colonist before this choice is made.
func needs_target(index: int) -> bool:
	return index >= 0 and index < choices.size() and (choices[index].targets as Callable).is_valid()


## Who this choice can be made for now; empty for a choice without targets.
func targets_of(index: int) -> Array[Colonist]:
	var result: Array[Colonist] = []
	if needs_target(index):
		result.assign((choices[index].targets as Callable).call())
	return result


## R12: what picking `target` would do to them. {now, after, breaks}: `now`
## maps all seven needs to their values now, `after` the needs the cost
## changes to their values after it, and `breaks` is true when the needs after
## would break the colonist down (any body need empty, Stress full or Mood
## empty; feature 003, R8).
func preview(index: int, target: Colonist) -> Dictionary:
	var now := {}
	for need in FailureCondition.BODY_NEEDS:
		now[need] = target.physiology.get(need)
	for need in FailureCondition.MIND_NEEDS:
		now[need] = target.psychology.get(need)
	var after: Dictionary = {}
	var after_of: Callable = choices[index].after if needs_target(index) else Callable()
	if after_of.is_valid():
		after = after_of.call(target)
	var then := now.duplicate()
	then.merge(after, true)
	var breaks: bool = then[&"stress"] >= Psychology.MAX or then[&"mood"] <= Psychology.MIN
	for need in FailureCondition.BODY_NEEDS:
		breaks = breaks or then[need] <= Physiology.EMPTY
	return {"now": now, "after": after, "breaks": breaks}


## R4: false when its cost cannot be paid now (or there is no such choice).
func can_pick(index: int) -> bool:
	if index < 0 or index >= choices.size():
		return false
	if needs_target(index) and targets_of(index).is_empty():
		return false
	var check: Callable = choices[index].can_pick
	return not check.is_valid() or check.call()


## R4: pays the cost, rolls an outcome and applies it. Returns {ok, outcome,
## text, value}: `outcome` is the index rolled, `value` what its effect
## returned. A choice that cannot be picked, or made for someone who cannot
## be picked for it, changes nothing: ok is false.
func resolve(index: int, rng: RandomNumberGenerator, target: Colonist = null) -> Dictionary:
	if not can_pick(index) or (needs_target(index) and not targets_of(index).has(target)):
		return {"ok": false, "outcome": -1, "text": "", "value": null}
	var choice := choices[index]
	var args := [target] if needs_target(index) else []
	var pay: Callable = choice.pay
	if pay.is_valid():
		pay.callv(args)
	var outcome := roll(choice.outcomes, rng)
	var picked: Dictionary = choice.outcomes[outcome]
	var apply: Callable = picked.get("apply", Callable())
	var value: Variant = apply.callv(args) if apply.is_valid() else null
	var text: String = picked.text
	if target and needs_target(index):
		text = text.format({"name": target.name})
	return {"ok": true, "outcome": outcome, "text": text, "value": value}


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
