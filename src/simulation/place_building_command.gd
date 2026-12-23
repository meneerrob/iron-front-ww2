class_name PlaceBuildingCommand
extends Command
## Bevel: zet het gebouw dat klaar is op deze cel.

var team: Entity.Team
var cell: Vector2i


func _init(for_team: Entity.Team, at_cell: Vector2i) -> void:
	super([])
	team = for_team
	cell = at_cell
