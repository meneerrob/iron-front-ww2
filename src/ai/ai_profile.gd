class_name AiProfile
extends Resource
## Hoe een computertegenstander speelt. Andere waarden geven een andere sterkte.

@export var start_credits: int = 4000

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
## Soldaat tegen tanks. Leeg voor een tegenstander zonder.
@export var rocket: UnitType
## Eén op de zoveel soldaten krijgt een antitankwapen.
@export var soldiers_per_rocket: int = 4
## Lichte tank, om de tijd tot de zware tanks te overbruggen.
@export var light_tank: UnitType
@export var max_light_tanks: int = 2
@export var medic: UnitType
@export var max_medics: int = 2
## Schakelt van ver soldaten uit. Leeg voor een tegenstander zonder.
@export var sniper: UnitType
@export var max_snipers: int = 2
## Houwitser op rupsbanden, voor later in het gevecht. Leeg voor een tegenstander zonder.
@export var howitzer: UnitType
@export var max_howitzers: int = 2
## Vanaf dit moment spaart de computer voor houwitsers.
@export var howitzer_seconds: float = 720.0
## Brengt infanterie snel naar het front.
@export var transport: UnitType
@export var max_transports: int = 1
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
## Zoveel moet een doel voor de houwitsers waard zijn; een gebouw telt voor twee.
@export var artillery_worth: int = 4
@export var attack_growth: int = 3
@export var max_attack_size: int = 24
## Vanaf dit moment rijden er voertuigen mee; eerdere aanvallen zijn alleen infanterie.
@export var armor_seconds: float = 0.0
## Minstens de helft van een aanval is infanterie, en voertuigen wachten onderweg op haar.
@export var combines_arms: bool = false
## Elke zoveelste aanval is een groot offensief. Nul betekent nooit.
@export var offensive_every: int = 0
## Zoveel keer zo groot als een gewone aanval op dat moment.
@export var offensive_scale: float = 1.7
## Zoveel units blijven bij een aanval altijd thuis.
@export var home_guard: int = 0
## Zoveel huizen bij de basis worden bezet door wie op de volgende aanval wacht.
@export var held_houses: int = 4
@export var house_squad: int = 3


func get_army_limit(seconds: float) -> int:
	return mini(max_army, floori(starting_army + army_per_minute * seconds / 60.0))
