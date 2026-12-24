extends GutTest

# A5 of docs/specs/features/007-crisis-ending.md: failure conditions (R7), the
# win (R8) and what the summary keeps (R9).

const F1 := FailureCondition.Reason.STATION_DESTROYED
const F2 := FailureCondition.Reason.COLONISTS_COLLAPSED

var station: Station
var colony: Colony
var clock: DayClock
var construction: Construction


func before_each():
	station = Station.new()
	colony = Colony.new()  # three colonists
	clock = DayClock.new()
	var grid := StationGrid.new(Vector2i(3, 3))
	construction = Construction.new(grid, AssignmentBoard.new(grid))


func _incapacitate_all() -> void:
	for colonist in colony.colonists:
		colonist.incapacitated = true


## Takes a colonist out as feature 003 does when they die, keeping their snapshot.
func _die(colonist: Colonist) -> Dictionary:
	colonist.incapacitated = true
	var snapshot := FailureCondition.snapshot_of(colonist, true)
	colony.remove_colonist(colonist.id)
	return snapshot


# --- FailureCondition (R7) ---

func test_nothing_fails_at_the_start():
	assert_eq(FailureCondition.check(station, colony), {})


func test_a_destroyed_station_is_f1_with_its_integrity():
	station.damage(100)
	var result := FailureCondition.check(station, colony)
	assert_eq(result.reason, F1)
	assert_eq(result.integrity, 0)
	assert_eq(result.colonists.size(), 3)


func test_everyone_incapacitated_is_f2():
	_incapacitate_all()
	assert_eq(FailureCondition.check(station, colony).reason, F2)


func test_one_colonist_still_able_to_work_is_no_failure():
	colony.colonists[0].incapacitated = true
	colony.colonists[1].incapacitated = true
	assert_eq(FailureCondition.check(station, colony), {})


func test_everyone_dead_is_f2():
	var fallen: Array[Dictionary] = []
	for colonist in colony.colonists.duplicate():
		fallen.append(_die(colonist))
	assert_eq(colony.colonists.size(), 0)
	assert_eq(FailureCondition.check(station, colony, fallen).reason, F2)


func test_f1_comes_before_f2_when_both_hold():
	station.damage(100)
	_incapacitate_all()
	assert_eq(FailureCondition.check(station, colony).reason, F1)


func test_f2_keeps_every_colonist_dead_or_alive_with_all_seven_needs():
	var first := colony.colonists[0]
	first.physiology.hunger = 0.0
	first.physiology.thirst = 0.0
	var fallen: Array[Dictionary] = [_die(first)]
	_incapacitate_all()
	colony.colonists[0].physiology.relief = 0.0
	var result := FailureCondition.check(station, colony, fallen)
	assert_eq(result.reason, F2)
	assert_eq(result.colonists.size(), 3)
	assert_eq(result.colonists[0].id, first.id, "listed by id")
	assert_eq(result.colonists[0].name, first.name)
	assert_true(result.colonists[0].dead)
	assert_eq(result.colonists[0].body.hunger, 0.0)
	assert_false(result.colonists[1].dead)
	assert_true(result.colonists[1].incapacitated)
	assert_eq(result.colonists[1].body.relief, 0.0)
	for c in result.colonists:
		assert_eq(c.body.keys(), [&"hunger", &"thirst", &"body_temp", &"relief", &"stamina"])
		assert_eq(c.mind.keys(), [&"stress", &"mood"])


# --- Summary.judge (R7, R8) ---

func test_no_summary_while_the_run_goes_on():
	clock.advance(DayClock.SECONDS_PER_DAY * 10)
	assert_null(Summary.judge(clock, station, colony, construction))


func test_reaching_day_thirty_is_not_yet_a_win():
	for i in DayClock.FINAL_DAY - 1:
		clock.skip_day()
	clock.advance(DayClock.SECONDS_PER_DAY * 0.99)
	assert_eq(clock.day, 30)
	assert_false(clock.is_finished())
	assert_null(Summary.judge(clock, station, colony, construction))


func test_after_day_thirty_with_no_failure_the_run_is_won():
	for i in DayClock.FINAL_DAY:
		clock.skip_day()
	assert_true(clock.is_finished())
	var summary := Summary.judge(clock, station, colony, construction)
	assert_true(summary.won)
	assert_eq(summary.reason, FailureCondition.Reason.NONE)
	assert_eq(summary.days_survived, 30)
	assert_eq(summary.headline(), "勝利：撐過 30 天")


func test_a_failure_on_the_last_day_is_still_a_loss():
	for i in DayClock.FINAL_DAY:
		clock.skip_day()
	station.damage(100)
	var summary := Summary.judge(clock, station, colony, construction)
	assert_false(summary.won)
	assert_eq(summary.reason, F1)


func test_a_station_loss_summary():
	for i in 9:
		clock.skip_day()
	station.damage(100)
	var summary := Summary.judge(clock, station, colony, construction)
	assert_false(summary.won)
	assert_eq(summary.headline(), "失敗：太空站毀損")
	assert_eq(summary.day_ended, 10)
	assert_eq(summary.days_survived, 9)
	assert_eq(summary.stat_lines(), ["存活天數：9 天（第 10 天結束）", "發展水準：0", "完整度：0"] as Array[String])
	assert_eq(summary.colonist_lines().size(), 0, "colonists are shown only when they collapsed")


func test_a_colonist_collapse_summary_lists_each_colonist():
	var dead := colony.colonists[0]
	var fallen: Array[Dictionary] = [_die(dead)]
	_incapacitate_all()
	var summary := Summary.judge(clock, station, colony, construction, fallen)
	assert_eq(summary.headline(), "失敗：殖民者崩潰")
	var lines := summary.colonist_lines()
	assert_eq(lines.size(), 3)
	assert_eq(lines[0], "%s（死亡）　生理 吃 100 喝 100 體溫 100 排泄 100 體力 100　心理 壓力 0 心情 100" % dead.name)
	assert_string_contains(lines[1], "（失能）")


func test_development_level_comes_from_construction():
	var grid := StationGrid.new(Vector2i(8, 8))
	grid.add_room_rect(Rect2i(1, 1, 6, 6))
	var board := AssignmentBoard.new(grid)
	construction = Construction.new(grid, board)
	var walker := Wanderer.new(grid, Vector2i(1, 1))
	board.register(1, walker)
	var shield := construction.place(FacilityCatalog.Kind.SHIELD, Vector2i(3, 3))
	construction.assign_builders()
	for i in 400:
		walker.advance(0.5)
		construction.advance(0.5)
		construction.assign_builders()
	assert_true(shield.built)
	station.damage(100)
	assert_eq(Summary.judge(clock, station, colony, construction).development_level, 10)  # the shield's cost (023 R3)
