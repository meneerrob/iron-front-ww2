class_name ObstacleView
extends Node2D
## Tekent een obstakel in stroken, zodat units er correct voor en achter staan.


func setup(obstacle: Obstacle) -> void:
	position = StripSprites.get_corner(obstacle.cell)
	var type: ObstacleType = obstacle.type
	StripSprites.add_to(self, type.texture, type.anchor, type.footprint)
