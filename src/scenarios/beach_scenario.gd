class_name BeachScenario
extends MissionScenario
## Campagne, missie 1: landing op het strand, opmars naar Saint-Clair en de
## commandopost in het oosten. Leert de besturing; er wordt niet gebouwd. Twee extra
## doelen helpen de speler: mortieren die zwijgen en parachutisten die meevechten.

const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const GERMAN_MORTAR: UnitType = preload("res://data/units/german_mortar.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const ENGINEER: UnitType = preload("res://data/units/engineer.tres")
const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")

const BEACH: Rect2i = Rect2i(0, 0, 23, 91)
const EXIT: Rect2i = Rect2i(23, 22, 12, 16)
const VILLAGE: Rect2i = Rect2i(41, 22, 18, 17)
const COUNTER_START: Rect2i = Rect2i(58, 26, 10, 10)
const COUNTER_GOAL: Vector2i = Vector2i(30, 31)
const EAST_POST: Rect2i = Rect2i(83, 23, 16, 17)
const MORTAR_AREA: Rect2i = Rect2i(66, 5, 14, 11)
## De hoeve met de parachutisten, en de Duitsers eromheen.
const SIEGE_FARM: Rect2i = Rect2i(74, 64, 18, 18)
const VILLAGE_CENTER: Vector2i = Vector2i(48, 32)
const RALLY: Vector2i = Vector2i(14, 31)
## Bij zo weinig units komt de versterking.
const REINFORCE_BELOW: int = 8
const REINFORCE_BELOW_EASY: int = 10
## Granaten uit de mortierstelling, per moeilijkheid.
const FIRST_SALVO: float = 130.0
const SALVOS: int = 30
const SALVO_SECONDS: Array[float] = [60.0, 55.0, 40.0]
const SALVO_SHELLS: Array[int] = [3, 3, 5]
const SALVO_RADIUS: float = 3.5
const SALVO_LENGTH: float = 4.0
## Soldaten in de aanval vanuit de commandopost, nadat Saint-Clair is gevallen.
const SECOND_ATTACK: Array[int] = [5, 7, 10]
## Op Makkelijk blijft hier maar één op de vijf soldaten weg.
const EASY_LEAVES_OUT: int = 5
const SOLDIER_GROUPS: Array[String] = [
	"beach", "exit_soldiers", "patrol", "village_soldiers", "farm_soldiers", "counter",
	"mortar_soldiers", "siege_soldiers", "east_soldiers",
]
const SCOUT_GROUPS: Array[String] = ["patrol_scouts", "village_scouts", "counter_scouts", "east_scouts"]


func get_key() -> String:
	return "beach"


func get_map_path() -> String:
	return "res://data/maps/beach.json"


func get_title() -> String:
	return "HET STRAND"


func get_date_line() -> String:
	return "6 juni 1944, Normandië"


## Koude ochtend met zeemist.
func get_mood() -> Mood:
	return Mood.create(Color(0.84, 0.91, 1.0), 0.4, Color(0.72, 0.78, 0.83), 0.1)


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'Luitenant, dit is het. Fox Company landt als eerste op dit stuk strand. "
		+ "De kliffen zijn niet te beklimmen; de enige uitweg is de doorgang bij de bunker. "
		+ "Breek daar doorheen, bevrijd Saint-Clair en neem daarna hun commandopost in het oosten. "
		+ "Voor de kust ligt een TORPEDOBOOTJAGER die op afroep hun bunkers beschiet. "
		+ "In het noorden staan MORTIEREN die op je blijven schieten tot je ze uitschakelt. En in een "
		+ "hoeve in het zuidoosten zitten PARACHUTISTEN van ons vast. Haal ze eruit, dan vechten ze "
		+ "met je mee.'"
	)


func get_briefing_name() -> String:
	return "beach"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"Saint-Clair is vrij. Achter jullie rollen de eerste vrachtwagens het strand op. "
			+ "'Goed werk, luitenant,' zegt Walker. 'Slaap een paar uur. Daarna gaan we bouwen.'"
		)
	return "Fox Company komt het strand niet af. Walker laat een tweede golf klaarmaken."


func get_start_cell() -> Vector2:
	return Vector2(13.0, 31.0)


func get_start_credits() -> int:
	return 0


func can_build() -> bool:
	return false


## Een torpedobootjager maakt het gevecht tegen de bunkers eerlijker.
func has_naval_support() -> bool:
	return true


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Verdrijf de Duitsers van het strand", _is_clear.bind(BEACH)),
		Objective.new("Neem de doorgang bij de bunker in", _is_clear.bind(EXIT)),
		Objective.new("Bevrijd Saint-Clair", _is_clear.bind(VILLAGE)),
		Objective.new("Verover de commandopost in het oosten", _has_zone.bind(0)),
		Objective.new("Extra: schakel de mortieren in het noorden uit", _has_zone.bind(1)),
		Objective.new("Extra: bevrijd de parachutisten in het zuidoosten", _has_zone.bind(2)),
	]


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = []
	_add_buildings(buildings, "exit_bunkers", BUNKER)
	_add_buildings(buildings, "exit_posts", GERMAN_POST)
	for group: String in ["village_posts", "mortar_posts", "siege_posts", "east_posts"]:
		_add_buildings(buildings, group, GERMAN_POST)
	if difficulty != Difficulty.Level.EASY:
		_add_buildings(buildings, "village_guns", GERMAN_GUN)
		_add_buildings(buildings, "east_bunkers", BUNKER)
	if difficulty == Difficulty.Level.HARD:
		_add_buildings(buildings, "east_guns", GERMAN_GUN)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	for group: String in SOLDIER_GROUPS:
		_add_units(units, "enemy", group, GERMAN)
	if difficulty == Difficulty.Level.EASY:
		_thin_out(units, EASY_LEAVES_OUT)
	elif difficulty == Difficulty.Level.HARD:
		_add_units(units, "enemy", "hard", GERMAN)
		_arm_last_soldier(units)
	_add_units(units, "enemy", "mortars", GERMAN_MORTAR)
	for group: String in SCOUT_GROUPS:
		_add_units(units, "enemy", group, SCOUT)
	return units


## In deze eerste missie heeft alleen op Moeilijk één soldaat een Panzerschreck.
func _arm_last_soldier(units: Array[Unit]) -> void:
	var last: Unit = units.back()
	units[-1] = Unit.new(ROCKET, last.get_cell(), Vector2.LEFT, ENEMY)


func start(simulation: Simulation) -> void:
	for area: Rect2i in [EAST_POST, MORTAR_AREA, SIEGE_FARM]:
		simulation.zones.append(ZoneHold.create(PLAYER, area, area, 1.0))
	var cargos: Array[Array] = [
		_repeat(RIFLEMAN, 7), _repeat(RIFLEMAN, 4) + _repeat(BAZOOKA, 3) + _repeat(MORTAR, 2),
		_repeat(GREYHOUND, 2) + _repeat(MORTAR, 2) + _repeat(MEDIC, 1) + _repeat(ENGINEER, 1),
	]
	var shores: Array[Vector2i] = layout.get_landing_cells()
	for i: int in range(shores.size()):
		var cargo: Array[UnitType] = []
		cargo.assign(cargos[i])
		simulation.landing.send(shores[i], cargo, Vector2i(RALLY.x, shores[i].y), i * 1.5)


func create_events() -> Array[MissionEvent]:
	var events: Array[MissionEvent] = [
		say(SERGEANT, "Dertig seconden! Hoofden laag en blijf bij elkaar!", always, 0.5),
		say(
			SERGEANT, "Iedereen eruit! Verzamelen op het strand en wacht op mijn teken.",
			_has_landed, 0.5
		),
		say(
			CAPTAIN,
			"Walker hier. Aan beide kanten van het strand zitten Duitsers. Ruim die eerst op.",
			_has_landed, 9.0
		),
		say(
			SERGEANT,
			"Strand is schoon! De bunker is taai, luitenant. Laat het schip erop schieten. Mortieren "
			+ "schieten verder dan hij, en bazooka's kraken het beton. Laat gewonden eerst bij de hospik uitrusten.",
			_is_clear.bind(BEACH), 1.0
		),
		say(
			CAPTAIN, "De doorgang is open. Volg de weg naar Saint-Clair, maar kijk uit je ogen.",
			_is_clear.bind(EXIT), 1.0
		),
		say(
			SERGEANT, "Tegenaanval over de weg! Sta stil als hun pantserwagen schiet, dan graven we ons in.",
			_is_clear.bind(EXIT), 14.0, _launch_counter_attack
		),
		say(
			CAPTAIN,
			"Saint-Clair is van ons. De tweede golf landt nu en komt naar het dorp. Daarna door naar "
			+ "hun commandopost, over de weg naar het oosten.",
			_is_clear.bind(VILLAGE), 1.0, _send_second_wave
		),
		say(
			SERGEANT, "Ze willen het dorp terug! Er komt een groep over de oostelijke weg.",
			_is_clear.bind(VILLAGE), 35.0, _launch_second_attack
		),
		say(
			SERGEANT,
			"Mortieren, uit het noorden! Weg uit de rode cirkels. Dit houdt pas op als we ze pakken.",
			_is_under_fire, 0.2
		),
		say(
			CAPTAIN, "De mortieren zwijgen. Goed werk, dat scheelt ons heel wat mannen.",
			_has_zone.bind(1), 0.5
		),
		say(
			SERGEANT, "Het zijn onze parachutisten! Ze zitten hier al sinds vannacht en willen mee.",
			_has_zone.bind(2), 0.5, _free_paratroopers
		),
		say(
			SERGEANT, "We verliezen te veel mannen! Er komt versterking aan op het strand.",
			_needs_help.bind(_get_help_limit()), 0.0, _send_reinforcement
		),
	]
	if difficulty != Difficulty.Level.HARD:
		events.append(
			say(
				CAPTAIN, "Je hebt te weinig mensen over. Ik stuur alles wat ik nog heb.",
				_needs_last_help, 0.0, _send_reinforcement
			)
		)
	for i: int in range(SALVOS):
		var at: float = FIRST_SALVO + i * SALVO_SECONDS[difficulty]
		events.append(MissionEvent.new(_is_time.bind(at), 0.0, null, _fire_salvo))
	# Achteraan, want een opgeslagen spel bewaart gebeurtenissen op volgorde.
	events.append(
		say(
			CAPTAIN,
			"Ons schip ligt klaar. Druk op H en klik op een bunker, dan schiet het erop. "
			+ "Daarna moet het even laden.",
			_has_landed, 18.0
		)
	)
	events.append(
		say(
			SERGEANT,
			"Een Greyhound is geraakt! We hebben een engineer bij ons. Zet de wagen stil bij hem in "
			+ "de buurt, dan lapt hij hem op.",
			_needs_repair, 1.0
		)
	)
	return events


func create_tutorial() -> Array[TutorialStep]:
	return [
		TutorialStep.new(
			"Kijk rond: beweeg de camera met WASD, de pijltjestoetsen, twee vingers op het trackpad "
			+ "of door de muis tegen de rand van het scherm te houden.",
			func(guide: TutorialGuide) -> bool: return guide.camera_distance > 700.0
		),
		TutorialStep.new(
			"Zoom in en uit met het scrollwiel, of door te knijpen op het trackpad.",
			func(guide: TutorialGuide) -> bool: return guide.zoom_change > 0.15
		),
		TutorialStep.new(
			"Kies je soldaten: houd de linkermuisknop ingedrukt en sleep een kader om ze heen.",
			func(guide: TutorialGuide) -> bool: return guide.selection.get_units().size() >= 4
		),
		TutorialStep.after_command(
			"Klik met de rechtermuisknop op het strand om ze daarheen te sturen.", MoveCommand
		),
		TutorialStep.after_command(
			"Kies je troepen en klik met de rechtermuisknop op een vijand om aan te vallen.",
			AttackCommand
		),
		TutorialStep.after_command(
			"Druk op Q en klik verderop met de rechtermuisknop. Je troepen rukken op en vechten met alles wat ze "
			+ "onderweg tegenkomen.", AttackMoveCommand
		),
		TutorialStep.new(
			"Kies een groep en druk op Ctrl+1 of Cmd+1 om hem te bewaren. Met de toets 1 kies je "
			+ "die groep later weer.",
			func(guide: TutorialGuide) -> bool: return not guide.selection.groups.is_empty()
		),
	]


func get_outcome(simulation: Simulation) -> Outcome:
	var is_west_clear: bool = (
		_is_clear(simulation, BEACH) and _is_clear(simulation, EXIT) and _is_clear(simulation, VILLAGE)
	)
	if is_west_clear and _has_zone(simulation, 0):
		return Outcome.WON
	# Een hospik of engineer alleen kan de missie niet meer winnen.
	var is_wiped_out: bool = not simulation.get_team_units(PLAYER).any(
		func(unit: Unit) -> bool: return unit.type.weapon != null
	)
	return Outcome.LOST if is_wiped_out and not simulation.landing.has_cargo() else Outcome.OPEN


## Zolang de Duitsers hun mortierstelling hebben, schieten ze op de grootste groep.
func _fire_salvo(simulation: Simulation) -> void:
	if _has_zone(simulation, 1) or simulation.get_team_units(PLAYER).is_empty():
		return
	simulation.bombard(
		ENEMY, LastStandScenario.find_cluster(simulation), SALVO_RADIUS, SALVO_SHELLS[difficulty],
		SALVO_LENGTH
	)


func _send_second_wave(simulation: Simulation) -> void:
	var cargo: Array[UnitType] = []
	cargo.assign(_repeat(RIFLEMAN, 7) + _repeat(BAZOOKA, 3) + _repeat(MORTAR, 2) + _repeat(MEDIC, 1))
	var vehicles: Array[UnitType] = []
	vehicles.assign(_repeat(GREYHOUND, 3 if difficulty == Difficulty.Level.EASY else 2) + _repeat(ENGINEER, 1))
	var shores: Array[Vector2i] = layout.get_landing_cells()
	simulation.landing.send(shores[0], cargo, VILLAGE_CENTER)
	simulation.landing.send(shores[2], vehicles, VILLAGE_CENTER + Vector2i(0, 2), 1.5)


func _launch_second_attack(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(_squad(SECOND_ATTACK[difficulty]) + _repeat(SCOUT, 1))
	simulation.spawn_group(ENEMY, types, layout.get_entry("east"), VILLAGE_CENTER)


func _free_paratroopers(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(_repeat(RIFLEMAN, 7) + _repeat(BAZOOKA, 3))
	var farm: Vector2i = layout.get_entry("paratroopers")
	simulation.spawn_group(PLAYER, types, farm, farm + Vector2i(0, 2))


func _send_reinforcement(simulation: Simulation) -> void:
	var cargo: Array[UnitType] = []
	cargo.assign(_repeat(RIFLEMAN, 5) + _repeat(BAZOOKA, 2) + _repeat(GREYHOUND, 2) + _repeat(MEDIC, 1))
	if difficulty != Difficulty.Level.HARD:
		cargo.append_array(_repeat(RIFLEMAN, 5) + _repeat(MORTAR, 2))
	var shore: Vector2i = layout.get_reinforcement_cell()
	simulation.landing.send(shore, cargo, Vector2i(RALLY.x, shore.y))


## Een gebied is veroverd, of er is nergens meer een vijand.
static func _has_zone(simulation: Simulation, index: int) -> bool:
	return simulation.zones[index].is_held() or _is_everyone_gone(simulation)


## Een flink beschadigd voertuig, terwijl er nog een engineer is.
static func _needs_repair(simulation: Simulation) -> bool:
	var own: Array[Unit] = simulation.get_team_units(PLAYER)
	return own.any(func(unit: Unit) -> bool: return unit.type == ENGINEER) and own.any(
		func(unit: Unit) -> bool:
			return HealSystem.is_damaged(unit) and unit.combat.health < unit.type.max_health * 0.7
	)


## Granaten van het eigen schip tellen niet.
static func _is_under_fire(simulation: Simulation) -> bool:
	return simulation.barrages.any(
		func(barrage: Barrage) -> bool: return barrage.team == ENEMY
	)


static func _has_landed(simulation: Simulation) -> bool:
	return not simulation.get_team_units(PLAYER).is_empty()



## Op Makkelijk komt de versterking eerder.
func _get_help_limit() -> int:
	return REINFORCE_BELOW_EASY if difficulty == Difficulty.Level.EASY else REINFORCE_BELOW


static func _needs_help(simulation: Simulation, limit: int) -> bool:
	if simulation.landing.has_cargo():
		return false
	return simulation.get_team_units(PLAYER).size() < limit


## Een laatste boot, als het na Saint-Clair misgaat en de tweede golf er al is.
static func _needs_last_help(simulation: Simulation) -> bool:
	return (
		_is_clear(simulation, VILLAGE) and not simulation.landing.has_cargo()
		and simulation.landing.crafts.is_empty()
		and simulation.get_team_units(PLAYER).size() < REINFORCE_BELOW
	)


static func _launch_counter_attack(simulation: Simulation) -> void:
	var group: Array[Unit] = simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return COUNTER_START.has_point(unit.get_cell())
	)
	if not group.is_empty():
		simulation.execute(AttackMoveCommand.new(group, COUNTER_GOAL))


## Bunkers zijn hier al sterk genoeg tegen infanterie.
func count_held_houses() -> int:
	return 0
