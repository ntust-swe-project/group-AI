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
## A placement that fits.
const OK := Color("#6cc58a")
## Danger: a placement that does not fit, the incapacitated status.
const WARNING := Color("#ff7b72")
## Colonist dot.
const BODY := Color("#e8884a")
## Incapacitated colonist.
const DOWN := Color("#7c828c")
## UI panel background.
const PANEL := Color("#1a2230")
## UI text.
const TEXT := Color("#eef2f8")

## Every text the game draws, as [foreground, background]; each needs 4.5:1 (R10).
const TEXT_PAIRS := [
	[TEXT, PANEL],
	[WARNING, PANEL],
	[MARK, FLOOR],
]
## Marks on the floor that are not text, as [mark, floor]; each needs 3:1 (R10).
const ICON_PAIRS := [
	[MARK, FLOOR],
	[SUPPLY, FLOOR],
	[FACILITY_EDGE, FLOOR],
	[OK, FLOOR],
	[WARNING, FLOOR],
	[BODY, FLOOR],
	[DOWN, FLOOR],
]


## White with the given alpha: draws an image see-through, its colours unchanged.
static func tint(alpha: float) -> Color:
	return Color(1.0, 1.0, 1.0, alpha)


## WCAG 2.x contrast ratio of two colours, from 1 to 21. Alpha is ignored.
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## WCAG relative luminance, from the linearised channels.
static func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b
