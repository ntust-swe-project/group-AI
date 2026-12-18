class_name NeedBars
extends Control

## One short bar per need, beside the "名稱 數字" lines of a Label (feature 012,
## R8). A need in its warning range gets a red bar and a red "!" right of it,
## so it does not depend on colour alone; the Label's text never changes.

## Stress is bad when high: above this it warns (Q1). Exactly 70 does not.
const STRESS_WARN := 70.0
const BAR_WIDTH := 72.0
const BAR_HEIGHT := 6.0
## Room right of the bar for the "!".
const MARK_ROOM := 14.0
## Row pitch when there is no label to line up with.
const ROW_HEIGHT := 20.0

## The Label whose lines the rows line up with.
@export var label: Label

var _rows: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(BAR_WIDTH + MARK_ROOM, 0)
	mouse_filter = MOUSE_FILTER_IGNORE


## Whether a need's value is in its warning range (R8, A5): stress above
## STRESS_WARN, every other need below Physiology.LOW (as in feature 003).
static func is_warning(need: StringName, value: float) -> bool:
	if need == &"stress":
		return value > STRESS_WARN
	return value < Physiology.LOW


## How much of the bar is filled, from 0 to 1, for a value from 0 to 100.
static func bar_fraction(value: float) -> float:
	return clampf(value, 0.0, 100.0) / 100.0


## One row per text line, top to bottom; each is {value: float, warning: bool}.
func set_rows(new_rows: Array) -> void:
	if new_rows == _rows:
		return
	_rows = new_rows.duplicate(true)
	queue_redraw()


func rows() -> Array:
	return _rows.duplicate(true)


func _draw() -> void:
	var line_height := ROW_HEIGHT
	var spacing := 0.0
	var top := 0.0
	if label:
		line_height = label.get_line_height()
		# Every line is its own paragraph ("\n"-separated), so both spacings apply.
		spacing = label.get_theme_constant("line_spacing") + label.get_theme_constant("paragraph_spacing")
		top = label.get_theme_stylebox("normal").get_margin(SIDE_TOP)
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var middle := top + i * (line_height + spacing) + line_height * 0.5
		var track := Rect2(0.0, middle - BAR_HEIGHT * 0.5, BAR_WIDTH, BAR_HEIGHT)
		_draw_bar(track, Palette.PANEL_EDGE)
		var color := Palette.WARNING if row.warning else Palette.OK
		var filled := Rect2(track.position, Vector2(BAR_WIDTH * bar_fraction(row.value), BAR_HEIGHT))
		if filled.size.x > 0.0:
			_draw_bar(filled, color)
		if row.warning:
			_draw_mark(Vector2(BAR_WIDTH + MARK_ROOM * 0.5, middle))


## A bar with round ends.
func _draw_bar(rect: Rect2, color: Color) -> void:
	var radius := minf(rect.size.y, rect.size.x) * 0.5
	draw_rect(Rect2(rect.position + Vector2(radius, 0.0), Vector2(rect.size.x - radius * 2.0, rect.size.y)), color)
	draw_circle(rect.position + Vector2(radius, rect.size.y * 0.5), radius, color)
	draw_circle(rect.end - Vector2(radius, rect.size.y * 0.5), radius, color)


## A red "!" centred on `centre`, drawn with shapes so it needs no font.
func _draw_mark(centre: Vector2) -> void:
	var width := 3.0
	draw_rect(Rect2(centre.x - width * 0.5, centre.y - 6.0, width, 8.0), Palette.WARNING)
	draw_circle(Vector2(centre.x, centre.y + 4.5), width * 0.5 + 0.2, Palette.WARNING)
