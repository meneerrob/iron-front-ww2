class_name AirStrikeCommand
extends Command
## Bevel: roep een luchtaanval op deze plek op.

var team: Entity.Team
var goal: Vector2i


func _init(for_team: Entity.Team, at_cell: Vector2i) -> void:
	super([])
	team = for_team
	goal = at_cell
