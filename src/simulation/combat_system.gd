class_name CombatSystem
extends RefCounted
## Doelen kiezen, richten, schieten en schade uitdelen.

signal shot_fired(shooter: Unit, target: Unit)
signal projectile_launched(projectile: Projectile)
signal projectile_hit(projectile: Projectile)

## Zoeken naar doelen is het duurst en gebeurt daarom om de paar tikken.
const SCAN_INTERVAL: int = 5
const AIM_TOLERANCE: float = deg_to_rad(8.0)
const RETALIATION_LIMIT: float = 14.0
## Units binnen deze afstand schieten een geraakte bondgenoot te hulp.
const ASSIST_RADIUS: float = 5.0

var _movement: MovementSystem
var _projectiles: Array[Projectile] = []
var _tick_count: int = 0
var _units: Array[Unit] = []


func _init(movement: MovementSystem) -> void:
	_movement = movement


func order_attack(unit: Unit, target: Unit) -> void:
	if unit.type.weapon == null or target.combat.is_dead() or not unit.is_enemy_of(target):
		return
	_pursue(unit, target, false)


func tick(units: Array[Unit], delta: float) -> void:
	_tick_count += 1
	_units = units
	for i: int in range(units.size()):
		var unit: Unit = units[i]
		if unit.type.weapon == null or unit.combat.is_dead():
			continue
		unit.combat.reload_left = maxf(0.0, unit.combat.reload_left - delta)
		_drop_lost_target(unit)
		if unit.combat.target == null and (i + _tick_count) % SCAN_INTERVAL == 0:
			unit.combat.target = _find_target(unit, units)
		_engage(unit, delta)
	_advance_projectiles(units, delta)


func _drop_lost_target(unit: Unit) -> void:
	var combat: UnitCombat = unit.combat
	if combat.target == null:
		return
	var distance: float = unit.position.distance_to(combat.target.position)
	var has_escaped: bool = combat.is_retaliating and distance > RETALIATION_LIMIT
	if combat.target.combat.is_dead() or has_escaped:
		if combat.is_pursuing:
			_movement.halt(unit)
		combat.clear_target()


func _find_target(unit: Unit, units: Array[Unit]) -> Unit:
	if not unit.type.can_fire_while_moving and not unit.movement.is_idle():
		return null
	var best: Unit = null
	var best_distance: float = unit.type.weapon.attack_range
	for other: Unit in units:
		if not unit.is_enemy_of(other) or other.combat.is_dead():
			continue
		var distance: float = unit.position.distance_to(other.position)
		if distance <= best_distance:
			best = other
			best_distance = distance
	return best


func _engage(unit: Unit, delta: float) -> void:
	var combat: UnitCombat = unit.combat
	if combat.target == null:
		if unit.type.has_turret():
			_turn_turret(unit, unit.facing.angle(), delta)
		return

	var offset: Vector2 = combat.target.position - unit.position
	if offset.length() > unit.type.weapon.attack_range:
		if combat.is_pursuing:
			_chase(unit)
		else:
			combat.clear_target()
		return

	if combat.is_pursuing:
		_movement.halt(unit)
		combat.pursuit_cell = Vector2i.MIN
	if _aim(unit, offset, delta) and combat.reload_left <= 0.0:
		_fire(unit)


func _chase(unit: Unit) -> void:
	var cell: Vector2i = unit.combat.target.movement.get_upcoming_cell()
	if cell != unit.combat.pursuit_cell or unit.movement.is_idle():
		unit.combat.pursuit_cell = cell
		_movement.set_target(unit, cell, 0)


## Geeft true als het wapen op het doel gericht is en mag vuren.
func _aim(unit: Unit, offset: Vector2, delta: float) -> bool:
	if unit.type.has_turret():
		_turn_turret(unit, offset.angle(), delta)
		var error: float = angle_difference(unit.combat.turret_angle, offset.angle())
		return absf(error) <= AIM_TOLERANCE
	if unit.movement.is_stepping:
		return false
	unit.facing = offset
	return true


func _turn_turret(unit: Unit, angle: float, delta: float) -> void:
	var step: float = deg_to_rad(unit.type.turret_speed) * delta
	unit.combat.turret_angle = rotate_toward(unit.combat.turret_angle, angle, step)


func _fire(unit: Unit) -> void:
	var weapon: WeaponType = unit.type.weapon
	unit.combat.reload_left = weapon.reload_time
	shot_fired.emit(unit, unit.combat.target)
	if weapon.projectile_speed > 0.0:
		var projectile: Projectile = Projectile.new(unit, unit.combat.target)
		_projectiles.append(projectile)
		projectile_launched.emit(projectile)
	else:
		_damage(unit.combat.target, weapon, 1.0, unit)


func _advance_projectiles(units: Array[Unit], delta: float) -> void:
	for projectile: Projectile in _projectiles:
		if projectile.advance(delta):
			_explode(projectile, units)
	_projectiles = _projectiles.filter(
		func(projectile: Projectile) -> bool: return not projectile.is_finished
	)


func _explode(projectile: Projectile, units: Array[Unit]) -> void:
	var weapon: WeaponType = projectile.weapon
	if not projectile.target.combat.is_dead():
		_damage(projectile.target, weapon, 1.0, projectile.shooter)
	for unit: Unit in units:
		if unit == projectile.target or not unit.is_enemy_of(projectile.shooter):
			continue
		var distance: float = unit.position.distance_to(projectile.position)
		if distance < weapon.splash_radius:
			var share: float = 1.0 - 0.7 * distance / weapon.splash_radius
			_damage(unit, weapon, share, projectile.shooter)
	projectile_hit.emit(projectile)


func _damage(victim: Unit, weapon: WeaponType, share: float, attacker: Unit) -> void:
	if victim.combat.is_dead():
		return
	victim.combat.health -= weapon.get_damage_against(victim.type.armor) * share
	if not victim.combat.is_dead():
		_retaliate(victim, attacker)


## Wie stilstaat en geraakt wordt door iets buiten bereik, gaat eropaf, samen met
## bondgenoten in de buurt die niets te doen hebben.
func _retaliate(victim: Unit, attacker: Unit) -> void:
	if attacker.combat.is_dead():
		return
	for unit: Unit in _units:
		if unit.team != victim.team or unit.type.weapon == null or unit.combat.is_dead():
			continue
		if unit.combat.target != null or not unit.movement.is_idle():
			continue
		if unit.position.distance_to(victim.position) <= ASSIST_RADIUS:
			_pursue(unit, attacker, true)


func _pursue(unit: Unit, target: Unit, is_retaliating: bool) -> void:
	unit.combat.clear_target()
	unit.combat.target = target
	unit.combat.is_pursuing = true
	unit.combat.is_retaliating = is_retaliating
