class_name StopCommand
extends Command
## Bevel: laat alles vallen en blijf staan. Met is_holding gaan de units daarna ook niet
## achter een aanvaller aan.

var is_holding: bool


func _init(for_units: Array[Unit], hold_position: bool = false) -> void:
	super(for_units)
	is_holding = hold_position
