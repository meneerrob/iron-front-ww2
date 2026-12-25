class_name ArtilleryCommand
extends Command
## Bevel: laat de houwitsers op deze plek schieten.

var team: Entity.Team
var goal: Vector2i


func _init(for_team: Entity.Team, at_cell: Vector2i) -> void:
	super([])
	team = for_team
	goal = at_cell
