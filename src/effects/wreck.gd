class_name Wreck
extends Node2D
## Overblijfsel van een vernietigde unit. Een soldaat vervaagt na een minuut; een voertuig
## blijft liggen tot EffectsView het laat verdwijnen.

signal smoke_left(at: Vector2)

## Zo lang blijft een voertuigwrak in elk geval liggen, ook als er iemand overheen rijdt.
const SETTLE_SECONDS: float = 45.0
## Zo lang komt er rook uit een wrak.
const SMOKE_SECONDS: float = 22.0
const SOLDIER_SECONDS: float = 60.0
const FADE_SECONDS: float = 2.5
const SMOKE_INTERVAL: float = 0.22
const FIRE: Texture2D = preload("res://assets/sprites/fire.png")
const FIRE_FRAMES: int = 24
const FIRE_SECONDS: float = 12.0
## Sheet met het uitgebrande voertuig in alle richtingen, uit tools/art/wrecks.py.
const VEHICLE_DIRECTIONS: int = 16
const VEHICLE_ANCHOR: Vector2 = Vector2(80, 72)
## Een soldaat valt in drie houdingen.
const FALL_POSES: int = 3
const FALL_SECONDS: float = 0.1

## Waar het ligt, in cellen.
var cell: Vector2 = Vector2.ZERO

var _is_vehicle: bool = false
var _time_left: float = 0.0
var _since_smoke: float = 0.0
var _elapsed: float = 0.0
var _body: Sprite2D
var _first_frame: int = 0
var _directions: int = 1
var _fire: LoopedSheet


func setup(unit: Unit, sprites: Array[Sprite2D]) -> void:
	position = IsoMath.ground_to_screen(unit.position)
	_is_vehicle = unit.type.is_vehicle()
	cell = unit.position
	_time_left = INF if _is_vehicle else SOLDIER_SECONDS
	if _is_vehicle:
		for sprite: Sprite2D in sprites:
			sprite.queue_free()
		var burnt: Sprite2D = Art.create_sheet_sprite(
			unit.type.wreck_texture, VEHICLE_DIRECTIONS, VEHICLE_ANCHOR
		)
		burnt.frame = Facing.to_index(unit.facing, VEHICLE_DIRECTIONS)
		burnt.transform = IsoMath.get_tilt(unit.position) * burnt.transform
		add_child(burnt)
		_add_fire()
	else:
		for sprite: Sprite2D in sprites:
			add_child(sprite)
		_body = sprites[0]
		_first_frame = _body.frame
		_directions = unit.type.direction_count


func _process(delta: float) -> void:
	_time_left -= delta
	_elapsed += delta
	if _body != null:
		_body.frame = _first_frame + get_fall_pose(_elapsed) * _directions
	if _fire != null and _elapsed >= FIRE_SECONDS:
		_fire.queue_free()
		_fire = null
	elif _fire != null:
		_fire.modulate.a = clampf((FIRE_SECONDS - _elapsed) / 2.0, 0.0, 1.0)
	if _time_left <= 0.0:
		queue_free()
		return
	modulate.a = minf(1.0, _time_left / FADE_SECONDS)
	_since_smoke += delta
	if _is_vehicle and _elapsed < SMOKE_SECONDS and _since_smoke >= SMOKE_INTERVAL:
		_since_smoke = 0.0
		smoke_left.emit(position + Vector2(randf_range(-10.0, 10.0), -26.0))


func is_vehicle() -> bool:
	return _is_vehicle


## Of het vuur en de rook voorbij zijn, zodat het wrak uit de weg mag.
func is_settled() -> bool:
	return _elapsed >= SETTLE_SECONDS


func is_vanishing() -> bool:
	return _time_left <= FADE_SECONDS


func vanish() -> void:
	_time_left = minf(_time_left, FADE_SECONDS)


static func get_fall_pose(elapsed: float) -> int:
	return clampi(floori(elapsed / FALL_SECONDS), 0, FALL_POSES - 1)


func _add_fire() -> void:
	_fire = LoopedSheet.new()
	_fire.setup(FIRE, FIRE_FRAMES, 20.0)
	_fire.scale = Vector2.ONE * 0.5
	_fire.position = Vector2(0.0, 2.0)
	_fire.offset.y = -66.0
	add_child(_fire)
