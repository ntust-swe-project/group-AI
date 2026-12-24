class_name Station
extends RefCounted

## The station's integrity (feature 007, R2): full at the start, and the
## station is destroyed at zero. Feature 021, R8 (in place of 007's "only goes
## down"): mending what a meteor broke brings some back, never above full.
## Pure logic (SYSTEM.md S1).

const FULL_INTEGRITY := 100

var integrity := FULL_INTEGRITY


## Lowers integrity by `n`, never below zero. A negative `n` is a caller's bug:
## reported, nothing changes (integrity goes back up only through restore()).
func damage(n: int) -> void:
	if n < 0:
		push_error("Station.damage: n must not be negative (got %d)" % n)
		return
	integrity = maxi(integrity - n, 0)


func is_destroyed() -> bool:
	return integrity <= 0


## Feature 021, R8: raises integrity by `n`, never above FULL_INTEGRITY. A
## destroyed station stays destroyed: the run is already over (007 R7). A
## negative `n` is a caller's bug: reported, nothing changes.
func restore(n: int) -> void:
	if n < 0:
		push_error("Station.restore: n must not be negative (got %d)" % n)
		return
	if is_destroyed():
		return
	integrity = mini(integrity + n, FULL_INTEGRITY)
