class_name AiProfile
extends Resource
## Hoe een computertegenstander speelt. Andere waarden geven een andere sterkte.

@export var start_credits: int = 3500

@export_group("Basis")
## Volgorde van bouwen. Wat verloren gaat, wordt opnieuw gebouwd.
@export var build_order: Array[BuildingType] = []
@export var power_plant: BuildingType
@export var truck: UnitType
@export var truck_count: int = 2

@export_group("Leger")
@export var infantry: UnitType
## Leeg voor een tegenstander zonder tanks.
@export var tank: UnitType
@export var mortar: UnitType
## Snelle pantserwagen tegen infanterie.
@export var scout: UnitType
@export var max_scouts: int = 3
## Vanaf dit moment horen er mortieren bij het leger.
@export var mortar_seconds: float = 480.0
@export var max_mortars: int = 4
## Zoveel infanterie als er nog geen tanks zijn, en daarna per tank erbij.
@export var base_infantry: int = 6
@export var infantry_per_tank: float = 1.5
## Het leger mag met de speeltijd groeien, zodat de druk geleidelijk toeneemt.
@export var starting_army: float = 4.0
@export var army_per_minute: float = 2.5
@export var max_army: int = 32

@export_group("Aanvallen")
@export var first_attack_seconds: float = 240.0
@export var attack_interval: float = 110.0
@export var first_attack_size: int = 5
@export var attack_growth: int = 3
@export var max_attack_size: int = 24
## Zoveel units blijven bij een aanval altijd thuis.
@export var home_guard: int = 0


func get_army_limit(seconds: float) -> int:
	return mini(max_army, floori(starting_army + army_per_minute * seconds / 60.0))
