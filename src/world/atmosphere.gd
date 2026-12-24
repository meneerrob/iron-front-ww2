class_name Atmosphere
extends CanvasLayer
## Legt mist, wolkenschaduwen en donkere randen over de wereld, onder de interface.
## Wie helemaal uitzoomt, kijkt tussen de wolken door.

const SHADER: Shader = preload("res://src/world/atmosphere.gdshader")
const CLOUDS: Shader = preload("res://src/world/clouds.gdshader")
const NOISE: Texture2D = preload("res://assets/sprites/noise_soft.png")

@export var world_light: CanvasModulate

var _camera: RtsCamera
var _material: ShaderMaterial
var _clouds: ColorRect


func setup(mood: Mood, camera: RtsCamera) -> void:
	_camera = camera
	world_light.color = mood.light
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("noise", NOISE)
	_material.set_shader_parameter("fog", mood.fog)
	_material.set_shader_parameter("fog_color", mood.fog_color)
	_material.set_shader_parameter("clouds", mood.clouds)
	_material.set_shader_parameter("rays", mood.rays)
	_material.set_shader_parameter("vignette", mood.vignette)
	_add_rect(_material)
	var clouds: ShaderMaterial = ShaderMaterial.new()
	clouds.shader = CLOUDS
	clouds.set_shader_parameter("noise", NOISE)
	clouds.set_shader_parameter("light", mood.light)
	_clouds = _add_rect(clouds)


func _add_rect(material: ShaderMaterial) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.material = material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
	return rect


func _process(_delta: float) -> void:
	if _material == null:
		return
	var size: Vector2 = _camera.get_viewport_rect().size / _camera.zoom
	_material.set_shader_parameter("view_origin", _camera.position + _camera.offset - size * 0.5)
	_material.set_shader_parameter("view_size", size)
	var height: float = CameraMath.cloud_height(_camera.zoom.x, _camera.min_zoom)
	# Verborgen kosten de wolken geen rekentijd.
	_clouds.visible = height > 0.0
	if _clouds.visible:
		var clouds: ShaderMaterial = _clouds.material
		clouds.set_shader_parameter("height", height)
		clouds.set_shader_parameter("view_center", _camera.position)
		clouds.set_shader_parameter("view_size", size)
