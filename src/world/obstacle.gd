class_name Obstacle
extends RefCounted
## Een geplaatst obstakel. De cel is de achterste cel van de voetafdruk.

var type: ObstacleType
var cell: Vector2i


func _init(obstacle_type: ObstacleType, at_cell: Vector2i) -> void:
	type = obstacle_type
	cell = at_cell


func get_area() -> Rect2i:
	return Rect2i(cell, type.footprint)
