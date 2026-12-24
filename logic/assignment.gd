class_name Assignment
extends RefCounted

## One order from the player: go to a cell and work there (feature 002).
## For now the work is a placeholder: arrive, then wait (I1). Feature 003 also
## uses it for supply work a colonist gives itself: `need` names the need it
## refills, and the rest area takes longer than the others (R7).
## A build job (feature 004) is an assignment with a facility id: the cell is
## where the builder stands, next to the blueprint.

const MIN_PRIORITY := 1
const MAX_PRIORITY := 5  # bigger is more urgent; idling counts as 0 (Q2)
## Game seconds of work at the cell before it is done (002 Q5, I6).
const DEFAULT_WORK_SECONDS := 2.0
const NO_FACILITY := -1

var id: int  # grows in creation order; ties in priority go to the smaller id
var cell: Vector2i
var priority: int
## Empty for a player's order; otherwise the Physiology need this refills.
var need: StringName
var work_seconds: float
var facility_id := NO_FACILITY  # the blueprint being built, for build jobs
## Feature 005, R3: a supply task waiting for its portion from the stockpile.
## Not timed even when the colonist stands at its cell.
var on_hold := false
## Feature 005, R5: a production job; `facility_id` holds the built facility.
var producing := false
## Feature 011: a repair job; `facility_id` holds the broken facility.
var repairing := false
## Feature 021, R6: mending a cracked floor cell, `mend_cell`. Not tied to a
## facility, but timed by FloorDamage like a facility job (is_build()).
var mending := false
var mend_cell := Vector2i.ZERO
## Feature 006: the hygiene stall or sleep pod this supply work uses. Not
## `facility_id`, which would make it a build or production job. Starts on
## hold and waits its turn at the facility (R4).
var use_facility_id := NO_FACILITY
## Feature 006, R4: stepped out of line to do something else first. In the
## queue it goes after other work of the same priority (TaskQueue).
var yielded := false


func _init(assignment_id: int, target_cell: Vector2i, assignment_priority: int,
		refills: StringName = &"", seconds_of_work: float = DEFAULT_WORK_SECONDS) -> void:
	id = assignment_id
	cell = target_cell
	priority = assignment_priority
	need = refills
	work_seconds = seconds_of_work


## True for any facility job (feature 004 build, 005 production, 011 repair)
## and for mending a crack (feature 021): timed by Construction, Production or
## FloorDamage, not by the Wanderer, and never queued.
func is_build() -> bool:
	return facility_id != NO_FACILITY or mending


## Feature 006, R6: sleeping in a pod. Not timed by the Wanderer: ColonistCare
## ends it once Stamina is full.
func is_sleep() -> bool:
	return use_facility_id != NO_FACILITY and need == &"stamina"
