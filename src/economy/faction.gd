class_name Faction
extends Resource
## Wat een partij kan bouwen en trainen, in de volgorde van het bouwmenu.

@export var display_name: String = ""
@export var buildings: Array[BuildingType] = []
@export var units: Array[UnitType] = []


func get_products(category: ProductType.Category) -> Array[ProductType]:
	var products: Array[ProductType] = []
	products.append_array(buildings)
	products.append_array(units)
	return products.filter(
		func(product: ProductType) -> bool: return product.category == category
	)
