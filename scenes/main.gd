extends Node2D

## Owns the logic objects and drives them each frame (feature 001).
## Logic lives in logic/; this script only connects it to what is on screen.

const ColonistView := preload("res://scenes/colonist_view.tscn")
const DEBUG_MATERIALS := 100  # what 材料 +100 adds (feature 007, R14)

var clock := DayClock.new()
## The player's settings (feature 016), read when the scene loads, so again on 再玩一次.
var settings := GameSettings.load_from()
## Feature 017: the music, from the start screen on, and the sound effects.
var music := MusicPlayer.new()
var sfx := Sfx.new()
## Feature 020: the moving space, drawn under the map.
var backdrop := Backdrop.new()
var grid := StationGrid.make_hall()
var colony := Colony.new()
var wanderers := {}  # colonist id -> Wanderer
var board := AssignmentBoard.new(grid)
var points := SupplyPoints.new()
var stockpile := Stockpile.new()  # food, water and materials (feature 005)
var construction := Construction.new(grid, board, stockpile)
var facility_use := FacilityUse.new(construction, grid, board)  # hygiene stalls and sleep pods (feature 006)
var care := ColonistCare.new(board, points, colony, stockpile, facility_use)
var production := Production.new(construction, board, grid, stockpile, colony)
var station := Station.new()  # integrity (feature 007, R2)
## Feature 021: cracked floor where meteors land, and mending it.
var floor_damage := FloorDamage.new(grid, construction, production, station, stockpile, board)
## The bottom toolbar (feature 013); repair, cancel and priority also reach cracks (021 R5).
var tools := FacilityTool.new(construction, production, stockpile, floor_damage)
var crisis := Crisis.new(station, construction, grid, _random_rng())  # meteor waves (R3-R6)
## One event a day from day 2 (feature 008, R2), resource or negative (009 R1).
var events := EventDirector.new(
		func(rng: RandomNumberGenerator) -> Array[Event]:
			return EventCatalog.all(colony, stockpile, rng, station, construction, production),
		_random_rng())
## The run's ending, or null while it goes on (R7-R9). Nothing moves once set.
var summary: Summary

var _views := {}  # colonist id -> colonist view node
var _selected_id := -1  # the colonist in the info panel, or -1
var _rng := RandomNumberGenerator.new()
var _placing := -1  # the FacilityCatalog.Kind being placed, or -1 (feature 004, R2)
var _tool := FacilityTool.NONE  # the toolbar tool chosen (feature 013, R1)
var _drag_from := Vector2i.ZERO  # where the left button went down with a tool (R2)
var _dragging := false
var _started := false  # 開始遊戲 pressed (feature 007, R1)
var _fallen: Array[Dictionary] = []  # snapshots of the dead, for the summary (SC5)
var _event: Event  # the event on screen until a choice is made (feature 008)

@onready var station_map: Node2D = $StationMap
@onready var hud: CanvasLayer = $Hud
@onready var build_menu: Control = $Hud/%BuildMenu
@onready var tool_bar: Control = $Hud/%ToolBar
@onready var start_panel: Control = $Overlay/StartPanel
@onready var settings_panel: Control = $Overlay/SettingsPanel
@onready var summary_panel: Control = $Overlay/SummaryPanel
@onready var event_panel: Control = $Overlay/EventPanel


func _ready() -> void:
	station_map.grid = grid
	station_map.supply_points = points
	construction.reserve_cells(points.cells())  # nothing may be built on them (003 R12)
	hud.clock = clock
	hud.add_colonist_requested.connect(_on_add_colonist_requested)
	hud.cancel_task_requested.connect(_on_cancel_task_requested)
	build_menu.kind_chosen.connect(_start_placing)
	build_menu.opened.connect(_leave_tool)  # 建造 leaves a tool (feature 013, R1)
	station_map.construction = construction
	station_map.floor_damage = floor_damage
	station_map.meteor_landed.connect(_on_meteor_landed)
	hud.construction = construction
	hud.stockpile = stockpile
	hud.production = production
	hud.facility_use = facility_use
	hud.colony = colony
	hud.station = station
	hud.next_day_requested.connect(_on_next_day_requested)
	hud.invincible_toggle_requested.connect(_on_invincible_toggle_requested)
	hud.add_materials_requested.connect(_on_add_materials_requested)
	start_panel.start_requested.connect(start_game)
	start_panel.settings_requested.connect(func(): settings_panel.open(settings))
	start_panel.quit_requested.connect(quit)
	summary_panel.quit_requested.connect(quit)
	SettingsApply.apply_once(settings)
	Cursors.apply_default()  # feature 018
	music.name = "Music"
	add_child(music)
	sfx.name = "Sfx"
	add_child(sfx)
	backdrop.name = "Backdrop"
	add_child(backdrop)
	move_child(backdrop, 0)  # first child: drawn before, so under, the map
	summary_panel.play_again_requested.connect(func(): get_tree().reload_current_scene())
	event_panel.choice_picked.connect(_on_event_choice_picked)
	hud.trigger_event_requested.connect(_on_trigger_event_requested)
	build_menu.construction = construction
	hud.facility_pause_requested.connect(production.set_paused)
	tool_bar.tool_changed.connect(_on_tool_changed)
	hud.refresh()
	station_map.position = ((get_viewport_rect().size - station_map.screen_size()) / 2.0).round()
	for colonist in colony.colonists:
		_show_colonist(colonist)



## The next scene, after 再玩一次, sets the cursors again in its _ready.
func _exit_tree() -> void:
	Cursors.clear()  # feature 018, S3


func _process(delta: float) -> void:
	# Nothing moves before 開始遊戲, after the run has ended (feature 007, R1,
	# R9) or while an event is on screen (feature 008, R3).
	if not _is_running():
		return
	# Colonists move in game time: frozen while paused or after day 30, faster at higher speed.
	var game_seconds := 0.0 if clock.paused or clock.is_finished() else delta * clock.speed
	clock.advance(delta)
	# Needs, walking, supplies, breakdowns and deaths all happen here (feature 003).
	# ColonistCare already moved every colonist; nothing else may move them again.
	for id in care.advance(game_seconds):
		_forget_colonist(id)
	# Building counts game time too, so nothing is built while paused (004 A4).
	var building := construction.blueprints()
	construction.advance(game_seconds)
	if building.any(func(f: Facility) -> bool: return f.built):
		sfx.play(&"built")  # feature 017, R4
	construction.assign_builders()
	# Production counts game time too; then idle colonists pick up its jobs (005 R5).
	production.advance(game_seconds)
	production.assign_producers()
	# Repairs too: a repairer is handed out like a builder (feature 011, R2).
	production.assign_repairers()
	# Mending cracks counts game time too; a mender is handed out the same way
	# (feature 021, R6, R7). Called while paused as well (0 s), so a strike
	# whose broken facility was demolished gives its integrity back (R8).
	floor_damage.advance(game_seconds)
	floor_damage.assign_menders()
	# Meteor waves come as the day goes by, unannounced (feature 007, R3).
	_mark_waves(crisis.advance(clock.day, clock.fraction_of_day()))
	for id in wanderers:
		_views[id].position = station_map.cell_to_pixel(wanderers[id].position())
	_check_ending()
	# Meteors first, then the ending, and only then the day's event (008 R8).
	if summary == null:
		_show_event(events.advance(clock.day, clock.fraction_of_day()))


## Started, not over, and no event on screen.
func _is_running() -> bool:
	return _started and summary == null and not event_panel.visible


## Puts an event on screen, which stops the game until 繼續 (feature 008, R3).
func _show_event(event: Event) -> void:
	if event == null:
		return
	_event = event
	sfx.play(&"event")  # feature 017, R4
	_close_menus()
	_stop_placing()
	_leave_tool()
	event_panel.show_event(event)


## R4: pays, rolls, applies, shows what came of it. A newcomer is put on the
## map at once (R6). `target` is who was picked to go (R7), or null.
func _on_event_choice_picked(index: int, target: Colonist) -> void:
	if _event == null:
		return
	var result := events.resolve(_event, index, target)
	if not result.ok:
		return
	_event = null
	if result.value is Colonist:
		_show_colonist(result.value)
	hud.refresh()
	event_panel.show_result(result.text)


## Debug (feature 008, R9): an event now.
func _on_trigger_event_requested() -> void:
	if _is_running():
		_show_event(events.pick())


## Starts day 1 (feature 007, R1).
func start_game() -> void:
	_started = true
	clock.speed = settings.start_speed  # feature 016, R7
	start_panel.hide()


## 退出 on the start and summary screens (feature 016, R3).
func quit() -> void:
	get_tree().quit()


func has_started() -> bool:
	return _started


## R7-R9: a failure ends the run at once; otherwise it is won once day 30 has
## fully passed. The clock ends day 30 at fraction 0, so day 30's last waves
## are brought first, or a very late one would never come.
func _check_ending() -> void:
	if clock.is_finished():
		_mark_waves(crisis.flush(DayClock.FINAL_DAY))
	summary = Summary.judge(clock, station, colony, construction, _fallen)
	if summary == null:
		return
	_close_menus()
	_stop_placing()
	_leave_tool()
	hud.refresh()
	music.calm()  # normal music on the summary screen (017 R1)
	sfx.play(&"victory" if summary.won else &"defeat")
	summary_panel.show_summary(summary)


func _mark_waves(waves: Array[Dictionary]) -> void:
	for wave in waves:
		# Feature 021, R1: decided as the wave lands; the floor cracks when its
		# big meteors arrive (_on_meteor_landed).
		station_map.show_impact(wave.cells, wave.blocked, FloorDamage.strikes_on(wave.blocked, crisis.invincible))
	if not waves.is_empty():
		music.on_wave()  # only once it has landed, never before (017 R2, SC3)
		sfx.play(&"impact")


## Feature 021, R1: a big meteor of an unblocked wave reached its square. It
## flies in real time, so this may come while paused or with an event on
## screen; but not once the run is over (007 R9: nothing changes after).
func _on_meteor_landed(square: Rect2i) -> void:
	if not _started or summary != null:
		return
	floor_damage.strike(square)
	hud.refresh()


## Debug: 下一天 (feature 001, R10). The waves of the day being skipped that
## have not come yet come now (feature 007, R12).
func _on_next_day_requested() -> void:
	if not _is_running():
		return
	_mark_waves(crisis.flush(clock.day))
	_check_ending()  # a wave that breaks the station ends the run on this day (R7)
	if summary:
		return
	events.skip(clock.day)  # before the skip, or the new day's event would go (008 R9)
	clock.skip_day()
	hud.refresh()
	_check_ending()


func _on_add_colonist_requested() -> void:
	_show_colonist(colony.add_colonist())


func _unhandled_input(event: InputEvent) -> void:
	if _placing != -1 and _handle_placing_input(event):
		get_viewport().set_input_as_handled()
		return
	if _tool != FacilityTool.NONE and _handle_tool_input(event):
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	var map_point := station_map.to_local(click.position)
	# Feature 013, R6: right click opens nothing; it only leaves placing or a tool.
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	_close_menus()
	var colonist := colonist_at(map_point)
	var facility := construction.at(_cell_at(map_point))
	if colonist:
		_select(colonist.id)
		hud.show_colonist(colonist, wanderers[colonist.id].tasks)
		station_map.highlight(wanderers[colonist.id].tasks)
	elif facility:
		_select(-1)
		hud.show_facility(facility.id)
		station_map.highlight(null)
	else:
		_select(-1)
		hud.hide_info()
		station_map.highlight(null)
	get_viewport().set_input_as_handled()


## The colonist whose dot is nearest to a point in map coordinates, if any is
## within about half a cell of it.
func colonist_at(map_point: Vector2) -> Colonist:
	var best: Colonist = null
	var best_distance: float = station_map.CELL_SIZE * 0.6
	for id in _views:
		var distance: float = _views[id].position.distance_to(map_point)
		if distance <= best_distance:
			best = _views[id].colonist
			best_distance = distance
	return best


func _show_colonist(colonist: Colonist) -> void:
	var walker := Wanderer.new(grid, _free_floor_cell(), _rng)
	wanderers[colonist.id] = walker
	board.register(colonist.id, walker)
	care.register(colonist, walker)
	var view := ColonistView.instantiate()
	view.colonist = colonist
	view.walker = walker
	view.position = station_map.cell_to_pixel(walker.position())
	station_map.add_child(view)
	_views[colonist.id] = view


## The colonist shown in the info panel, or -1 for none. Only their view has
## the selection ring (feature 012, R7).
func _select(id: int) -> void:
	_selected_id = id
	for view_id in _views:
		_views[view_id].selected = view_id == id


## A colonist died (feature 003, R9): take their dot off the map and close
## the info panel if it was showing them. The colony and the board already let go.
func _forget_colonist(id: int) -> void:
	_fallen.append(FailureCondition.snapshot_of(_views[id].colonist, true))  # feature 007, SC5
	sfx.play(&"fallen")  # feature 017, R4
	wanderers.erase(id)
	var view: Node = _views[id]
	_views.erase(id)
	station_map.remove_child(view)  # out of the tree now, not at the end of the frame
	view.queue_free()
	if id == _selected_id:
		_select(-1)
		hud.hide_info()
		station_map.highlight(null)


## A random walkable cell no colonist stands on, or any walkable cell if all
## are taken. Never inside a facility (feature 004, R7).
func _free_floor_cell() -> Vector2i:
	var taken := {}
	for walker in wanderers.values():
		taken[walker.cell] = true
	var cells := grid.walkable_cells().filter(func(c): return not taken.has(c))
	if cells.is_empty():
		cells = grid.walkable_cells()
	return cells[_rng.randi_range(0, cells.size() - 1)]


# --- feature 002: assignments ---
# The right-click menu and the assignment menu are gone (feature 013, R6); the
# board still carries build, production, repair and supply work.

func _close_menus() -> void:
	build_menu.close()


func _on_cancel_task_requested(assignment_id: int) -> void:
	board.cancel(assignment_id)


# --- feature 004: placing blueprints ---
# Cancelling, demolishing, repairing and priorities are the toolbar's (feature 013).

## The kind being placed, or -1 when not placing.
func placing_kind() -> int:
	return _placing


func _start_placing(kind: FacilityCatalog.Kind) -> void:
	_close_menus()
	_leave_tool()  # placing and a tool never go together (feature 013, R1)
	_select(-1)  # the info panel closes, so nobody stays selected (012 R7)
	hud.hide_info()
	station_map.highlight(null)
	_placing = kind
	_update_ghost(_cell_at(station_map.get_local_mouse_position()))
	_update_cursor()


func _stop_placing() -> void:
	_placing = -1
	station_map.clear_ghost()
	_update_cursor()


## R2: the ghost follows the mouse, left click places (and keeps placing),
## right click or Esc stops. Returns true when the event was used.
func _handle_placing_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key:
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			_stop_placing()
			return true
		return false
	if event is InputEventMouseMotion:
		_update_ghost(_cell_at(station_map.to_local(event.position)))
		return false
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return false
	if click.button_index == MOUSE_BUTTON_RIGHT:
		_stop_placing()
		return true
	if click.button_index == MOUSE_BUTTON_LEFT:
		var cell := _cell_at(station_map.to_local(click.position))
		if construction.place(_placing as FacilityCatalog.Kind, cell):
			sfx.play(&"place")  # feature 017, R4
		_update_ghost(cell)
		return true
	return false


func _update_ghost(cell: Vector2i) -> void:
	var kind := _placing as FacilityCatalog.Kind
	station_map.set_ghost(kind, cell, construction.can_place(kind, cell))


# --- feature 013: the bottom toolbar ---

## The tool chosen now, or FacilityTool.NONE.
func current_tool() -> int:
	return _tool


## R1: choosing a tool folds the build menu, stops placing and closes the info
## panel; letting go of it (pressing it again) leaves the tool.
func _on_tool_changed(tool: int) -> void:
	if tool == FacilityTool.NONE:
		_leave_tool()
		return
	_close_menus()
	_stop_placing()
	_select(-1)
	hud.hide_info()
	station_map.highlight(null)
	_tool = tool
	_dragging = false
	station_map.clear_tool_box()
	_update_cursor()


func _leave_tool() -> void:
	_tool = FacilityTool.NONE
	_dragging = false
	tool_bar.clear()
	station_map.clear_tool_box()
	_update_cursor()


## Feature 018, R3: the hammer while placing, the tool's picture while a tool
## is chosen, the arrow otherwise.
func _update_cursor() -> void:
	if _placing != -1:
		Cursors.use(Cursors.PLACING)
	elif _tool != FacilityTool.NONE:
		Cursors.use(Cursors.TOOLS[_tool])
	else:
		Cursors.use(Cursors.ARROW)


## R2: left button down starts a box, moving stretches it, letting go applies
## the tool to it and keeps the tool; right click or Esc leaves the tool.
## While a tool is chosen a left click selects nothing. Returns true when the
## event was used.
func _handle_tool_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key:
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			_leave_tool()
			return true
		return false
	if event is InputEventMouseMotion:
		if _dragging:
			_update_tool_box(_cell_at(station_map.to_local(event.position)))
		return false
	var click := event as InputEventMouseButton
	if click == null:
		return false
	if click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		_leave_tool()
		return true
	if click.button_index != MOUSE_BUTTON_LEFT:
		return false
	var cell := _cell_at(station_map.to_local(click.position))
	if click.pressed:
		_dragging = true
		_drag_from = cell
		_update_tool_box(cell)
		return true
	if not _dragging:
		return false
	_dragging = false
	station_map.clear_tool_box()
	tools.apply(_tool as FacilityTool.Tool, FacilityTool.box(_drag_from, cell), tool_bar.priority())
	hud.refresh()
	return true


## R4: the box turns red when a repair over it cannot be paid for in full.
func _update_tool_box(cell: Vector2i) -> void:
	var rect := FacilityTool.box(_drag_from, cell)
	station_map.set_tool_box(rect, not tools.can_apply(_tool as FacilityTool.Tool, rect))


## Debug (feature 007, R14): meteors stop costing integrity, or start again.
func _on_invincible_toggle_requested() -> void:
	if not _is_running():
		return
	crisis.invincible = not crisis.invincible
	hud.show_invincible(crisis.invincible)


## Debug (feature 007, R14): 100 more materials, to build shields with.
func _on_add_materials_requested() -> void:
	if not _is_running():
		return
	stockpile.add(Stockpile.Kind.MATERIALS, DEBUG_MATERIALS)
	hud.refresh()


## A fresh random sequence each run (meteor times and landing cells).
static func _random_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng


func _cell_at(map_point: Vector2) -> Vector2i:
	return Vector2i((map_point / station_map.CELL_SIZE).floor())
