extends Control

## Event screen (feature 008, R3, R4): the situation and its choices, then
## what came of the one picked, with 繼續. A choice made for one colonist
## first lists who can go, with 返回 (R7); resting the mouse on a name shows
## their needs and what the trip would leave them with, and a name the trip
## would break down is marked in red (R12). A full-screen Control that stops
## the mouse, so nothing underneath can be clicked while it is open; main
## keeps the game still while it is visible.

signal choice_picked(index: int, target: Colonist)
signal continue_pressed

const CHOICE_FONT_SIZE := 18
const WARNING := "⚠ 會失能"
const WARNING_COLOR := Palette.WARNING
const WARNING_HOVER_COLOR := Palette.WARNING_HOVER
const BACKDROP_ALPHA := 0.6

var _event: Event


func _ready() -> void:
	theme = UiTheme.build()  # the HUD's style (feature 012, R9)
	$Backdrop.color = Palette.faded(Palette.SCRIM, BACKDROP_ALPHA)
	%ContinueButton.pressed.connect(_on_continue_pressed)
	%BackButton.pressed.connect(_show_choices)


## One button per choice; a choice that cannot be paid now is greyed out.
func show_event(event: Event) -> void:
	_event = event
	%Title.text = event.title
	%Text.text = event.text
	_clear(%Choices)
	for i in event.choices.size():
		var button := _button(event.choices[i].label)
		button.disabled = not event.can_pick(i)
		button.pressed.connect(_on_choice_pressed.bind(i))
		%Choices.add_child(button)
	_show_choices()
	%Result.visible = false
	%ContinueButton.visible = false
	show()


## What came of the choice; the choices give way to it and 繼續.
func show_result(text: String) -> void:
	%Choices.visible = false
	_hide_targets()
	%Result.text = text
	%Result.visible = true
	%ContinueButton.visible = true


## R12: the text shown for `target` while the mouse rests on their name.
func preview_text(index: int, target: Colonist) -> String:
	var preview := _event.preview(index, target)
	var body: Array[String] = []
	var mind: Array[String] = []
	for need in preview.now:
		var part := "%s %d" % [Summary.NEED_NAMES[need], shown_value(need, preview.now[need])]
		(body if need in FailureCondition.BODY_NEEDS else mind).append(part)
	var changes: Array[String] = []
	for need in preview.after:
		changes.append("%s %d→%d" % [Summary.NEED_NAMES[need], shown_value(need, preview.now[need]),
				shown_value(need, preview.after[need])])
	var lines := ["%s　生理 %s　心理 %s" % [target.name, " ".join(body), " ".join(mind)],
			"派出後：" + "、".join(changes)]
	if preview.breaks:
		lines.append(WARNING + "：派出後會失能，不會再恢復")
	return "\n".join(lines)


## A need rounded for the preview, but never onto the line where a colonist
## breaks down unless they really are there: 0.4 Stamina shows as 1 and 99.6
## Stress as 99, so the numbers agree with the red warning (R12).
static func shown_value(need: StringName, value: float) -> int:
	var shown := roundi(value)
	if need == &"stress":
		return mini(shown, roundi(Psychology.MAX) - 1) if value < Psychology.MAX else shown
	var empty := roundi(Physiology.EMPTY if need in FailureCondition.BODY_NEEDS else Psychology.MIN)
	return maxi(shown, empty + 1) if value > empty else shown


func _on_choice_pressed(index: int) -> void:
	if _event.needs_target(index):
		_show_targets(index)
	else:
		choice_picked.emit(index, null)


## R7: who can go, one button each, with 返回.
func _show_targets(index: int) -> void:
	_clear(%Targets)
	for target in _event.targets_of(index):
		var label := target.name
		var button := _button(label)
		if _event.preview(index, target).breaks:
			button.text = "%s　%s" % [label, WARNING]
			for color in [&"font_color", &"font_pressed_color", &"font_focus_color"]:
				button.add_theme_color_override(color, WARNING_COLOR)
			button.add_theme_color_override(&"font_hover_color", WARNING_HOVER_COLOR)
		button.pressed.connect(choice_picked.emit.bind(index, target))
		button.mouse_entered.connect(_on_target_hovered.bind(index, target))
		button.mouse_exited.connect(_on_target_left)
		%Targets.add_child(button)
	%Choices.visible = false
	%Targets.visible = true
	%Preview.text = ""
	%Preview.visible = true
	%BackButton.visible = true


func _show_choices() -> void:
	%Choices.visible = true
	_hide_targets()


func _hide_targets() -> void:
	%Targets.visible = false
	%Preview.visible = false
	%BackButton.visible = false


func _on_target_hovered(index: int, target: Colonist) -> void:
	%Preview.text = preview_text(index, target)


func _on_target_left() -> void:
	%Preview.text = ""


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", CHOICE_FONT_SIZE)
	return button


static func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _on_continue_pressed() -> void:
	hide()
	continue_pressed.emit()
