extends Control

## Build menu, the first slot of the bottom toolbar (feature 004, R1; 013
## R8): 建造 opens the categories above it; a category lists its facilities
## to the right. Choosing
## one folds the menu and asks main to start placing it. Feature 012, R3: each
## facility button shows the facility's image beside its name.

signal kind_chosen(kind: FacilityCatalog.Kind)
signal opened  # 建造 was pressed and the categories are now showing

const BUTTON_SIZE := Vector2(120, 36)
## A facility image fits in an ICON_SIZE square beside the name.
const ICON_SIZE := 28
## Space between the image's square and the name.
const ICON_GAP := 8

## Set by main: costs are charged and unaffordable facilities greyed out
## (feature 005, R8). Without it every button stays enabled.
var construction: Construction

var _kind_buttons := {}  # FacilityCatalog.Kind -> Button, for the list now showing


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # the 64 px-per-cell images are shown much smaller
	# Feature 019, R3: 建造 stays held down while the menu is open, in the
	# chosen-tool look. Pressing it still just calls toggle().
	%BuildButton.toggle_mode = true
	%BuildButton.theme_type_variation = UiTheme.TOOL_BUTTON
	%BuildButton.pressed.connect(toggle)
	for category in FacilityCatalog.CATEGORIES:
		var button := _make_button(category)
		button.pressed.connect(open_category.bind(category))
		%CategoryList.add_child(button)


## 建造: open the categories, or fold everything if they are open.
func toggle() -> void:
	if %CategoryList.visible:
		close()
	else:
		%CategoryList.visible = true
		_show_open()
		opened.emit()


func _process(_delta: float) -> void:
	if %KindList.visible:
		_update_affordable()


func close() -> void:
	%CategoryList.visible = false
	%KindList.visible = false
	_show_open()


func open_category(category: String) -> void:
	for child in %KindList.get_children():
		%KindList.remove_child(child)
		child.queue_free()
	_kind_buttons.clear()
	for kind in FacilityCatalog.kinds_in(category):
		var button := _make_button("%s（%d）" % [FacilityCatalog.display_name(kind), FacilityCatalog.cost_of(kind)])
		_add_icon(button, kind)
		button.pressed.connect(_on_kind_pressed.bind(kind))
		%KindList.add_child(button)
		_kind_buttons[kind] = button
	%KindList.visible = true
	_update_affordable()


## R8: a facility the materials do not cover cannot be chosen. Every frame,
## because materials change while the list is open.
func _update_affordable() -> void:
	for kind in _kind_buttons:
		_kind_buttons[kind].disabled = construction != null and not construction.can_afford(kind)


func _on_kind_pressed(kind: FacilityCatalog.Kind) -> void:
	close()
	kind_chosen.emit(kind)


## R3: the facility's image, ICON_SIZE tall; a narrow one (the 1x2 sleep pod)
## gets a wider gap, so every name starts at the same place.
func _add_icon(button: Button, kind: FacilityCatalog.Kind) -> void:
	var cells := FacilityCatalog.size_of(kind)
	var width := floori(ICON_SIZE * float(cells.x) / maxi(cells.x, cells.y))
	button.icon = Art.facility(kind)
	button.add_theme_constant_override("icon_max_width", width)
	button.add_theme_constant_override("h_separation", ICON_GAP + ICON_SIZE - width)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.focus_mode = Control.FOCUS_NONE
	return button


## 019 R3: 建造 looks held down exactly while the menu is open.
func _show_open() -> void:
	%BuildButton.set_pressed_no_signal(%CategoryList.visible)
