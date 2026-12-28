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
## Eén engineer per zoveel voertuigen.
const VEHICLES_PER_ENGINEER: int = 3
## Zoveel tanks horen er te zijn voor elke houwitser; anders staat hij er onbeschermd bij.
const TANKS_PER_HOWITZER: int = 1
## Zo lang mag een groep onderweg zijn naar een andere kant, daarna valt ze aan.
const MARCH_SECONDS: float = 150.0

var garrison: Dictionary[Unit, bool] = {}
var attackers: Array[Unit] = []
var next_attack: float
var attack_size: int
var transports: TransportPlanner
var houses: HousePlanner
## Zoveel aanvallen zijn er al vertrokken; bepaalt langs welke route de volgende gaat.
var launches: int = 0
## Tussenpunten waarlangs aanvallen om de beurt gaan. Leeg betekent de kortste weg.
var routes: Array[Vector2i] = []
## Wat het leger niet meer kan maken, bijvoorbeeld omdat de brandstof op is.
var banned: Array[UnitType] = []

## Groepen die via een omweg naar de vijand trekken.
var marches: Array[AttackMarch] = []
## Kant waar de vorige aanval vandaan kwam, of -1.
var last_side: int = -1
## Ander getal, ander verloop. Hoort bij het opgeslagen spel.
var dice: int = 0
var flanks: FlankPlanner
var raids: RaidPlanner
var outposts: OutpostPlanner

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
	houses = HousePlanner.new(simulation, team)
	flanks = FlankPlanner.new(simulation, team)
	raids = RaidPlanner.new(simulation, team, profile)
	outposts = OutpostPlanner.new(simulation, team)
	for unit: Unit in simulation.get_team_units(team):
		garrison[unit] = true


func think(elapsed: float, rally: Vector2i, reserved_credits: int) -> void:
	attackers = attackers.filter(_is_alive)
	if not attackers.any(_is_armed):
		attackers.clear()
	var reserve: Array[Unit] = get_reserve()
	raids.think(elapsed, reserve.filter(_is_free).filter(_is_outside), rally)
	reserve = get_reserve()
	var size: int = reserve.size() + attackers.size() + raids.raiders.size()
	var has_room: bool = size < _profile.get_army_limit(
		elapsed, _simulation.teams[_team].credits
	)
	_train(has_room, reserved_credits, elapsed)
	transports.think(attackers, elapsed - (next_attack - _profile.attack_interval), _find_target)
	_lead_marches(elapsed)
	_lead_attackers()
	var threat: Unit = find_threat()
	if threat != null:
		_order(reserve.filter(_is_free).filter(_is_outside), threat.get_cell())
		return
	var group: Array[Unit] = pick_group(reserve, elapsed)
	if _is_time_to_attack(elapsed, group.size()):
		_launch(elapsed, group)
		return
	var stragglers: Array[Unit] = (reserve + get_waiting_helpers()).filter(
		func(unit: Unit) -> bool:
			return _is_free(unit) and _is_outside(unit) and unit.position.distance_to(rally) > RALLY_RADIUS
	).filter(func(unit: Unit) -> bool: return not outposts.is_capturing(unit))
	_order(stragglers, rally)
	_restore_bridges()
	outposts.think(elapsed, reserve.filter(_is_free).filter(_is_outside), rally)
	houses.think(
		reserve.filter(_is_free).filter(_is_outside), rally, _profile.held_houses, _profile.house_squad
	)


## Wachtende engineers leggen opgeblazen bruggen weer neer.
func _restore_bridges() -> void:
	if not _simulation.bridges.is_enabled or _simulation.blown_bridges.is_empty():
		return
	var engineers: Array[Unit] = get_waiting_helpers().filter(
		func(unit: Unit) -> bool: return BridgeSystem.can_work(unit) and _is_free(unit)
	)
	if not engineers.is_empty():
		_simulation.execute(BridgeCommand.new(engineers, _simulation.blown_bridges[0]))


## Nieuwe units die nog niet zijn uitgestuurd.
func get_reserve() -> Array[Unit]:
	return _simulation.get_team_units(_team).filter(
		func(unit: Unit) -> bool:
			return (
				unit.type.weapon != null
				and not garrison.has(unit)
				and not attackers.has(unit)
				and not raids.raiders.has(unit)
			)
	)


## Of de eerstvolgende aanval een groot offensief is.
func is_offensive_next() -> bool:
	return _profile.offensive_every > 0 and (launches + 1) % _profile.offensive_every == 0


## Zo groot hoort de eerstvolgende aanval te zijn.
func get_next_size() -> int:
	return roundi(attack_size * _profile.offensive_scale) if is_offensive_next() else attack_size


## Wie er met de volgende aanval meegaat. Voertuigen gaan alleen mee met minstens
## evenveel infanterie, halftracks voorop. Duurt dat te lang, bijvoorbeeld omdat de
## infanterie nog bij de vijand staat, dan gaat iedereen die er is.
func pick_group(reserve: Array[Unit], elapsed: float) -> Array[Unit]:
	var size: int = clampi(reserve.size() - _profile.home_guard, 0, get_next_size())
	if not _profile.combines_arms:
		return reserve.slice(0, size)
	var foot: Array[Unit] = reserve.filter(_is_infantry)
	var group: Array[Unit] = []
	if elapsed >= _profile.armor_seconds:
		var vehicles: Array[Unit] = reserve.filter(
			func(unit: Unit) -> bool: return not _is_infantry(unit) and unit.type.seats > 0
		)
		vehicles.append_array(reserve.filter(
			func(unit: Unit) -> bool: return not _is_infantry(unit) and unit.type.seats == 0
		))
		var most: int = mini(size / 2, foot.size())
		if _is_overdue(elapsed):
			most = maxi(most, size - foot.size())
		group = vehicles.slice(0, most)
	group.append_array(foot.slice(0, size - group.size()))
	return group


## Hospikken en engineers die niet met een aanval mee zijn.
func get_waiting_helpers() -> Array[Unit]:
	return _simulation.get_team_units(_team).filter(
		func(unit: Unit) -> bool: return unit.type.is_helper() and not attackers.has(unit)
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


func _train(has_room: bool, reserved_credits: int, elapsed: float) -> void:
	var counts: Dictionary[UnitType, int] = _count_units()
	var trucks: int = counts.get(_profile.truck, 0)
	var tanks: int = counts.get(_profile.tank, 0) + counts.get(_profile.light_tank, 0)
	var mortars: int = counts.get(_profile.mortar, 0)
	var rockets: int = counts.get(_profile.rocket, 0)
	var soldiers: int = counts.get(_profile.infantry, 0) + rockets
	if trucks < _profile.truck_count:
		# Zonder inkomsten houdt alles op, dus dit gaat vóór gebouwen.
		_enqueue(_profile.truck, 0)
	elif _wants_extra_truck(trucks, elapsed):
		_enqueue(_profile.truck, reserved_credits)
	if raids.is_due(elapsed) and _count_raiders(counts) < _profile.raid_size:
		_enqueue(_profile.scout, reserved_credits)
	if not has_room:
		return
	if not _profile.combines_arms or _count_vehicles(counts) < soldiers + mortars:
		if _wants_howitzer(counts, tanks, elapsed):
			_enqueue(_profile.howitzer, reserved_credits)
			if soldiers >= _profile.base_infantry and find_threat() == null:
				# Even niets anders maken, anders komt het geld er nooit.
				return
		else:
			_train_vehicles(counts, soldiers, reserved_credits)
	var has_mortars: bool = _profile.mortar != null and elapsed >= _profile.mortar_seconds
	if has_mortars and mortars < _profile.max_mortars and mortars < soldiers:
		_enqueue(_profile.mortar, reserved_credits)
	if _needs(_profile.medic, _profile.max_medics, soldiers, counts):
		_enqueue(_profile.medic, reserved_credits)
	if _needs_engineer(counts):
		_enqueue(_profile.engineer, reserved_credits)
	if _needs(_profile.sniper, _profile.max_snipers, soldiers, counts):
		_enqueue(_profile.sniper, reserved_credits)
	if soldiers >= _profile.base_infantry + tanks * _profile.infantry_per_tank:
		return
	if _profile.rocket != null and (rockets + 1) * _profile.soldiers_per_rocket <= soldiers + 1:
		_enqueue(_profile.rocket, reserved_credits)
	_enqueue(_profile.infantry, reserved_credits)


func _train_vehicles(
	counts: Dictionary[UnitType, int], soldiers: int, reserved_credits: int
) -> void:
	var lights: int = counts.get(_profile.light_tank, 0)
	var tanks: int = counts.get(_profile.tank, 0) + lights
	var scout_limit: int = _profile.max_scouts
	if _profile.tank != null:
		scout_limit = mini(scout_limit, tanks)
	if counts.get(_profile.scout, 0) < scout_limit:
		_enqueue(_profile.scout, reserved_credits)
	if _profile.light_tank != null and lights < mini(_profile.max_light_tanks, tanks - lights + 1):
		_enqueue(_profile.light_tank, reserved_credits)
	if _needs(_profile.transport, _profile.max_transports, soldiers, counts):
		_enqueue(_profile.transport, reserved_credits)
	if counts.get(_profile.truck, 0) > 0 and _profile.tank != null:
		_enqueue(_profile.tank, reserved_credits)


## Op tijd meer inkomsten, want met een lege kas worden de aanvallen kleiner.
func _wants_extra_truck(trucks: int, elapsed: float) -> bool:
	return (
		trucks < _profile.truck_count + _profile.extra_trucks
		and elapsed >= _profile.extra_truck_seconds
		and _simulation.teams[_team].credits < _profile.surplus_credits
	)


func _count_raiders(counts: Dictionary[UnitType, int]) -> int:
	return counts.get(_profile.scout, 0) + counts.get(_profile.light_tank, 0)


func _wants_howitzer(counts: Dictionary[UnitType, int], tanks: int, elapsed: float) -> bool:
	if _profile.howitzer == null or elapsed < _profile.howitzer_seconds:
		return false
	var queue: ProductionQueue = _simulation.production.get_queue(_team, _profile.howitzer.category)
	var owned: int = counts.get(_profile.howitzer, 0) + queue.count(_profile.howitzer)
	return (
		owned < _profile.max_howitzers
		and tanks >= (owned + 1) * TANKS_PER_HOWITZER
		and _simulation.production.is_unlocked(_team, _profile.howitzer)
	)


func _count_vehicles(counts: Dictionary[UnitType, int]) -> int:
	var total: int = 0
	for type: UnitType in [
		_profile.tank, _profile.light_tank, _profile.scout, _profile.transport,
		_profile.howitzer,
	]:
		if type != null:
			total += counts.get(type, 0)
	return total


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


func _needs_engineer(counts: Dictionary[UnitType, int]) -> bool:
	if _profile.engineer == null or not _simulation.production.is_unlocked(_team, _profile.engineer):
		return false
	var most: int = mini(_profile.max_engineers, _count_vehicles(counts) / VEHICLES_PER_ENGINEER)
	return counts.get(_profile.engineer, 0) < most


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
	var needed: int = get_next_size()
	if elapsed >= next_attack + PATIENCE_SECONDS:
		needed = ceili(needed * 0.5)
	if (_profile.home_guard > 0 or _profile.combines_arms) and _is_overdue(elapsed):
		# Zonder de wacht thuis wordt het leger niet groter; anders houden de aanvallen op.
		needed = mini(needed, _profile.first_attack_size)
	return available >= needed


func _is_overdue(elapsed: float) -> bool:
	return elapsed >= next_attack + 2.0 * PATIENCE_SECONDS


func _launch(elapsed: float, group: Array[Unit]) -> void:
	var helpers: Array[Unit] = get_waiting_helpers()
	attackers.append_array(group)
	attackers.append_array(helpers)
	var earlier: int = marches.size()
	for column: Array[Unit] in _plan_columns(elapsed, group):
		transports.load_group(column)
	if marches.size() > earlier:
		marches[-1].units.append_array(helpers)
	if not routes.is_empty():
		_order(group, routes[launches % routes.size()])
	launches += 1
	next_attack = elapsed + _profile.attack_interval
	attack_size = mini(attack_size + _profile.attack_growth, _profile.max_attack_size)
	attack_launched.emit(group.size())


## Verdeelt een aanval over een of twee groepen en kiest per groep van welke kant ze komt.
## De eerste aanval neemt altijd de kortste weg.
func _plan_columns(elapsed: float, group: Array[Unit]) -> Array[Array]:
	if _profile.flank_chance <= 0.0 or launches == 0 or not routes.is_empty():
		return [group]
	var from: Vector2i = group[0].get_cell()
	var direct: int = flanks.get_direct_side(from)
	# Alles volgt uit de stand van het spel, zodat een geladen spel hetzelfde verloopt.
	var throw: int = hash([dice, launches, roundi(elapsed), _simulation.teams[_team].credits])
	var is_split: bool = is_offensive_next() and _profile.splits_offensives
	var is_direct: bool = posmod(throw, 100) >= roundi(_profile.flank_chance * 100.0)
	if is_direct and not is_split:
		last_side = direct
		return [group]
	var route: Array = flanks.find_route(
		from, FlankPlanner.shuffle_sides([direct, last_side], throw)
	)
	if route.is_empty():
		last_side = direct
		return [group]
	last_side = route[0]
	if not is_split:
		marches.append(AttackMarch.create(group, route[1], elapsed + MARCH_SECONDS))
		return [group]
	var columns: Array[Array] = _split(group)
	var front: Array = flanks.find_route(from, [direct])
	marches.append(AttackMarch.create(columns[1], route[1], elapsed + MARCH_SECONDS))
	if not front.is_empty():
		marches.append(AttackMarch.create(columns[0], front[1], elapsed + MARCH_SECONDS))
	return columns


## Twee groepen met van alles ongeveer de helft.
static func _split(group: Array[Unit]) -> Array[Array]:
	var first: Array[Unit] = []
	var second: Array[Unit] = []
	var counts: Dictionary[UnitType, int] = {}
	for unit: Unit in group:
		counts[unit.type] = counts.get(unit.type, 0) + 1
		if first.size() < second.size() or (first.size() == second.size() and counts[unit.type] % 2 == 1):
			first.append(unit)
		else:
			second.append(unit)
	return [first, second]


## Brengt groepen van punt naar punt. Wie er is, wacht op groepen die nog onderweg zijn, zodat
## ze tegelijk aanvallen.
func _lead_marches(elapsed: float) -> void:
	for march: AttackMarch in marches:
		march.units = march.units.filter(_is_alive)
	marches = marches.filter(
		func(march: AttackMarch) -> bool:
			return not march.units.is_empty() and elapsed < march.deadline
	)
	# Groepen van dezelfde aanval hebben dezelfde uiterste tijd.
	var late: Array = marches.filter(
		func(march: AttackMarch) -> bool: return not march.is_in_position(_is_free)
	).map(func(march: AttackMarch) -> float: return march.deadline)
	marches = marches.filter(
		func(march: AttackMarch) -> bool: return late.has(march.deadline)
	)
	for march: AttackMarch in marches:
		if march.units.any(_is_boarding) or not march.is_gathered(_is_free):
			continue
		if march.has_started:
			if march.points.size() <= 1:
				continue
			march.points.remove_at(0)
		march.has_started = true
		var walking: Array[Unit] = march.units.filter(
			func(unit: Unit) -> bool: return not unit.combat.is_aboard
		)
		_order(walking, march.points[0], true)


func _is_marching(unit: Unit) -> bool:
	return marches.any(func(march: AttackMarch) -> bool: return march.units.has(unit))


## Wie klaar is met zijn vorige doel, gaat door naar het volgende.
func _lead_attackers() -> void:
	if _profile.combines_arms and attackers.any(_is_boarding):
		# Samen vertrekken; het instappen duurt hooguit TransportPlanner.BOARDING_SECONDS.
		return
	var waiting: Array[Unit] = attackers.filter(
		func(unit: Unit) -> bool: return _is_free(unit) and not _is_marching(unit)
	)
	if waiting.is_empty():
		return
	var target: Entity = _find_target(waiting[0].position)
	if target != null:
		_order(waiting, Vector2i(target.position.round()), _profile.combines_arms)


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


func _order(units: Array[Unit], cell: Vector2i, keeps_together: bool = false) -> void:
	if units.is_empty():
		return
	var command: AttackMoveCommand = AttackMoveCommand.new(units, cell)
	command.keeps_together = keeps_together
	_simulation.execute(command)


func _is_alive(unit: Unit) -> bool:
	return not unit.combat.is_dead()


func _is_boarding(unit: Unit) -> bool:
	return unit.boarding != null


func _is_infantry(unit: Unit) -> bool:
	return unit.is_on_foot()


func _is_armed(unit: Unit) -> bool:
	return unit.type.weapon != null


## Wie een huis bij de basis bezet, komt er alleen voor een aanval uit.
func _is_outside(unit: Unit) -> bool:
	return unit.shelter == null


func _is_free(unit: Unit) -> bool:
	if TransportPlanner.is_busy(unit, _simulation) or unit.patient != null or unit.bridge.has_area():
		return false
	return (
		unit.combat.target == null and not unit.combat.is_assaulting() and unit.movement.is_idle()
	)
