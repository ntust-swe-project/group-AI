extends GutTest

# A1, A2 of docs/specs/features/022-debug-tools.md: release builds hide the
# debug bar unless launched with --debug-tools.

const Hud := preload("res://scenes/hud.gd")
const MainScene := preload("res://scenes/main.tscn")

var main: Node
var hud: Node


func _on(debug_build: bool, args: Array = [], user_args: Array = []) -> bool:
	return Hud.debug_tools_on(debug_build, PackedStringArray(args), PackedStringArray(user_args))


func _buttons() -> Array:
	var buttons := []
	for unique_name in Hud.DEBUG_BUTTONS:
		buttons.append(hud.get_node("%" + unique_name))
	return buttons


func test_a_debug_build_always_shows_the_debug_bar():
	assert_true(_on(true))
	assert_true(_on(true, ["--fullscreen-ish"], ["--level=2"]))


func test_a_release_build_without_the_switch_hides_it():
	assert_false(_on(false))
	assert_false(_on(false, ["--dev"], ["--hardcore"]))


func test_the_switch_works_before_or_after_the_double_dash():
	assert_true(_on(false, ["--debug-tools"]))
	assert_true(_on(false, [], ["--debug-tools"]))


func test_near_misses_do_not_show_it():
	assert_false(_on(false, ["-d"], ["-d"]))
	assert_false(_on(false, ["--debug"], ["--debug"]))
	assert_false(_on(false, ["--debug-tool"], ["--debug-tool"]))
	assert_false(_on(false, ["--debug-tools=1"]))


func test_the_main_scene_shows_the_debug_bar_under_gut():
	main = add_child_autofree(MainScene.instantiate())
	hud = main.get_node("Hud")
	assert_true(hud.get_node("%DebugBarPanel").is_visible_in_tree())
	for button in _buttons():
		assert_true(button.is_visible_in_tree(), button.name)
		assert_false(button.disabled, button.name)


func test_turned_off_the_debug_bar_is_hidden_and_its_buttons_disabled():
	main = add_child_autofree(MainScene.instantiate())
	hud = main.get_node("Hud")
	hud.set_debug_tools(false)
	assert_false(hud.get_node("%DebugBarPanel").is_visible_in_tree())
	for button in _buttons():
		assert_false(button.is_visible_in_tree(), button.name)
		assert_true(button.disabled, button.name)


func test_turned_back_on_the_debug_bar_works_again():
	main = add_child_autofree(MainScene.instantiate())
	main.start_game()
	hud = main.get_node("Hud")
	hud.set_debug_tools(false)
	hud.set_debug_tools(true)
	assert_true(hud.get_node("%DebugBarPanel").is_visible_in_tree())
	for button in _buttons():
		assert_true(button.is_visible_in_tree(), button.name)
		assert_false(button.disabled, button.name)
	hud.get_node("%NextDayButton").pressed.emit()
	assert_eq(main.clock.day, 2)
