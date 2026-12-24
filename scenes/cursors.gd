class_name Cursors
extends RefCounted
## The mouse cursors (feature 018): a sci-fi arrow, a pointing hand over
## buttons, and the tool's picture while a tool is chosen or while placing.
## Kenney's CC0 Cursor Pack, 64 px (R5); see ui/CREDITS.md.

const ARROW := preload("res://ui/cursors/pointer_scifi_a.png")
const HAND := preload("res://ui/cursors/hand_point.png")
const PLACING := preload("res://ui/cursors/tool_hammer.png")
const TOOLS := {
	FacilityTool.Tool.DEMOLISH: preload("res://ui/cursors/tool_pickaxe.png"),
	FacilityTool.Tool.CANCEL: preload("res://ui/cursors/cross_large.png"),
	FacilityTool.Tool.REPAIR: preload("res://ui/cursors/tool_wrench.png"),
	FacilityTool.Tool.CANCEL_REPAIR: preload("res://ui/cursors/cursor_disabled.png"),
	FacilityTool.Tool.PRIORITY: preload("res://ui/cursors/mark_exclamation.png"),
}
const CENTRE := Vector2(32, 32)

## R4: arrows and the hand point with their tip, measured as the first white
## pixel inside the outline; tool pictures act on the cell under their middle.
## cursor_disabled is an arrow with a sign, so it points with its tip too.
static var HOTSPOTS := {
	ARROW: Vector2(10, 10),
	HAND: Vector2(18, 9),
	TOOLS[FacilityTool.Tool.CANCEL_REPAIR]: Vector2(6, 7),
}

static var _current: Texture2D = null


## The arrow and the hand, as at the start of a run.
static func apply_default() -> void:
	Input.set_custom_mouse_cursor(HAND, Input.CURSOR_POINTING_HAND, hotspot_of(HAND))
	use(ARROW)


## Back to the system cursors. Input keeps the pictures otherwise until after
## the renderer has shut down, which prints leaked textures on quit (018 S3).
static func clear() -> void:
	_current = null
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)


## Shows image as the arrow cursor (R1, R3).
static func use(image: Texture2D) -> void:
	_current = image
	Input.set_custom_mouse_cursor(image, Input.CURSOR_ARROW, hotspot_of(image))


static func hotspot_of(image: Texture2D) -> Vector2:
	return HOTSPOTS.get(image, CENTRE)


## The picture the arrow cursor shows now, for the tests.
static func current() -> Texture2D:
	return _current
