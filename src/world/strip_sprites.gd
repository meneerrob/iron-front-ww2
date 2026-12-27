class_name StripSprites
extends RefCounted
## Maakt van één afbeelding losse stroken met elk een eigen diepte. Zie DepthStrips.


## Anchor is de plek die op de achterste hoek van de voetafdruk ligt.
static func add_to(
	parent: Node2D, texture: Texture2D, anchor: Vector2, footprint: Vector2i,
	depths: PackedFloat32Array = PackedFloat32Array()
) -> void:
	texture = Season.dress(texture)
	if footprint == Vector2i.ONE:
		# Beide stroken sorteren op dezelfde hoogte, dus één sprite is genoeg.
		var sprite: Sprite2D = _create(texture, anchor, footprint, 0, depths)
		sprite.region_enabled = false
		parent.add_child(sprite)
		return
	parent.y_sort_enabled = true
	for strip: int in range(DepthStrips.count(footprint)):
		parent.add_child(_create(texture, anchor, footprint, strip, depths))


## Eén sprite die op het midden van een vierkante voetafdruk sorteert.
static func add_whole(
	parent: Node2D, texture: Texture2D, anchor: Vector2, footprint: Vector2i
) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = Season.dress(texture)
	sprite.centered = false
	sprite.scale = Vector2.ONE * Art.SCALE
	sprite.position.y = (footprint.x + footprint.y) * IsoMath.HALF_TILE.y * 0.5
	sprite.offset = (-anchor - sprite.position) / Art.SCALE
	parent.add_child(sprite)
	return sprite


## Losse schaduw voor de grondlaag. Schaduwen zijn op enkele grootte gerenderd.
static func create_shadow(
	texture: Texture2D, anchor: Vector2, cell: Vector2i, footprint: Vector2i = Vector2i.ONE
) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = Season.dress(texture)
	sprite.centered = false
	sprite.offset = -anchor
	sprite.position = get_corner(cell, footprint)
	return sprite


## Schermpositie van de achterste hoek van een voetafdruk. Op een heuvel telt de hoogte van
## het midden, want een gebouw staat overal even hoog.
static func get_corner(cell: Vector2i, footprint: Vector2i = Vector2i.ONE) -> Vector2:
	var middle: Vector2 = Vector2(cell) + Vector2(footprint - Vector2i.ONE) * 0.5
	var lift: Vector2 = IsoMath.ground_to_screen(middle) - IsoMath.cell_to_screen(middle)
	return IsoMath.cell_to_screen(Vector2(cell) - Vector2(0.5, 0.5)) + lift


static func _create(
	texture: Texture2D, anchor: Vector2, footprint: Vector2i, strip: int, depths: PackedFloat32Array
) -> Sprite2D:
	var size: Vector2 = texture.get_size() * Art.SCALE
	var left: float = anchor.x + DepthStrips.left_edge(footprint, strip)
	var right: float = left + IsoMath.HALF_TILE.x
	# De buitenste stroken nemen delen mee die buiten de voetafdruk steken.
	if strip == 0:
		left = 0.0
	if strip == DepthStrips.count(footprint) - 1:
		right = size.x

	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(
		Vector2(left, 0.0) / Art.SCALE, Vector2(right - left, size.y) / Art.SCALE
	)
	sprite.scale = Vector2.ONE * Art.SCALE
	# Godot sorteert op position.y; de offset zet het beeld terug op zijn plek.
	sprite.position.y = (
		DepthStrips.sort_y(footprint, strip) if depths.is_empty() else depths[strip]
	)
	sprite.offset = Vector2(left - anchor.x, -anchor.y - sprite.position.y) / Art.SCALE
	return sprite
