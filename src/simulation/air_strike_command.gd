class_name AirStrikeCommand
extends Command
## Bevel: roep een luchtaanval op deze plek op.

var team: Entity.Team
var goal: Vector2i
## Met boordwapens in plaats van bommen.
var is_strafing: bool


func _init(for_team: Entity.Team, at_cell: Vector2i, with_guns: bool = false) -> void:
	super([])
	team = for_team
	goal = at_cell
	is_strafing = with_guns
