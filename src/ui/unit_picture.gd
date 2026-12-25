class_name UnitPicture
extends Control
## Ingelijst plaatje van een unit of gebouw, voor de informatie over de selectie.

const SIZE: Vector2 = Vector2(136, 96)

var type: ProductType


func _init() -> void:
	custom_minimum_size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_type(product: ProductType) -> void:
	type = product
	queue_redraw()


func _draw() -> void:
	if type != null:
		CardArt.draw_picture(self, Rect2(Vector2.ZERO, size).grow(-2.0), type)
