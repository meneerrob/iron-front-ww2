class_name CombatSystem
extends RefCounted
## Doelen kiezen, richten, schieten en schade uitdelen. Werkt voor units en voor
## gebouwen met geschut.

signal shot_fired(shooter: Entity, target: Entity)
signal projectile_launched(projectile: Projectile)
signal projectile_hit(projectile: Projectile)
signal entity_damaged(victim: Entity)
## Een kanon of raket raakt een tank van opzij of van achteren.
signal flank_hit(victim: Entity, face: FlankArmor.Face)
## Een granaat van buiten de kaart, zonder schutter.
signal shell_landed(at: Vector2, weapon: WeaponType)

## Zoeken naar doelen is het duurst en gebeurt daarom om de paar tikken.
const SCAN_INTERVAL: int = 5
const AIM_TOLERANCE: float = deg_to_rad(8.0)
const RETALIATION_LIMIT: float = 14.0
## Units binnen deze afstand schieten een geraakte bondgenoot te hulp.
const ASSIST_RADIUS: float = 5.0
## Zo dicht bij het doel is een aanvalsbeweging klaar.
const ASSAULT_ARRIVAL: float = 2.0
const MAX_ASSAULT_ATTEMPTS: int = 5
## Ook een granaat zonder splinterwerking beschadigt huizen vlak naast de inslag.
const HOUSE_RADIUS: float = 0.8
const HOUSE_SHARE: float = 0.6
## Schade die overblijft voor infanterie tussen de bomen. Geldt niet voor wat van
## boven komt.
const COVER_SHARE: float = 0.6
## Zo vaak zoekt een stilstaande achtervolger opnieuw een route.
const CHASE_INTERVAL: int = 10

var projectiles: Array[Projectile] = []
var tick_count: int = 0

## Huizen die deze tik kapotgegaan zijn. De simulatie ruimt ze op.
var ruined: Array[Obstacle] = []
## Partijen waarvan geweren vanzelf op bezette huizen schieten. De speler geeft dat bevel zelf.
var storming_teams: Array[Entity.Team] = [Entity.Team.ENEMY]
var ambush: AmbushSystem = AmbushSystem.new()
var line_of_fire: LineOfFire

var _movement: MovementSystem
var _map: MapData
var _entities: Array[Entity] = []
var _dig_in: DigInSystem = DigInSystem.new()


func _init(movement: MovementSystem, map: MapData) -> void:
	_movement = movement
	_map = map
	line_of_fire = LineOfFire.new(map)


func order_attack(unit: Unit, target: Entity) -> void:
	if unit.type.weapon == null or target.combat.is_dead() or not target.can_be_attacked_by(unit):
		return
	unit.combat.stop_assault()
	unit.entering = null
	_pursue(unit, target, false)


func tick(entities: Array[Entity], units: Array[Unit], delta: float) -> void:
	tick_count += 1
	_entities = entities
	_dig_in.tick(units, delta)
	ambush.tick(units, tick_count)
	for i: int in range(entities.size()):
		var entity: Entity = entities[i]
		if entity.get_weapon() == null or entity.combat.is_dead() or entity.combat.is_hidden:
			continue
		var combat: CombatState = entity.combat
		combat.reload_left = maxf(0.0, combat.reload_left - delta * combat.reload_speed)
		_drop_lost_target(entity)
		if (i + tick_count) % SCAN_INTERVAL == 0:
			if combat.target == null:
				combat.target = _find_target(entity)
				if combat.is_assaulting():
					_continue_assault(entity as Unit)
			elif _has_harmless_target(entity) or _has_blocked_target(entity):
				_switch_to(entity, _find_target(entity, true))
			else:
				_switch_to_better_target(entity)
		_engage(entity, delta)
	_advance_projectiles(delta)


## Inslag van artillerie van deze partij.
func strike(at: Vector2, weapon: WeaponType, team: Entity.Team) -> void:
	for entity: Entity in _entities:
		if entity.team != team and not entity is Obstacle:
			_damage_within(entity, at, weapon, null)
	_damage_houses(at, weapon, null, team)
	shell_landed.emit(at, weapon)


func _drop_lost_target(entity: Entity) -> void:
	var combat: CombatState = entity.combat
	if combat.target == null:
		return
	var distance: float = _get_distance(entity, combat.target)
	var has_escaped: bool = combat.is_retaliating and distance > RETALIATION_LIMIT
	var is_too_close: bool = distance < entity.get_weapon().min_range
	var is_gone: bool = combat.target.combat.is_dead() or combat.target.combat.is_aboard
	is_gone = is_gone or combat.target.is_protected()
	is_gone = is_gone or _has_changed_hands(entity)
	if is_gone or has_escaped or is_too_close:
		if combat.is_pursuing:
			_movement.halt(entity as Unit)
		combat.clear_target()


## Wie duidelijk hoger staat dan zijn doel, reikt verder. Een mortier heeft daar niets aan.
func _is_in_reach(entity: Entity, target: Entity, distance: float) -> bool:
	var reach: float = entity.get_attack_range()
	if distance <= reach:
		return true
	if _map.relief == null or distance > reach + Relief.EXTRA_REACH:
		return false
	if entity.get_weapon().is_indirect:
		return false
	return distance <= reach + _map.relief.get_extra_reach(entity.position, target.position)


## Of dit wapen het doel vanaf hier kan raken: dichtbij genoeg en geen muur ertussen.
func _can_hit(entity: Entity, target: Entity) -> bool:
	if not _is_in_reach(entity, target, _get_distance(entity, target)):
		return false
	return line_of_fire.is_clear(entity, target)


## Of deze unit zelf een doel koos waar nu een muur voor staat. Dan is een vijand die hij wel
## kan raken beter.
func _has_blocked_target(entity: Entity) -> bool:
	var combat: CombatState = entity.combat
	if combat.is_pursuing and not combat.is_retaliating:
		return false
	return not line_of_fire.is_clear(entity, combat.target)


## Of deze unit uit zichzelf op iets schiet dat niet terugschiet, zoals een fabriek. Voor een
## scherpschutter is ook een tank verspilde moeite. Een doel dat de speler aanwees, telt niet mee.
func _has_harmless_target(entity: Entity) -> bool:
	var combat: CombatState = entity.combat
	if combat.target == null:
		return false
	if _is_threat(combat.target) and not _is_poor_target(entity, combat.target):
		return false
	return not combat.is_pursuing or combat.is_retaliating


## Of dit een wapen is dat op infanterie wacht, terwijl het doel iets anders is.
func _is_poor_target(entity: Entity, target: Entity) -> bool:
	return entity.get_weapon().picks_infantry and target.get_armor() != WeaponType.Armor.NONE


## Laat een zelf gekozen doel los voor een gewapende vijand waar dit wapen beter tegen is, zoals
## een bazooka die op soldaten schiet als er een tank aankomt.
func _switch_to_better_target(entity: Entity) -> void:
	var combat: CombatState = entity.combat
	if combat.is_pursuing and not combat.is_retaliating:
		return
	var fit: TargetChoice.Fit = TargetChoice.get_fit(entity.get_weapon(), combat.target)
	if fit == TargetChoice.Fit.GOOD:
		return
	var better: Entity = _find_target(entity, true)
	if better != null and TargetChoice.get_fit(entity.get_weapon(), better) < fit:
		_switch_to(entity, better)


## Laat het doel los voor deze vijand, als die er is.
func _switch_to(entity: Entity, threat: Entity) -> void:
	if threat == null:
		return
	entity.combat.clear_target()
	entity.combat.target = threat
	if entity.combat.is_assaulting():
		_continue_assault(entity as Unit)


## De vijand binnen bereik en zonder muur ertussen die het best bij dit wapen past, en daarvan
## de dichtstbijzijnde. Wie kan terugschieten gaat altijd voor. Met only_threats tellen alleen gewapende vijanden mee waar dit wapen iets tegen
## kan beginnen. Een scherpschutter kiest infanterie; op iets anders schiet hij alleen bij het
## oprukken.
func _find_target(entity: Entity, only_threats: bool = false) -> Entity:
	var unit: Unit = entity as Unit
	if unit != null and not unit.type.can_fire_while_moving and not unit.movement.is_idle():
		if not unit.combat.is_assaulting():
			return null
	var best: Entity = null
	var best_score: float = INF
	for other: Entity in _entities:
		if not entity.is_enemy_of(other) or other.combat.is_dead() or other.combat.is_hidden:
			continue
		var distance: float = _get_distance(entity, other)
		var weapon: WeaponType = entity.get_weapon()
		if not _is_in_reach(entity, other, distance) or distance < weapon.min_range:
			continue
		var is_house: bool = other is Obstacle
		if is_house and not _shoots_at_houses(entity):
			continue
		if only_threats and (
			not _is_threat(other) or not weapon.is_effective_against(other.get_armor())
		):
			continue
		var is_poor: bool = _is_poor_target(entity, other)
		if is_poor and not entity.combat.is_assaulting():
			continue
		var score: float = TargetChoice.get_score(weapon, other, distance)
		if not _is_threat(other):
			score += 100.0
		if is_poor:
			score += 200.0
		# De muren als laatste, want dat is het duurst.
		if score < best_score and line_of_fire.is_clear(entity, other):
			best = other
			best_score = score
	return best


func _engage(entity: Entity, delta: float) -> void:
	var combat: CombatState = entity.combat
	if combat.target == null:
		if entity.has_turret():
			_turn_turret(entity, entity.get_rest_angle(), delta)
		return

	if not _can_hit(entity, combat.target):
		if combat.is_pursuing and not _is_sheltered(entity):
			_chase(entity as Unit)
		else:
			combat.clear_target()
		return

	if combat.is_pursuing and not (entity as Unit).movement.is_making_way:
		_movement.halt(entity as Unit)
		combat.pursuit_cell = Vector2i.MIN
	if entity is Unit:
		FlankArmor.turn_to_target(entity as Unit, combat.target, delta)
	var is_aimed: bool = _aim(entity, combat.target.position - entity.position, delta)
	if is_aimed and combat.reload_left <= 0.0:
		_fire(entity)


## Bij een aanvalsbeweging: stilhouden voor een doel, anders verder naar het eind.
func _continue_assault(unit: Unit) -> void:
	var combat: CombatState = unit.combat
	if combat.target != null:
		combat.is_pursuing = true
		combat.is_retaliating = true
		combat.assault_attempts = 0
	elif unit.movement.is_idle():
		var distance: float = unit.position.distance_to(combat.assault_goal)
		if distance <= ASSAULT_ARRIVAL or combat.assault_attempts >= MAX_ASSAULT_ATTEMPTS:
			combat.stop_assault()
			return
		combat.assault_attempts += 1
		_movement.set_target(unit, combat.assault_goal, 0)


func _chase(unit: Unit) -> void:
	var goal: Vector2 = unit.combat.target.get_closest_point(unit.position)
	var cell: Vector2i = Vector2i(goal.round())
	var is_stuck: bool = unit.movement.is_idle() and tick_count % CHASE_INTERVAL == 0
	if cell == unit.combat.pursuit_cell and not is_stuck:
		return
	unit.combat.pursuit_cell = cell
	# Een voertuig rijdt naar de dichtstbijzijnde plek buiten de bomen.
	_movement.set_target(unit, Formation.find_nearest_walkable(cell, _map, unit.is_on_foot()), 0)


## Geeft true als het wapen op het doel gericht is en mag vuren.
func _aim(entity: Entity, offset: Vector2, delta: float) -> bool:
	if entity.has_turret():
		_turn_turret(entity, offset.angle(), delta)
		var error: float = angle_difference(entity.combat.turret_angle, offset.angle())
		return absf(error) <= AIM_TOLERANCE
	var unit: Unit = entity as Unit
	if unit != null:
		if unit.movement.is_stepping:
			return false
		if unit.type.is_vehicle():
			return _turn_hull(unit, offset.angle(), delta)
		unit.facing = offset
	return true


## Een houwitser op rupsbanden heeft geen koepel en draait dus helemaal naar zijn doel.
func _turn_hull(unit: Unit, angle: float, delta: float) -> bool:
	var step: float = deg_to_rad(unit.get_turret_speed()) * delta
	var hull_angle: float = rotate_toward(unit.facing.angle(), angle, step)
	unit.facing = Vector2.from_angle(hull_angle)
	return absf(angle_difference(hull_angle, angle)) <= AIM_TOLERANCE


func _turn_turret(entity: Entity, angle: float, delta: float) -> void:
	var step: float = deg_to_rad(entity.get_turret_speed()) * delta
	entity.combat.turret_angle = rotate_toward(entity.combat.turret_angle, angle, step)


func _fire(entity: Entity) -> void:
	var weapon: WeaponType = entity.get_weapon()
	entity.combat.reload_left = weapon.reload_time
	shot_fired.emit(entity, entity.combat.target)
	if weapon.projectile_speed > 0.0:
		var projectile: Projectile = Projectile.new(entity, entity.combat.target)
		projectiles.append(projectile)
		projectile_launched.emit(projectile)
	else:
		_damage(entity.combat.target, weapon, 1.0, entity)


func _advance_projectiles(delta: float) -> void:
	for projectile: Projectile in projectiles:
		if projectile.advance(delta):
			_explode(projectile)
	projectiles = projectiles.filter(
		func(projectile: Projectile) -> bool: return not projectile.is_finished
	)


func _explode(projectile: Projectile) -> void:
	var weapon: WeaponType = projectile.weapon
	var direct_target: Entity = null if weapon.is_indirect else projectile.target
	if direct_target != null and not direct_target.combat.is_dead():
		var from: Vector2 = projectile.shooter.get_fire_point(direct_target)
		var face: FlankArmor.Face = FlankArmor.get_face(direct_target, from)
		if face != FlankArmor.Face.FRONT:
			flank_hit.emit(direct_target, face)
		_damage(direct_target, weapon, FlankArmor.get_factor(face), projectile.shooter)
	for entity: Entity in _entities:
		if entity == direct_target or not entity.is_enemy_of(projectile.shooter):
			continue
		if not entity is Obstacle:
			_damage_within(entity, projectile.position, weapon, projectile.shooter)
	_damage_houses(projectile.position, weapon, direct_target, projectile.shooter.team)
	projectile_hit.emit(projectile)


## Schade door splinters, minder naarmate het doel verder weg staat.
func _damage_within(victim: Entity, at: Vector2, weapon: WeaponType, attacker: Entity) -> void:
	var distance: float = victim.distance_from(at)
	if distance < weapon.splash_radius:
		_damage(victim, weapon, 1.0 - 0.7 * distance / weapon.splash_radius, attacker)


## Huizen vlak bij een inslag, behalve die waar de eigen partij in zit.
func _damage_houses(
	at: Vector2, weapon: WeaponType, direct_target: Entity, team: Entity.Team
) -> void:
	var radius: float = maxf(weapon.splash_radius, HOUSE_RADIUS)
	var reach: Vector2i = Vector2i.ONE * ceili(radius)
	var hit: Array[Obstacle] = []
	var area: Rect2i = Rect2i(Vector2i(at.round()) - reach, reach * 2 + Vector2i.ONE)
	for cell: Vector2i in MapData.cells_in(area):
		var house: Obstacle = _map.get_occupant(cell) as Obstacle
		if house == null or not house.is_destructible() or house == direct_target:
			continue
		if house.team == team:
			continue
		if not hit.has(house) and house.distance_from(at) < radius:
			hit.append(house)
	for house: Obstacle in hit:
		_damage(house, weapon, HOUSE_SHARE, null)


## Of dit een soldaat tussen de bomen is.
func is_in_cover(entity: Entity) -> bool:
	var unit: Unit = entity as Unit
	return unit != null and unit.is_on_foot() and _map.is_forest(unit.get_cell())


func _damage(victim: Entity, weapon: WeaponType, share: float, attacker: Entity) -> void:
	if victim.combat.is_dead() or victim.combat.is_aboard or victim.is_protected():
		return
	var protection: float = weapon.against_dug_in if victim.combat.is_dug_in() else 1.0
	if attacker != null and not weapon.is_indirect and is_in_cover(victim):
		protection = minf(protection, COVER_SHARE)
	share *= protection
	if victim.combat.is_hidden:
		ambush.reveal(victim as Unit, _get_units())
	victim.combat.health -= _get_damage(victim, weapon) * share
	_dig_in.report_hit(victim, attacker)
	entity_damaged.emit(victim)
	if victim is Obstacle:
		if victim.combat.is_dead():
			ruined.append(victim as Obstacle)
		elif victim.team != Entity.Team.NEUTRAL:
			_retaliate(victim, attacker)
		return
	if not victim.combat.is_dead():
		_retaliate(victim, attacker)


## Wie stilstaat en geraakt wordt door iets buiten bereik, gaat eropaf, samen met
## bondgenoten in de buurt die niets te doen hebben. Wie met zijn wapen niets
## tegen de aanvaller kan beginnen, blijft staan en graaft zich zo nodig in. Wie zijn
## positie moet houden, blijft ook staan.
func _retaliate(victim: Entity, attacker: Entity) -> void:
	if attacker == null or attacker.combat.is_dead():
		return
	# Wie vanuit een huis schiet, is alleen via dat huis te raken.
	var source: Entity = attacker
	if _is_sheltered(attacker):
		source = (attacker as Unit).shelter
	for entity: Entity in _entities:
		var unit: Unit = entity as Unit
		if unit == null or unit.team != victim.team or unit.type.weapon == null:
			continue
		if unit.combat.is_dead() or unit.combat.is_hidden or unit.is_holding or unit.shelter != null:
			continue
		if unit.combat.target != null and not _has_harmless_target(unit):
			continue
		if not unit.movement.is_idle() and not unit.combat.is_assaulting():
			continue
		if source is Obstacle and not _shoots_at_houses(unit):
			continue
		if not source is Obstacle and not unit.type.weapon.is_effective_against(source.get_armor()):
			continue
		if victim.distance_from(unit.position) <= ASSIST_RADIUS:
			_pursue(unit, source, true)


func _is_sheltered(entity: Entity) -> bool:
	var unit: Unit = entity as Unit
	return unit != null and unit.shelter != null


func _get_distance(entity: Entity, target: Entity) -> float:
	return target.distance_from(entity.get_fire_point(target))


## Of dit doel terugschiet. Een bezet huis doet dat ook.
func _is_threat(target: Entity) -> bool:
	return target.get_weapon() != null or (target is Obstacle and (target as Obstacle).is_armed())


## Of deze schutter zonder bevel op een bezet huis schiet. Geweren doen dat alleen als de
## computer ze aanvoert.
func _shoots_at_houses(entity: Entity) -> bool:
	return (
		entity.get_weapon().is_effective_against(WeaponType.Armor.BUILDING)
		or (entity is Unit and storming_teams.has(entity.team))
	)


## Of het huis waar deze schutter op mikt intussen verlaten is, of van de eigen partij. Een
## leeg huis dat de speler aanwees, blijft een doel.
func _has_changed_hands(entity: Entity) -> bool:
	var house: Obstacle = entity.combat.target as Obstacle
	if house == null or house.team == Entity.Team.NEUTRAL:
		var is_ordered: bool = entity.combat.is_pursuing and not entity.combat.is_retaliating
		return house != null and not is_ordered
	return house.team == entity.team


func _get_damage(victim: Entity, weapon: WeaponType) -> float:
	var house: Obstacle = victim as Obstacle
	if house != null and not house.occupants.is_empty():
		return weapon.get_damage_against_garrison(house)
	return weapon.get_damage_against(victim.get_armor())


func _get_units() -> Array[Unit]:
	var units: Array[Unit] = []
	for entity: Entity in _entities:
		if entity is Unit:
			units.append(entity as Unit)
	return units


func _pursue(unit: Unit, target: Entity, is_retaliating: bool) -> void:
	unit.combat.clear_target()
	unit.boarding = null
	unit.entering = null
	unit.combat.target = target
	unit.combat.is_pursuing = true
	unit.combat.is_retaliating = is_retaliating
