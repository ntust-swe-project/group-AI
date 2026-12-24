extends Node2D

## A colonist on the map, seen from above: shirt, head and hair, with the name
## under it (feature 012, R5). A badge above the head shows what they are doing
## (R6) and a ring round the feet shows they are selected (R7). The whole figure
## turns grey and lies down once the colonist is incapacitated (feature 003, R10).

## What the badge above the head shows, most important last (R6).
enum Mark { NONE, WORKING, SLEEPING, DOWN }

const RADIUS := 12.0  # half the shirt's width; the figure is about one cell wide
const INCAPACITATED_COLOR := Palette.DOWN
const HEAD := Vector2(0.0, -4.0)
const HEAD_RADIUS := 8.0
const OUTLINE_WIDTH := 1.5  # dark ring round the head (Palette.OUTLINE)
const RING_RADIUS := 16.0
const RING_WIDTH := 2.5
const NAME_HALO_SIZE := 6  # light outline, so a name reads over a facility too
const BADGE_CENTER := Vector2(13.0, -15.0)
const BADGE_RADIUS := 9.0

var colonist: Colonist:
	set(value):
		colonist = value
		if is_node_ready():
			$NameLabel.text = colonist.name
## Their Wanderer, for the task they are at (set by main).
var walker: Wanderer
## Shows the selection ring (R7).
var selected := false:
	set(value):
		if value != selected:
			selected = value
			queue_redraw()

var _drawn_incapacitated := false  # what the figure was last drawn as
var _drawn_mark := Mark.NONE


func _ready() -> void:
	add_to_group("colonist_views")
	$NameLabel.add_theme_font_override("font", UiTheme.font())  # feature 019, R4
	$NameLabel.add_theme_color_override("font_color", Palette.NAME)
	$NameLabel.add_theme_color_override("font_outline_color", Palette.FLOOR)
	$NameLabel.add_theme_constant_override("outline_size", NAME_HALO_SIZE)
	if colonist:
		$NameLabel.text = colonist.name


func _process(_delta: float) -> void:
	if colonist == null:
		return
	var mark := mark_for(colonist, walker)
	if colonist.incapacitated != _drawn_incapacitated or mark != _drawn_mark:
		_drawn_incapacitated = colonist.incapacitated
		_drawn_mark = mark
		queue_redraw()


## The badge for a colonist (R6, A3): incapacitated beats everything; then
## asleep at a pod, then at a build or production job. Walking, queueing for a
## facility, fetching supplies and player orders show nothing.
static func mark_for(person: Colonist, person_walker: Wanderer) -> Mark:
	if person and person.incapacitated:
		return Mark.DOWN
	if person_walker == null:
		return Mark.NONE
	var task := person_walker.tasks.current
	if task == null or task.on_hold or not person_walker.is_at_task():
		return Mark.NONE
	if task.is_sleep():
		return Mark.SLEEPING
	if task.is_build():  # build and production jobs alike
		return Mark.WORKING
	return Mark.NONE


func body_color() -> Color:
	if colonist and colonist.incapacitated:
		return INCAPACITATED_COLOR
	return Palette.shirt_for(colonist.id if colonist else 1)


func _draw() -> void:
	if selected:
		draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 40, Palette.MARK, RING_WIDTH, true)
	var down := colonist != null and colonist.incapacitated
	if down:
		draw_set_transform(Vector2(0.0, 2.0), PI / 2.0)  # lying on their side
	_draw_person(body_color(), Palette.HAIR_DOWN if down else Palette.HAIR,
		Palette.SKIN_DOWN if down else Palette.SKIN)
	draw_set_transform(Vector2.ZERO)
	match mark_for(colonist, walker):
		Mark.DOWN:
			_draw_alert()
		Mark.SLEEPING:
			_draw_sleep()
		Mark.WORKING:
			_draw_tool()


## Shoulders as a wide ellipse, the head on top in a dark ring, hair over the
## back of the head.
func _draw_person(shirt: Color, hair: Color, skin: Color) -> void:
	draw_colored_polygon(_ellipse(Vector2(0.0, 6.0), Vector2(RADIUS, 9.0)), shirt)
	draw_circle(HEAD, HEAD_RADIUS + OUTLINE_WIDTH, Palette.OUTLINE)
	draw_circle(HEAD, HEAD_RADIUS, skin)
	var cap := PackedVector2Array()
	for i in 13:  # the top half of the head
		cap.append(HEAD + Vector2.from_angle(PI + PI * i / 12.0) * HEAD_RADIUS)
	cap.append(HEAD + Vector2(0.0, -3.5))  # dips to a fringe over the forehead
	draw_colored_polygon(cap, hair)


## A red disc with an exclamation mark (incapacitated).
func _draw_alert() -> void:
	draw_circle(BADGE_CENTER, BADGE_RADIUS, Palette.MAP_WARNING)
	draw_rect(Rect2(BADGE_CENTER + Vector2(-1.7, -6.0), Vector2(3.4, 7.0)), Palette.ALERT_MARK)
	draw_circle(BADGE_CENTER + Vector2(0.0, 4.2), 1.9, Palette.ALERT_MARK)


## Two "z" on a dark disc (asleep).
func _draw_sleep() -> void:
	draw_circle(BADGE_CENTER, BADGE_RADIUS, Palette.BADGE)
	_draw_z(BADGE_CENTER + Vector2(-2.0, 2.0), 3.2)
	_draw_z(BADGE_CENTER + Vector2(3.6, -3.8), 2.0)


func _draw_z(center: Vector2, half: float) -> void:
	draw_polyline(PackedVector2Array([
		center + Vector2(-half, -half), center + Vector2(half, -half),
		center + Vector2(-half, half), center + Vector2(half, half),
	]), Palette.SLEEP_Z, 2.0, true)


## A hammer on a dark disc (working).
func _draw_tool() -> void:
	draw_circle(BADGE_CENTER, BADGE_RADIUS, Palette.BADGE)
	var along := Vector2(1.0, -1.0).normalized()  # handle direction, up and right
	var across := along.orthogonal()
	var head := BADGE_CENTER + along * 2.4
	draw_line(BADGE_CENTER - along * 6.0, head, Palette.TOOL, 2.6, true)
	draw_colored_polygon(PackedVector2Array([
		head - across * 5.0 - along * 2.0, head + across * 5.0 - along * 2.0,
		head + across * 5.0 + along * 2.0, head - across * 5.0 + along * 2.0,
	]), Palette.TOOL)


func _ellipse(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24.0) * radii)
	return points
