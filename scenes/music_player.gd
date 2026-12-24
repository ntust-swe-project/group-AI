class_name MusicPlayer
extends Node
## Plays the music MusicDirector picks (feature 017, R1-R3, R8): normal music
## from the start screen on, danger music once a wave has landed. A change of
## track fades one out and the other in. Both play on the Music bus.

const FADE_SECONDS := 1.0  # I1
const BUS := &"Music"
const STREAMS := {
	MusicDirector.Track.NORMAL: preload("res://audio/music/normal.mp3"),
	MusicDirector.Track.DANGER: preload("res://audio/music/danger.mp3"),
}

var director := MusicDirector.new()
var _players := {}  # Track -> AudioStreamPlayer
var _current := -1  # the track faded in, -1 before the first
var _tweens := {}  # AudioStreamPlayer -> its fade, so a new fade stops the old


func _ready() -> void:
	SettingsApply.ensure_buses()
	for track in STREAMS:
		var stream: AudioStreamMP3 = STREAMS[track]
		stream.loop = true
		var player := AudioStreamPlayer.new()
		player.name = MusicDirector.Track.keys()[track].capitalize()
		player.stream = stream
		player.bus = BUS
		player.volume_linear = 0.0
		add_child(player)
		_players[track] = player
	_follow_director()


## A meteor wave has landed (R2).
func on_wave() -> void:
	director.on_wave()
	_follow_director()


## The run is over: normal music on the summary screen (R1), even if a wave
## has just landed.
func calm() -> void:
	director.calm()
	_follow_director()


## Real time, so a paused game still counts down (R8).
func _process(delta: float) -> void:
	director.advance(delta)
	_follow_director()


func player_of(track: MusicDirector.Track) -> AudioStreamPlayer:
	return _players[track]


## The track playing, or fading in.
func current() -> int:
	return _current


func _follow_director() -> void:
	var track := director.track()
	if track == _current:
		return
	if _current != -1:
		_fade(_players[_current], 0.0, true)
	_current = track
	var player: AudioStreamPlayer = _players[track]
	if player.stream_paused:
		player.stream_paused = false  # normal music goes on where it was
	elif not player.playing:
		player.play()  # danger music, and normal music at first, start from the top
	_fade(player, 1.0, false)


func _fade(player: AudioStreamPlayer, to: float, then_pause: bool) -> void:
	if _tweens.has(player):
		_tweens[player].kill()
	var tween := player.create_tween()
	_tweens[player] = tween
	tween.tween_property(player, "volume_linear", to, FADE_SECONDS)
	if then_pause:
		tween.tween_callback(func():
			if player != _players[_current]:
				if player == _players[MusicDirector.Track.DANGER]:
					player.stop()
				else:
					player.stream_paused = true)
