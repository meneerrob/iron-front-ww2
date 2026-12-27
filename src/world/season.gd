class_name Season
extends RefCounted
## In de herfst en de winter hebben bomen, grond en in de sneeuw ook gebouwen een eigen
## afbeelding. Die heeft dezelfde naam, maat en hetzelfde anker, in een map per seizoen.
## Alleen beeld.

enum Kind { SUMMER, AUTUMN, WINTER }

const SPRITES: String = "res://assets/sprites/"
const FOLDERS: Dictionary[Kind, String] = {Kind.AUTUMN: "autumn/", Kind.WINTER: "snow/"}

## Geldt voor het gevecht dat nu in beeld is.
static var current: Kind = Kind.SUMMER

static var _found: Dictionary[Texture2D, Texture2D] = {}


static func change_to(kind: Kind) -> void:
	if kind != current:
		_found.clear()
	current = kind


static func is_autumn() -> bool:
	return current == Kind.AUTUMN


static func is_winter() -> bool:
	return current == Kind.WINTER


## De afbeelding die bij het seizoen past; zonder eigen versie de gewone.
static func dress(texture: Texture2D) -> Texture2D:
	if current == Kind.SUMMER or texture == null:
		return texture
	if not _found.has(texture):
		var path: String = SPRITES + FOLDERS[current] + texture.resource_path.trim_prefix(SPRITES)
		_found[texture] = load(path) as Texture2D if ResourceLoader.exists(path) else texture
	return _found[texture]
