class_name LandingCraft
extends RefCounted
## Een landingsboot die units op het strand afzet en daarna terugvaart.

enum Step { APPROACHING, UNLOADING, LEAVING }

var step: Step = Step.APPROACHING
var start: Vector2
## Plek van het midden van de boot als hij tegen het strand ligt.
var goal: Vector2
var position: Vector2
var previous_position: Vector2
var cargo: Array[UnitType] = []
## Hier verzamelen de units zich na het uitstappen.
var rally: Vector2i
var time_left: float = 0.0
