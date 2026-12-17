extends GutTest

# A1 and A6 of docs/specs/features/012-basic-art.md. Written by the agent (Q3).

const SCENES_DIR := "res://scenes"
const PALETTE_FILE := "palette.gd"
## A colour written out in a scene file: a constructor, a named colour or a hex code.
const COLOR_LITERAL := "Color8?\\(|Color\\.html\\(|Color\\.[A-Z_]{2,}\\b|#[0-9a-fA-F]{6}\\b"


func test_white_on_black_is_21():
	assert_almost_eq(Palette.contrast(Color.WHITE, Color.BLACK), 21.0, 0.01)


func test_a_colour_with_itself_is_1():
	assert_almost_eq(Palette.contrast(Palette.FLOOR, Palette.FLOOR), 1.0, 0.0001)


func test_contrast_does_not_depend_on_order():
	assert_almost_eq(Palette.contrast(Palette.MARK, Palette.FLOOR),
		Palette.contrast(Palette.FLOOR, Palette.MARK), 0.0001)


func test_every_text_pair_reaches_4_5():
	assert_gt(Palette.TEXT_PAIRS.size(), 0, "there are text pairs to check")
	for i in Palette.TEXT_PAIRS.size():
		var pair: Array = Palette.TEXT_PAIRS[i]
		var ratio := Palette.contrast(pair[0], pair[1])
		assert_true(ratio >= 4.5, "TEXT_PAIRS[%d] has contrast %.2f, below 4.5" % [i, ratio])


func test_every_icon_pair_reaches_3():
	assert_gt(Palette.ICON_PAIRS.size(), 0, "there are icon pairs to check")
	for i in Palette.ICON_PAIRS.size():
		var pair: Array = Palette.ICON_PAIRS[i]
		var ratio := Palette.contrast(pair[0], pair[1])
		assert_true(ratio >= 3.0, "ICON_PAIRS[%d] has contrast %.2f, below 3.0" % [i, ratio])


func test_no_colour_is_written_outside_the_palette():
	var regex := RegEx.create_from_string(COLOR_LITERAL)
	var scanned := []
	for path in _scene_files(SCENES_DIR):
		if path.get_file() == PALETTE_FILE:
			continue
		scanned.append(path.get_file())
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for n in lines.size():
			if regex.search(lines[n]):
				fail_test("%s:%d writes a colour: %s" % [path, n + 1, lines[n].strip_edges()])
	# Guard against a scan that saw nothing.
	for expected in ["station_map.gd", "colonist_view.gd", "hud.tscn"]:
		assert_has(scanned, expected, "the scan read %s" % expected)


func test_the_pattern_finds_the_palette_colours():
	# Positive control: the same pattern does match where colours are allowed.
	var regex := RegEx.create_from_string(COLOR_LITERAL)
	var text := FileAccess.get_file_as_string(SCENES_DIR.path_join(PALETTE_FILE))
	assert_not_null(regex.search(text), "the pattern matches a colour in palette.gd")


## Every .gd and .tscn file under dir, subfolders included.
func _scene_files(dir: String) -> Array:
	var files := []
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() in ["gd", "tscn"]:
			files.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		files.append_array(_scene_files(dir.path_join(sub)))
	return files
