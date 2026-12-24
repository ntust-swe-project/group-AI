extends GutTest

# A1 of docs/specs/features/016-settings.md: the settings' defaults (R5-R8),
# saving and reading back, broken or missing files and out-of-range values
# (R9).

const PATH := "user://test_016_settings.cfg"


func after_each():
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func test_defaults():
	var settings := GameSettings.new()
	assert_false(settings.fullscreen, "a window")
	assert_eq(settings.window_size(), Vector2i(1920, 1080))
	assert_eq(settings.start_speed, 1.0)
	assert_eq(settings.music_volume, 80)
	assert_eq(settings.sfx_volume, 80)


func test_the_speeds_are_the_time_bars():
	assert_eq(GameSettings.speeds(), [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0] as Array[float])


func test_saved_settings_read_back_the_same():
	var settings := GameSettings.new()
	settings.fullscreen = true
	settings.resolution = 0
	settings.start_speed = 2.5
	settings.music_volume = 35
	settings.sfx_volume = 60
	assert_eq(settings.save_to(PATH), OK)
	var read := GameSettings.load_from(PATH)
	assert_true(read.fullscreen)
	assert_eq(read.window_size(), Vector2i(1280, 720))
	assert_eq(read.start_speed, 2.5)
	assert_eq(read.music_volume, 35)
	assert_eq(read.sfx_volume, 60)


func test_no_file_gives_the_defaults():
	var read := GameSettings.load_from("user://no_such_settings_016.cfg")
	assert_false(read.fullscreen)
	assert_eq(read.resolution, GameSettings.DEFAULT_RESOLUTION)
	assert_eq(read.start_speed, GameSettings.DEFAULT_SPEED)
	assert_eq(read.music_volume, GameSettings.DEFAULT_VOLUME)


func test_a_broken_file_gives_the_defaults():
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("this is [not a config file\n= = =")
	file.close()
	var read := GameSettings.load_from(PATH)
	assert_engine_error("ConfigFile parse error", "the engine reports the broken file")
	assert_eq(read.music_volume, GameSettings.DEFAULT_VOLUME)
	assert_eq(read.start_speed, GameSettings.DEFAULT_SPEED)


func test_wrongly_typed_values_give_the_defaults():
	var file := ConfigFile.new()
	file.set_value(GameSettings.SECTION, "fullscreen", "yes")
	file.set_value(GameSettings.SECTION, "music_volume", "loud")
	file.set_value(GameSettings.SECTION, "start_speed", 3)  # a whole number still counts
	file.save(PATH)
	var read := GameSettings.load_from(PATH)
	assert_false(read.fullscreen)
	assert_eq(read.music_volume, GameSettings.DEFAULT_VOLUME)
	assert_eq(read.start_speed, 3.0)


func test_values_out_of_range_are_pulled_back():
	var file := ConfigFile.new()
	file.set_value(GameSettings.SECTION, "resolution", 9)
	file.set_value(GameSettings.SECTION, "start_speed", 7.0)
	file.set_value(GameSettings.SECTION, "music_volume", -20)
	file.save(PATH)
	var read := GameSettings.load_from(PATH)
	assert_eq(read.window_size(), Vector2i(1920, 1080), "the largest size")
	assert_eq(read.start_speed, 4.0)
	assert_eq(read.music_volume, 0)
	read.start_speed = 1.3
	assert_eq(read.start_speed, 1.5, "on the 0.5 steps")
	read.resolution = -1
	assert_eq(read.resolution, 0)
	read.music_volume = 250
	assert_eq(read.music_volume, 100)


func test_nan_and_infinity_in_the_file_are_held_off():
	var file := ConfigFile.new()
	file.set_value(GameSettings.SECTION, "start_speed", NAN)
	file.set_value(GameSettings.SECTION, "music_volume", INF)
	file.set_value(GameSettings.SECTION, "resolution", -INF)
	file.save(PATH)
	var read := GameSettings.load_from(PATH)
	assert_eq(read.start_speed, GameSettings.DEFAULT_SPEED, "no nearest value to nan")
	assert_eq(read.music_volume, 100, "the nearest value to infinity")
	assert_eq(read.resolution, 0)
	assert_ne(GameSettings.speeds().find(read.start_speed), -1, "the menu can show it")


# I2: only the window sizes that fit the screen, title bar and borders included.
const FRAME := Vector2i(16, 39)  # as measured on Windows


func test_a_1440p_screen_fits_every_size():
	assert_eq(GameSettings.fitting(Vector2i(2560, 1392), FRAME), [0, 1, 2] as Array[int])


func test_a_1080p_screen_with_a_task_bar_has_no_1920_by_1080():
	assert_eq(GameSettings.fitting(Vector2i(1920, 1032), FRAME), [0, 1] as Array[int])


func test_an_upright_screen_fits_only_the_smallest():
	assert_eq(GameSettings.fitting(Vector2i(1440, 2512), FRAME), [0] as Array[int])


func test_a_screen_too_small_for_all_still_offers_the_smallest():
	assert_eq(GameSettings.fitting(Vector2i(1024, 600), FRAME), [0] as Array[int])


func test_a_size_that_does_not_fit_gives_the_largest_that_does():
	var settings := GameSettings.new()  # 1920 x 1080
	assert_eq(settings.resolution_for([0, 1] as Array[int]), 1)
	assert_eq(settings.resolution, 2, "the picked size is kept for a larger screen")
	assert_eq(settings.resolution_for([0, 1, 2] as Array[int]), 2)
	settings.resolution = 0
	assert_eq(settings.resolution_for([0, 1] as Array[int]), 0, "a size that fits is used")


# Feature 017, R6: a file from feature 016 has one volume.
func test_an_old_single_volume_sets_both():
	var file := ConfigFile.new()
	file.set_value(GameSettings.SECTION, "volume", 40)
	file.save(PATH)
	var read := GameSettings.load_from(PATH)
	assert_eq(read.music_volume, 40)
	assert_eq(read.sfx_volume, 40)
	read.save_to(PATH)
	var saved := ConfigFile.new()
	saved.load(PATH)
	assert_false(saved.has_section_key(GameSettings.SECTION, "volume"), "saved as the two volumes")


func test_the_two_volumes_are_kept_apart():
	var settings := GameSettings.new()
	settings.music_volume = 10
	settings.sfx_volume = 90
	settings.save_to(PATH)
	var read := GameSettings.load_from(PATH)
	assert_eq(read.music_volume, 10)
	assert_eq(read.sfx_volume, 90)
