class_name BuildingLife
extends Node2D
## Leven in een gebouw: licht achter de ramen en laswerk tijdens de productie.
## Puur beeld; de simulatie weet er niets van.

const FADE_SPEED: float = 2.5
## Zo sterk telt het licht mee, met een lichte flakkering.
const LIGHT: float = 0.9
const FLICKER: float = 0.08
## Zo ver valt het laslicht buiten de poort op de grond, en zoveel breder wordt het daar.
const SPILL_DEPTH: float = 0.6
const SPILL_WIDTH: float = 0.25

var _lights: Sprite2D
var _torch: WeldingTorch
var _glow: float = 0.0
var _time: float = randf() * 10.0


## Zet de onderdelen direct onder target, zodat ze meesorteren met het gebouw.
func setup(target: Node2D, type: BuildingType) -> void:
	var front: float = (type.footprint.x + type.footprint.y) * IsoMath.HALF_TILE.y - 1.5
	if type.lights_texture != null:
		_lights = _create_lights(type, front)
		target.add_child(_lights)
	if type.weld_point != Vector3.ZERO:
		_torch = WeldingTorch.new()
		_torch.position = Vector2(0.0, front)
		_torch.setup(
			to_screen(type.weld_point) - _torch.position,
			get_door(type) * Transform2D(0.0, _torch.position),
			get_door(type, SPILL_DEPTH, SPILL_WIDTH) * Transform2D(0.0, _torch.position)
		)
		target.add_child(_torch)


func show_state(has_power: bool, is_busy: bool, is_broken: bool) -> void:
	var delta: float = get_process_delta_time()
	_time += delta
	_glow = move_toward(_glow, 1.0 if has_power and not is_broken else 0.0, delta * FADE_SPEED)
	var strength: float = _glow * (LIGHT + FLICKER * sin(_time * 7.0) * sin(_time * 1.7))
	if _lights != null:
		_lights.visible = _glow > 0.0
		_lights.modulate = Color(strength, strength, strength)
	if _torch != null:
		_torch.is_active = is_busy and not is_broken


## Vlak van de poort. Met depth het stuk grond ervoor, dat naar buiten toe breder wordt.
static func get_door(type: BuildingType, depth: float = 0.0, wider: float = 0.0) -> PackedVector2Array:
	var from: Vector3 = type.weld_door_from
	var to: Vector3 = type.weld_door_to
	var far: Vector3 = Vector3(from.x + depth, from.y - wider, from.z if depth > 0.0 else to.z)
	var near: Vector3 = Vector3(to.x + depth, to.y + wider, far.z)
	return PackedVector2Array([
		to_screen(from), to_screen(Vector3(to.x, to.y, from.z)), to_screen(near), to_screen(far)
	])


static func to_screen(point: Vector3) -> Vector2:
	return IsoMath.cell_to_screen(Vector2(point.x, point.y)) - Vector2(0.0, point.z)


# Het licht is op enkele grootte gerenderd en wordt bij het beeld opgeteld.
func _create_lights(type: BuildingType, front: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = type.lights_texture
	sprite.centered = false
	sprite.position.y = front
	sprite.offset = -type.anchor - sprite.position
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sprite.material = glow
	return sprite
