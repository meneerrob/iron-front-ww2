class_name UnitCombat
extends RefCounted
## Gevechtstoestand van één unit. Alleen CombatSystem wijzigt deze.

var health: float
var target: Unit
## Bij een aanvalsbevel achtervolgt de unit zijn doel. Anders schiet hij alleen
## op wat binnen bereik komt.
var is_pursuing: bool = false
## Zelf begonnen achtervolging na een treffer; stopt als het doel ver weg is.
var is_retaliating: bool = false
var reload_left: float = 0.0
## Richting van de koepel in celruimte, als hoek in radialen.
var turret_angle: float = 0.0
## Cel van het doel toen de achtervolging voor het laatst een route kreeg.
var pursuit_cell: Vector2i = Vector2i.MIN


func _init(max_health: float, angle: float) -> void:
	health = max_health
	turret_angle = angle


func is_dead() -> bool:
	return health <= 0.0


func clear_target() -> void:
	target = null
	is_pursuing = false
	is_retaliating = false
	pursuit_cell = Vector2i.MIN
