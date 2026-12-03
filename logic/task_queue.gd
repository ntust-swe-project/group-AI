class_name TaskQueue
extends RefCounted

## One colonist's to-do list (feature 002, R3, R4). The current task is the
## one being done; the rest wait, most urgent first, then oldest first.
## Build jobs (feature 004, R5) never wait here: one that gets pushed aside is
## dropped, and Construction hands the blueprint to someone else.

## The task being done, or null while idling.
var current: Assignment = null

var _waiting: Array[Assignment] = []


func current_priority() -> int:
	return current.priority if current else 0


## Returns true when `current` changed: the new task is more urgent than what
## is being done, so it takes over now and the old one goes back in line (a
## build job is dropped instead). Adding a task already here (same id) does
## nothing, and neither does a build job that is not more urgent.
func add(task: Assignment) -> bool:
	if _has(task.id):
		return false
	if task.priority > current_priority():
		if current and not current.is_build():
			_wait(current)
		current = task
		return true
	if not task.is_build():
		_wait(task)
	return false


## Feature 006, R4: the current task (a colonist waiting for a facility) steps
## aside for the waiting task `next`, and goes back in line behind the other
## tasks of its priority. Returns true when `current` changed; false if `next`
## is not waiting here.
func yield_to(next: Assignment) -> bool:
	if current == null or not _waiting.has(next):
		return false
	var stepped_aside := current
	stepped_aside.yielded = true
	_waiting.erase(next)
	next.yielded = false
	current = next
	_wait(stepped_aside)
	return true


## Priority of the first waiting task, or 0 when nothing waits.
func next_priority() -> int:
	return _waiting[0].priority if not _waiting.is_empty() else 0


## The current task is done; start the next one (or idle).
func complete() -> void:
	current = _next()


## Returns true when `current` changed.
func cancel(task_id: int) -> bool:
	if current and current.id == task_id:
		current = _next()
		return true
	for i in _waiting.size():
		if _waiting[i].id == task_id:
			_waiting.remove_at(i)
			break
	return false


## Waiting tasks in the order they will be done. A copy.
func queued() -> Array[Assignment]:
	return _waiting.duplicate()


func _has(task_id: int) -> bool:
	if current and current.id == task_id:
		return true
	return _waiting.any(func(t): return t.id == task_id)


func _wait(task: Assignment) -> void:
	var i := 0
	while i < _waiting.size() and _comes_before(_waiting[i], task):
		i += 1
	_waiting.insert(i, task)


## Most urgent first; within a priority a task that stepped aside goes last
## (006 R4); then oldest first.
func _comes_before(a: Assignment, b: Assignment) -> bool:
	if a.priority != b.priority:
		return a.priority > b.priority
	if a.yielded != b.yielded:
		return b.yielded
	return a.id < b.id


func _next() -> Assignment:
	if _waiting.is_empty():
		return null
	var task: Assignment = _waiting.pop_front()
	task.yielded = false
	return task
