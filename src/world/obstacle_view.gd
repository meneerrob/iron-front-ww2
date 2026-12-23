class_name ObstacleView
extends Node2D
## Tekent een obstakel in stroken, zodat units er correct voor en achter staan.


func setup(obstacle: Obstacle) -> void:
	y_sort_enabled = true
	position = IsoMath.cell_to_screen(Vector2(obstacle.cell) - Vector2(0.5, 0.5))
	for strip: int in range(DepthStrips.count(obstacle.type.footprint)):
		add_child(_create_strip(obstacle.type, strip))


func _create_strip(type: ObstacleType, strip: int) -> Sprite2D:
	var texture_size: Vector2 = type.texture.get_size()
	var left: float = type.anchor.x + DepthStrips.left_edge(type.footprint, strip)
	var right: float = left + IsoMath.HALF_TILE.x
	# De buitenste stroken nemen delen mee die buiten de voetafdruk steken.
	if strip == 0:
		left = 0.0
	if strip == DepthStrips.count(type.footprint) - 1:
		right = texture_size.x

	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = type.texture
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(left, 0.0, right - left, texture_size.y)
	# Godot sorteert op position.y; de offset zet het beeld terug op zijn plek.
	sprite.position.y = DepthStrips.sort_y(type.footprint, strip)
	sprite.offset = Vector2(left - type.anchor.x, -type.anchor.y - sprite.position.y)
	return sprite
