class_name ProductionCommand
extends Command
## Bevel: begin met produceren, of annuleer.

var team: Entity.Team
var type: ProductType
var is_cancel: bool


func _init(for_team: Entity.Team, product: ProductType, cancel: bool = false) -> void:
	super([])
	team = for_team
	type = product
	is_cancel = cancel
