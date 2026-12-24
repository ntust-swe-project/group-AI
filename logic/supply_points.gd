class_name SupplyPoints
extends RefCounted

## The placeholder supply points of feature 003 (R7, I1). Feature 006 replaced
## the toilet and the rest area with the hygiene stall and the sleep pod (006
## R1); food and water are left, and draw on the stockpile (005 R3).
## Construction may not cover them (003 R12). Pure logic.

## The needs a supply point refills, named as Physiology's properties (R6).
const NEEDS: Array[StringName] = [&"hunger", &"thirst"]

## Where they stand in the default hall: left and middle of its centre row (Q5).
## The tests check they are floor.
const HALL_CELLS := {
	&"hunger": Vector2i(9, 10),  # feature 015, R4: the 36 x 20 hall
	&"thirst": Vector2i(18, 10),
}

var _cells: Dictionary


## `cells` maps each of NEEDS to a cell; tests pass a smaller map of their own.
func _init(cells: Dictionary = HALL_CELLS) -> void:
	_cells = cells


func cell_for(need: StringName) -> Vector2i:
	return _cells[need]


## As long as a player's assignment (Q6).
func work_seconds(_need: StringName) -> float:
	return Assignment.DEFAULT_WORK_SECONDS


## Every supply point's cell, for construction to keep clear (R12).
func cells() -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for need in NEEDS:
		all.append(cell_for(need))
	return all
