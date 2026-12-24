class_name RallyCommand
extends Command
## Bevel: laat nieuwe units van een soort vanzelf naar deze cel gaan.

var team: Entity.Team
var category: ProductType.Category
var goal: Vector2i


func _init(for_team: Entity.Team, of_category: ProductType.Category, to_cell: Vector2i) -> void:
	super([])
	team = for_team
	category = of_category
	goal = to_cell
