extends PanelContainer

## The toolbar at the bottom centre (feature 013, R1): 拆除, 取消, 修理 and
## 優先度 with its 1-5 picker (019 R7: one 取消 for blueprints and repairs). The HUD puts 建造 in front of
## them (R8). At most one tool is chosen;
## pressing it again lets go of it. What a tool does is FacilityTool's.

## The tool now chosen, or FacilityTool.NONE when none is.
signal tool_changed(tool: int)

const Tool := FacilityTool.Tool
## Button text, left to right.
const LABELS := {
	Tool.DEMOLISH: "拆除",
	Tool.CANCEL: "取消",
	Tool.REPAIR: "修理",
	Tool.PRIORITY: "優先度",
}

var _group := ButtonGroup.new()
var _buttons := {}  # Tool -> Button
var _picker := OptionButton.new()
var _row := HBoxContainer.new()


func _ready() -> void:
	_group.allow_unpress = true
	var row := _row
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for tool in LABELS:
		var button := Button.new()
		button.text = LABELS[tool]
		button.toggle_mode = true
		button.theme_type_variation = UiTheme.TOOL_BUTTON  # 019 R3: the chosen one is lit
		button.button_group = _group
		button.focus_mode = Control.FOCUS_NONE
		button.toggled.connect(func(_on: bool): tool_changed.emit(current()))
		row.add_child(button)
		_buttons[tool] = button
	for level in range(Assignment.MIN_PRIORITY, Assignment.MAX_PRIORITY + 1):
		_picker.add_item(str(level), level)
	_picker.select(_picker.get_item_index(FacilityTool.DEFAULT_PRIORITY))
	_picker.focus_mode = Control.FOCUS_NONE
	row.add_child(_picker)


## The chosen tool, or FacilityTool.NONE.
func current() -> int:
	for tool in _buttons:
		if _buttons[tool].button_pressed:
			return tool
	return FacilityTool.NONE


## What the priority tool sets (R1, Q4: starts at 3).
func priority() -> int:
	return _picker.get_selected_id()


## Chooses a tool as if its button were pressed.
func choose(tool: Tool) -> void:
	_buttons[tool].button_pressed = true


## Lets go of the chosen tool without telling anyone: main already knows.
func clear() -> void:
	for button in _buttons.values():
		button.set_pressed_no_signal(false)


func button_of(tool: Tool) -> Button:
	return _buttons[tool]


func picker() -> OptionButton:
	return _picker


## The row the buttons sit in, left to right.
func row() -> HBoxContainer:
	return _row
