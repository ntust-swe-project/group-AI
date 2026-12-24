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


# A2 of docs/specs/features/020-backdrop.md: a small meteor every 3-6 s, a
# shuttle every 40-70 s taking about 12 s, from the sky's own random numbers (R3, R4, R6).

const STEP := 0.05


## Steps the sky through `seconds` and returns {meteors: born times seen,
## shuttles: {born: [first seen, last seen]}}.
func _watch(sky: SpaceSky, seconds: float) -> Dictionary:
	var meteors := {}
	var shuttles := {}
	var t := 0.0
	while t < seconds:
		sky.advance(STEP)
		t += STEP
		for meteor in sky.meteors():
			meteors[meteor.born] = true
		var shuttle := sky.shuttle()
		if not shuttle.is_empty():
			if not shuttles.has(shuttle.born):
				shuttles[shuttle.born] = [t, t]
			shuttles[shuttle.born][1] = t
	return {"meteors": meteors.keys(), "shuttles": shuttles}


func _gaps(times: Array) -> Array:
	var sorted := times.duplicate()
	sorted.sort()
	var gaps := []
	for i in range(1, sorted.size()):
		gaps.append(sorted[i] - sorted[i - 1])
	return gaps


func test_a_small_meteor_comes_every_3_to_6_s():
	var seen := _watch(SpaceSky.new(SCREEN), 600.0)
	assert_gt(seen.meteors.size(), 600 / 6 - 1, "about one every 3-6 s")
	for gap in _gaps(seen.meteors):
		assert_between(gap, 3.0, 6.0)


func test_a_shuttle_comes_every_40_to_70_s_and_takes_12_s():
	var seen := _watch(SpaceSky.new(SCREEN), 600.0)
	assert_gt(seen.shuttles.size(), 600 / 70 - 1, "about one every 40-70 s")
	for gap in _gaps(seen.shuttles.keys()):
		assert_between(gap, 40.0, 70.0)
	for born in seen.shuttles:
		var span: Array = seen.shuttles[born]
		if span[1] >= 600.0 - STEP:
			continue  # still flying when the watch ended
		assert_almost_eq(span[1] - span[0], SpaceSky.SHUTTLE_SECONDS, 2.0 * STEP, "shuttle at %.1f" % born)


func test_a_shuttle_crosses_from_one_side_to_the_other():
	var sky := SpaceSky.new(SCREEN)
	while sky.shuttle().is_empty():
		sky.advance(STEP)
	var start := sky.shuttle()
	sky.advance(SpaceSky.SHUTTLE_SECONDS - 2.0 * STEP)
	var end := sky.shuttle()
	assert_eq(end.born, start.born, "the same shuttle")
	assert_eq(end.position.y, start.position.y, "level flight")
	var screen := Rect2(Vector2.ZERO, SCREEN)
	assert_false(screen.has_point(start.position), "starts off screen")
	assert_false(screen.has_point(end.position), "ends off screen")
	assert_eq(signf(end.position.x - start.position.x), start.facing, "faces the way it flies")


func test_small_meteors_fall_to_the_left_and_go_only_once_off_screen():
	var sky := SpaceSky.new(SCREEN)
	var visible := Rect2(Vector2.ZERO, SCREEN).grow(SpaceSky.METEOR_LENGTH)
	var last := {}  # born -> the meteor as last seen
	var gone := 0
	for i in int(600.0 / STEP):
		sky.advance(STEP)
		var now := {}
		for meteor in sky.meteors():
			now[meteor.born] = meteor
			assert_lt(meteor.velocity.x, 0.0, "to the left")
			assert_gt(meteor.velocity.y, 0.0, "down")
		for born in last:
			if now.has(born):
				continue
			# Gone this step: one more step would have taken it, trail and all,
			# off screen; it was not cut short somewhere in the middle.
			var meteor: Dictionary = last[born]
			var next: Vector2 = meteor.head + meteor.velocity * STEP
			assert_false(visible.has_point(next), "meteor at %.2f vanished at %s" % [born, meteor.head])
			gone += 1
		last = now
	assert_gt(gone, 90, "watched them leave")


func test_how_time_is_cut_does_not_change_what_comes():
	var probe := SpaceSky.new(SCREEN)
	var t := 0.0
	while probe.shuttle().is_empty():
		probe.advance(STEP)
		t += STEP
	t += 1.0  # well into the first shuttle's flight
	var in_steps := SpaceSky.new(SCREEN)
	for i in int(t / 0.5):
		in_steps.advance(0.5)
	in_steps.advance(t - int(t / 0.5) * 0.5)
	var at_once := SpaceSky.new(SCREEN)
	at_once.advance(t)
	assert_false(at_once.shuttle().is_empty(), "a shuttle is flying")
	assert_almost_eq(in_steps.shuttle().born, at_once.shuttle().born, 0.0001)
	var borns := func(sky: SpaceSky) -> Array:
		return sky.meteors().map(func(m: Dictionary) -> float: return snappedf(m.born, 0.0001))
	assert_false(at_once.meteors().is_empty(), "a meteor is flying")
	assert_eq(borns.call(in_steps), borns.call(at_once))


func test_the_sky_scripts_know_nothing_of_the_waves():
	# R6, SC3: nothing in the backdrop can follow the meteor waves.
	for path in ["res://logic/sky.gd", "res://scenes/backdrop.gd"]:
		var source := FileAccess.get_file_as_string(path).to_lower()
		assert_false(source.contains("crisis"), "%s mentions the crisis" % path)
