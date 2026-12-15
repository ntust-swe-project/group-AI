class_name Summary
extends RefCounted

## How a run ended and what the summary screen shows (feature 007, R7-R9).
## Pure logic: the screen only lays out the lines given here.

const REASON_NAMES := {
	FailureCondition.Reason.STATION_DESTROYED: "太空站毀損",
	FailureCondition.Reason.COLONISTS_COLLAPSED: "殖民者崩潰",
}
const NEED_NAMES := {
	&"hunger": "吃", &"thirst": "喝", &"body_temp": "體溫", &"relief": "排泄", &"stamina": "體力",
	&"stress": "壓力", &"mood": "心情",
}

var won := false
var reason := FailureCondition.Reason.NONE
var day_ended := 1  # the day the run ended on
var days_survived := 0  # days fully passed: all 30 on a win
var development_level := 0
var integrity := 0
## Colonist snapshots (FailureCondition.snapshot_of); only kept when the
## colonists collapsed: the score leaves them out, but a loss must show why (S2).
var colonists: Array[Dictionary] = []


## The ending now, or null while the run goes on. A failure condition ends it
## at once (R7), even on the last day; otherwise it is won once day 30 has
## fully passed (R8). `fallen` are the snapshots of colonists who died.
## Bring the last waves first (Crisis.flush) so a win is judged on them too.
static func judge(clock: DayClock, station: Station, colony: Colony, construction: Construction,
		fallen: Array[Dictionary] = []) -> Summary:
	var failure := FailureCondition.check(station, colony, fallen)
	if failure.is_empty() and not clock.is_finished():
		return null
	var summary := Summary.new()
	summary.won = failure.is_empty()
	summary.day_ended = clock.day
	summary.days_survived = DayClock.FINAL_DAY if summary.won else clock.day - 1
	summary.development_level = construction.development_level()
	summary.integrity = station.integrity
	if not summary.won:
		summary.reason = failure.reason
		if failure.reason == FailureCondition.Reason.COLONISTS_COLLAPSED:
			summary.colonists = failure.colonists
	return summary


func headline() -> String:
	if won:
		return "勝利：撐過 %d 天" % DayClock.FINAL_DAY
	return "失敗：" + REASON_NAMES[reason]


## The numbers, one per line: days survived, development and integrity (Q7).
func stat_lines() -> Array[String]:
	var days := "存活天數：%d 天" % days_survived
	if not won:
		days += "（第 %d 天結束）" % day_ended
	return [days, "發展水準：%d" % development_level, "完整度：%d" % integrity] as Array[String]


## One line per colonist when they collapsed, body and mind apart (SC2).
func colonist_lines() -> Array[String]:
	var lines: Array[String] = []
	for c in colonists:
		var state := "死亡" if c.dead else ("失能" if c.incapacitated else "可工作")
		lines.append("%s（%s）　生理 %s　心理 %s" % [c.name, state, _needs_text(c.body), _needs_text(c.mind)])
	return lines


static func _needs_text(values: Dictionary) -> String:
	var parts: Array[String] = []
	for need in values:
		parts.append("%s %d" % [NEED_NAMES[need], roundi(values[need])])
	return " ".join(parts)
