class_name TrackMarks
extends MultiMeshInstance2D
## Rups- en bandensporen achter voertuigen. Eén MultiMesh met een vast aantal
## afdrukken; de oudste wordt hergebruikt. De shader laat ze vervagen.

## Een voertuig rijdt over zand of gras en werpt stof op.
signal dust_raised(at: Vector2)

const COUNT: int = 1200
const SPACING: float = 0.3
## Een op de zoveel afdrukken geeft stof.
const DUST_INTERVAL: int = 4
const SHADER: Shader = preload("res://src/terrain/track_marks.gdshader")

var _next: int = 0
var _time: float = 0.0
var _last_position: Dictionary[Unit, Vector2] = {}


func _init() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	for i: int in range(COUNT):
		multimesh.set_instance_transform_2d(i, Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO))
		multimesh.set_instance_custom_data(i, Color(-1000.0, 0.0, 0.0))
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = SHADER
	material = shader_material


func _process(delta: float) -> void:
	_time += delta
	(material as ShaderMaterial).set_shader_parameter("now", _time)


func update(units: Array[Unit]) -> void:
	for unit: Unit in units:
		if not unit.type.is_vehicle():
			continue
		var last: Vector2 = _last_position.get_or_add(unit, unit.position)
		var moved: Vector2 = unit.position - last
		if moved.length() >= SPACING:
			_last_position[unit] = unit.position
			_stamp(last + moved * 0.5, moved, unit.type.track_width)


func remove(unit: Unit) -> void:
	_last_position.erase(unit)


func _stamp(center: Vector2, direction: Vector2, width: float) -> void:
	var side: Vector2 = direction.orthogonal().normalized() * width
	var placement: Transform2D = Transform2D(
		_get_step(center, direction * 1.1), _get_step(center, side), IsoMath.ground_to_screen(center)
	)
	multimesh.set_instance_transform_2d(_next, placement)
	multimesh.set_instance_custom_data(_next, Color(_time, 0.0, 0.0))
	_next = (_next + 1) % COUNT
	if _next % DUST_INTERVAL == 0:
		dust_raised.emit(IsoMath.ground_to_screen(center - direction))


## Een afstand over de grond, die de helling volgt.
static func _get_step(center: Vector2, step: Vector2) -> Vector2:
	return IsoMath.ground_to_screen(center + step * 0.5) - IsoMath.ground_to_screen(center - step * 0.5)
