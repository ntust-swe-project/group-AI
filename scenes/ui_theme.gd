class_name UiTheme
extends RefCounted

## The one UI style (feature 012, R9): opaque panels with a thin edge and round
## corners, flat buttons and palette text colours. The HUD sets it on each of
## its top controls, and the start, event and summary screens on themselves;
## it is not a project-wide theme.

const PANEL_RADIUS := 8
const BUTTON_RADIUS := 6
const PANEL_MARGIN := Vector2(12, 8)
const BUTTON_MARGIN := Vector2(10, 4)


static func build() -> Theme:
	var theme := Theme.new()
	var panel := _edged(Palette.PANEL, PANEL_RADIUS, PANEL_MARGIN, Palette.PANEL_EDGE)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)
	theme.set_stylebox("panel", "PopupMenu", _edged(Palette.PANEL, PANEL_RADIUS, Vector2(6, 6), Palette.PANEL_EDGE))
	theme.set_stylebox("hover", "PopupMenu", _box(Palette.BUTTON_HOVER, BUTTON_RADIUS, Vector2.ZERO))

	theme.set_stylebox("normal", "Button", _edged(Palette.BUTTON, BUTTON_RADIUS, BUTTON_MARGIN, Palette.PANEL_EDGE))
	theme.set_stylebox("hover", "Button", _edged(Palette.BUTTON_HOVER, BUTTON_RADIUS, BUTTON_MARGIN, Palette.PANEL_EDGE))
	theme.set_stylebox("pressed", "Button", _edged(Palette.BUTTON_PRESSED, BUTTON_RADIUS, BUTTON_MARGIN, Palette.PANEL_EDGE))
	theme.set_stylebox("hover_pressed", "Button", _edged(Palette.BUTTON_PRESSED, BUTTON_RADIUS, BUTTON_MARGIN, Palette.PANEL_EDGE))
	theme.set_stylebox("disabled", "Button", _edged(Palette.PANEL, BUTTON_RADIUS, BUTTON_MARGIN, Palette.PANEL_EDGE))
	var focus := _edged(Palette.BUTTON, BUTTON_RADIUS, BUTTON_MARGIN, Palette.TEXT_DIM)
	focus.draw_center = false
	theme.set_stylebox("focus", "Button", focus)

	for item in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(item, "Button", Palette.TEXT)
	theme.set_color("font_disabled_color", "Button", Palette.TEXT_DIM)
	theme.set_color("font_color", "Label", Palette.TEXT)
	for item in ["font_color", "font_hover_color"]:
		theme.set_color(item, "PopupMenu", Palette.TEXT)
	theme.set_color("font_disabled_color", "PopupMenu", Palette.TEXT_DIM)
	return theme


## An opaque rounded box with a one-pixel edge.
static func _edged(fill: Color, radius: int, margin: Vector2, edge: Color) -> StyleBoxFlat:
	var box := _box(fill, radius, margin)
	box.border_color = edge
	box.set_border_width_all(1)
	return box


## An opaque rounded box.
static func _box(fill: Color, radius: int, margin: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.content_margin_left = margin.x
	box.content_margin_right = margin.x
	box.content_margin_top = margin.y
	box.content_margin_bottom = margin.y
	box.anti_aliasing = true
	return box
