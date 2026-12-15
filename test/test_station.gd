extends GutTest

# A3 of docs/specs/features/007-crisis-ending.md: station integrity (R2).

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
