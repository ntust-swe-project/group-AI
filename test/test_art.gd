extends GutTest

# A2 and R11 of docs/specs/features/012-basic-art.md. Written by the agent (Q3).

const StationMap := preload("res://scenes/station_map.gd")
const ART_DIR := "res://art"
const FACILITY_DIR := "res://art/facilities"
const SUPPLY_DIR := "res://art/supply"
## Six facilities, two supply points, the cover (feature 014), and the start
## screen and three endings (feature 024).
const EXPECTED_SVGS := 13


func test_every_facility_has_an_image_the_size_of_its_footprint():
	for kind in FacilityCatalog.Kind.values():
		var texture := Art.facility(kind)
		assert_not_null(texture, "%s has an image" % FacilityCatalog.display_name(kind))
		if texture:
			assert_eq(texture.get_size(), Vector2(FacilityCatalog.size_of(kind)) * Art.PIXELS_PER_CELL,
				"%s is size_of() cells large" % FacilityCatalog.display_name(kind))


func test_every_supply_point_has_a_one_cell_image():
	for need in SupplyPoints.NEEDS:
		var texture := Art.supply(need)
		assert_not_null(texture, "%s has an image" % need)
		if texture:
			assert_eq(texture.get_size(), Vector2.ONE * Art.PIXELS_PER_CELL, "%s is one cell large" % need)


func test_facility_images_have_the_facility_rim():
	var files := _svgs(FACILITY_DIR)
	assert_eq(files.size(), FacilityCatalog.Kind.size(), "one image per facility kind")
	for path in files:
		assert_string_contains(_text(path), Palette.FACILITY_EDGE.to_html(false).to_lower(), false)


func test_supply_images_have_the_supply_rim():
	var files := _svgs(SUPPLY_DIR)
	assert_eq(files.size(), SupplyPoints.NEEDS.size(), "one image per supply point")
	for path in files:
		assert_string_contains(_text(path), Palette.SUPPLY.to_html(false).to_lower(), false)


func test_a_blueprint_is_see_through_but_visible():
	var blueprint := StationMap.facility_alpha(false)
	var built := StationMap.facility_alpha(true)
	assert_lt(blueprint, built, "a blueprint is fainter than a built facility")
	assert_gt(blueprint, 0.0, "a blueprint can still be seen")
	assert_eq(built, 1.0, "a built facility is solid")


func test_art_is_only_hand_written_svg():
	var files := _files(ART_DIR)
	for path in files:
		assert_true(path.ends_with(".svg") or path.ends_with(".svg.import"), "%s is an SVG or its import file" % path)
	var svgs := files.filter(func(path: String) -> bool: return path.ends_with(".svg"))
	# Guard against a scan that saw nothing.
	assert_eq(svgs.size(), EXPECTED_SVGS, "the scan found every image")
	for path in svgs:
		var text := _text(path)
		for banned in ["<text", "<image", "href"]:
			assert_false(text.contains(banned), "%s has no %s" % [path, banned])


## The SVG files under dir.
func _svgs(dir: String) -> Array:
	return _files(dir).filter(func(path: String) -> bool: return path.ends_with(".svg"))


## Every file under dir, subfolders included.
func _files(dir: String) -> Array:
	var files := []
	for file in DirAccess.get_files_at(dir):
		files.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		files.append_array(_files(dir.path_join(sub)))
	return files


## The file's text in lower case, so colour codes match either way.
func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path).to_lower()
