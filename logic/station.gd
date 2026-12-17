class_name Station
extends RefCounted

## The station's integrity (feature 007, R2): full at the start, only goes
## down, and the station is destroyed at zero. Pure logic (SYSTEM.md S1).

const FULL_INTEGRITY := 100

var integrity := FULL_INTEGRITY


## Lowers integrity by `n`, never below zero. A negative `n` is a caller's bug:
## reported, nothing changes (integrity never goes back up).
func damage(n: int) -> void:
	if n < 0:
		push_error("Station.damage: n must not be negative (got %d)" % n)
		return
	integrity = maxi(integrity - n, 0)


func is_destroyed() -> bool:
	return integrity <= 0
