extends GutTest

# A1 of docs/specs/features/020-backdrop.md: the stars drift, come back on the
# other side, and twinkle once every 2-4 s; the same seed gives the same sky (R1).

const SCREEN := Vector2(1920, 1080)


func _positions(sky: SpaceSky) -> Array:
	return sky.stars().map(func(star: Dictionary) -> Vector2: return star.position)


func test_the_same_seed_gives_the_same_sky():
	assert_eq(_positions(SpaceSky.new(SCREEN, 5)), _positions(SpaceSky.new(SCREEN, 5)))
	assert_ne(_positions(SpaceSky.new(SCREEN, 5)), _positions(SpaceSky.new(SCREEN, 6)))


func test_the_sky_has_stars_bright_and_faint():
	var stars := SpaceSky.new(SCREEN).stars()
	assert_gt(stars.size(), 100)
	assert_true(stars.any(func(star: Dictionary) -> bool: return star.bright), "some bright")
	assert_true(stars.any(func(star: Dictionary) -> bool: return not star.bright), "some faint")


func test_after_600_s_every_star_has_moved_and_is_still_on_screen():
	var sky := SpaceSky.new(SCREEN)
	var before := _positions(sky)
	for i in 600:
		sky.advance(1.0)
	var after := _positions(sky)
	var screen := Rect2(Vector2.ZERO, SCREEN)
	for i in after.size():
		assert_true(screen.has_point(after[i]), "star %d on screen: %s" % [i, after[i]])
		assert_ne(after[i], before[i], "star %d moved" % i)


func test_bright_stars_drift_6_px_a_second_and_faint_ones_3():
	var sky := SpaceSky.new(SCREEN)
	var before := sky.stars()
	sky.advance(1.0)
	var after := sky.stars()
	for i in before.size():
		var moved: float = (before[i].position - after[i].position).length()
		if moved > SCREEN.x / 2.0:
			continue  # came back on the other side this second
		assert_almost_eq(moved, 6.0 if before[i].bright else 3.0, 0.001, "star %d" % i)


func test_each_star_twinkles_with_a_period_of_2_to_4_s():
	var start := SpaceSky.new(SCREEN).stars()
	# Measured, not only reported: over 4 s (the longest period) every star
	# goes from dim to bright, and one period on it is back where it was.
	var sky := SpaceSky.new(SCREEN)
	var lowest := start.map(func(star: Dictionary) -> float: return star.brightness)
	var highest := lowest.duplicate()
	for step in 80:
		sky.advance(SpaceSky.MAX_PERIOD / 80.0)
		var now := sky.stars()
		for i in now.size():
			lowest[i] = minf(lowest[i], now[i].brightness)
			highest[i] = maxf(highest[i], now[i].brightness)
	for i in start.size():
		var period: float = start[i].period
		assert_between(period, 2.0, 4.0, "star %d" % i)
		assert_gt(highest[i] - lowest[i], 0.5, "star %d twinkles" % i)
		var later := SpaceSky.new(SCREEN)
		later.advance(period)
		assert_almost_eq(later.stars()[i].brightness, start[i].brightness, 0.0001, "star %d repeats" % i)


func test_brightness_stays_within_its_range():
	var sky := SpaceSky.new(SCREEN)
	for step in 40:
		for star in sky.stars():
			assert_between(star.brightness, SpaceSky.MIN_BRIGHTNESS - 0.0001, 1.0001)
		sky.advance(0.1)


func test_the_stars_twinkle_out_of_step():
	var stars := SpaceSky.new(SCREEN).stars()
	var periods := {}
	var brightness := {}
	for star in stars:
		periods[star.period] = true
		brightness[snappedf(star.brightness, 0.01)] = true
	assert_gt(periods.size(), stars.size() / 2, "the periods differ")
	assert_gt(brightness.size(), 30, "they start at different points of their twinkle")


func test_negative_time_changes_nothing():
	var sky := SpaceSky.new(SCREEN)
	var before := sky.stars()
	sky.advance(-3.0)
	assert_eq(sky.stars(), before)
