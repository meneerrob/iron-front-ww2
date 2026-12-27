class_name UnitView
extends Node2D
## Tekent een unit op basis van zijn toestand.

const RING_COLOR: Color = Color(0.55, 1.0, 0.45)
const RING_WIDTH: float = 2.5
const RING_POINTS: int = 32
const FOXHOLE: Texture2D = preload("res://assets/sprites/foxhole.png")
const FOXHOLE_ANCHOR: Vector2 = Vector2(36, 24)
## Zoveel pixels zakt een soldaat in zijn put; de rest blijft uit beeld.
const SINK: float = 14.0
const PIT_EDGE: float = 3.0
## Looppassen per afgelegde cel.
const STRIDES_PER_CELL: float = 1.3
## Houdingen na de looppassen.
const AIM: int = 1
const FIRE: int = 2
const FALL: int = 3
const POSES_AFTER_WALK: int = 6
## Hoe snel een unit zichtbaar draait, in radialen per seconde.
const VEHICLE_TURN: float = 5.5
const SOLDIER_TURN: float = 14.0
const RECOIL_SECONDS: float = 0.2
const TURRET_RECOIL: float = 4.5
const HULL_RECOIL: float = 1.6
## Een houwitser schokt langer en verder achteruit.
const HOWITZER_RECOIL_SECONDS: float = 0.55
const HOWITZER_RECOIL: float = 5.0
## Zo lang duurt het om de loop van een houwitser omhoog of omlaag te draaien.
const RAISE_SECONDS: float = 0.9
## Voertuigen deinen licht over het terrein.
const SWAY_PIXELS: float = 0.9
## Zo vaak per seconde haalt een engineer zijn sleutel op en neer.
const WRENCH_STROKES: float = 1.6

var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()

## Wordt van buiten gezet: alleen de kaart weet waar bomen staan.
var has_cover: bool = false

var _unit: Unit
## Kantelt bij een voertuig mee met de helling.
var _chassis: Node2D = Node2D.new()
var _body: Sprite2D
var _turret: Sprite2D
var _health_bar: HealthBar
var _marks: UnitMarks
## Put, soldaat tot aan zijn middel, en de wal die voor hem langs gaat.
var _pit: Sprite2D
var _sunk: Sprite2D
var _rim: Sprite2D
var _walked: float = 0.0
var _ring_tilt: Transform2D = Transform2D.IDENTITY
var _last_position: Vector2
var _angle: float = 0.0
## Terugslag na een schot, van 1 naar 0.
var _recoil: float = 0.0
## Stand van de loop van een houwitser: 0 is omlaag, 1 is omhoog.
var _raised: float = 0.0


func setup(unit: Unit) -> void:
	_unit = unit
	add_child(_chassis)
	_last_position = unit.position
	_angle = unit.facing.angle()
	var poses: int = unit.type.walk_frames + (POSES_AFTER_WALK if unit.type.has_combat_poses else 1)
	if unit.type.gun_poses > 0:
		poses = unit.type.gun_poses
		_raised = 1.0 if _is_aiming() else 0.0
	_body = Art.create_sheet_sprite(
		unit.type.texture, poses * unit.type.direction_count, unit.type.anchor
	)
	_chassis.add_child(_body)
	if unit.type.has_turret():
		_turret = Art.create_sheet_sprite(
			unit.type.turret_texture, unit.type.turret_direction_count, unit.type.turret_anchor
		)
		_chassis.add_child(_turret)
	_health_bar = HealthBar.new()
	_health_bar.setup_for(unit, unit.type.body_rect.size.x * 0.8)
	_health_bar.position.y = unit.type.body_rect.position.y - 12.0
	add_child(_health_bar)
	_marks = UnitMarks.new()
	_marks.setup(unit)
	_marks.position.y = _health_bar.position.y - 4.0
	add_child(_marks)
	refresh()


## Weight is hoever we tussen de vorige en de huidige simulatietik zitten.
func refresh(weight: float = 1.0) -> void:
	visible = not _unit.combat.is_hidden
	var cell_position: Vector2 = _unit.previous_position.lerp(_unit.position, weight)
	position = IsoMath.ground_to_screen(cell_position)
	if IsoMath.relief != null:
		_follow_slope(cell_position)
	_walked += cell_position.distance_to(_last_position)
	_last_position = cell_position
	var delta: float = get_process_delta_time()
	var is_howitzer: bool = _unit.type.gun_poses > 0
	_recoil = maxf(0.0, _recoil - delta / (HOWITZER_RECOIL_SECONDS if is_howitzer else RECOIL_SECONDS))
	var turn: float = VEHICLE_TURN if _unit.type.is_vehicle() else SOLDIER_TURN
	_angle = rotate_toward(_angle, _unit.facing.angle(), turn * delta if is_inside_tree() else TAU)

	if is_howitzer:
		_raised = move_toward(_raised, 1.0 if _is_aiming() else 0.0, delta / RAISE_SECONDS)
		var kick_back: Vector2 = -IsoMath.cell_to_screen(Vector2.from_angle(_angle)).normalized()
		_body.position = kick_back * _recoil * HOWITZER_RECOIL + Vector2(0.0, _get_sway())
	_show_pose(_get_pose())
	if _turret != null:
		var direction: Vector2 = Vector2.from_angle(_unit.combat.turret_angle)
		_turret.frame = Facing.to_index(direction, _unit.type.turret_direction_count)
		var back: Vector2 = -IsoMath.cell_to_screen(direction).normalized() * _recoil
		_body.position = back * HULL_RECOIL + Vector2(0.0, _get_sway())
		_turret.position = back * TURRET_RECOIL + Vector2(0.0, _get_sway() * 1.3)
	_show_foxhole()
	_health_bar.update(_unit.combat.health / _unit.type.max_health, is_selected)
	_marks.update(has_cover and is_selected)


func _follow_slope(cell_position: Vector2) -> void:
	if _unit.type.is_vehicle():
		_chassis.transform = IsoMath.get_tilt(cell_position)
	if is_selected:
		_ring_tilt = IsoMath.get_tilt(cell_position)
		queue_redraw()


func kick() -> void:
	_recoil = 1.0
	_raised = 1.0


## Maakt de losse sprites vrij voor een wrak. De view zelf is daarna leeg.
func release_sprites() -> Array[Sprite2D]:
	_body.visible = true
	if _unit.type.has_combat_poses:
		_show_pose(_unit.type.walk_frames + FALL)
	var sprites: Array[Sprite2D] = [_body]
	if _turret != null:
		sprites.append(_turret)
	for sprite: Sprite2D in sprites:
		_chassis.remove_child(sprite)
	return sprites


func _show_pose(pose: int) -> void:
	var count: int = _unit.type.direction_count
	_body.frame = pose * count + Facing.to_index(Vector2.from_angle(_angle), count)


func _show_foxhole() -> void:
	var progress: float = _unit.combat.dig_progress
	if _pit == null:
		if progress <= 0.0:
			return
		_create_foxhole()
	var is_dug_in: bool = _unit.combat.is_dug_in()
	_pit.visible = progress > 0.0
	_rim.visible = progress > 0.0
	_pit.modulate.a = progress
	_rim.modulate.a = progress
	_sunk.visible = is_dug_in
	_body.visible = not is_dug_in
	if is_dug_in:
		var frame: Vector2 = _body.texture.get_size() / Vector2(_body.hframes, _body.vframes)
		var height: float = (_unit.type.anchor.y + PIT_EDGE - SINK) / Art.SCALE
		_sunk.region_rect = Rect2(Vector2(_body.frame_coords) * frame, Vector2(frame.x, height))


func _create_foxhole() -> void:
	_pit = Art.create_sheet_sprite(FOXHOLE, 2, FOXHOLE_ANCHOR)
	add_child(_pit)
	move_child(_pit, 0)
	_sunk = Sprite2D.new()
	_sunk.texture = _unit.type.texture
	_sunk.region_enabled = true
	_sunk.centered = false
	_sunk.scale = Vector2.ONE * Art.SCALE
	_sunk.offset = (Vector2(0.0, SINK) - _unit.type.anchor) / Art.SCALE
	add_child(_sunk)
	_rim = Art.create_sheet_sprite(FOXHOLE, 2, FOXHOLE_ANCHOR)
	_rim.frame = 1
	add_child(_rim)
	move_child(_health_bar, -1)


func _get_pose() -> int:
	if _unit.type.gun_poses > 0:
		return _get_gun_pose()
	if not _unit.movement.is_stepping:
		if not _is_aiming():
			return 0
		if _unit.patient != null and _unit.type.repair_rate > 0.0:
			var stroke: float = fposmod(Time.get_ticks_msec() * 0.001 * WRENCH_STROKES, 1.0)
			return _unit.type.walk_frames + (FIRE if stroke > 0.5 else AIM)
		return _unit.type.walk_frames + (FIRE if _recoil > 0.3 else AIM)
	if _unit.type.walk_frames == 0:
		return 0
	var phase: float = fposmod(_walked * STRIDES_PER_CELL, 1.0)
	return 1 + mini(floori(phase * _unit.type.walk_frames), _unit.type.walk_frames - 1)


## Omlaag, half omhoog, omhoog, en teruggeschoven vlak na een schot.
func _get_gun_pose() -> int:
	var last: int = _unit.type.gun_poses - 1
	if _recoil > 0.45:
		return last
	return mini(roundi(_raised * (last - 1)), last - 1)


func _get_sway() -> float:
	if not _unit.movement.is_stepping:
		return 0.0
	return sin(_walked * 11.0) * SWAY_PIXELS


func _is_aiming() -> bool:
	var target: Entity = _unit.combat.target
	if _unit.patient != null:
		return true
	if _unit.type.gun_poses > 0 and _unit.movement.is_stepping:
		return false
	if target == null or not (_unit.type.has_combat_poses or _unit.type.gun_poses > 0):
		return false
	var bonus: float = 0.0 if IsoMath.relief == null else IsoMath.relief.get_extra_reach(_unit.position, target.position)
	return target.distance_from(_unit.position) <= _unit.type.weapon.attack_range + bonus


# De ring ligt op de grond en wordt vóór de sprites getekend, dus eronder.
func _draw() -> void:
	if not is_selected:
		return
	draw_set_transform_matrix(_ring_tilt)
	var ring: PackedVector2Array = PackedVector2Array()
	for i: int in range(RING_POINTS + 1):
		var angle: float = TAU * i / RING_POINTS
		ring.append(Vector2(cos(angle), sin(angle) * 0.5) * _unit.type.ring_radius)
	draw_polyline(ring, RING_COLOR, RING_WIDTH, true)
