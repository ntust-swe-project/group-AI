class_name Crisis
extends RefCounted

## Meteor waves, the external crisis (feature 007, R3-R6, R12). Pure logic.
##
## From FIRST_DAY on, each day has WAVES_PER_DAY waves, one at a random moment
## in each equal part of the day, never announced (SC3). A wave has
## meteors_on(day) meteors (feature 023 R4). If a shield is built, the one with the smallest id
## takes the whole wave and is gone (R5); otherwise each meteor costs the
## station DAMAGE_PER_METEOR integrity. Where meteors land is only marked on
## the map (R6): nothing there is hit. Once the station is destroyed no more
## waves come: the run is over (R7), and no shield is used up for nothing.
##
## Every day's wave times are drawn once, up front, so looking them up never
## changes anything. The clock ends the run by setting day 30's fraction back
## to 0, so the caller must flush(DayClock.FINAL_DAY) before judging a win,
## or a last wave due very late on day 30 would never come.

const FIRST_DAY := 3  # Q2
const WAVES_PER_DAY := 2  # 023 (was 007 Q1: 3)
const DAMAGE_PER_METEOR := 2  # Q3
## Feature 023 R4 (was 007 R4, ceil(day / 3)): meteors in each wave, one
## step every DAYS_PER_STEP days from FIRST_DAY; the last step holds to day 30.
const METEOR_STEPS: Array[int] = [1, 2, 4, 6, 8, 10]
const DAYS_PER_STEP := 5
const SHIELD := FacilityCatalog.Kind.SHIELD

## Debug (R14): waves still come, are marked and use up shields, but cost no integrity.
var invincible := false

var _station: Station
var _construction: Construction
var _rng: RandomNumberGenerator
var _landing_cells: Array[Vector2i]  # floor inside the station: walkable or under a facility (Q6)
var _times_by_day := {}  # day -> Array[float]: when its waves come, as fractions of the day, in order
var _day := 0  # the day being played; 0 before the first call
var _next := 0  # index in that day's times of the next wave to come


func _init(station: Station, construction: Construction, grid: StationGrid,
		rng: RandomNumberGenerator = RandomNumberGenerator.new()) -> void:
	_station = station
	_construction = construction
	_rng = rng
	_landing_cells = grid.floor_cells()
	for day in range(FIRST_DAY, DayClock.FINAL_DAY + 1):
		var times: Array[float] = []
		for part in WAVES_PER_DAY:
			# randf() may return 1.0; keep the wave inside its own part.
			times.append((part + minf(_rng.randf(), 0.999)) / WAVES_PER_DAY)
		_times_by_day[day] = times


## Meteors in each wave of `day`.
static func meteors_on(day: int) -> int:
	var step := clampi((day - FIRST_DAY) / DAYS_PER_STEP, 0, METEOR_STEPS.size() - 1)
	return METEOR_STEPS[step]


## Brings every wave due by `fraction` (0..1) of `day`. On a new day, the
## waves the earlier day had left come first. Returns the waves that came, in
## order, as {day, at, cells, blocked}: `at` is the fraction of the day it was
## due at, `cells` where its meteors landed, `blocked` whether a shield took it.
## Call every frame with the clock's day and fraction_of_day().
func advance(day: int, fraction: float) -> Array[Dictionary]:
	var came := _move_to(day)
	var times := _today()
	while _next < times.size() and times[_next] <= fraction and not _station.is_destroyed():
		came.append(_bring_next())
	return came


## R12: brings every wave of `day` that has not come yet, now. Call before
## the clock skips that day.
func flush(day: int) -> Array[Dictionary]:
	var came := _move_to(day)
	came.append_array(_bring_rest())
	return came


## When `day`'s waves are due, as fractions of the day; empty before FIRST_DAY
## and after the final day. Only looks: nothing comes.
func wave_times(day: int) -> Array[float]:
	var times: Array[float] = _times_by_day.get(day, [] as Array[float])
	return times.duplicate()


## Makes `day` the day being played if it is not, first bringing the rest of
## the day that was. Returns the waves that brought.
func _move_to(day: int) -> Array[Dictionary]:
	if day == _day:
		return [] as Array[Dictionary]
	var came := _bring_rest()
	_day = day
	_next = 0
	return came


func _today() -> Array[float]:
	return _times_by_day.get(_day, [] as Array[float])


func _bring_rest() -> Array[Dictionary]:
	var came: Array[Dictionary] = []
	while _next < _today().size() and not _station.is_destroyed():
		came.append(_bring_next())
	return came


func _bring_next() -> Dictionary:
	var count := meteors_on(_day)
	var cells: Array[Vector2i] = []
	if not _landing_cells.is_empty():
		for i in count:
			cells.append(_landing_cells[_rng.randi_range(0, _landing_cells.size() - 1)])
	var shield := _oldest_shield()
	if shield:
		_construction.demolish(shield.id)
	elif not invincible:
		_station.damage(DAMAGE_PER_METEOR * count)
	var wave := {"day": _day, "at": _today()[_next], "cells": cells, "blocked": shield != null}
	_next += 1
	return wave


## The built shield with the smallest id, or null (blueprints do not count).
func _oldest_shield() -> Facility:
	var oldest: Facility = null
	for facility in _construction.facilities():
		if facility.kind == SHIELD and (oldest == null or facility.id < oldest.id):
			oldest = facility
	return oldest
