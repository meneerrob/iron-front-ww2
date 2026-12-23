class_name PathFinder
extends RefCounted
## Zoekt routes over de kaart met A*.

var _grid: AStarGrid2D = AStarGrid2D.new()


func _init(map: MapData) -> void:
	_grid.region = Rect2i(Vector2i.ZERO, map.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for y: int in range(map.size.y):
		for x: int in range(map.size.x):
			var cell: Vector2i = Vector2i(x, y)
			_grid.set_point_solid(cell, not map.is_walkable(cell))
			_grid.set_point_weight_scale(cell, map.get_terrain(cell).movement_cost)


## Route zonder de startcel. Is het doel onbereikbaar, dan eindigt de route zo
## dicht mogelijk erbij. De cellen in avoid gelden alleen voor deze zoektocht.
func find_path(from: Vector2i, to: Vector2i, avoid: Array[Vector2i] = []) -> Array[Vector2i]:
	var temporary: Array[Vector2i] = []
	for cell: Vector2i in avoid:
		if cell != from and not _grid.is_point_solid(cell):
			_grid.set_point_solid(cell, true)
			temporary.append(cell)
	var path: Array[Vector2i] = _grid.get_id_path(from, to, true)
	for cell: Vector2i in temporary:
		_grid.set_point_solid(cell, false)
	if not path.is_empty() and path[0] == from:
		path.remove_at(0)
	return path
