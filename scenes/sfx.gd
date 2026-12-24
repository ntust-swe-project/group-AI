class_name Sfx
extends Node
## The sound effects (feature 017, R4), on the SFX bus. play(name) plays one;
## every button in the tree clicks when pressed, buttons added later too,
## and shows the pointing hand (feature 018, R2).

const BUS := &"SFX"
const SOUNDS := {
	&"click": preload("res://audio/sfx/click.ogg"),
	&"place": preload("res://audio/sfx/place.ogg"),
	&"built": preload("res://audio/sfx/built.ogg"),
	&"impact": preload("res://audio/sfx/impact.ogg"),
	&"event": preload("res://audio/sfx/event.ogg"),
	&"fallen": preload("res://audio/sfx/fallen.ogg"),
	&"victory": preload("res://audio/sfx/victory.mp3"),
	&"defeat": preload("res://audio/sfx/defeat.ogg"),
}
const POLYPHONY := 4  # a few of one sound may overlap, e.g. quick clicks

## Every sound played, in order, for the tests to read.
var played: Array[StringName] = []
var _players := {}  # name -> AudioStreamPlayer


func _ready() -> void:
	SettingsApply.ensure_buses()
	for sound in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.name = String(sound).capitalize()
		player.stream = SOUNDS[sound]
		player.bus = BUS
		player.max_polyphony = POLYPHONY
		add_child(player)
		_players[sound] = player
	get_tree().node_added.connect(_on_node_added)
	_hook_buttons(get_tree().root)


func play(sound: StringName) -> void:
	played.append(sound)
	if is_inside_tree():  # 再玩一次 takes the scene out before its click comes (017 S3)
		_players[sound].play()


func player_of(sound: StringName) -> AudioStreamPlayer:
	return _players[sound]


func _hook_buttons(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_hook_buttons(child)


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button and not button.pressed.is_connected(_click):
		button.pressed.connect(_click)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND  # feature 018, R2


func _click() -> void:
	play(&"click")
