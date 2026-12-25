class_name BeachScenario
extends MissionScenario
## Campagne, missie 1: landing op het strand en opmars naar Saint-Clair. Leert de
## besturing; er wordt niet gebouwd.

const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")

const BEACH: Rect2i = Rect2i(0, 0, 23, 74)
const EXIT: Rect2i = Rect2i(23, 22, 12, 16)
const VILLAGE: Rect2i = Rect2i(41, 22, 18, 17)
const COUNTER_START: Rect2i = Rect2i(58, 26, 10, 10)
const COUNTER_GOAL: Vector2i = Vector2i(30, 31)
const RALLY: Vector2i = Vector2i(14, 31)
## Bij zo weinig units komt de versterking.
const REINFORCE_BELOW: int = 7
const REINFORCE_BELOW_EASY: int = 10
const SOLDIER_GROUPS: Array[String] = [
	"beach", "exit_soldiers", "patrol", "village_soldiers", "farm_soldiers", "counter",
]
const SCOUT_GROUPS: Array[String] = ["patrol_scouts", "village_scouts", "counter_scouts"]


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
		+ "Breek daar doorheen, volg de weg en verdrijf de Duitsers uit Saint-Clair en de hoeves "
		+ "eromheen. Morgen moet daar een heel bataljon staan.'"
	)


func get_briefing_map() -> Texture2D:
	return preload("res://assets/sprites/briefing_beach.png")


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


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Verdrijf de Duitsers van het strand", _is_clear.bind(BEACH)),
		Objective.new("Neem de doorgang bij de bunker in", _is_clear.bind(EXIT)),
		Objective.new("Bevrijd Saint-Clair", _is_clear.bind(VILLAGE)),
		Objective.new("Zuiver de rest van het gebied", _is_everyone_gone),
	]


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = []
	_add_buildings(buildings, "exit_bunkers", BUNKER)
	_add_buildings(buildings, "exit_posts", GERMAN_POST)
	_add_buildings(buildings, "village_posts", GERMAN_POST)
	if difficulty != Difficulty.Level.EASY:
		_add_buildings(buildings, "village_guns", GERMAN_GUN)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	for group: String in SOLDIER_GROUPS:
		_add_units(units, "enemy", group, GERMAN)
	if difficulty == Difficulty.Level.EASY:
		_thin_out(units)
	elif difficulty == Difficulty.Level.HARD:
		_add_units(units, "enemy", "hard", GERMAN)
		_arm_last_soldier(units)
	for group: String in SCOUT_GROUPS:
		_add_units(units, "enemy", group, SCOUT)
	return units


## In deze eerste missie heeft alleen op Moeilijk één soldaat een Panzerschreck.
func _arm_last_soldier(units: Array[Unit]) -> void:
	var last: Unit = units.back()
	units[-1] = Unit.new(ROCKET, last.get_cell(), Vector2.LEFT, ENEMY)


func start(simulation: Simulation) -> void:
	var cargos: Array[Array] = [
		_repeat(RIFLEMAN, 7), _repeat(RIFLEMAN, 4) + _repeat(BAZOOKA, 3) + _repeat(MORTAR, 2),
		_repeat(GREYHOUND, 2),
	]
	var shores: Array[Vector2i] = layout.get_landing_cells()
	for i: int in range(shores.size()):
		var cargo: Array[UnitType] = []
		cargo.assign(cargos[i])
		simulation.landing.send(shores[i], cargo, Vector2i(RALLY.x, shores[i].y), i * 1.5)


func create_events() -> Array[MissionEvent]:
	return [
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
			"Strand is schoon! De bunker is taai, luitenant. Mortieren schieten verder dan hij, "
			+ "en bazooka's kraken het beton.",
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
			CAPTAIN, "Saint-Clair is van ons. Er zitten nog Duitsers in de hoeves. Jaag ze weg.",
			_is_clear.bind(VILLAGE), 1.0
		),
		say(
			SERGEANT, "We verliezen te veel mannen! Er komt versterking aan op het strand.",
			_needs_help.bind(_get_help_limit()), 0.0, _send_reinforcement
		),
	]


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
			"Druk op Q en klik verderop. Je troepen rukken op en vechten met alles wat ze "
			+ "onderweg tegenkomen.", AttackMoveCommand
		),
		TutorialStep.new(
			"Kies een groep en druk op Ctrl+1 of Cmd+1 om hem te bewaren. Met de toets 1 kies je "
			+ "die groep later weer.",
			func(guide: TutorialGuide) -> bool: return not guide.selection.groups.is_empty()
		),
	]


func get_outcome(simulation: Simulation) -> Outcome:
	if _is_everyone_gone(simulation):
		return Outcome.WON
	var is_wiped_out: bool = simulation.get_team_units(PLAYER).is_empty()
	return Outcome.LOST if is_wiped_out and not simulation.landing.has_cargo() else Outcome.OPEN



func _send_reinforcement(simulation: Simulation) -> void:
	var cargo: Array[UnitType] = []
	cargo.assign(_repeat(RIFLEMAN, 5) + _repeat(BAZOOKA, 2) + _repeat(GREYHOUND, 2))
	if difficulty != Difficulty.Level.HARD:
		cargo.append_array(_repeat(RIFLEMAN, 4))
	var shore: Vector2i = layout.get_reinforcement_cell()
	simulation.landing.send(shore, cargo, Vector2i(RALLY.x, shore.y))



static func _has_landed(simulation: Simulation) -> bool:
	return not simulation.get_team_units(PLAYER).is_empty()




## Op Makkelijk komt de versterking eerder.
func _get_help_limit() -> int:
	return REINFORCE_BELOW_EASY if difficulty == Difficulty.Level.EASY else REINFORCE_BELOW


static func _needs_help(simulation: Simulation, limit: int) -> bool:
	if simulation.landing.has_cargo():
		return false
	return simulation.get_team_units(PLAYER).size() < limit


static func _launch_counter_attack(simulation: Simulation) -> void:
	var group: Array[Unit] = simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return COUNTER_START.has_point(unit.get_cell())
	)
	if not group.is_empty():
		simulation.execute(AttackMoveCommand.new(group, COUNTER_GOAL))
