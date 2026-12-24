extends GutTest

# A3 of docs/specs/features/007-crisis-ending.md: station integrity (R2);
# A7 of 021-floor-cracks.md: restore() (R8).

var station: Station


func before_each():
	station = Station.new()


func test_a_new_station_is_whole():
	assert_eq(station.integrity, 100)
	assert_false(station.is_destroyed())


func test_damage_lowers_integrity():
	station.damage(6)
	assert_eq(station.integrity, 94)
	assert_false(station.is_destroyed())


func test_integrity_never_goes_below_zero():
	station.damage(98)
	station.damage(10)
	assert_eq(station.integrity, 0)
	assert_true(station.is_destroyed())


func test_negative_damage_changes_nothing():
	station.damage(-5)
	assert_push_error("must not be negative")
	assert_eq(station.integrity, 100)


# --- feature 021, R8: integrity comes back ---

func test_restore_raises_integrity():
	station.damage(10)
	station.restore(2)
	assert_eq(station.integrity, 92)


func test_restore_never_goes_above_full():
	station.damage(1)
	station.restore(2)
	assert_eq(station.integrity, Station.FULL_INTEGRITY)


func test_a_destroyed_station_is_not_restored():
	station.damage(100)
	station.restore(2)
	assert_eq(station.integrity, 0)
	assert_true(station.is_destroyed())


func test_negative_restore_changes_nothing():
	station.damage(10)
	station.restore(-5)
	assert_push_error("must not be negative")
	assert_eq(station.integrity, 90)
