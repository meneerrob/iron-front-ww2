class_name Wind
extends RefCounted
## Deelt per soort begroeiing één materiaal, zodat het tekenen gebundeld blijft.

const SHADER: Shader = preload("res://src/world/wind.gdshader")
## Onder het anker ligt nog de voetafdruk en een rand, zie structure() in render_all.py.
const MARGIN: float = 24.0

static var _materials: Dictionary[Vector2, ShaderMaterial] = {}


## Strength is de uitslag van de top in pixels van de afbeelding.
static func get_material(strength: float, foot: float) -> ShaderMaterial:
	var key: Vector2 = Vector2(strength, foot)
	if not _materials.has(key):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter("strength", strength)
		made.set_shader_parameter("foot", foot)
		_materials[key] = made
	return _materials[key]


## Waar de stam in de afbeelding de grond raakt, van 0 (boven) tot 1.
static func get_foot(anchor: Vector2, footprint: Vector2i) -> float:
	var ground: float = (footprint.x + footprint.y) * IsoMath.HALF_TILE.y
	return (anchor.y + ground * 0.5) / (anchor.y + ground + MARGIN)
