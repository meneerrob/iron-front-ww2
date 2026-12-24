class_name EnemyWave
extends RefCounted
## Eén aanvalsgolf: wanneer, waarvandaan en met welke units.

var seconds: float
## Namen van plekken aan de rand van de kaart; de units worden erover verdeeld.
var entries: Array[String] = []
var types: Array[UnitType] = []


func _init(start: float, places: Array[String], units: Array[UnitType]) -> void:
	seconds = start
	entries = places
	types = units


func spawn(simulation: Simulation, layout: MapLayout, goal: Vector2i) -> void:
	for i: int in range(entries.size()):
		var group: Array[UnitType] = []
		for j: int in range(i, types.size(), entries.size()):
			group.append(types[j])
		simulation.spawn_group(Entity.Team.ENEMY, group, layout.get_entry(entries[i]), goal)
