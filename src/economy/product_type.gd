class_name ProductType
extends Resource
## Iets wat geproduceerd kan worden: een gebouw of een unit.

enum Category { NONE, BUILDING, INFANTRY, VEHICLE }

@export var display_name: String = ""

@export_group("Productie")
@export var category: Category = Category.NONE
@export var cost: int = 100
## Seconden, bij voldoende stroom.
@export var build_time: float = 5.0
## Gebouwen die de speler moet bezitten.
@export var prerequisites: Array[ProductType] = []
## Afbeelding voor het bouwmenu.
@export var icon: Texture2D
