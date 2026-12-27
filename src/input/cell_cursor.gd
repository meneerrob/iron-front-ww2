class_name CellCursor
extends Node2D
## Meldt welke cel onder de muis ligt.

signal hovered_cell_changed(cell: Vector2i)

var hovered_cell: Vector2i = Vector2i.MIN


# Elke frame, omdat de cel ook verandert als de camera beweegt en de muis niet.
func _process(_delta: float) -> void:
	var cell: Vector2i = IsoMath.screen_to_ground_id(get_global_mouse_position())
	if cell != hovered_cell:
		hovered_cell = cell
		hovered_cell_changed.emit(cell)
