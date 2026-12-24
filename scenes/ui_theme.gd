class_name UiTheme
extends RefCounted

## The one UI style (feature 012, R9), restyled as a sci-fi console in
## feature 019 (R1-R4): opaque navy panels with a cyan edge and cut corners,
## Noto Sans TC for every text, bold titles over a cyan line, and the accent
## colour on the chosen tool and the main buttons. The HUD sets it on each of
## its top controls, and the start, settings, event and summary screens on
## themselves; it is not a project-wide theme (019: project.godot unchanged).

## How far each corner is cut. With CORNER_CUT the corners are straight
## chamfers, not arcs (019 R1).
const PANEL_RADIUS := 10
const BUTTON_RADIUS := 6
## StyleBoxFlat.corner_detail of 1 draws a corner as one straight cut.
const CORNER_CUT := 1
const PANEL_MARGIN := Vector2(12, 8)
const BUTTON_MARGIN := Vector2(10, 4)
## The bright line along a panel's top edge, and under a title.
const ACCENT_LINE := 2
const TITLE_GAP := 8
## Noto Sans TC, SIL OFL 1.1 (019 R4; fonts/CREDITS.md).
const FONT_PATH := "res://fonts/NotoSansTC-wght.ttf"
## The font's weight axis; the variable font starts at its thinnest weight,
## so regular text sets one too. Titles are bold (019 I2).
const WEIGHT_AXIS := "wght"
const TEXT_WEIGHT := 400
const TITLE_WEIGHT := 700
## The start screen's title, laid straight on the picture (feature 024, R2).
const BIG_TITLE_WEIGHT := 900
const BIG_TITLE_SPACING := 30  # px between the characters
const BIG_TITLE_SHADOW := 9  # px below the text
const BIG_TITLE_SHADOW_ALPHA := 0.6
## Type variations scenes pick with theme_type_variation.
const TITLE := &"TitleLabel"
const BIG_TITLE := &"BigTitleLabel"
const SUBTITLE := &"SubtitleLabel"
const ACCENT_BUTTON := &"AccentButton"
const TOOL_BUTTON := &"ToolButton"

static var _font: FontVariation
static var _title_font: FontVariation


## The game's font at regular weight, made once (019 R4).
static func font() -> FontVariation:
	if _font == null:
		_font = _weighted(TEXT_WEIGHT)
	return _font


## The same font at title weight (019 R2, I2).
static func title_font() -> FontVariation:
	if _title_font == null:
		_title_font = _weighted(TITLE_WEIGHT)
	return _title_font


## The start screen's title: the heaviest weight, spread out.
static func _big_title_font() -> FontVariation:
	var variation := _weighted(BIG_TITLE_WEIGHT)
	variation.spacing_glyph = BIG_TITLE_SPACING
	return variation


## Noto Sans TC at one weight.
static func _weighted(weight: int) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = load(FONT_PATH)
	var axis := TextServerManager.get_primary_interface().name_to_tag(WEIGHT_AXIS)
	variation.variation_opentype = {axis: weight}
	return variation


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = font()

	var panel := _panel(PANEL_MARGIN)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)
	theme.set_stylebox("panel", "PopupMenu", _edged(Palette.PANEL, PANEL_RADIUS, Vector2(6, 6), Palette.PANEL_EDGE))
	theme.set_stylebox("hover", "PopupMenu", _box(Palette.BUTTON_HOVER, BUTTON_RADIUS, Vector2.ZERO))

	theme.set_stylebox("normal", "Button", _edged(Palette.BUTTON, BUTTON_RADIUS, BUTTON_MARGIN, Palette.BUTTON_EDGE))
	theme.set_stylebox("hover", "Button", _edged(Palette.BUTTON_HOVER, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT))
	theme.set_stylebox("pressed", "Button", _edged(Palette.BUTTON_PRESSED, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT))
	theme.set_stylebox("hover_pressed", "Button", _edged(Palette.BUTTON_PRESSED, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT))
	theme.set_stylebox("disabled", "Button", _edged(Palette.PANEL, BUTTON_RADIUS, BUTTON_MARGIN, Palette.PANEL_EDGE))
	var focus := _edged(Palette.BUTTON, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT)
	focus.draw_center = false
	theme.set_stylebox("focus", "Button", focus)
	for item in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(item, "Button", Palette.TEXT)
	theme.set_color("font_disabled_color", "Button", Palette.TEXT_DIM)

	# R3: a chosen tool (a toggle held down) is filled with the accent colour.
	theme.set_type_variation(TOOL_BUTTON, "Button")
	theme.set_stylebox("pressed", TOOL_BUTTON, _edged(Palette.ACCENT, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT))
	theme.set_stylebox("hover_pressed", TOOL_BUTTON, _edged(Palette.ACCENT_HOVER, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT_HOVER))
	for item in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(item, TOOL_BUTTON, Palette.ACCENT_TEXT)

	# I1: 開始遊戲 and 再玩一次 always wear the accent colour, in bold.
	theme.set_type_variation(ACCENT_BUTTON, "Button")
	theme.set_stylebox("normal", ACCENT_BUTTON, _edged(Palette.ACCENT, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT))
	theme.set_stylebox("hover", ACCENT_BUTTON, _edged(Palette.ACCENT_HOVER, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT_HOVER))
	theme.set_stylebox("pressed", ACCENT_BUTTON, _edged(Palette.ACCENT, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT_TEXT))
	theme.set_stylebox("hover_pressed", ACCENT_BUTTON, _edged(Palette.ACCENT, BUTTON_RADIUS, BUTTON_MARGIN, Palette.ACCENT_TEXT))
	for item in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(item, ACCENT_BUTTON, Palette.ACCENT_TEXT)
	theme.set_font("font", ACCENT_BUTTON, title_font())

	theme.set_color("font_color", "Label", Palette.TEXT)
	# R2: a bold title over a cyan line.
	theme.set_type_variation(TITLE, "Label")
	theme.set_font("font", TITLE, title_font())
	theme.set_stylebox("normal", TITLE, _title_line())

	# Feature 024, R2: the start screen's title and the line under it.
	theme.set_type_variation(BIG_TITLE, "Label")
	theme.set_font("font", BIG_TITLE, _big_title_font())
	theme.set_stylebox("normal", BIG_TITLE, StyleBoxEmpty.new())
	theme.set_color("font_shadow_color", BIG_TITLE, Palette.faded(Palette.SCRIM, BIG_TITLE_SHADOW_ALPHA))
	theme.set_constant("shadow_offset_x", BIG_TITLE, 0)
	theme.set_constant("shadow_offset_y", BIG_TITLE, BIG_TITLE_SHADOW)
	theme.set_type_variation(SUBTITLE, "Label")
	theme.set_font("font", SUBTITLE, title_font())
	theme.set_color("font_color", SUBTITLE, Palette.ACCENT_HOVER)

	for item in ["font_color", "font_hover_color"]:
		theme.set_color(item, "PopupMenu", Palette.TEXT)
	theme.set_color("font_disabled_color", "PopupMenu", Palette.TEXT_DIM)
	return theme


## A panel: opaque, cut corners, a thin edge and a bright line along the top.
static func _panel(margin: Vector2) -> StyleBoxFlat:
	var box := _edged(Palette.PANEL, PANEL_RADIUS, margin, Palette.PANEL_EDGE)
	box.border_color = Palette.PANEL_EDGE
	box.border_width_top = ACCENT_LINE
	return box


## Only a line under the text: the title strip (R2).
static func _title_line() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Palette.ACCENT
	box.border_width_bottom = ACCENT_LINE
	box.content_margin_bottom = TITLE_GAP
	return box


## An opaque box with cut corners and a one-pixel edge.
static func _edged(fill: Color, radius: int, margin: Vector2, edge: Color) -> StyleBoxFlat:
	var box := _box(fill, radius, margin)
	box.border_color = edge
	box.set_border_width_all(1)
	return box


## An opaque box with cut corners.
static func _box(fill: Color, radius: int, margin: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.corner_detail = CORNER_CUT
	box.content_margin_left = margin.x
	box.content_margin_right = margin.x
	box.content_margin_top = margin.y
	box.content_margin_bottom = margin.y
	box.anti_aliasing = true
	return box
