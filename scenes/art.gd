class_name Art
extends RefCounted

## The hand-drawn SVG images (feature 012, R3, R11). One cell is
## PIXELS_PER_CELL pixels in an image; the map draws them at its own cell size.

const PIXELS_PER_CELL := 64

const _FACILITIES := {
	FacilityCatalog.Kind.HYGIENE_STALL: preload("res://art/facilities/hygiene_stall.svg"),
	FacilityCatalog.Kind.SLEEP_POD: preload("res://art/facilities/sleep_pod.svg"),
	FacilityCatalog.Kind.HYDROPONICS_BAY: preload("res://art/facilities/hydroponics_bay.svg"),
	FacilityCatalog.Kind.WATER_RECYCLER: preload("res://art/facilities/water_recycler.svg"),
	FacilityCatalog.Kind.FABRICATOR: preload("res://art/facilities/fabricator.svg"),
	FacilityCatalog.Kind.SHIELD: preload("res://art/facilities/shield.svg"),
}

## Keyed by the need a supply point refills (SupplyPoints.NEEDS).
const _SUPPLIES := {
	&"hunger": preload("res://art/supply/food.svg"),
	&"thirst": preload("res://art/supply/water.svg"),
}


## Feature 014, R1: the space-colony cover behind the start and summary screens, 1920x1080.
const _COVER := preload("res://art/cover/space_colony.svg")

## Feature 024, R1: the picture of the start screen, 1920x1080.
const _START_COVER := preload("res://art/cover/start.svg")

## Feature 024, R3: one picture per ending, 1920x1080. NONE, no failure, is the win.
const _ENDING_COVERS := {
	FailureCondition.Reason.NONE: preload("res://art/cover/victory.svg"),
	FailureCondition.Reason.STATION_DESTROYED: preload("res://art/cover/station_destroyed.svg"),
	FailureCondition.Reason.COLONISTS_COLLAPSED: preload("res://art/cover/colonists_collapsed.svg"),
}


## The image of a blueprint or facility, `size_of(kind)` cells large.
static func facility(kind: FacilityCatalog.Kind) -> Texture2D:
	return _FACILITIES[kind]


## The image of the supply point refilling `need`, one cell large.
static func supply(need: StringName) -> Texture2D:
	return _SUPPLIES[need]


## The cover behind the start and summary screens (feature 014, R1, R5).
static func cover() -> Texture2D:
	return _COVER


## The picture of the start screen (feature 024, R1).
static func start_cover() -> Texture2D:
	return _START_COVER


## The picture behind the summary of a run that ended for `reason` (feature 024, R3).
static func ending_cover(reason: FailureCondition.Reason) -> Texture2D:
	return _ENDING_COVERS[reason]
