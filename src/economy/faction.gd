class_name Faction
extends Resource
## Wat een partij kan bouwen en trainen, in de volgorde van het bouwmenu.

@export var display_name: String = ""
@export var buildings: Array[BuildingType] = []
@export var units: Array[UnitType] = []


## Dezelfde partij met alleen deze producten, op bestandsnaam. Leeg betekent alles.
func limited_to(names: Array[String]) -> Faction:
	if names.is_empty():
		return self
	var is_allowed: Callable = func(product: ProductType) -> bool:
		return names.has(product.resource_path.get_file().get_basename())
	var result: Faction = Faction.new()
	result.display_name = display_name
	result.buildings = buildings.filter(is_allowed)
	result.units = units.filter(is_allowed)
	return result


## Dezelfde partij zonder deze producten.
func without(names: Array[String]) -> Faction:
	if names.is_empty():
		return self
	var allowed: Array[String] = []
	for product: ProductType in (buildings as Array) + (units as Array):
		var key: String = product.resource_path.get_file().get_basename()
		if not names.has(key):
			allowed.append(key)
	return limited_to(allowed)


func get_products(category: ProductType.Category) -> Array[ProductType]:
	var products: Array[ProductType] = []
	products.append_array(buildings)
	products.append_array(units)
	return products.filter(
		func(product: ProductType) -> bool: return product.category == category
	)
