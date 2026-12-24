extends GutTest

# A2 of docs/specs/features/017-audio.md: normal music from the start, looping;
# danger music once a wave has landed; each on the Music bus; a fade between
# them (R1-R3, R8).

const MainScene := preload("res://scenes/main.tscn")

var main: Node
var music: MusicPlayer


func before_each():
	main = add_child_autofree(MainScene.instantiate())
	music = main.music


func _wave() -> Array[Dictionary]:
	var cells: Array[Vector2i] = [Vector2i(18, 10)]
	var waves: Array[Dictionary] = [{"day": 3, "at": 0.5, "cells": cells, "blocked": false}]
	return waves


func test_normal_music_plays_from_the_start_screen():
	assert_true(main.get_node("Overlay/StartPanel").visible)
	assert_eq(music.current(), MusicDirector.Track.NORMAL)
	var normal := music.player_of(MusicDirector.Track.NORMAL)
	assert_true(normal.playing)
	assert_false(music.player_of(MusicDirector.Track.DANGER).playing)


func test_both_tracks_loop_on_the_music_bus():
	assert_ne(AudioServer.get_bus_index(&"Music"), -1, "the bus exists")
	for track in [MusicDirector.Track.NORMAL, MusicDirector.Track.DANGER]:
		var player := music.player_of(track)
		assert_eq(player.bus, &"Music")
		assert_true((player.stream as AudioStreamMP3).loop)


func test_the_music_bus_sends_to_master():
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(&"Music")), &"Master")


func test_a_landed_wave_brings_danger_music():
	main.start_game()
	main._mark_waves(_wave())
	assert_eq(music.current(), MusicDirector.Track.DANGER)
	assert_true(music.player_of(MusicDirector.Track.DANGER).playing)


func test_no_wave_no_danger():
	main.start_game()
	main._mark_waves([] as Array[Dictionary])
	assert_eq(music.current(), MusicDirector.Track.NORMAL)


func test_the_change_fades():
	main.start_game()
	await wait_seconds(MusicPlayer.FADE_SECONDS + 0.3)
	assert_almost_eq(music.player_of(MusicDirector.Track.NORMAL).volume_linear, 1.0, 0.01, "faded in")
	main._mark_waves(_wave())
	await wait_seconds(MusicPlayer.FADE_SECONDS * 0.5)
	var normal := music.player_of(MusicDirector.Track.NORMAL).volume_linear
	var danger := music.player_of(MusicDirector.Track.DANGER).volume_linear
	assert_between(normal, 0.05, 0.95, "normal music half way out")
	assert_between(danger, 0.05, 0.95, "danger music half way in")
	await wait_seconds(MusicPlayer.FADE_SECONDS)
	assert_almost_eq(music.player_of(MusicDirector.Track.DANGER).volume_linear, 1.0, 0.01)
	assert_true(music.player_of(MusicDirector.Track.NORMAL).stream_paused, "normal music waits where it was")


func test_danger_music_ends_thirty_seconds_after_the_wave():
	main._mark_waves(_wave())
	music.director.advance(MusicDirector.DANGER_SECONDS)
	music._process(0.0)
	assert_eq(music.current(), MusicDirector.Track.NORMAL)


func test_normal_music_goes_on_where_it_was():
	main.start_game()
	await wait_seconds(0.5)
	var normal := music.player_of(MusicDirector.Track.NORMAL)
	var before := normal.get_playback_position()
	assert_gt(before, 0.0, "it has been playing")
	main._mark_waves(_wave())
	await wait_seconds(MusicPlayer.FADE_SECONDS + 0.3)
	music.director.advance(MusicDirector.DANGER_SECONDS)
	music._process(0.0)
	await wait_seconds(0.2)
	assert_true(normal.playing)
	assert_gt(normal.get_playback_position(), before, "not from the top")


func test_the_summary_screen_has_normal_music():
	main.start_game()
	main.station.damage(1000)
	main._mark_waves(_wave())  # the wave that broke the station
	main._check_ending()
	assert_true(main.get_node("Overlay/SummaryPanel").visible, "the run is over")
	assert_eq(music.current(), MusicDirector.Track.NORMAL)
