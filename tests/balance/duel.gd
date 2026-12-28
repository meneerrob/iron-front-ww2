extends SceneTree
## Laat twee computerspelers tegen elkaar spelen en toont het verloop. Handig om
## tempo en balans te beoordelen zonder zelf te spelen.

const PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const MINUTES: int = 36
const TICKS_PER_MINUTE: int = 1200
## Dan verovert de speler een licht bewaakte voorraad.
const CAPTURE_MINUTE: int = 4

var _capture_cells: Dictionary[GDScript, Vector2i] = {
	SkirmishScenario: Vector2i(48, 22),
	FirstStrikeScenario: Vector2i(31, 53),
	BridgeheadScenario: Vector2i(68, 43),
	SkirmishRiverScenario: Vector2i(31, 53),
	SkirmishCoastScenario: Vector2i(68, 43),
	SkirmishHarbourScenario: Vector2i(38, 34),
}
var _script: GDScript = SkirmishScenario
var _late_ticks: int = 0
## Een ander getal geeft een ander gevecht: -- skirmish 1 7
var _dice: int = 0
## Een oneven getal laat de speler in missie 3 eerst het kruispunt nemen.
var _is_crossroads_first: bool = false


func _initialize() -> void:
	# Alleen één missie of kaart, eventueel op één niveau: -- beach 0 of -- airfield 1
	# Een derde getal laat de speler zoveel seconden later beginnen: -- airfield 1 3. Zo speel
	# je hetzelfde gevecht een paar keer net anders; één uitslag hangt van toeval af.
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.size() > 2:
		_late_ticks = roundi(float(arguments[2]) / Simulation.TICK_SECONDS)
		_dice = int(arguments[2])
		_is_crossroads_first = _dice % 2 == 1
	var later_missions: Dictionary[String, GDScript] = {
		"forest": ForestScenario, "station": StationScenario, "airfield": AirfieldScenario,
		"castle": CastleScenario, "village": VillageScenario, "last_stand": LastStandScenario,
	}
	if not arguments.is_empty() and later_missions.has(arguments[0]):
		_script = later_missions[arguments[0]]
		for level: Difficulty.Level in Difficulty.NAMES:
			if arguments.size() < 2 or arguments[1] == str(int(level)):
				_play_village(level)
		quit()
		return
	if arguments.has("bridgehead"):
		_script = BridgeheadScenario
		for level: Difficulty.Level in Difficulty.NAMES:
			if arguments.size() < 2 or arguments[1] == str(int(level)):
				print("Speler die goed doorbouwt en laat aanvalt, vijand %s" % Difficulty.NAMES[level])
				_play(_create_strong_profile(), level)
		quit()
		return
	var maps: Dictionary[String, GDScript] = {
		"skirmish": SkirmishScenario, "skirmish_river": SkirmishRiverScenario,
		"skirmish_coast": SkirmishCoastScenario, "first_strike": FirstStrikeScenario,
		"skirmish_harbour": SkirmishHarbourScenario,
	}
	if not arguments.is_empty() and maps.has(arguments[0]):
		_script = maps[arguments[0]]
		for level: Difficulty.Level in Difficulty.NAMES:
			if arguments.size() < 2 or arguments[1] == str(int(level)):
				print("Speler die goed doorbouwt en laat aanvalt, vijand %s" % Difficulty.NAMES[level])
				_play(_create_strong_profile(), level)
		quit()
		return
	if arguments.has("beach"):
		for level: Difficulty.Level in Difficulty.NAMES:
			if arguments.size() < 2 or arguments[1] == str(int(level)):
				_play_beach(level)
		quit()
		return
	print("== Campagne: Het strand")
	for level: Difficulty.Level in Difficulty.NAMES:
		_play_beach(level)
	print("== Campagne: Het bruggenhoofd")
	_script = BridgeheadScenario
	_play_all()
	for script: GDScript in [VillageScenario, LastStandScenario, ForestScenario, StationScenario, AirfieldScenario, CastleScenario]:
		_script = script
		print("== Campagne: %s" % (script.new() as Scenario).get_title())
		for level: Difficulty.Level in Difficulty.NAMES:
			_play_village(level)
	for script: GDScript in SkirmishScenario.get_maps():
		_script = script
		print("== %s" % (script.new() as Scenario).get_title())
		_play_all()
	print("== Operation First Strike")
	_script = FirstStrikeScenario
	_play_all()
	quit()


func _play_all() -> void:
	# Alle niveaus duurt te lang; zet de lijst tijdelijk op Difficulty.NAMES als dat nodig is.
	for level: Difficulty.Level in [Difficulty.Level.NORMAL]:
		print("Speler die goed doorbouwt en laat aanvalt, vijand %s" % Difficulty.NAMES[level])
		_play(_create_strong_profile(), level)
		print("Speler die niets doet, vijand %s" % Difficulty.NAMES[level])
		_play(null, level)


func _create_strong_profile() -> AiProfile:
	var strong: AiProfile = _create_player_profile()
	# De testspeler houdt zijn eigen speelstijl.
	strong.combines_arms = false
	strong.offensive_every = 0
	strong.flank_chance = 0.0
	strong.raid_size = 0
	strong.extra_trucks = 0
	strong.surplus_army = 0
	strong.soldiers_per_rocket = 4
	strong.army_per_minute = 4.5
	strong.max_army = 45
	strong.truck_count = 4
	strong.first_attack_seconds = 420.0 + 7.0 * _dice
	strong.first_attack_size = 22
	strong.attack_growth = 5
	strong.max_attack_size = 40
	return strong


## Een speler die alles bij elkaar houdt en steeds de dichtstbijzijnde vijand
## aanvalt. Een echte speler gebruikt zijn mortieren beter.
func _play_beach(level: Difficulty.Level) -> void:
	var scenario: BeachScenario = BeachScenario.new()
	scenario.difficulty = level
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var log_line: Callable = func(text: String) -> void:
		print("    %3d s  %2d units, %2d vijanden: %s" % [
			simulation.combat.tick_count * Simulation.TICK_SECONDS,
			simulation.get_team_units(Entity.Team.PLAYER).size(),
			simulation.get_team_units(Entity.Team.ENEMY).size(), text,
		])
	runner.objective_reached.connect(func(goal: Objective) -> void: log_line.call(goal.text))
	runner.message_sent.connect(
		func(message: RadioMessage) -> void:
			if message.text.contains("versterking") or message.text.contains("Tegenaanval"):
				log_line.call(message.text)
	)
	runner.finished.connect(
		func(has_won: bool) -> void: log_line.call("GEWONNEN" if has_won else "VERLOREN")
	)
	simulation.barrage_added.connect(_dodge.bind(simulation))
	print("  Vijand %s" % Difficulty.NAMES[level])
	for tick: int in range(20 * TICKS_PER_MINUTE):
		simulation.tick()
		runner.tick()
		if runner.is_finished:
			return
		if tick >= _late_ticks and tick % 60 == 0 and not simulation.landing.has_cargo():
			_push_on(simulation)
	log_line.call("TIJD OP")


## Een speler die alles uitgeeft. In missie 3 valt hij steeds met alles tegelijk
## aan zodra zijn leger groot genoeg is; in missie 4 blijft hij bij het plein.
func _play_village(level: Difficulty.Level) -> void:
	var scenario: MissionScenario = _script.new()
	scenario.difficulty = level
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var profile: AiProfile = _create_strong_profile()
	profile.first_attack_seconds = INF
	profile.start_credits = scenario.get_start_credits()
	var player: AiPlayer = AiPlayer.new(simulation, Entity.Team.PLAYER, profile)
	var state: Dictionary[String, String] = {"result": ""}
	runner.finished.connect(
		func(has_won: bool) -> void: state["result"] = "GEWONNEN" if has_won else "VERLOREN"
	)
	simulation.team_defeated.connect(
		func(team: Entity.Team) -> void:
			if team == Entity.Team.PLAYER:
				state["result"] = "BASIS KWIJT"
			else:
				# In het spel eindigt het gevecht dan ook, wat de doelen ook zeggen.
				state["result"] = "VIJANDELIJKE BASIS WEG"
	)
	simulation.barrage_added.connect(_dodge.bind(simulation))
	simulation.air.raid_announced.connect(_dodge_raid.bind(simulation))
	print("  Vijand %s" % Difficulty.NAMES[level])
	var is_attacking: bool = false
	var limit: int = profile.max_army
	for tick: int in range(MINUTES * TICKS_PER_MINUTE):
		simulation.tick()
		if tick >= _late_ticks:
			player.tick()
		runner.tick()
		if tick % 100 == 7 * _dice:
			var army: Array[Unit] = simulation.get_team_units(Entity.Team.PLAYER).filter(
				func(unit: Unit) -> bool: return unit.type.weapon != null
			)
			# Een mens bouwt geen honderden soldaten.
			var minutes: float = simulation.get_seconds() / 60.0
			profile.max_army = limit if army.size() < mini(40, 14 + roundi(3.0 * minutes)) else 0
			if _script in [StationScenario, AirfieldScenario]:
				_call_howitzers(simulation, army)
			elif _script == CastleScenario:
				_call_planes(simulation, army)
			if _script != LastStandScenario:
				is_attacking = army.size() >= (12 if is_attacking else 30)
			else:
				is_attacking = true
			if is_attacking:
				# Dit leger luistert niet meer naar de computerspeler.
				for unit: Unit in army:
					player.army.garrison[unit] = true
				if _script == ForestScenario:
					_advance_to_guns(simulation, army)
				elif _script == StationScenario:
					_advance_to_station(simulation, army)
				elif _script == AirfieldScenario:
					_advance_to_airfield(simulation, army)
				elif _script == CastleScenario:
					_advance_to_castle(simulation, army)
				else:
					_advance_to_square(simulation, army)
		if tick % (4 * TICKS_PER_MINUTE) == 0 or not state["result"].is_empty():
			var goals: Array[Objective] = runner.objectives.filter(
				func(goal: Objective) -> bool: return goal.is_done
			)
			print("    %2d min  speler: %s   vijand: %s   doelen %d  %s" % [
				tick / TICKS_PER_MINUTE, _describe(simulation, Entity.Team.PLAYER),
				_describe(simulation, Entity.Team.ENEMY), goals.size(), state["result"],
			])
		if not state["result"].is_empty():
			return
	print("    TIJD OP")


## Via de houtzagerij naar het dichtstbijzijnde vijandelijke gebouw.
## Eerst het seinhuis, dan het station; daar blijft het leger staan.
func _advance_to_station(simulation: Simulation, army: Array[Unit]) -> void:
	var idle: Array[Unit] = army.filter(
		func(unit: Unit) -> bool:
			return unit.combat.target == null and not unit.combat.is_assaulting()
	)
	if idle.size() < army.size() * 0.6:
		return
	var goal: Vector2i = Vector2i(140, 41)
	var area: Rect2i = StationScenario.STATION_SURROUNDINGS
	if not simulation.zones[1].is_held():
		goal = StationScenario.VILLAGE_SQUARE
		area = StationScenario.VILLAGE_SURROUNDINGS
	elif not simulation.trains.is_line_closed:
		goal = Vector2i(98, 47)
		area = StationScenario.SIGNAL_AREA
	var best: Entity = null
	var enemies: Array[Entity] = []
	enemies.append_array(simulation.get_team_units(Entity.Team.ENEMY))
	enemies.append_array(simulation.teams[Entity.Team.ENEMY].buildings)
	for enemy: Entity in enemies:
		if not area.has_point(Vector2i(enemy.position)):
			continue
		if best == null or enemy.distance_from(army[0].position) < best.distance_from(army[0].position):
			best = enemy
	if best != null:
		goal = Vector2i(best.position.round())
	simulation.execute(_advance_together(army, goal))


## Eerst Varencourt, dan de radarpost, dan het vliegveld; daar blijft het leger staan.
func _advance_to_airfield(simulation: Simulation, army: Array[Unit]) -> void:
	var goal: Vector2i = AirfieldScenario.CENTER
	var area: Rect2i = AirfieldScenario.AIRFIELD.grow(3)
	if not simulation.zones[2].is_held():
		goal = AirfieldScenario.VILLAGE_SQUARE
		area = AirfieldScenario.VILLAGE_SURROUNDINGS
	elif not simulation.zones[1].is_held() and simulation.zones[0].elapsed == 0.0:
		goal = Vector2i(111, 18)
		area = AirfieldScenario.RADAR_SURROUNDINGS
	var enemies: Array[Entity] = []
	enemies.append_array(simulation.get_team_units(Entity.Team.ENEMY))
	enemies.append_array(
		simulation.teams[Entity.Team.ENEMY].buildings.filter(
			func(building: Building) -> bool: return not building.type.is_bystander
		)
	)
	_attack_nearest_in(simulation, army, enemies, area, goal)


## Eerst Montreval, dan over de brug naar het kasteel.
func _advance_to_castle(simulation: Simulation, army: Array[Unit]) -> void:
	var goal: Vector2i = CastleScenario.COURTYARD
	var area: Rect2i = CastleScenario.PARK
	if not simulation.zones[1].is_held():
		goal = CastleScenario.TOWN_SQUARE
		area = CastleScenario.TOWN_SURROUNDINGS
	elif not simulation.teams[Entity.Team.ENEMY].buildings.all(
		func(building: Building) -> bool: return building.cell.x > 161 or building.cell.y < 40 or building.cell.y > 80
	):
		area = Rect2i(135, 44, 26, 30)
	var enemies: Array[Entity] = []
	enemies.append_array(simulation.get_team_units(Entity.Team.ENEMY))
	enemies.append_array(simulation.teams[Entity.Team.ENEMY].buildings)
	_attack_nearest_in(simulation, army, enemies, area, goal)


## Bommen op geschut en tanks, boordwapens op soldaten, en nooit binnen bereik van flak.
func _call_planes(simulation: Simulation, army: Array[Unit]) -> void:
	if not simulation.air.is_ready(Entity.Team.PLAYER):
		return
	# Eerst het zware kanon, want daar staat geen luchtafweer bij.
	for gun: Building in simulation.teams[Entity.Team.ENEMY].buildings:
		if gun.type == CastleScenario.SIEGE_GUN and not army.is_empty():
			simulation.execute(
				AirStrikeCommand.new(Entity.Team.PLAYER, Vector2i(gun.position.round()))
			)
			return
	for unit: Unit in army:
		var target: Entity = unit.combat.target
		if target == null or target.position.distance_to(unit.position) < 3.0:
			continue
		# Elk kanon haalt één toestel neer; met meer toestellen komt de rest erdoor.
		var planes: int = simulation.teams[Entity.Team.PLAYER].get_waiting_aircraft().size()
		var guns: int = simulation.air.get_defenders(Entity.Team.PLAYER, target.position).size()
		if guns == 0 or (guns == 1 and planes == 3):
			var is_soft: bool = target.get_armor() == WeaponType.Armor.NONE
			simulation.execute(
				AirStrikeCommand.new(Entity.Team.PLAYER, Vector2i(target.position.round()), is_soft)
			)
			return


func _attack_nearest_in(
	simulation: Simulation, army: Array[Unit], enemies: Array[Entity], area: Rect2i, goal: Vector2i
) -> void:
	var idle: Array[Unit] = army.filter(
		func(unit: Unit) -> bool:
			return unit.combat.target == null and not unit.combat.is_assaulting()
	)
	if idle.size() < army.size() * 0.6:
		return
	var best: Entity = null
	for enemy: Entity in enemies:
		if not area.has_point(Vector2i(enemy.position)):
			continue
		if best == null or enemy.distance_from(army[0].position) < best.distance_from(army[0].position):
			best = enemy
	if best != null:
		goal = Vector2i(best.position.round())
	simulation.execute(_advance_together(army, goal))


func _advance_to_guns(simulation: Simulation, army: Array[Unit]) -> void:
	var idle: Array[Unit] = army.filter(
		func(unit: Unit) -> bool:
			return unit.combat.target == null and not unit.combat.is_assaulting()
	)
	if idle.size() < army.size() * 0.6:
		return
	var center: Vector2 = Vector2.ZERO
	for unit: Unit in army:
		center += unit.position / army.size()
	var best: Entity = null
	var enemies: Array[Entity] = []
	enemies.append_array(simulation.teams[Entity.Team.ENEMY].buildings)
	enemies.append_array(
		simulation.get_team_units(Entity.Team.ENEMY).filter(
			func(unit: Unit) -> bool: return ForestScenario.GUN_AREA.has_point(unit.get_cell())
		)
	)
	for building: Entity in enemies:
		if building.is_protected():
			continue
		if best == null or building.distance_from(center) < best.distance_from(center):
			best = building
	if best != null:
		simulation.execute(_advance_together(army, Vector2i(best.position.round())))


## Laat de houwitsers op de dichtstbijzijnde vijand bij het leger schieten.
func _call_howitzers(simulation: Simulation, army: Array[Unit]) -> void:
	if army.is_empty() or not simulation.artillery.is_ready(Entity.Team.PLAYER):
		return
	for unit: Unit in army:
		if unit.combat.target != null and unit.combat.target.position.distance_to(unit.position) > 4.0:
			var goal: Vector2i = Vector2i(unit.combat.target.position.round())
			simulation.execute(ArtilleryCommand.new(Entity.Team.PLAYER, goal))
			return


## Een echte speler haalt zijn troepen weg zodra hij de cirkels ziet.
func _dodge(barrage: Barrage, simulation: Simulation) -> void:
	var center: Vector2 = Vector2.ZERO
	for place: Vector2 in barrage.places:
		center += place / barrage.places.size()
	for unit: Unit in simulation.get_team_units(Entity.Team.PLAYER):
		var offset: Vector2 = unit.position - center
		if offset.length() < LastStandScenario.BARRAGE_RADIUS + 1.0:
			var away: Vector2 = center + offset.normalized() * 9.0
			simulation.execute(MoveCommand.new([unit], Vector2i(away.round())))


## Een echte speler loopt weg van de rode cirkels.
func _dodge_raid(
	team: Entity.Team, at: Vector2, _seconds: float, simulation: Simulation
) -> void:
	if team == Entity.Team.PLAYER:
		return
	for unit: Unit in simulation.get_team_units(Entity.Team.PLAYER):
		# Vrachtwagens laten we rijden, anders halen ze geen voorraad meer.
		if unit.type.weapon == null:
			continue
		var offset: Vector2 = unit.position - at
		if absf(offset.y) < 4.0 and absf(offset.x) < 9.0:
			var side: float = 1.0 if offset.y >= 0.0 else -1.0
			var away: Vector2 = unit.position + Vector2(0.0, side * 6.0)
			simulation.execute(MoveCommand.new([unit], Vector2i(away.round())))


func _advance_to_square(simulation: Simulation, army: Array[Unit]) -> void:
	var is_defending: bool = _script == LastStandScenario
	var goal: Vector2i = VillageScenario.SQUARE_CENTER
	var village: Rect2i = VillageScenario.VILLAGE
	if is_defending:
		goal = LastStandScenario.SQUARE_CENTER
		village = LastStandScenario.SQUARE.grow(6)
	elif _is_crossroads_first and not simulation.zones[1].is_held():
		# Eerst de aanvoer van het dorp afsnijden, zoals de briefing aanraadt.
		goal = VillageScenario.CROSSROADS.get_center()
		village = VillageScenario.CROSSROADS
	var enemies: Array[Entity] = []
	enemies.append_array(simulation.teams[Entity.Team.ENEMY].buildings)
	enemies.append_array(simulation.get_team_units(Entity.Team.ENEMY))
	for enemy: Entity in enemies:
		var cell: Vector2i = Vector2i(enemy.position.round())
		if village.has_point(cell):
			goal = cell
	var idle: Array[Unit] = army.filter(
		func(unit: Unit) -> bool:
			var is_free: bool = unit.combat.target == null and not unit.combat.is_assaulting()
			return is_free and unit.position.distance_to(goal) > 5.0
	)
	if not idle.is_empty():
		simulation.execute(_advance_together(idle, goal))


## Laat het schip schieten op het dichtstbijzijnde geschut bij de groep.
func _call_ship(simulation: Simulation, units: Array[Unit]) -> void:
	if units.is_empty() or not simulation.artillery.is_ready(Entity.Team.PLAYER):
		return
	for building: Building in simulation.teams[Entity.Team.ENEMY].buildings:
		if building.distance_from(units[0].position) < 14.0:
			var goal: Vector2i = Vector2i(building.position)
			simulation.execute(ArtilleryCommand.new(Entity.Team.PLAYER, goal))
			return


func _push_on(simulation: Simulation) -> void:
	var units: Array[Unit] = simulation.get_team_units(Entity.Team.PLAYER)
	_call_ship(simulation, units)
	var idle: Array[Unit] = units.filter(
		func(unit: Unit) -> bool: return unit.combat.target == null and unit.movement.is_idle()
	)
	if idle.size() < units.size() * 0.7 or units.is_empty():
		return
	# Eerst wachten tot de groep bij elkaar is, zoals een speler ook doet.
	var near: Array[Unit] = units.filter(
		func(unit: Unit) -> bool: return unit.position.distance_to(units[0].position) < 12.0
	)
	if near.size() < units.size() * 0.8:
		simulation.execute(_advance_together(units, units[0].get_cell()))
		return
	var targets: Array[Entity] = []
	# Gebied voor gebied, zoals de radio het vraagt; de extra doelen voor de commandopost.
	for area: Rect2i in [
		BeachScenario.EXIT, BeachScenario.BEACH, BeachScenario.VILLAGE.grow(3), BeachScenario.MORTAR_AREA,
		BeachScenario.SIEGE_FARM, BeachScenario.EAST_POST, Rect2i(0, 0, 200, 200),
	]:
		if not targets.is_empty():
			break
		for enemy: Entity in simulation.get_team_units(Entity.Team.ENEMY) + simulation.teams[Entity.Team.ENEMY].buildings:
			if area.has_point(Vector2i(enemy.position)):
				targets.append(enemy)
	var best: Entity = null
	for target: Entity in targets:
		var distance: float = target.distance_from(units[0].position)
		if best == null or distance < best.distance_from(units[0].position):
			best = target
	if best != null:
		simulation.execute(_advance_together(units, Vector2i(best.position.round())))


## Zonder profiel doet de speler niets.
func _play(
	profile: AiProfile, level: Difficulty.Level = Difficulty.Level.NORMAL
) -> void:
	var scenario: Scenario = _script.new()
	scenario.difficulty = level
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var enemy: AiProfile = scenario.create_enemy_profile()
	var ai: AiPlayer = AiPlayer.new(simulation, Entity.Team.ENEMY, enemy, scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	runner.message_sent.connect(
		func(message: RadioMessage) -> void:
			print("    %4d s  radio: %s" % [simulation.get_seconds(), message.text])
	)
	simulation.barrage_added.connect(_dodge.bind(simulation))
	ai.army.dice = _dice
	var player: AiPlayer = null
	if profile != null:
		player = AiPlayer.new(simulation, Entity.Team.PLAYER, profile)
	var state: Dictionary[String, String] = {"result": ""}
	ai.army.attack_launched.connect(
		func(size: int) -> void: print("    aanval van de computer met %d units" % size)
	)
	simulation.team_defeated.connect(
		func(team: Entity.Team) -> void:
			state["result"] = "speler verslagen" if team == Entity.Team.PLAYER else "computer verslagen"
	)
	var started: int = Time.get_ticks_msec()
	for minute: int in range(1, MINUTES + 1):
		var slowest: int = 0
		if player != null and _script == BridgeheadScenario:
			# Zonder tanks zijn bazooka's nodig tegen gebouwen.
			profile.infantry = TestScenario.RIFLEMAN if minute % 2 == 0 else CountryScenario.BAZOOKA
		if player != null and minute == CAPTURE_MINUTE:
			var group: Array[Unit] = simulation.get_team_units(Entity.Team.PLAYER)
			simulation.execute(_advance_together(group, _capture_cells[_script]))
		for i: int in range(TICKS_PER_MINUTE):
			var before: int = Time.get_ticks_usec()
			simulation.tick()
			runner.tick()
			ai.tick()
			if player != null and simulation.combat.tick_count > _late_ticks:
				player.tick()
			slowest = maxi(slowest, Time.get_ticks_usec() - before)
			if not state["result"].is_empty():
				break
		print("  %2d min  speler: %s   computer: %s   traagste tik %.1f ms" % [
			minute, _describe(simulation, Entity.Team.PLAYER),
			_describe(simulation, Entity.Team.ENEMY), slowest / 1000.0,
		])
		if not state["result"].is_empty():
			print("  UITSLAG na %d min: %s" % [minute, state["result"]])
			break
	print("  duur %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))


## Zoals de speler dat met Q doet.
func _advance_together(units: Array[Unit], goal: Vector2i) -> AttackMoveCommand:
	var command: AttackMoveCommand = AttackMoveCommand.new(units, goal)
	command.keeps_together = true
	return command


func _describe(simulation: Simulation, team: Entity.Team) -> String:
	var units: Array[Unit] = simulation.get_team_units(team)
	var tanks: int = units.filter(
		func(unit: Unit) -> bool: return unit.type.armor == WeaponType.Armor.HEAVY
	).size()
	var howitzers: int = units.filter(
		func(unit: Unit) -> bool: return unit.type.gun_poses > 0
	).size()
	return "$%5d %2d gebouwen %2d units (%d tanks, %d houwitsers)" % [
		simulation.teams[team].credits, simulation.teams[team].buildings.size(), units.size(), tanks,
		howitzers,
	]


## Dezelfde speelstijl met Amerikaanse gebouwen en units.
func _create_player_profile() -> AiProfile:
	var profile: AiProfile = PROFILE.duplicate()
	var order: Array[BuildingType] = []
	for file_name: String in [
		"power_plant", "supply_depot", "barracks", "war_factory", "ammunition_depot",
		"gun_turret", "mg_post",
		"power_plant", "gun_turret",
	]:
		order.append(load("res://data/buildings/%s.tres" % file_name))
	var is_free_battle: bool = (
		_script == FirstStrikeScenario or _script in SkirmishScenario.get_maps()
	)
	if is_free_battle or _script in [
		LastStandScenario, ForestScenario, StationScenario, AirfieldScenario, CastleScenario
	]:
		order.append(load("res://data/buildings/first_aid_post.tres"))
	if _script == AirfieldScenario:
		order.insert(4, load("res://data/buildings/anti_air_gun.tres"))
		order.append(load("res://data/buildings/anti_air_gun.tres"))
	if _script == CastleScenario:
		order.append(load("res://data/buildings/radar_post.tres"))
	if is_free_battle or _script in [StationScenario, AirfieldScenario]:
		order.append(load("res://data/buildings/command_post.tres"))
	var has_howitzers: bool = is_free_battle or _script in [AirfieldScenario, CastleScenario]
	var has_engineers: bool = has_howitzers or _script in [ForestScenario, StationScenario]
	if has_engineers:
		order.append(load("res://data/buildings/engineering_centre.tres"))
	profile.howitzer = load("res://data/units/m12_gmc.tres") if has_howitzers else null
	profile.build_order = order
	profile.power_plant = order[0]
	profile.truck = load("res://data/units/supply_truck.tres")
	profile.infantry = TestScenario.RIFLEMAN
	profile.mortar = load("res://data/units/mortar_infantry.tres")
	profile.scout = load("res://data/units/m8_greyhound.tres")
	profile.tank = TestScenario.SHERMAN
	profile.rocket = TestScenario.BAZOOKA
	profile.light_tank = TestScenario.STUART if is_free_battle else null
	profile.medic = load("res://data/units/medic.tres") if is_free_battle else null
	profile.sniper = load("res://data/units/sniper.tres") if is_free_battle else null
	profile.engineer = load("res://data/units/engineer.tres") if has_engineers else null
	profile.transport = load("res://data/units/m3_halftrack.tres") if is_free_battle else null
	if _script == VillageScenario:
		profile.tank = TestScenario.STUART
	if _script == BridgeheadScenario:
		# Wat deze missie niet aanbiedt.
		profile.tank = null
		profile.mortar = null
		profile.base_infantry = 20
		profile.build_order = order.filter(
			func(type: BuildingType) -> bool:
				return (
					not type.resource_path.contains("gun_turret")
					and not type.resource_path.contains("ammunition_depot")
				)
		)
	return profile
