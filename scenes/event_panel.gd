extends Control

## Event screen (feature 008, R3, R4): the situation and its choices, then
## what came of the one picked, with 繼續. A full-screen Control that stops
## the mouse, so nothing underneath can be clicked while it is open; main
## keeps the game still while it is visible.

signal choice_picked(index: int)
signal continue_pressed

const CHOICE_FONT_SIZE := 18


func _ready() -> void:
	%ContinueButton.pressed.connect(_on_continue_pressed)


## One button per choice; a choice that cannot be paid now is greyed out.
func show_event(event: Event) -> void:
	%Title.text = event.title
	%Text.text = event.text
	for button in %Choices.get_children():
		%Choices.remove_child(button)
		button.queue_free()
	for i in event.choices.size():
		var button := Button.new()
		button.text = event.choices[i].label
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", CHOICE_FONT_SIZE)
		button.disabled = not event.can_pick(i)
		button.pressed.connect(choice_picked.emit.bind(i))
		%Choices.add_child(button)
	%Choices.visible = true
	%Result.visible = false
	%ContinueButton.visible = false
	show()


## What came of the choice; the choices give way to it and 繼續.
func show_result(text: String) -> void:
	%Choices.visible = false
	%Result.text = text
	%Result.visible = true
	%ContinueButton.visible = true


func _on_continue_pressed() -> void:
	hide()
	continue_pressed.emit()
