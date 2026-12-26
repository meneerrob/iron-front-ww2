class_name Season
extends RefCounted
## In de winter hebben gebouwen, bomen en grond een besneeuwde afbeelding. Die heeft
## dezelfde naam, maat en hetzelfde anker, in de map snow. Alleen beeld.

const SPRITES: String = "res://assets/sprites/"
const SNOW: String = SPRITES + "snow/"

## Geldt voor het gevecht dat nu in beeld is.
static var is_winter: bool = false

static var _found: Dictionary[Texture2D, Texture2D] = {}


## De afbeelding die bij het seizoen past; zonder besneeuwde versie de gewone.
static func dress(texture: Texture2D) -> Texture2D:
	if not is_winter or texture == null:
		return texture
	if not _found.has(texture):
		var path: String = SNOW + texture.resource_path.trim_prefix(SPRITES)
		_found[texture] = load(path) as Texture2D if ResourceLoader.exists(path) else texture
	return _found[texture]
