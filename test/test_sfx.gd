extends GutTest

# A3 of docs/specs/features/017-audio.md: each sound effect plays once on
# what it is for (R4), on the SFX bus; every button clicks.

const MainScene := preload("res://scenes/main.tscn")
const HYDROPONICS := FacilityCatalog.Kind.HYDROPONICS_BAY

var main: Node
var sfx: Sfx


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	sfx = main.sfx


func _wave() -> Array[Dictionary]:
	var cells: Array[Vector2i] = [Vector2i(18, 10)]
	var waves: Array[Dictionary] = [{"day": 3, "at": 0.5, "cells": cells, "blocked": false}]
	return waves


func _count(sound: StringName) -> int:
	return sfx.played.count(sound)


func test_every_sound_is_on_the_sfx_bus():
	assert_ne(AudioServer.get_bus_index(&"SFX"), -1)
	for sound in Sfx.SOUNDS:
		assert_eq(sfx.player_of(sound).bus, &"SFX", String(sound))


func test_buttons_click():
	var buttons: Array[BaseButton] = [
		main.get_node("Overlay/StartPanel/%SettingsButton"),
		main.get_node("Overlay/SettingsPanel/%BackButton"),
		main.get_node("Overlay/StartPanel/%StartButton"),
		main.tool_bar.button_of(FacilityTool.Tool.DEMOLISH),
		main.get_node("Hud/%PauseButton"),
	]
	for button in buttons:
		var before := _count(&"click")
		button.pressed.emit()
		assert_eq(_count(&"click"), before + 1, "%s clicks" % button.name)
	# Pressing these for real would reload the scene or quit the test run.
	for path in ["Overlay/SummaryPanel/%PlayAgainButton", "Overlay/SummaryPanel/%QuitButton", "Overlay/StartPanel/%QuitButton"]:
		assert_true(main.get_node(path).pressed.is_connected(sfx._click), "%s clicks" % path)


func test_a_button_added_later_clicks_too():
	var button := Button.new()
	main.get_node("Hud").add_child(button)
	button.pressed.emit()
	assert_eq(_count(&"click"), 1)


func test_placing_a_blueprint():
	main.start_game()
	main._start_placing(HYDROPONICS)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = main.station_map.to_global(main.station_map.cell_to_pixel(Vector2(20, 12)))
	main._unhandled_input(click)
	assert_eq(_count(&"place"), 1)
	assert_eq(main.construction.blueprints().size(), 1)


func test_a_facility_being_finished():
	main.start_game()
	main.stockpile.add(Stockpile.Kind.MATERIALS, 100)
	main.construction.place(HYDROPONICS, Vector2i(20, 12))
	gut.simulate(main, 400, 1.0)
	assert_eq(main.construction.facilities().size(), 1, "it was built")
	assert_eq(_count(&"built"), 1)


func test_a_meteor_wave():
	main.start_game()
	main._mark_waves(_wave())
	assert_eq(_count(&"impact"), 1)
	main._mark_waves([] as Array[Dictionary])
	assert_eq(_count(&"impact"), 1, "no wave, no sound")


func test_an_event():
	main.start_game()
	main._on_trigger_event_requested()  # the debug button's event
	assert_eq(_count(&"event"), 1)


func test_a_colonist_falling():
	main.start_game()
	var id: int = main.colony.colonists[0].id
	main._forget_colonist(id)
	assert_eq(_count(&"fallen"), 1)


func test_losing():
	main.start_game()
	main.station.damage(1000)
	main._check_ending()
	assert_eq(_count(&"defeat"), 1)
	assert_eq(_count(&"victory"), 0)


func test_winning():
	main.start_game()
	for i in DayClock.FINAL_DAY:
		main.clock.skip_day()  # as test_start_and_summary_panel does
	gut.simulate(main, 1, 0.1)
	assert_true(main.summary.won)
	assert_eq(_count(&"victory"), 1)
	assert_eq(_count(&"defeat"), 0)


func test_a_click_after_the_scene_has_gone_is_silent():
	main.get_parent().remove_child(main)  # as 再玩一次's reload does before the click comes
	sfx._click()
	assert_eq(_count(&"click"), 1, "counted, no engine error")
	add_child(main)
