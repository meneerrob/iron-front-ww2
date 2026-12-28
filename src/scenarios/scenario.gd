# gdlint: disable=max-public-methods
class_name Scenario
extends RefCounted
## Beginsituatie van een spel. Subklassen vullen in wat ze nodig hebben.

enum Outcome { OPEN, WON, LOST }

const BRIEFING_MAP: String = "res://assets/sprites/briefing_%s.png"
const BRIEFING_PHOTO: String = "res://assets/sprites/photo_%s_%d.jpg"
const BRIEFING_PHOTOS: int = 2

var difficulty: Difficulty.Level = Difficulty.Level.NORMAL


## Naam in opgeslagen spellen. Leeg betekent dat opslaan niet kan.
func get_key() -> String:
	return ""


## Verandert als de kaart verandert; een oud opgeslagen spel past er dan niet meer op.
func get_map_hash() -> String:
	return ""


func get_title() -> String:
	return ""


## Tekst vooraf. Leeg betekent meteen beginnen.
func get_briefing() -> String:
	return ""


## Datum en plaats boven de briefing.
func get_date_line() -> String:
	return ""


## Naam van de kaart en de foto's bij de briefing, of leeg.
func get_briefing_name() -> String:
	return ""


## Kaartje bij de briefing, of null.
func get_briefing_map() -> Texture2D:
	var picture: String = get_briefing_name()
	return null if picture.is_empty() else load(BRIEFING_MAP % picture) as Texture2D


## Foto's van de verkenning, uit tools/art/recon_photos.gd.
func get_briefing_photos() -> Array[Texture2D]:
	var photos: Array[Texture2D] = []
	if not get_briefing_name().is_empty():
		for i: int in range(BRIEFING_PHOTOS):
			photos.append(load(BRIEFING_PHOTO % [get_briefing_name(), i + 1]) as Texture2D)
	return photos


## Tekst op het eindscherm.
func get_epilogue(has_won: bool) -> String:
	return "De vijandelijke basis is vernietigd." if has_won else "Je basis is verloren."


## Of de speler een bouwmenu heeft.
func can_build() -> bool:
	return true


## Bestandsnamen van wat de speler mag bouwen. Leeg betekent alles.
func get_available_products() -> Array[String]:
	return []


## Bestandsnamen van wat pas in een latere missie beschikbaar komt.
func get_later_products() -> Array[String]:
	return ["anti_air_gun", "radar_post", "p47"]


## Of een munitiedepot in dit gevecht luchtsteun geeft. Bewaard voor latere missies.
func has_air_support() -> bool:
	return false


## Of een Command Post in dit gevecht houwitsers kan laten schieten.
func has_artillery_support() -> bool:
	return true


## Of een schip voor de kust op afroep schiet, zonder dat er een Command Post nodig is.
func has_naval_support() -> bool:
	return false


## Of engineers bruggen kunnen opblazen en herstellen.
func has_bridge_work() -> bool:
	return false


func create_objectives() -> Array[Objective]:
	return []


## Hoeveel doelen niet nodig zijn om te winnen.
func count_extra_objectives() -> int:
	return create_objectives().filter(
		func(goal: Objective) -> bool: return goal.is_extra()
	).size()


## Wat er tijdens de missie gebeurt, naast de doelen.
func create_events() -> Array[MissionEvent]:
	return []


func create_tutorial() -> Array[TutorialStep]:
	return []


## Teller in beeld, of null.
func get_status(_simulation: Simulation) -> MissionStatus:
	return null


## Om de twee seconden: bevelen voor vijanden zonder computerspeler.
func command_enemy(_simulation: Simulation) -> void:
	pass


## Elke seconde: past de aanvalsroutes en mogelijkheden van de computerspeler aan.
func direct_army(_simulation: Simulation, _army: ArmyCommander) -> void:
	pass


## Extra afloop van een missie. Wie zijn basis kwijt is, heeft altijd al verloren.
func get_outcome(_simulation: Simulation) -> Outcome:
	return Outcome.OPEN


## Eénmalig bij een nieuw spel, als alles op de kaart staat.
func start(_simulation: Simulation) -> void:
	pass


## Zoveel huizen zijn bij het begin al bezet door vijandelijke soldaten die er vlakbij staan.
func count_held_houses() -> int:
	return 0


func create_map(catalog: TerrainCatalog) -> MapData:
	return TestMapBuilder.build(catalog)


## Licht en weer.
func get_mood() -> Mood:
	return Mood.new()


## Grondverf van de kaart, of niets.
func get_paint() -> Array[Texture2D]:
	return []


## Kleur van het blad, stoppels of sneeuw. Alleen beeld.
func get_season() -> Season.Kind:
	return Season.Kind.SUMMER


## Of het water op deze kaart nauwelijks golft.
func has_calm_water() -> bool:
	return false


## Kliffen en bruggen: alleen beeld, het terrein bepaalt al waar units komen.
func create_scenery() -> Array[Obstacle]:
	return TestMapBuilder.create_scenery()


func create_obstacles() -> Array[Obstacle]:
	return []


func create_units() -> Array[Unit]:
	return []


func create_buildings() -> Array[Building]:
	return []


func create_supply_points() -> Array[SupplyPoint]:
	return []


func get_start_credits() -> int:
	return 0


## De computertegenstander, of null als er geen is.
func get_enemy_profile() -> AiProfile:
	return null


## De tegenstander op de gekozen moeilijkheid, of null.
func create_enemy_profile() -> AiProfile:
	var profile: AiProfile = get_enemy_profile()
	return Difficulty.adjust(profile, difficulty) if profile != null else null


## Cel waar de camera begint.
func get_start_cell() -> Vector2:
	return Vector2(31.5, 31.5)
