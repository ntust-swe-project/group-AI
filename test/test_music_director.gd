extends GutTest

# A1 of docs/specs/features/017-audio.md: normal music, danger music once a
# wave lands, back to normal DANGER_SECONDS after the last wave (R1, R2).

var director: MusicDirector


func before_each():
	director = MusicDirector.new()


func test_it_starts_with_normal_music():
	assert_eq(director.track(), MusicDirector.Track.NORMAL)
	director.advance(1000.0)
	assert_eq(director.track(), MusicDirector.Track.NORMAL, "time alone changes nothing")


func test_a_wave_brings_danger_music():
	director.on_wave()
	assert_eq(director.track(), MusicDirector.Track.DANGER)


func test_danger_lasts_thirty_seconds_after_the_wave():
	assert_eq(MusicDirector.DANGER_SECONDS, 30.0)
	director.on_wave()
	director.advance(29.9)
	assert_eq(director.track(), MusicDirector.Track.DANGER)
	director.advance(0.1)
	assert_eq(director.track(), MusicDirector.Track.NORMAL)


func test_another_wave_starts_the_count_again():
	director.on_wave()
	director.advance(20.0)
	director.on_wave()
	director.advance(20.0)
	assert_eq(director.track(), MusicDirector.Track.DANGER, "20 s after the second wave")
	director.advance(10.0)
	assert_eq(director.track(), MusicDirector.Track.NORMAL)


func test_calm_ends_danger_music_at_once():
	director.on_wave()
	director.calm()
	assert_eq(director.track(), MusicDirector.Track.NORMAL)
