class_name Palette
extends RefCounted

## Every colour the scenes use, one meaning per colour (feature 007, R1).
## Only constants and static functions; scene scripts take colours from here.

## Outer space, around and outside the station.
const SPACE := Color("#0d1220")
## Bright stars in space.
const STAR := Color("#c9d6f0")
## Faint stars in space.
const STAR_DIM := Color("#5d6b86")
## Station floor cells.
const FLOOR := Color("#262f3d")
## The darker seam round each floor tile, under the grid line.
const FLOOR_SEAM := Color("#1f2633")
## Wall cells.
const WALL := Color("#8592a8")
## The lighter inner edge of each wall cell.
const WALL_EDGE := Color("#9ca8bc")
## Grid lines, faint.
const GRID := Color("#2f3a4b")
## Task marks and their priority numbers.
const MARK := Color("#ffd95a")
## Supply point rim (in art/supply/*.svg).
const SUPPLY := Color("#5cc8ff")
## Facility rim (in art/facilities/*.svg) and the dashed blueprint frame.
const FACILITY_EDGE := Color("#8fb8ff")
## How opaque a blueprint's image is.
const BLUEPRINT_ALPHA := 0.4
## Fine: a placement that fits, a need bar outside the warning range.
const OK := Color("#6cc58a")
## Danger: a placement that does not fit, the incapacitated status, a need in
## its warning range (bar and "!").
const WARNING := Color("#ff7b72")
## Incapacitated colonist: shirt and the whole figure.
const DOWN := Color("#7c828c")
## Shirt colours, one per colonist in id order (R5); see shirt_for().
const SHIRTS := [
	Color("#f39237"),  # orange
	Color("#1fa9a1"),  # teal
	Color("#b57cff"),  # purple
	Color("#ff7ad9"),  # pink
	Color("#b7dc3c"),  # lime
	Color("#4f86ff"),  # blue
]
## Colonist face and hands.
const SKIN := Color("#f0c9a0")
## Colonist hair.
const HAIR := Color("#4a2d1a")
## An incapacitated colonist's face, greyed.
const SKIN_DOWN := Color("#c9c4be")
## An incapacitated colonist's hair, greyed.
const HAIR_DOWN := Color("#3b3b42")
## The dark disc behind a colonist's status mark; also the "!" on the red disc.
const BADGE := Color("#121826")
## The tool on a working colonist's badge.
const TOOL := Color("#b8c4d6")
## The "z" on a sleeping colonist's badge.
const SLEEP_Z := Color("#cfc6ff")
## UI panel background.
const PANEL := Color("#1a2230")
## UI panel border, and the empty track behind a need bar.
const PANEL_EDGE := Color("#36435a")
## UI text.
const TEXT := Color("#eef2f8")
## UI text on a disabled button: dimmer, still readable.
const TEXT_DIM := Color("#8b96a8")
## Button background.
const BUTTON := Color("#2a3547")
## Button background under the mouse.
const BUTTON_HOVER := Color("#3a4964")
## Button background while pressed.
const BUTTON_PRESSED := Color("#202a39")
## Resource bar icons (R9): food bowl, water drop, materials crate, development arrow.
const ICON_FOOD := Color("#f0a35e")
const ICON_WATER := Color("#6cc4ff")
const ICON_MATERIALS := Color("#c8a273")
const ICON_DEVELOPMENT := Color("#8fe0b8")
## Colonist names on the map: text, like the UI.
const NAME := TEXT

## Every text the game draws, as [foreground, background]; each needs 4.5:1 (R10).
const TEXT_PAIRS := [
	[TEXT, PANEL],
	[WARNING, PANEL],
	[TEXT, BUTTON],
	[TEXT, BUTTON_HOVER],
	[TEXT, BUTTON_PRESSED],
	[TEXT_DIM, PANEL],
	[MARK, FLOOR],
	[NAME, FLOOR],
]
## Marks that are not text, as [mark, what it sits on]: the floor, a
## colonist's status badge, a UI panel or a need bar's track. Each needs 3:1 (R10).
const ICON_PAIRS := [
	[MARK, FLOOR],
	[SUPPLY, FLOOR],
	[FACILITY_EDGE, FLOOR],
	[OK, FLOOR],
	[WARNING, FLOOR],
	[DOWN, FLOOR],
	[SHIRTS[0], FLOOR],
	[SHIRTS[1], FLOOR],
	[SHIRTS[2], FLOOR],
	[SHIRTS[3], FLOOR],
	[SHIRTS[4], FLOOR],
	[SHIRTS[5], FLOOR],
	[TOOL, BADGE],
	[SLEEP_Z, BADGE],
	[BADGE, WARNING],
	[OK, PANEL],
	[WARNING, PANEL],
	[OK, PANEL_EDGE],
	[WARNING, PANEL_EDGE],
	[ICON_FOOD, PANEL],
	[ICON_WATER, PANEL],
	[ICON_MATERIALS, PANEL],
	[ICON_DEVELOPMENT, PANEL],
]


## White with the given alpha: draws an image see-through, its colours unchanged.
static func tint(alpha: float) -> Color:
	return Color(1.0, 1.0, 1.0, alpha)


## The shirt colour of a colonist (R5). Ids start at 1; the seventh colonist
## wears the first colour again (ids are never reused, so this is expected).
static func shirt_for(colonist_id: int) -> Color:
	return SHIRTS[posmod(colonist_id - 1, SHIRTS.size())]


## WCAG 2.x contrast ratio of two colours, from 1 to 21. Alpha is ignored.
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## WCAG relative luminance, from the linearised channels.
static func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b
