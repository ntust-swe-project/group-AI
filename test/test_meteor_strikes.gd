extends GutTest

# A4 of docs/specs/features/020-backdrop.md: no big meteor before the first
# wave lands; when a wave lands, one big meteor per landing square that same
# frame, ending on its landing cell (021 Q11, in place of the square's
# centre), above the colonists; gone after about 0.5 s; also when 下一天
# brings several waves at once (R5, R6).

const MainScene := preload("res://scenes/main.tscn")

var main: Node
var map: Node2D


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	map = main.station_map
	main.start_game()
	main.clock.speed = 1.0


func _strikes() -> Array:
	return map.strikes.strikes()


## The middle of a square's landing cell, its top-left one (021 Q11).
func _landing_of(rect: Rect2i) -> Vector2:
	return (Vector2(rect.position) + Vector2(0.5, 0.5)) * map.CELL_SIZE


func _skip_days_one_and_two() -> void:
	main._on_next_day_requested()
	main._on_next_day_requested()
	assert_eq(main.clock.day, 3)
	assert_eq(map.impacts().size(), 0, "days 1 and 2 have no waves")
	assert_eq(_strikes().size(), 0, "and so no big meteor")


func test_no_big_meteor_until_the_first_wave_lands_then_one_that_same_frame():
	_skip_days_one_and_two()
	main.events.skip(3)  # day 3's event could come first and hold the game still (008 R3)
	var due: float = main.crisis.wave_times(3)[0] * DayClock.SECONDS_PER_DAY
	# Up to a moment before the wave is due: nothing, a frame at a time at the end.
	main.clock.advance(due - 0.5)
	for i in 4:
		gut.simulate(main, 1, 0.1)
		assert_eq(map.impacts().size(), 0, "the wave has not landed")
		assert_eq(_strikes().size(), 0, "no big meteor before it lands")
	# The frame it lands in: its mark and its big meteor together.
	gut.simulate(main, 1, 0.2)
	var marks: Array = map.impacts()
	assert_eq(marks.size(), Crisis.meteors_on(3))
	assert_eq(_strikes().size(), marks.size(), "one big meteor per landing square")


func test_each_big_meteor_flies_from_above_the_screen_onto_its_square():
	_skip_days_one_and_two()
	main._on_next_day_requested()  # day 3's waves, one meteor each
	var marks: Array = map.impacts()
	var strikes := _strikes()
	assert_eq(strikes.size(), marks.size())
	assert_eq(strikes.size(), Crisis.WAVES_PER_DAY)
	for i in strikes.size():
		assert_eq(strikes[i].target, _landing_of(marks[i].rect), "ends on its landing cell")
		var start_on_screen: Vector2 = map.get_global_transform() * strikes[i].start
		assert_lt(start_on_screen.y, 0.0, "starts above the top of the screen")


func test_a_big_meteor_reaches_its_square_in_half_a_second_then_is_gone():
	map.show_impact([Vector2i(10, 10)] as Array[Vector2i], false)
	var target: Vector2 = _strikes()[0].target
	var start: Vector2 = _strikes()[0].start
	gut.simulate(map.strikes, 1, MeteorStrikes.STRIKE_SECONDS / 2.0)
	var halfway: Vector2 = _strikes()[0].position
	assert_almost_eq(halfway, start.lerp(target, 0.5), Vector2.ONE * 0.01, "halfway at a quarter second")
	gut.simulate(map.strikes, 1, MeteorStrikes.STRIKE_SECONDS / 2.0 - 0.01)
	assert_almost_eq(_strikes()[0].position, start.lerp(target, 0.98), Vector2.ONE * 0.01, "almost there")
	gut.simulate(map.strikes, 1, 0.02)
	assert_eq(_strikes().size(), 0, "gone once it has arrived")
	assert_eq(map.impacts().size(), 1, "the 007 mark stays its own 2 s")


func test_big_meteors_are_drawn_above_the_colonists_and_below_the_hud():
	map.show_impact([Vector2i(10, 10)] as Array[Vector2i], false)
	var strikes: MeteorStrikes = map.strikes
	assert_eq(strikes.get_parent(), map)
	var colonists := map.get_children().filter(func(child: Node) -> bool:
		return child.get_script() == preload("res://scenes/colonist_view.gd"))
	assert_gt(colonists.size(), 0, "colonists to compare with")
	for colonist in colonists:
		assert_lt(colonist.z_index, strikes.z_index, "%s under the big meteors" % colonist.name)
	assert_true(main.hud is CanvasLayer, "the HUD is its own layer, above the map")


func test_next_day_with_several_waves_brings_a_big_meteor_onto_every_square():
	_skip_days_one_and_two()
	var meteors := 0
	for day in range(3, 9):  # through day 8: three waves a day, ceil(day / 3) meteors each
		meteors += Crisis.WAVES_PER_DAY * Crisis.meteors_on(day)
		main._on_next_day_requested()
	var marks: Array = map.impacts()  # no time has passed: every mark is still up
	assert_eq(marks.size(), meteors)
	assert_eq(_strikes().size(), meteors, "one big meteor per square")
	var targets := _strikes().map(func(item: Dictionary) -> Vector2: return item.target)
	for mark in marks:
		assert_has(targets, _landing_of(mark.rect))


func test_a_shield_taken_wave_gets_its_big_meteor_too():
	map.show_impact([Vector2i(12, 8)] as Array[Vector2i], true)
	assert_eq(_strikes().size(), 1)
	assert_eq(_strikes()[0].target, _landing_of(map.impacts()[0].rect))
