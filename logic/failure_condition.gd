class_name FailureCondition
extends RefCounted

## The two ways a run is lost (feature 007, R7). Pure logic (SYSTEM.md S1).
## A result says which condition was met and keeps the numbers of that moment,
## so the summary can say why the run was lost (SC5).

enum Reason { NONE, STATION_DESTROYED, COLONISTS_COLLAPSED }

## The needs a snapshot keeps, named as in SYSTEM.md §2; body and mind stay apart (SC2).
const BODY_NEEDS: Array[StringName] = [&"hunger", &"thirst", &"body_temp", &"relief", &"stamina"]
const MIND_NEEDS: Array[StringName] = [&"stress", &"mood"]


## One colonist's numbers now: {id, name, dead, incapacitated, body, mind},
## where body and mind map each need to its value. Take it before a dead
## colonist leaves the colony (feature 003, R9), with `dead` set.
static func snapshot_of(colonist: Colonist, dead := false) -> Dictionary:
	var body := {}
	for need in BODY_NEEDS:
		body[need] = colonist.physiology.get(need)
	var mind := {}
	for need in MIND_NEEDS:
		mind[need] = colonist.psychology.get(need)
	return {"id": colonist.id, "name": colonist.name, "dead": dead,
			"incapacitated": colonist.incapacitated, "body": body, "mind": mind}


## Empty while no failure condition is met. Otherwise {reason, integrity,
## colonists}: F1, the station destroyed, comes before F2, no colonist able to
## work (all dead or incapacitated; Q5). `colonists` holds a snapshot of every
## colonist, the living from `colony` and the dead from `fallen`, by id.
static func check(station: Station, colony: Colony, fallen: Array[Dictionary] = []) -> Dictionary:
	var reason := Reason.NONE
	if station.is_destroyed():
		reason = Reason.STATION_DESTROYED
	elif colony.colonists.all(func(c: Colonist) -> bool: return c.incapacitated):
		reason = Reason.COLONISTS_COLLAPSED
	if reason == Reason.NONE:
		return {}
	var colonists: Array[Dictionary] = fallen.duplicate()
	for colonist in colony.colonists:
		colonists.append(snapshot_of(colonist))
	colonists.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id)
	return {"reason": reason, "integrity": station.integrity, "colonists": colonists}
