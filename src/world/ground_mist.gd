class_name GroundMist
extends Node
## Lage mist tussen de bomen: één strook per rij cellen, die meesorteert op diepte.
## Lichtflitsen kleuren de mist eromheen kort oranje.

const SHADER: Shader = preload("res://src/world/ground_mist.gdshader")
const NOISE: Texture2D = preload("res://assets/sprites/noise_soft.png")
## Gelijk aan MAX_LIGHTS in de shader.
const MAX_LIGHTS: int = 8
## De mist gloeit wat ruimer en langer na dan de flits zelf.
const RADIUS_FACTOR: float = 1.15
const TIME_FACTOR: float = 1.6

var _material: ShaderMaterial
var _lights: Array[Light] = []


func setup(map_size: Vector2i, mood: Mood, layer: Node2D) -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("noise", NOISE)
	_material.set_shader_parameter("mist_color", mood.fog_color)
	_material.set_shader_parameter("density", mood.ground_mist)
	for row: int in range(map_size.x + map_size.y - 1):
		var band: MistBand = MistBand.new()
		band.setup(row, map_size)
		band.material = _material
		layer.add_child(band)


func add_light(at: Vector2, radius: float, seconds: float, strength: float) -> void:
	var light: Light = Light.new()
	light.at = at
	light.radius = radius * RADIUS_FACTOR
	light.seconds = seconds * TIME_FACTOR
	light.strength = strength
	_lights.append(light)
	# Bij te veel tegelijk vervalt de zwakste.
	if _lights.size() > MAX_LIGHTS:
		_lights.sort_custom(
			func(a: Light, b: Light) -> bool: return a.get_strength() > b.get_strength()
		)
		_lights.resize(MAX_LIGHTS)


func get_light_count() -> int:
	return _lights.size()


func advance(delta: float) -> void:
	if _lights.is_empty():
		return
	for light: Light in _lights:
		light.elapsed += delta
	_lights = _lights.filter(func(light: Light) -> bool: return light.elapsed < light.seconds)
	var values: PackedVector4Array = PackedVector4Array()
	for light: Light in _lights:
		values.append(Vector4(light.at.x, light.at.y, light.radius, light.get_strength()))
	values.resize(MAX_LIGHTS)
	_material.set_shader_parameter("lights", values)
	_material.set_shader_parameter("light_count", _lights.size())


func _process(delta: float) -> void:
	advance(delta)


class Light:
	extends RefCounted

	var at: Vector2
	var radius: float
	var seconds: float
	var strength: float
	var elapsed: float = 0.0

	func get_strength() -> float:
		return strength * pow(maxf(0.0, 1.0 - elapsed / seconds), 1.6)
