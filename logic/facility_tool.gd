class_name FacilityTool
extends RefCounted

## The bottom toolbar's tools applied to every facility a box touches
## (feature 013, R2-R4). Pure logic (SYSTEM.md S1, 013 R7): it only calls
## what Construction and Production already offer. Feature 021, R5: repair,
## cancel and priority also act on the cracked cells in the box, through
## FloorDamage.

## Feature 019, R7: one CANCEL takes back both blueprints and repair orders.
enum Tool { DEMOLISH, CANCEL, REPAIR, PRIORITY }

const NONE := -1  # no tool chosen
## R1, Q4: what the priority tool starts at.
const DEFAULT_PRIORITY := 3

var _construction: Construction
var _production: Production
var _stockpile: Stockpile
var _floor: FloorDamage  # null: no cracks to act on (feature 013's tests)


func _init(construction: Construction, production: Production, stockpile: Stockpile,
		floor_damage: FloorDamage = null) -> void:
	_construction = construction
	_production = production
	_stockpile = stockpile
	_floor = floor_damage


## The cells from one corner to the other, either way round, both included.
static func box(from: Vector2i, to: Vector2i) -> Rect2i:
	return Rect2i(from, Vector2i.ZERO).expand(to).grow_individual(0, 0, 1, 1)


## R2, R3: the facilities `tool` acts on that have at least one cell inside
## `rect` (I1), in placing order. Every other facility is left alone.
func targets(tool: Tool, rect: Rect2i) -> Array[Facility]:
	var found: Array[Facility] = []
	for facility in _all():
		if _touches(facility, rect) and _applies(tool, facility):
			found.append(facility)
	return found


## Feature 021, R5: the cracked cells inside `rect` that `tool` acts on:
## unordered ones for repair, ordered ones for cancel and priority.
func cell_targets(tool: Tool, rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if _floor == null:
		return cells
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	match tool:
		Tool.REPAIR:
			return _floor.orderable(cells)
		Tool.CANCEL, Tool.PRIORITY:
			return _floor.ordered(cells)
	return [] as Array[Vector2i]


## R4: materials the repair tool would take for `rect`, broken facilities and
## (feature 021, R5) cracked cells together.
func repair_cost(rect: Rect2i) -> int:
	var cost := targets(Tool.REPAIR, rect).size() * Production.REPAIR_COST
	return cost + (_floor.order_cost(cell_targets(Tool.REPAIR, rect)) if _floor else 0)


## R4: false only for a repair the stock cannot cover in full; then the box
## is drawn red and nothing is repaired.
func can_apply(tool: Tool, rect: Rect2i) -> bool:
	if tool != Tool.REPAIR:
		return true
	return repair_cost(rect) <= _stockpile.amount(Stockpile.Kind.MATERIALS)


## R3: applies `tool` to every target in `rect`; `priority` is for the
## priority tool. Returns how many facilities and cracked cells changed; 0
## (nothing changed) when `can_apply` is false.
func apply(tool: Tool, rect: Rect2i, priority := DEFAULT_PRIORITY) -> int:
	if not can_apply(tool, rect):
		return 0
	var cells := cell_targets(tool, rect)  # before the facilities change the stock
	var changed := 0
	for facility in targets(tool, rect):
		if _apply_one(tool, facility, priority):
			changed += 1
	if cells.is_empty():
		return changed
	match tool:
		Tool.REPAIR:
			changed += _floor.order(cells)
		Tool.CANCEL:
			changed += _floor.cancel(cells)
		Tool.PRIORITY:
			changed += _floor.set_priority(cells, priority)
	return changed


## The priority tool on one facility (R3): a blueprint's build priority, a
## repair's priority, or a working production facility's production priority.
func set_priority(facility: Facility, priority: int) -> bool:
	if not facility.built:
		return _construction.set_priority(facility.id, priority)
	if facility.broken and facility.repair_ordered:
		return _production.set_repair_priority(facility.id, priority)
	if not facility.broken and _makes_something(facility):
		return _production.set_priority(facility.id, priority)
	return false


func _apply_one(tool: Tool, facility: Facility, priority: int) -> bool:
	match tool:
		Tool.DEMOLISH:
			return _production.demolish(facility.id)  # nothing back (005 R8, 011 R4)
		Tool.CANCEL:
			if not facility.built:
				return _construction.cancel(facility.id)  # all back (004 R7)
			return _production.cancel_repair(facility.id)  # all back (011 R2)
		Tool.REPAIR:
			return _production.repair(facility.id)
		Tool.PRIORITY:
			return set_priority(facility, priority)
	return false


func _applies(tool: Tool, facility: Facility) -> bool:
	match tool:
		Tool.DEMOLISH:
			return facility.built  # broken and under repair too (I3)
		Tool.CANCEL:  # 019 R7: a blueprint, or a repair already ordered
			return not facility.built or (facility.broken and facility.repair_ordered)
		Tool.REPAIR:
			return facility.built and facility.broken and not facility.repair_ordered
		Tool.PRIORITY:
			return not facility.built or (facility.broken and facility.repair_ordered) \
					or (not facility.broken and _makes_something(facility))
	return false


func _makes_something(facility: Facility) -> bool:
	return FacilityCatalog.product_of(facility.kind) != -1


func _touches(facility: Facility, rect: Rect2i) -> bool:
	for cell in facility.cells():
		if rect.has_point(cell):
			return true
	return false


func _all() -> Array[Facility]:
	var all := _construction.blueprints() + _construction.facilities()
	all.sort_custom(func(a: Facility, b: Facility) -> bool: return a.id < b.id)
	return all
