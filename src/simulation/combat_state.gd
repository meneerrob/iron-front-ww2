class_name CombatState
extends RefCounted
## Gevechtstoestand van een unit of gebouw. Alleen CombatSystem wijzigt deze.

var health: float
var target: Entity
## Bij een aanvalsbevel achtervolgt de unit zijn doel. Anders schiet hij alleen
## op wat binnen bereik komt.
var is_pursuing: bool = false
## Zelf begonnen achtervolging na een treffer; stopt als het doel ver weg is.
var is_retaliating: bool = false
## Doel van een aanvalsbeweging, of Vector2i.MIN. Onderweg vecht de unit met wat
## hij tegenkomt en daarna gaat hij verder.
var assault_goal: Vector2i = Vector2i.MIN
var assault_attempts: int = 0
var reload_left: float = 0.0
## Lager dan 1 bij stroomtekort.
var reload_speed: float = 1.0
## Richting van de koepel in celruimte, als hoek in radialen.
var turret_angle: float = 0.0
## Ingraven gaat van 0 naar 1. Alleen DigInSystem wijzigt deze twee.
var dig_progress: float = 0.0
var alarm_left: float = 0.0
## In een hinderlaag: onzichtbaar en nog niet in gevecht. Zie AmbushSystem.
var is_hidden: bool = false
## Zit in een voertuig en kan niet geraakt worden.
var is_aboard: bool = false
## Cel van het doel toen de achtervolging voor het laatst een route kreeg.
var pursuit_cell: Vector2i = Vector2i.MIN


func _init(max_health: float, angle: float) -> void:
	health = max_health
	turret_angle = angle


func is_dead() -> bool:
	return health <= 0.0


func is_dug_in() -> bool:
	return dig_progress >= 1.0


func is_assaulting() -> bool:
	return assault_goal != Vector2i.MIN


func start_assault(goal: Vector2i) -> void:
	clear_target()
	assault_goal = goal
	assault_attempts = 0


func stop_assault() -> void:
	assault_goal = Vector2i.MIN


func clear_target() -> void:
	target = null
	is_pursuing = false
	is_retaliating = false
	pursuit_cell = Vector2i.MIN
