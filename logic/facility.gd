class_name Facility
extends RefCounted

## One blueprint or built facility (feature 004). Pure logic (SYSTEM.md S1).

var id: int
var kind: FacilityCatalog.Kind
var origin: Vector2i  # top-left cell
var built := false
var priority := Construction.DEFAULT_PRIORITY  # of its build job (R4, Q4)
var work_done := 0.0  # game seconds of one-builder work so far; kept when builders leave (I5)
## Feature 005, R5/R6: only meaningful for a built production facility.
var production_priority := Production.DEFAULT_PRIORITY  # of its production job
var paused := false  # no one works it while paused (R6)
var output_done := 0.0  # game seconds worked toward the next unit; kept when the producer leaves
## Feature 009, R8: a broken production facility stays but makes nothing until repaired.
var broken := false
## Feature 011: a repair is paid for and waits for, or is being done by, a
## repairer (R1); the work so far is kept when the repairer leaves (R3).
var repair_ordered := false
var repair_done := 0.0  # game seconds of repair work so far
var repair_priority := Production.REPAIR_PRIORITY


func _init(facility_id: int, facility_kind: FacilityCatalog.Kind, top_left: Vector2i) -> void:
	id = facility_id
	kind = facility_kind
	origin = top_left


## The cells it covers, row by row from the top-left one.
func cells() -> Array[Vector2i]:
	return Construction.cells_for(kind, origin)
