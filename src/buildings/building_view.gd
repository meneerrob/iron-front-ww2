class_name BuildingView
extends Node2D
## Tekent een gebouw, zo nodig met draaiend geschut.

const RISE_SECONDS: float = 0.6
const TURRET_DIRECTIONS: int = 32
const RECOIL_PIXELS: float = 5.0
const RECOIL_SECONDS: float = 0.22

## Ligt in de grondlaag, dus niet onder deze node.
var shadow: Sprite2D
## Kale grond onder het gebouw, ook in de grondlaag.
var apron: Sprite2D

var _building: Building
var _turret: Sprite2D
var _health_bar: HealthBar
var _damage: DamageView
var _life: BuildingLife
var _lamp: FlakLamp
## Terugslag van het geschut, van 1 naar 0.
var _recoil: float = 0.0


func setup(building: Building) -> void:
	_building = building
	var type: BuildingType = building.type
	position = StripSprites.get_corner(building.cell, type.footprint)
	StripSprites.add_to(self, type.texture, type.anchor, type.footprint)
	var center: Vector2 = IsoMath.cell_to_screen(Vector2(type.footprint) * 0.5)
	if type.turret_texture != null:
		# Net vóór het gebouw zelf sorteren.
		var forward: Vector2 = Vector2(0.0, 1.0)
		_turret = Art.create_sheet_sprite(
			type.turret_texture, TURRET_DIRECTIONS, type.turret_anchor + forward
		)
		_turret.position = center + forward
		add_child(_turret)
	if type.lamp != Vector3.ZERO:
		_lamp = FlakLamp.new()
		add_child(_lamp)
		_lamp.setup(type, float(posmod(hash(building.cell), 100)) / 16.0)
	_add_moving_parts(type)
	_damage = DamageView.new()
	_damage.setup(self, type.footprint, type.anchor.y, type.texture, type.damaged_texture)
	add_child(_damage)
	_life = BuildingLife.new()
	add_child(_life)
	_life.setup(self, type)
	_health_bar = HealthBar.new()
	_health_bar.setup_for(building, 40.0 + 24.0 * type.footprint.x)
	_health_bar.position = Vector2(center.x, -type.anchor.y * 0.7)
	add_child(_health_bar)
	refresh()


## Laat het gebouw kort opkomen na het plaatsen.
func play_construction() -> void:
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	scale = Vector2(1.0, 0.75)
	shadow.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(shadow, "modulate:a", 1.0, RISE_SECONDS)
	tween.tween_property(self, "modulate:a", 1.0, RISE_SECONDS * 0.5)
	tween.tween_property(self, "scale", Vector2.ONE, RISE_SECONDS).set_trans(Tween.TRANS_BACK)


## De plek blijft nog even zichtbaar nadat het gebouw weg is.
func fade_apron() -> void:
	var tween: Tween = apron.create_tween()
	tween.tween_interval(25.0)
	tween.tween_property(apron, "modulate:a", 0.0, 12.0)
	tween.tween_callback(apron.queue_free)


## Terugslag na een schot.
func kick() -> void:
	_recoil = 1.0


func refresh() -> void:
	_recoil = maxf(0.0, _recoil - get_process_delta_time() / RECOIL_SECONDS)
	if _turret != null:
		var direction: Vector2 = Vector2.from_angle(_building.combat.turret_angle)
		_turret.frame = Facing.to_index(direction, TURRET_DIRECTIONS)
		var back: Vector2 = IsoMath.cell_to_screen(direction).normalized() * RECOIL_PIXELS * _recoil
		_turret.offset = (Vector2(0.0, -1.0) - _building.type.turret_anchor - back) / Art.SCALE
	if _lamp != null:
		_lamp.refresh()
	var health: float = _building.combat.health / _building.type.max_health
	_damage.show_health(health)
	_health_bar.update(health, false)


func show_life(has_power: bool, is_busy: bool) -> void:
	var health: float = _building.combat.health / _building.type.max_health
	_life.show_state(has_power, is_busy, DamageView.is_broken_at(health))
	if _lamp != null:
		_lamp.switch(has_power)


## Een zoeklicht volgt het dichtstbijzijnde vijandelijke vliegtuig.
func light_up(planes: Array[AirStrikeView]) -> void:
	if _lamp == null:
		return
	var nearest: AirStrikeView = null
	var reach: float = FlakLamp.REACH
	for plane: AirStrikeView in planes:
		var distance: float = plane.strike.get_position().distance_to(_building.position)
		if plane.visible and plane.strike.team != _building.team and distance <= reach:
			nearest = plane
			reach = distance
	if nearest == null:
		_lamp.search()
	else:
		_lamp.follow(nearest.get_plane_position())


func _add_moving_parts(type: BuildingType) -> void:
	# Vóór alle stroken van het gebouw sorteren.
	var front: float = (type.footprint.x + type.footprint.y) * IsoMath.HALF_TILE.y - 2.0
	if type.motion_texture != null:
		var part: LoopedSheet = LoopedSheet.new()
		part.setup(type.motion_texture, type.motion_frames, type.motion_speed, type.motion_is_swinging)
		part.centered = false
		part.scale = Vector2.ONE * Art.SCALE
		part.position = Vector2(type.motion_position.x, front)
		part.offset = (Vector2(0.0, type.motion_position.y - front) - type.motion_anchor) / Art.SCALE
		add_child(part)
	for point: Vector2 in type.smoke_points:
		var smoke: SmokeSource = SmokeSource.new()
		smoke.position = point
		smoke.size = type.smoke_size
		add_child(smoke)
