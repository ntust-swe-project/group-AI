extends CanvasLayer

## Day counter and time controls (feature 001, R1, R8), and the info panel for
## the selected colonist: name, needs and tasks (features 001-003). Feature 012:
## need bars, resource icons and one UI style for every panel and menu.

signal add_colonist_requested
signal next_day_requested  # main brings the day's waves first (feature 007, R12)
signal invincible_toggle_requested  # debug (feature 007, R14)
signal add_materials_requested  # debug (feature 007, R14)
signal trigger_event_requested  # debug (feature 008, R9)
signal cancel_task_requested(task_id: int)
signal facility_pause_requested(facility_id: int, paused: bool)

const TASK_FONT_SIZE := 14

## The needs as the panel lists them, named as in SYSTEM.md §2 (feature 003, R5).
## Body and mind stay two lists, shown in two sections (SC2).
const BODY_NEEDS := [[&"hunger", "吃"], [&"thirst", "喝"], [&"body_temp", "體溫"], [&"relief", "排泄"], [&"stamina", "體力"]]
const MIND_NEEDS := [[&"stress", "壓力"], [&"mood", "心情"]]
## How supply work is listed in the queue instead of a cell (I7), named as in R7.
## Relief and Stamina go to a hygiene stall or sleep pod, listed by its name (006 R9).
const SUPPLY_NAMES := {&"hunger": "食物補給站", &"thirst": "水補給站"}
## What a production facility makes, by Stockpile.Kind (feature 005, R6).
const PRODUCT_NAMES := {Stockpile.Kind.FOOD: "食物", Stockpile.Kind.WATER: "水", Stockpile.Kind.MATERIALS: "材料"}
## The top controls that share the UI style (feature 012, R9), by unique name.
const STYLED := [&"TimeBarPanel", &"InfoPanel", &"DebugBarPanel", &"BuildMenu", &"ToolBar"]
## Feature 022: the launch switch that shows the debug bar in a release build.
const DEBUG_SWITCH := "--debug-tools"
## The debug bar's buttons, by unique name (001 R10, 007 R14, 008 R9).
const DEBUG_BUTTONS := [&"NextDayButton", &"AddColonistButton", &"InvincibleButton", &"AddMaterialsButton", &"TriggerEventButton"]

var clock: DayClock
var construction: Construction  # for the facility section and build job names (feature 004)
var stockpile: Stockpile  # for the resource bar (feature 005, R2)
var production: Production  # for the production section of the facility panel (feature 005, R6)
var facility_use: FacilityUse  # who uses a stall or pod, who waits (feature 006, R9)
var colony: Colony  # for the user's name (feature 006, R9)
var station: Station  # for the integrity label (feature 007, R11)

var _shown_colonist: Colonist  # the colonist in the info panel, if any
var _shown_tasks: TaskQueue  # their tasks
var _shown_signature := []  # what the task rows show now; rebuilt only when it changes
var _shown_facility := -1  # id of the blueprint or facility in the info panel, or -1
var _shown_built := false  # whether it was built when the section was last laid out
var _shown_broken := false  # whether it was broken then (feature 009, R8)
var _shown_ordered := false  # whether a repair was ordered then (feature 011, R5)


func _ready() -> void:
	%PauseButton.pressed.connect(_on_pause_pressed)
	%SlowerButton.pressed.connect(_on_slower_pressed)
	%FasterButton.pressed.connect(_on_faster_pressed)
	%NextDayButton.pressed.connect(next_day_requested.emit)
	%AddColonistButton.pressed.connect(add_colonist_requested.emit)
	%InvincibleButton.pressed.connect(invincible_toggle_requested.emit)
	%AddMaterialsButton.pressed.connect(add_materials_requested.emit)
	%TriggerEventButton.pressed.connect(trigger_event_requested.emit)
	%FacilityPause.pressed.connect(_on_pause_production_pressed)
	%InfoStatus.add_theme_color_override("font_color", Palette.WARNING)
	_put_build_menu_in_the_toolbar()
	var ui_theme := UiTheme.build()
	for unique_name in STYLED:
		get_node("%" + unique_name).theme = ui_theme
	%InfoBodyBars.label = %InfoBody
	%InfoMindBars.label = %InfoMind
	set_debug_tools(debug_tools_on(OS.is_debug_build(), OS.get_cmdline_args(), OS.get_cmdline_user_args()))


## Feature 013, R8: 建造 is the toolbar's first slot. It stays owned by this
## scene, so %BuildMenu still finds it.
func _put_build_menu_in_the_toolbar() -> void:
	var menu: Control = %BuildMenu
	var row: HBoxContainer = %ToolBar.row()
	menu.reparent(row, false)
	if menu.owner != self:
		menu.owner = self
	row.move_child(menu, 0)


func _process(_delta: float) -> void:
	refresh()
	if %InfoPanel.visible and _shown_colonist:
		_update_needs()
	if %InfoPanel.visible and _shown_tasks:
		_update_task_rows()
	if %InfoPanel.visible and _shown_facility != -1:
		_update_facility()


func refresh() -> void:
	if stockpile and construction:
		%FoodLabel.text = "食物 %d" % stockpile.amount(Stockpile.Kind.FOOD)
		%WaterLabel.text = "水 %d" % stockpile.amount(Stockpile.Kind.WATER)
		%MaterialsLabel.text = "材料 %d" % stockpile.amount(Stockpile.Kind.MATERIALS)
		%DevelopmentLabel.text = "發展 %d" % construction.development_level()
	if station:
		%IntegrityLabel.text = "完整度 %d" % station.integrity
	if clock == null:
		return
	var day_text := "第 %d 天 / %d" % [clock.day, DayClock.FINAL_DAY]
	if clock.is_finished():
		day_text += "（結束）"
	%DayLabel.text = day_text
	%ClockLabel.text = "" if clock.is_finished() else clock_text(clock.fraction_of_day())
	%SpeedLabel.text = "%.1f×" % clock.speed
	%PauseButton.text = "繼續" if clock.paused else "暫停"


## Station clock (feature 008, R11): a day is 24 hours from 00:00, cut down
## to the minute. The tiny nudge keeps 0.45 from reading 10:47 through float
## error; the clamp keeps the last instant of a day at 23:59.
static func clock_text(fraction: float) -> String:
	var minutes := mini(floori(fraction * 24 * 60 + 0.000001), 24 * 60 - 1)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Info panel: the name (feature 001, R9), the needs in two sections and an
## incapacitated mark (feature 003, R5, R10), and the tasks, each with a cancel
## button (feature 002, R8, I8).
func show_colonist(colonist: Colonist, tasks: TaskQueue = null) -> void:
	_shown_facility = -1
	%InfoTitle.text = "殖民者"
	%InfoName.text = colonist.name
	%InfoTasks.visible = true
	%FacilityBox.visible = false
	_show_needs_sections(true)
	_shown_colonist = colonist
	_update_needs()
	_shown_tasks = tasks
	_shown_signature = [null]  # force a rebuild
	_update_task_rows()
	%InfoPanel.visible = true
	%InfoPanel.reset_size()


func hide_info() -> void:
	_shown_colonist = null
	_shown_tasks = null
	_shown_facility = -1
	%InfoPanel.visible = false


## Info panel for a blueprint or facility (feature 004, R4, R8): its state
## and, where it has one, its priority as text. Cancelling, demolishing,
## repairing and changing priority are the toolbar's (feature 013, R5).
func show_facility(facility_id: int) -> void:
	var facility := construction.find(facility_id) if construction else null
	if facility == null:
		hide_info()
		return
	_shown_colonist = null
	_shown_tasks = null
	_shown_facility = facility_id
	%InfoTasks.visible = false
	%FacilityBox.visible = true
	_show_needs_sections(false)
	%InfoName.text = FacilityCatalog.display_name(facility.kind)
	_lay_out_facility(facility)
	%InfoPanel.visible = true
	%InfoPanel.reset_size()  # shrink back after a long task list


func _update_facility() -> void:
	var facility := construction.find(_shown_facility)
	if facility == null:
		hide_info()  # cancelled or demolished
		return
	if facility.built != _shown_built or facility.broken != _shown_broken \
			or facility.repair_ordered != _shown_ordered:
		_lay_out_facility(facility)
	elif facility.broken and facility.repair_ordered:
		%FacilityState.text = _repair_text(facility)
	elif facility.broken:
		pass  # nothing on it changes until a repair is ordered
	elif not facility.built:
		%FacilityState.text = _progress_text(facility)
	elif _produces(facility):
		%FacilityState.text = _production_text(facility)
		%FacilityPause.text = _pause_text(facility)
	elif _is_used(facility):
		%FacilityState.text = _use_text(facility)
	_show_priority(facility)  # the toolbar can change it at any time (013 R5)


func _lay_out_facility(facility: Facility) -> void:
	_shown_built = facility.built
	_shown_broken = facility.broken
	_shown_ordered = facility.repair_ordered
	%InfoTitle.text = "設施" if facility.built else "藍圖"
	var broken := facility.built and facility.broken
	var repairing := broken and facility.repair_ordered  # 011 R5: progress and priority
	var producing := _produces(facility) and not broken  # 009 R8: no pause or priority while broken
	if not facility.built:
		%FacilityState.text = _progress_text(facility)
	elif repairing:
		%FacilityState.text = _repair_text(facility)
	elif broken:
		%FacilityState.text = "故障"
	elif producing:
		%FacilityState.text = _production_text(facility)
	elif _is_used(facility):
		%FacilityState.text = _use_text(facility)
	else:
		%FacilityState.text = "已完工"
	%PriorityRow.visible = not facility.built or producing or repairing
	%FacilityPause.visible = producing
	if producing:
		%FacilityPause.text = _pause_text(facility)
	_show_priority(facility)
	%InfoPanel.reset_size()


## Feature 013, R5: 「優先度 N」 as read-only text, the repair's, the
## production's or the build's priority as the facility's state says.
func _show_priority(facility: Facility) -> void:
	var level := facility.priority
	if facility.built and facility.broken and facility.repair_ordered:
		level = facility.repair_priority
	elif facility.built:
		level = facility.production_priority
	%PriorityLabel.text = "優先度 %d" % level


## A finished facility that makes something (feature 005, R6).
func _produces(facility: Facility) -> bool:
	return facility.built and production != null and FacilityCatalog.product_of(facility.kind) != -1


## A finished hygiene stall or sleep pod (feature 006, R9).
func _is_used(facility: Facility) -> bool:
	return facility.built and facility_use != null and FacilityCatalog.serves(facility.kind) != &""


## Who is using it and how many wait by it (006 R9).
func _use_text(facility: Facility) -> String:
	var user_id := facility_use.user_of(facility.id)
	var user := "無"
	if user_id != FacilityUse.NO_ONE:
		user = "?"
		if colony:
			for colonist in colony.colonists:
				if colonist.id == user_id:
					user = colonist.name
	return "使用中：%s · 排隊 %d 人" % [user, facility_use.line_length(facility.id)]


func _production_text(facility: Facility) -> String:
	var text := "生產 %s · 進度 %d%%" % [
		PRODUCT_NAMES[FacilityCatalog.product_of(facility.kind)],
		floori(production.progress_of(facility.id) * 100.0)]
	if facility.paused:
		text += "（已暫停）"
	return text


func _pause_text(facility: Facility) -> String:
	return "恢復生產" if facility.paused else "暫停生產"


func _on_pause_production_pressed() -> void:
	var facility := construction.find(_shown_facility) if construction else null
	if facility:
		facility_pause_requested.emit(_shown_facility, not facility.paused)


## Feature 011, R5: how far the repair has come.
func _repair_text(facility: Facility) -> String:
	var progress := production.repair_progress_of(facility.id) if production else 0.0
	return "修理中 %d%%" % floori(progress * 100.0)


func _progress_text(facility: Facility) -> String:
	return "建造中 %d%%" % floori(construction.progress_of(facility.id) * 100.0)


## The task rows as plain text, one line each (for tests and debugging).
func info_tasks_text() -> String:
	var lines: Array[String] = []
	for label in %InfoTasks.find_children("*", "Label", true, false):
		lines.append(label.text)
	return "\n".join(lines)


## The colonist's needs and incapacitated mark (feature 003) belong to the
## colonist view only; a blueprint or facility (feature 004) hides them, and
## the need bars beside them (feature 012).
func _show_needs_sections(shown: bool) -> void:
	for section in [%InfoBodyTitle, %InfoBodyRow, %InfoBody, %InfoMindTitle, %InfoMindRow, %InfoMind]:
		section.visible = shown
	if not shown:
		%InfoStatus.visible = false


func _update_needs() -> void:
	%InfoBody.text = _needs_text(_shown_colonist.physiology, BODY_NEEDS)
	%InfoMind.text = _needs_text(_shown_colonist.psychology, MIND_NEEDS)
	%InfoBodyBars.set_rows(_needs_rows(_shown_colonist.physiology, BODY_NEEDS))
	%InfoMindBars.set_rows(_needs_rows(_shown_colonist.psychology, MIND_NEEDS))
	%InfoStatus.visible = _shown_colonist.incapacitated


func _needs_text(source: Object, needs: Array) -> String:
	var lines: Array[String] = []
	for need in needs:
		lines.append("%s %d" % [need[1], _shown_value(source.get(need[0]), need[0])])
	return "\n".join(lines)


## One bar per line of _needs_text(), red when in the warning range (012 R8).
func _needs_rows(source: Object, needs: Array) -> Array:
	var rows := []
	for need in needs:
		var value: float = source.get(need[0])
		rows.append({value = value, warning = NeedBars.is_warning(need[0], value)})
	return rows


## Rounded, except that a line the game acts on is shown only once really
## crossed: 0 and 100 are where a colonist breaks down (R8), and under 30 a need
## counts as low (R4, R6), so 29.6 shows 29, not 30. Likewise stress warns
## above 70 (012 R8), so 70.4 shows 71: the number never reads 70 beside a warning.
func _shown_value(value: float, need: StringName = &"") -> int:
	var shown := roundi(value)
	if shown == 0 and value > 0.0:
		return 1
	if shown == 100 and value < 100.0:
		return 99
	if shown == int(Physiology.LOW) and value < Physiology.LOW:
		return shown - 1
	if need == &"stress" and shown == int(NeedBars.STRESS_WARN) and value > NeedBars.STRESS_WARN:
		return shown + 1
	return shown


func _update_task_rows() -> void:
	var signature := _signature(_shown_tasks)
	if signature == _shown_signature:
		return  # rebuilding every frame would swap the buttons out from under the mouse
	_shown_signature = signature
	for child in %InfoTasks.get_children():
		%InfoTasks.remove_child(child)
		child.queue_free()
	if _shown_tasks == null:
		return
	if _shown_colonist and _shown_colonist.incapacitated:
		# Every task was cancelled and they cannot move: not wandering (R8, R10).
		_add_label("正在做：無（失能）")
		_add_label("排隊：無")
		return
	if _shown_tasks.current:
		_add_label("正在做：")
		_add_task_row(_shown_tasks.current)
	else:
		_add_label("正在做：閒晃")
	var waiting := _shown_tasks.queued()
	if waiting.is_empty():
		_add_label("排隊：無")
		return
	_add_label("排隊：")
	for task in waiting:
		_add_task_row(task)


func _signature(tasks: TaskQueue) -> Array:
	var ids := [_shown_colonist != null and _shown_colonist.incapacitated]
	if tasks:
		ids.append(tasks.current.id if tasks.current else -1)
		if tasks.current:
			ids.append(tasks.current.priority)  # a build job's priority can change (feature 004, R4)
		for task in tasks.queued():
			ids.append(task.id)
	return ids


func _add_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", TASK_FONT_SIZE)
	%InfoTasks.add_child(label)
	return label


func _add_task_row(task: Assignment) -> void:
	var row := HBoxContainer.new()
	%InfoTasks.add_child(row)
	var label := Label.new()
	var what := "(%d, %d)" % [task.cell.x, task.cell.y]
	if task.use_facility_id != Assignment.NO_FACILITY:
		# A hygiene stall or sleep pod, by its name (006 R9).
		var used := construction.find(task.use_facility_id) if construction else null
		what = "前往%s" % (FacilityCatalog.display_name(used.kind) if used else "設施")
	elif task.need != &"":
		what = "前往%s" % SUPPLY_NAMES[task.need]
	label.text = "  %s · 優先度 %d" % [what, task.priority]
	label.add_theme_font_size_override("font_size", TASK_FONT_SIZE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if task.mending:
		# Mending a crack is managed on the map with the toolbar, no 取消 here (feature 021, R9).
		label.text = "  修補地板 · 優先度 %d" % task.priority
		return
	if task.repairing:
		# Repair jobs are managed on the facility, like build jobs (feature 011, R5).
		var broken := construction.find(task.facility_id) if construction else null
		var broken_name := FacilityCatalog.display_name(broken.kind) if broken else "設施"
		label.text = "  修理 %s · 優先度 %d" % [broken_name, task.priority]
		return
	if task.producing:
		# Production jobs are managed on the facility too (feature 005, R6).
		var maker := construction.find(task.facility_id) if construction else null
		var maker_name := FacilityCatalog.display_name(maker.kind) if maker else "設施"
		label.text = "  生產 %s · 優先度 %d" % [maker_name, task.priority]
		return
	if task.is_build():
		# Build jobs are managed on the blueprint, not here (feature 004, R8, I4).
		var facility := construction.find(task.facility_id) if construction else null
		var facility_name := FacilityCatalog.display_name(facility.kind) if facility else "設施"
		label.text = "  建造 %s · 優先度 %d" % [facility_name, task.priority]
		return
	var cancel := Button.new()
	cancel.text = "取消"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(cancel_task_requested.emit.bind(task.id))
	row.add_child(cancel)


func _on_pause_pressed() -> void:
	clock.paused = not clock.paused
	refresh()


func _on_slower_pressed() -> void:
	clock.slow_down()
	refresh()


func _on_faster_pressed() -> void:
	clock.speed_up()
	refresh()


## Debug (feature 007, R14): whether the 無敵 button shows on or off.
func show_invincible(on: bool) -> void:
	%InvincibleButton.text = "無敵：開" if on else "無敵：關"


## Feature 022 (R1-R4): the debug bar shows in the editor, under GUT and in a
## debug export; a release export shows it only when launched with
## DEBUG_SWITCH, before or after `--`. The engine takes -d and --debug itself.
static func debug_tools_on(debug_build: bool, args: PackedStringArray, user_args: PackedStringArray) -> bool:
	return debug_build or args.has(DEBUG_SWITCH) or user_args.has(DEBUG_SWITCH)


## Feature 022: shows or hides the debug bar. Hidden, its buttons are also
## disabled, so they cannot be pressed (R1).
func set_debug_tools(on: bool) -> void:
	%DebugBarPanel.visible = on
	for unique_name in DEBUG_BUTTONS:
		(get_node("%" + unique_name) as BaseButton).disabled = not on
