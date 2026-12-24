class_name Palette
extends RefCounted

## Every colour the scenes use, one meaning per colour (feature 012, R1).
## Only constants and static functions; scene scripts take colours from here.

## Outer space, around and outside the station.
const SPACE := Color("#141c30")
## Bright stars in space.
const STAR := Color("#c9d6f0")
## Faint stars in space.
const STAR_DIM := Color("#6b7a96")
## Feature 020, R2: the distant planet (lit side, shadowed side, its ring)
## and the nebula's two clouds, drawn see-through with faded().
const PLANET := Color("#56709e")
const PLANET_SHADOW := Color("#34466b")
const PLANET_RING := Color("#8d9fc4")
const NEBULA_VIOLET := Color("#7a52b3")
const NEBULA_TEAL := Color("#2f8f9d")
## Feature 020, R3, R4: the small meteors (head and trail, dimmer than the
## big ones) and the shuttle (hull, cockpit window, engine glow).
const METEOR_SMALL := Color("#a8b0bf")
const SHUTTLE_HULL := Color("#b4c0d4")
const SHUTTLE_WINDOW := Color("#3d6fa8")
const SHUTTLE_ENGINE := Color("#ffc66b")
## Feature 020, R5: the big meteor when a wave lands: white-hot head, orange
## glow and trail, far brighter than the small ones.
const METEOR_HEAD := Color("#fff4d6")
const METEOR_TRAIL := Color("#ff8a3d")
## Station floor cells.
const FLOOR := Color("#dde5ee")
## The darker seam round each floor tile, under the grid line.
const FLOOR_SEAM := Color("#ccd7e3")
## Feature 021, R9: cracked floor, a shade darker than the floor, and its cracks.
const CRACK_FILL := Color("#b3bfcd")
const CRACK_LINE := Color("#2b3445")
## Wall cells.
const WALL := Color("#7d93ad")
## The lighter inner edge of each wall cell.
const WALL_EDGE := Color("#a8bad0")
## Grid lines, faint and a little darker than the floor.
const GRID := Color("#c3cfdd")
## Task marks and their priority numbers.
const MARK := Color("#1f4fd1")
## Supply point rim (in art/supply/*.svg).
const SUPPLY := Color("#08708f")
## Facility rim (in art/facilities/*.svg) and the dashed blueprint frame.
const FACILITY_EDGE := Color("#2d4563")
## How opaque a blueprint's image is.
const BLUEPRINT_ALPHA := 0.4
## Tints for a facility's image: as drawn, and reddened (broken, feature 009).
const IMAGE_AS_IS := Color(1.0, 1.0, 1.0, 1.0)
const BROKEN_TINT := Color("#ffa494")
## Fine: a need bar outside the warning range (on a dark panel).
const OK := Color("#6cc58a")
## Danger: the incapacitated status, a need in its warning range (bar and "!"),
## on a dark panel.
const WARNING := Color("#ff7b72")
## The same danger on a button under the mouse, whose lighter background needs
## a lighter red.
const WARNING_HOVER := Color("#ffa099")
## Fine on the light floor: a placement that fits.
const MAP_OK := Color("#23803a")
## Danger on the light floor: a placement that does not fit, and the disc of an
## incapacitated colonist's badge.
const MAP_WARNING := Color("#c42a2a")
## Incapacitated colonist: shirt and the whole figure.
const DOWN := Color("#696d76")
## Shirt colours, one per colonist in id order (R5); see shirt_for().
const SHIRTS := [
	Color("#c75400"),  # orange
	Color("#0b7a70"),  # teal
	Color("#7d3cc9"),  # purple
	Color("#bf1f73"),  # pink
	Color("#5c7a00"),  # olive
	Color("#33479a"),  # navy
]
## Colonist face and hands.
const SKIN := Color("#f0c9a0")
## Colonist hair.
const HAIR := Color("#4a2d1a")
## An incapacitated colonist's face, greyed.
const SKIN_DOWN := Color("#c9c4be")
## An incapacitated colonist's hair, greyed.
const HAIR_DOWN := Color("#3b3b42")
## The dark disc behind a colonist's status mark.
const BADGE := Color("#121826")
## The "!" on an incapacitated colonist's red badge.
const ALERT_MARK := Color("#fff4f2")
## The dark ring round a colonist's head, so the head stands out on the light
## floor (the skin colours alone are too close to it).
const OUTLINE := Color("#2a3444")
## The tool on a working colonist's badge.
const TOOL := Color("#b8c4d6")
## The "z" on a sleeping colonist's badge.
const SLEEP_Z := Color("#cfc6ff")
## UI panel background.
const PANEL := Color("#0e1a2b")
## Dims the game behind a full-screen panel (events, start, summary); each
## panel picks how see-through.
const SCRIM := Color("#0d0f17")
## No colour at all.
const CLEAR := Color(0.0, 0.0, 0.0, 0.0)
## UI panel border.
const PANEL_EDGE := Color("#2f6680")
## UI text.
const TEXT := Color("#e8f4fa")
## UI text on a disabled button: dimmer, still readable.
const TEXT_DIM := Color("#8ea6b6")
## Button background.
const BUTTON := Color("#16283d")
## Button background under the mouse.
const BUTTON_HOVER := Color("#1f3b57")
## Button background while pressed.
const BUTTON_PRESSED := Color("#0b1624")
## Feature 019 (R1, R3, I1): the console's cyan accent, on the chosen tool,
## the main buttons, the title line and a button under the mouse.
const ACCENT := Color("#3fd0e8")
## The accent a little lighter, under the mouse.
const ACCENT_HOVER := Color("#7fe2f2")
## Dark text on the accent.
const ACCENT_TEXT := Color("#05202a")
## The empty track behind a need bar (019: no longer the panel border, which
## became too light for the green and red bars).
const BAR_TRACK := Color("#26405a")
## Edge of a button at rest.
const BUTTON_EDGE := Color("#2a4f68")
## Resource bar icons (R9): food bowl, water drop, materials crate, development arrow.
const ICON_FOOD := Color("#f0a35e")
const ICON_WATER := Color("#6cc4ff")
const ICON_MATERIALS := Color("#c8a273")
const ICON_DEVELOPMENT := Color("#8fe0b8")
## Colonist names on the map: dark ink on the light floor.
const NAME := Color("#1e2a3a")

## Every text the game draws, as [foreground, background]; each needs 4.5:1 (R10).
## Text on the map has a FLOOR outline, so FLOOR is what it sits on even over a
## facility or supply point.
const TEXT_PAIRS := [
	[TEXT, PANEL],
	[WARNING, PANEL],
	[WARNING, BUTTON],
	[WARNING_HOVER, BUTTON_HOVER],
	[WARNING, BUTTON_PRESSED],
	[TEXT, BUTTON],
	[TEXT, BUTTON_HOVER],
	[TEXT, BUTTON_PRESSED],
	[TEXT_DIM, PANEL],
	[ACCENT_TEXT, ACCENT],
	[ACCENT_TEXT, ACCENT_HOVER],
	[MARK, FLOOR],
	[NAME, FLOOR],
]
## Marks that are not text, as [mark, what it sits on]: the floor, a
## colonist's status badge, a UI panel or a need bar's track. Each needs 3:1 (R10).
const ICON_PAIRS := [
	[MARK, FLOOR],
	[SUPPLY, FLOOR],
	[FACILITY_EDGE, FLOOR],
	[MAP_OK, FLOOR],
	[MAP_WARNING, FLOOR],
	[DOWN, FLOOR],
	[SHIRTS[0], FLOOR],
	[SHIRTS[1], FLOOR],
	[SHIRTS[2], FLOOR],
	[SHIRTS[3], FLOOR],
	[SHIRTS[4], FLOOR],
	[SHIRTS[5], FLOOR],
	[TOOL, BADGE],
	[SLEEP_Z, BADGE],
	[ALERT_MARK, MAP_WARNING],
	[OUTLINE, FLOOR],
	[SKIN, OUTLINE],
	[SKIN_DOWN, OUTLINE],
	[OK, PANEL],
	[WARNING, PANEL],
	[OK, BAR_TRACK],
	[WARNING, BAR_TRACK],
	[ICON_FOOD, PANEL],
	[ICON_WATER, PANEL],
	[ICON_MATERIALS, PANEL],
	[ICON_DEVELOPMENT, PANEL],
	[ACCENT, PANEL],
]


## White with the given alpha: draws an image see-through, its colours unchanged.
static func tint(alpha: float) -> Color:
	return Color(1.0, 1.0, 1.0, alpha)


## The same colour, see-through: for a fill under a solid edge of that colour.
static func faded(color: Color, alpha: float) -> Color:
	return Color(color, alpha)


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
