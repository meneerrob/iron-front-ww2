class_name MissionResult
extends RefCounted
## Wat een overwinning opleverde, voor het eindscherm.

var level: Difficulty.Level
var extras: int = 0
var extra_count: int = 0
var best_seconds: float = 0.0
var is_fastest: bool = false


## Bewaart de overwinning. Geeft null voor een gevecht dat niet meetelt, zoals de testkaart.
static func save(
	scenario: Scenario, objectives: Array[Objective], seconds: float
) -> MissionResult:
	if scenario.get_key().is_empty():
		return null
	var result: MissionResult = MissionResult.new()
	result.level = scenario.difficulty
	for goal: Objective in objectives:
		if goal.is_extra():
			result.extra_count += 1
			result.extras += int(goal.is_done)
	result.is_fastest = MissionRecords.add(
		scenario.get_key(), result.level, seconds, result.extras
	)
	var record: Dictionary = MissionRecords.get_record(scenario.get_key(), result.level)
	result.best_seconds = record.get("seconds", seconds)
	return result
