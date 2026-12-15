class_name Palette
extends RefCounted

## Every colour the scenes use, one meaning per colour (feature 007, R1).
## Only constants and static functions; scene scripts take colours from here.

## Station floor cells.
const FLOOR := Color("#262f3d")
## Wall cells.
const WALL := Color("#8592a8")
## Grid lines.
const GRID := Color("#2f3a4b")
## Task marks and their priority numbers.
const MARK := Color("#ffd95a")
## Supply point frame and its character.
const SUPPLY := Color("#5cc8ff")
## Built facility fill (until facilities are drawn as images, T2).
const FACILITY := Color("#2f5788")
## Facility and blueprint outline.
const FACILITY_EDGE := Color("#8fb8ff")
## How opaque a blueprint is.
const BLUEPRINT_ALPHA := 0.3
## Blueprint fill: the facility edge colour, see-through.
const BLUEPRINT := Color(FACILITY_EDGE, BLUEPRINT_ALPHA)
## Text drawn on the map (facility names).
const MAP_TEXT := Color("#dfe6f0")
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
	[SUPPLY, FLOOR],
	[MAP_TEXT, FACILITY],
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


## WCAG 2.x contrast ratio of two colours, from 1 to 21. Alpha is ignored.
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## WCAG relative luminance, from the linearised channels.
static func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b
