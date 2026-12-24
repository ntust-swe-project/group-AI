class_name FloorDamage
extends RefCounted

## What a meteor does to the station where it lands (feature 021). Pure logic
## (SYSTEM.md S1, R10).
##
## When a big meteor (feature 020) reaches its 4x4 square, strike() cracks the
## floor there and breaks the facilities the square touches. A cracked cell is
## not walkable and takes no blueprint (R3); a blueprint over one is stalled
## (R4). Integrity was already taken when the wave came (007 R4): striking
## takes nothing more.
##
## Each strike is kept as a record of what it damaged, so integrity can come
## back once all of it is mended (R8).

var _grid: StationGrid
var _construction: Construction
var _production: Production
var _station: Station  # for R8, integrity coming back once a strike is mended
## One per strike, in order: {cells: Array[Vector2i] cracked by it (already
## cracked ones too), facility_ids: Array[int] of the facilities it touched}.
var _strikes: Array[Dictionary] = []


func _init(grid: StationGrid, construction: Construction, production: Production, station: Station) -> void:
	_grid = grid
	_construction = construction
	_production = production
	_station = station


## R1: whether a wave's meteors strike the floor at all: not when a shield took
## the wave (007 R5), nor with the debug "invincible" switch on (I2).
static func strikes_on(wave_blocked: bool, invincible: bool) -> bool:
	return not wave_blocked and not invincible


## R1, R2: a meteor reaches `square` (cells; the part off the grid is
## ignored). Every floor cell in it that no built facility covers and that is
## not kept for a supply point (I4) cracks; blueprints do not protect their
## cells. Every built facility with a cell in it breaks (shields excepted;
## already broken ones are left as they are). Then the builders of stalled
## blueprints put them down and everyone re-plans their route.
## Returns the record of this strike: {cells, facility_ids}.
func strike(square: Rect2i) -> Dictionary:
	var cells: Array[Vector2i] = []
	var facility_ids: Array[int] = []
	var area := square.intersection(Rect2i(Vector2i.ZERO, _grid.size))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var cell := Vector2i(x, y)
			var facility := _construction.at(cell)
			if facility and facility.built:
				if facility.kind != FacilityCatalog.Kind.SHIELD and not facility_ids.has(facility.id):
					facility_ids.append(facility.id)
				continue
			if not _grid.is_floor(cell) or _construction.is_reserved(cell):
				continue
			_grid.set_cracked(cell, true)
			cells.append(cell)
	for facility_id in facility_ids:
		_production.break_by_meteor(facility_id)
	var record := {"cells": cells, "facility_ids": facility_ids}
	_strikes.append(record)
	_construction.release_stalled_builders()
	_construction.refresh_routes()
	return record


## Every cracked cell now.
func cracked_cells() -> Array[Vector2i]:
	return _grid.floor_cells().filter(_grid.is_cracked)
