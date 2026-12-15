class_name EventDirector
extends RefCounted

## When events come and how they are settled (feature 008, R2, R4, R9). Pure
## logic. From FIRST_DAY on, each day has one event at a random moment, never
## announced; which one is picked at random, with equal odds, from what can
## happen then. The moments are drawn once, up front, as in Crisis (007).

const FIRST_DAY := 2  # Q2

var _rng: RandomNumberGenerator
var _make: Callable  # (rng) -> Array[Event]: what can happen now
var _times_by_day := {}  # day -> when its event comes, as a fraction of the day
var _day := 0  # the day being played; 0 before the first call
var _done := false  # that day's event has come, or was skipped


func _init(make_events: Callable, rng: RandomNumberGenerator = RandomNumberGenerator.new()) -> void:
	_make = make_events
	_rng = rng
	for day in range(FIRST_DAY, DayClock.FINAL_DAY + 1):
		_times_by_day[day] = minf(_rng.randf(), 0.999)  # randf() may return 1.0


## When `day`'s event is due, as a fraction of the day, or -1.0 if it has
## none. Only looks.
func event_time(day: int) -> float:
	return _times_by_day.get(day, -1.0)


## The event due by `fraction` of `day`, or null. On a new day, an event the
## earlier day had left (due too late for a frame to reach it) comes first.
## Call every frame with the clock's day and fraction_of_day().
func advance(day: int, fraction: float) -> Event:
	if day != _day:
		var left_over := not _done and _times_by_day.has(_day)
		_day = day
		_done = false
		if left_over:
			return pick()
	if _done or not _times_by_day.has(day) or _times_by_day[day] > fraction:
		return null
	_done = true
	return pick()


## R9: `day` is being skipped; its event, if it has not come, never comes.
func skip(day: int) -> void:
	_day = day
	_done = true


## One event, picked with equal odds from what can happen now, or null.
## Also what the debug 觸發事件 button shows (R9).
func pick() -> Event:
	var events: Array[Event] = _make.call(_rng)
	if events.is_empty():
		return null
	return events[_rng.randi_range(0, events.size() - 1)]


## R4: settles the player's choice with this director's dice.
func resolve(event: Event, index: int, target: Colonist = null) -> Dictionary:
	return event.resolve(index, _rng, target)
