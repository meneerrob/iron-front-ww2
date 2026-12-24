class_name Atmosphere
extends CanvasLayer
## Legt mist, wolkenschaduwen en donkere randen over de wereld, onder de interface.

const SHADER: Shader = preload("res://src/world/atmosphere.gdshader")
const NOISE: Texture2D = preload("res://assets/sprites/noise_soft.png")

@export var world_light: CanvasModulate

var _camera: Camera2D
var _material: ShaderMaterial


func setup(mood: Mood, camera: Camera2D) -> void:
	_camera = camera
	world_light.color = mood.light
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("noise", NOISE)
	_material.set_shader_parameter("fog", mood.fog)
	_material.set_shader_parameter("fog_color", mood.fog_color)
	_material.set_shader_parameter("clouds", mood.clouds)
	_material.set_shader_parameter("vignette", mood.vignette)
	var rect: ColorRect = ColorRect.new()
	rect.material = _material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rect)


func _process(_delta: float) -> void:
	if _material == null:
		return
	var size: Vector2 = _camera.get_viewport_rect().size / _camera.zoom
	_material.set_shader_parameter("view_origin", _camera.position + _camera.offset - size * 0.5)
	_material.set_shader_parameter("view_size", size)
