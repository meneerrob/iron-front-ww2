class_name Art
extends RefCounted
## Afspraken over sprites. Ze zijn op dubbele grootte gerenderd, zodat ze ook
## ingezoomd en op Retina-schermen scherp zijn. Ankers en maten in de data zijn
## in pixels op enkele grootte.

const SCALE: float = 0.5
## Sprite sheets met richtingen en animaties hebben altijd zoveel kolommen.
const COLUMNS: int = 8


## Sprite waarvan de anchor op de positie van de node ligt.
static func create_sheet_sprite(texture: Texture2D, frame_count: int, anchor: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.hframes = COLUMNS
	sprite.vframes = ceili(float(frame_count) / COLUMNS)
	sprite.centered = false
	sprite.scale = Vector2.ONE * SCALE
	sprite.offset = -anchor / SCALE
	return sprite
