class_name ArmyCommander
extends RefCounted
## Traint het leger van de computer, verdedigt de basis en stuurt aanvallen.
## Units die er bij het begin al staan, blijven op hun post.

signal attack_launched(size: int)

## Vijanden binnen deze afstand van een gebouw zijn een bedreiging.
const THREAT_RADIUS: float = 9.0
const RALLY_RADIUS: float = 7.0
## Zo lang te laat vertrekt een aanval desnoods met de helft. Een leger met een vaste wacht
## gaat na nog eens zo lang met de grootte van de eerste aanval.
const PATIENCE_SECONDS: float = 45.0
## Vanaf zoveel soldaten loont een hospik of een halftrack.
const SQUAD_SIZE: int = 6

var garrison: Dictionary[Unit, bool] = {}
var attackers: Array[Unit] = []
var next_attack: float
var attack_size: int
var transports: TransportPlanner
## Zoveel aanvallen zijn er al vertrokken; bepaalt langs welke route de volgende gaat.
var launches: int = 0
## Tussenpunten waarlangs aanvallen om de beurt gaan. Leeg betekent de kortste weg.
var routes: Array[Vector2i] = []
## Wat het leger niet meer kan maken, bijvoorbeeld omdat de brandstof op is.
var banned: Array[UnitType] = []

var _simulation: Simulation
var _team: Entity.Team
var _profile: AiProfile


func _init(simulation: Simulation, team: Entity.Team, profile: AiProfile) -> void:
	_simulation = simulation
	_team = team
	_profile = profile
	next_attack = profile.first_attack_seconds
	attack_size = profile.first_attack_size
	transports = TransportPlanner.new(simulation)
	for unit: Unit in simulation.get_team_units(team):
		garrison[unit] = true


func think(elapsed: float, rally: Vector2i, reserved_credits: int) -> void:
	attackers = attackers.filter(_is_alive)
	if not attackers.any(_is_armed):
		attackers.clear()
	var reserve: Array[Unit] = get_reserve()
	var has_room: bool = reserve.size() + attackers.size() < _profile.get_army_limit(elapsed)
	_train(has_room, reserved_credits, elapsed >= _profile.mortar_seconds)
	transports.think(attackers, elapsed - (next_attack - _profile.attack_interval), _find_target)
	_lead_attackers()
	var threat: Unit = find_threat()
	if threat != null:
		_order(reserve.filter(_is_free), threat.get_cell())
		return
	if _is_time_to_attack(elapsed, reserve.size() - _profile.home_guard):
		_launch(elapsed, reserve)
		return
	var stragglers: Array[Unit] = (reserve + get_waiting_medics()).filter(
		func(unit: Unit) -> bool:
			return _is_free(unit) and unit.position.distance_to(rally) > RALLY_RADIUS
	)
	_order(stragglers, rally)


## Nieuwe units die nog niet zijn uitgestuurd.
func get_reserve() -> Array[Unit]:
	return _simulation.get_team_units(_team).filter(
		func(unit: Unit) -> bool:
			return (
				unit.type.weapon != null
				and not garrison.has(unit)
				and not attackers.has(unit)
			)
	)


## Hospikken die niet met een aanval mee zijn.
func get_waiting_medics() -> Array[Unit]:
	return _simulation.get_team_units(_team).filter(
		func(unit: Unit) -> bool: return unit.type.heal_rate > 0.0 and not attackers.has(unit)
	)


## Een gewapende tegenstander bij de basis, of null.
func find_threat() -> Unit:
	for unit: Unit in _simulation.units:
		if unit.team == _team or unit.type.weapon == null:
			continue
		for building: Building in _simulation.teams[_team].buildings:
			if not building.type.is_base():
				continue
			if building.distance_from(unit.position) <= THREAT_RADIUS:
				return unit
	return null


func _train(has_room: bool, reserved_credits: int, has_mortars: bool) -> void:
	var counts: Dictionary[UnitType, int] = _count_units()
	var trucks: int = counts.get(_profile.truck, 0)
	var scouts: int = counts.get(_profile.scout, 0)
	var lights: int = counts.get(_profile.light_tank, 0)
	var tanks: int = counts.get(_profile.tank, 0) + lights
	var mortars: int = counts.get(_profile.mortar, 0)
	var rockets: int = counts.get(_profile.rocket, 0)
	var soldiers: int = counts.get(_profile.infantry, 0) + rockets
	if trucks < _profile.truck_count:
		# Zonder inkomsten houdt alles op, dus dit gaat vóór gebouwen.
		_enqueue(_profile.truck, 0)
	if not has_room:
		return
	var scout_limit: int = _profile.max_scouts
	if _profile.tank != null:
		scout_limit = mini(scout_limit, tanks)
	if scouts < scout_limit:
		_enqueue(_profile.scout, reserved_credits)
	if _profile.light_tank != null and lights < mini(_profile.max_light_tanks, tanks - lights + 1):
		_enqueue(_profile.light_tank, reserved_credits)
	if _needs(_profile.transport, _profile.max_transports, soldiers, counts):
		_enqueue(_profile.transport, reserved_credits)
	if trucks > 0 and _profile.tank != null:
		_enqueue(_profile.tank, reserved_credits)
	if has_mortars and mortars < _profile.max_mortars and mortars < soldiers:
		_enqueue(_profile.mortar, reserved_credits)
	if _needs(_profile.medic, _profile.max_medics, soldiers, counts):
		_enqueue(_profile.medic, reserved_credits)
	if soldiers >= _profile.base_infantry + tanks * _profile.infantry_per_tank:
		return
	if _profile.rocket != null and (rockets + 1) * _profile.soldiers_per_rocket <= soldiers + 1:
		_enqueue(_profile.rocket, reserved_credits)
	_enqueue(_profile.infantry, reserved_credits)


## Per soort wat er buiten de vaste wachtposten is, ook wie in een voertuig zit.
func _count_units() -> Dictionary[UnitType, int]:
	var counts: Dictionary[UnitType, int] = {}
	for unit: Unit in _simulation.get_team_units(_team):
		if garrison.has(unit) and unit.harvest == null:
			continue
		counts[unit.type] = counts.get(unit.type, 0) + 1
		for passenger: Unit in unit.passengers:
			counts[passenger.type] = counts.get(passenger.type, 0) + 1
	return counts


## Hulp voor de infanterie: één per groep soldaten.
func _needs(
	type: UnitType, most: int, soldiers: int, counts: Dictionary[UnitType, int]
) -> bool:
	return type != null and counts.get(type, 0) < mini(most, soldiers / SQUAD_SIZE)


func _enqueue(type: UnitType, reserved_credits: int) -> void:
	if banned.has(type):
		return
	var queue: ProductionQueue = _simulation.production.get_queue(_team, type.category)
	var credits: int = _simulation.teams[_team].credits
	if queue.items.is_empty() and credits - type.cost >= reserved_credits:
		_simulation.execute(ProductionCommand.new(_team, type))


func _is_time_to_attack(elapsed: float, available: int) -> bool:
	if elapsed < next_attack or available <= 0:
		return false
	var needed: int = attack_size
	if elapsed >= next_attack + PATIENCE_SECONDS:
		needed = ceili(attack_size * 0.5)
	if _profile.home_guard > 0 and elapsed >= next_attack + 2.0 * PATIENCE_SECONDS:
		# Zonder de wacht thuis wordt het leger niet groter; anders houden de aanvallen op.
		needed = mini(needed, _profile.first_attack_size)
	return available >= needed


func _launch(elapsed: float, reserve: Array[Unit]) -> void:
	var available: int = reserve.size() - _profile.home_guard
	var group: Array[Unit] = reserve.slice(0, mini(attack_size, available))
	attackers.append_array(group)
	attackers.append_array(get_waiting_medics())
	transports.load_group(group)
	if not routes.is_empty():
		_order(group, routes[launches % routes.size()])
	launches += 1
	next_attack = elapsed + _profile.attack_interval
	attack_size = mini(attack_size + _profile.attack_growth, _profile.max_attack_size)
	attack_launched.emit(group.size())


## Wie klaar is met zijn vorige doel, gaat door naar het volgende.
func _lead_attackers() -> void:
	var waiting: Array[Unit] = attackers.filter(_is_free)
	if waiting.is_empty():
		return
	var target: Entity = _find_target(waiting[0].position)
	if target != null:
		_order(waiting, Vector2i(target.position.round()))


## Het dichtstbijzijnde gebouw van de tegenstander, anders een unit.
func _find_target(from: Vector2) -> Entity:
	var targets: Array[Entity] = []
	for team: Entity.Team in _simulation.teams:
		if team != _team:
			targets.append_array(_simulation.teams[team].buildings)
	if targets.is_empty():
		targets.append_array(
			_simulation.units.filter(func(unit: Unit) -> bool: return unit.team != _team)
		)
	var best: Entity = null
	for target: Entity in targets:
		if best == null or target.distance_from(from) < best.distance_from(from):
			best = target
	return best


func _order(units: Array[Unit], cell: Vector2i) -> void:
	if not units.is_empty():
		_simulation.execute(AttackMoveCommand.new(units, cell))


func _is_alive(unit: Unit) -> bool:
	return not unit.combat.is_dead()


func _is_armed(unit: Unit) -> bool:
	return unit.type.weapon != null


func _is_free(unit: Unit) -> bool:
	if TransportPlanner.is_busy(unit, _simulation) or unit.patient != null:
		return false
	return (
		unit.combat.target == null and not unit.combat.is_assaulting() and unit.movement.is_idle()
	)
