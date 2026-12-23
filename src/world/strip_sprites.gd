class_name StripSprites
extends RefCounted
## Maakt van één afbeelding losse stroken met elk een eigen diepte. Zie DepthStrips.


## Anchor is de pixel die op de achterste hoek van de voetafdruk ligt.
static func add_to(
	parent: Node2D, texture: Texture2D, anchor: Vector2, footprint: Vector2i
) -> void:
	parent.y_sort_enabled = true
	for strip: int in range(DepthStrips.count(footprint)):
		parent.add_child(_create(texture, anchor, footprint, strip))


## Schermpositie van de achterste hoek van een voetafdruk.
static func get_corner(cell: Vector2i) -> Vector2:
	return IsoMath.cell_to_screen(Vector2(cell) - Vector2(0.5, 0.5))


static func _create(
	texture: Texture2D, anchor: Vector2, footprint: Vector2i, strip: int
) -> Sprite2D:
	var texture_size: Vector2 = texture.get_size()
	var left: float = anchor.x + DepthStrips.left_edge(footprint, strip)
	var right: float = left + IsoMath.HALF_TILE.x
	# De buitenste stroken nemen delen mee die buiten de voetafdruk steken.
	if strip == 0:
		left = 0.0
	if strip == DepthStrips.count(footprint) - 1:
		right = texture_size.x

	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(left, 0.0, right - left, texture_size.y)
	# Godot sorteert op position.y; de offset zet het beeld terug op zijn plek.
	sprite.position.y = DepthStrips.sort_y(footprint, strip)
	sprite.offset = Vector2(left - anchor.x, -anchor.y - sprite.position.y)
	return sprite
