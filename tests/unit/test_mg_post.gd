extends "res://tests/test_case.gd"
## Een mitrailleurpost is sterk tegen infanterie, maar pantserwagens en bazooka's kunnen hem aan.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const AMERICAN: BuildingType = preload("res://data/buildings/mg_post.tres")
const GERMAN: BuildingType = preload("res://data/buildings/german_mg_post.tres")
const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


func test_two_armored_cars_beat_a_post() -> void:
	for sides: Array in [[GERMAN, "m8_greyhound"], [AMERICAN, "sdkfz_222"]]:
		var fight: Dictionary = _fight(sides[0], sides[1], 2)
		check(fight["is_taken"], "%s: post kapot" % sides[1])
		check_equal(fight["lost"], 0, "%s: niemand kwijt" % sides[1])


func test_four_rockets_beat_a_post() -> void:
	for sides: Array in [[GERMAN, "bazooka_infantry"], [AMERICAN, "german_rocket"]]:
		var fight: Dictionary = _fight(sides[0], sides[1], 4)
		check(fight["is_taken"], "%s: post kapot" % sides[1])
		check(fight["lost"] <= 1, "%s: hoogstens één kwijt" % sides[1])


func test_a_post_still_stops_riflemen() -> void:
	check(not _fight(GERMAN, "rifle_infantry", 6)["is_taken"], "geweren winnen niet")
	check(not _fight(AMERICAN, "german_infantry", 6)["is_taken"], "ook de vijand niet")


func test_a_bunker_is_no_open_post() -> void:
	var bunker: Building = Building.new(BUNKER, Vector2i.ZERO, ENEMY)
	check_equal(bunker.get_armor(), WeaponType.Armor.GUN, "telt als geschut")
	check(not _fight(BUNKER, "m8_greyhound", 2)["is_taken"], "een Greyhound kan er niets tegen")


func test_both_sides_have_equal_weapons_here() -> void:
	for pair: Array in [["m2_browning", "mg34"], ["m2_browning", "mg42_mounted"], ["bazooka", "panzerschreck"]]:
		var ours: WeaponType = load("res://data/weapons/%s.tres" % pair[0])
		var theirs: WeaponType = load("res://data/weapons/%s.tres" % pair[1])
		check_equal(theirs.against_post, ours.against_post, "%s tegen een post" % pair[1])
	check_equal(GERMAN.weapon.against_light, AMERICAN.weapon.against_light, "tegen lichte voertuigen")


func _fight(post_type: BuildingType, attacker: String, count: int) -> Dictionary:
	var simulation: Simulation = Simulation.new(MapData.new(Vector2i(40, 30), load(CATALOG_PATH)))
	var side: Entity.Team = PLAYER if post_type != AMERICAN else ENEMY
	var post: Building = Building.new(post_type, Vector2i(26, 14), ENEMY if side == PLAYER else PLAYER)
	check(simulation.add_building(post), "post past")
	var type: UnitType = load("res://data/units/%s.tres" % attacker)
	var units: Array[Unit] = []
	for i: int in range(count):
		units.append(Unit.new(type, Vector2(10 + 2 * (i / 4), 11 + 2 * (i % 4)), Vector2.RIGHT, side))
		check(simulation.add_unit(units[i]), "unit past")
	simulation.execute(AttackCommand.new(units, post))
	for tick: int in range(20 * 60):
		simulation.tick()
		if post.combat.is_dead() or simulation.get_team_units(side).is_empty():
			break
	return {
		"is_taken": post.combat.is_dead(),
		"lost": count - simulation.get_team_units(side).size(),
	}
