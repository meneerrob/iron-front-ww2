class_name HarvestState
extends RefCounted
## Toestand van een vrachtwagen die voorraden ophaalt. Alleen HarvestSystem
## wijzigt deze.

enum Step { PAUSED, TO_SOURCE, LOADING, TO_DEPOT, UNLOADING }

var step: Step = Step.TO_SOURCE
var source: SupplyPoint
var depot: Building
var cargo: int = 0
## Resterende laad- of lostijd, of wachttijd tot een nieuwe poging.
var time_left: float = 0.0
var is_travelling: bool = false
