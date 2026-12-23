class_name ProductionQueue
extends RefCounted
## Wachtrij voor één soort productie. Het eerste item is in aanbouw.

var items: Array[ProductType] = []
## Van 0 tot 1.
var progress: float = 0.0
## Een gebouw is af en wacht op een plek.
var is_ready: bool = false


func count(type: ProductType) -> int:
	return items.count(type)


func get_current() -> ProductType:
	return null if items.is_empty() else items[0]


func finish_current() -> void:
	items.remove_at(0)
	progress = 0.0
	is_ready = false


## Haalt het laatst toegevoegde item van deze soort weg.
func remove_last(type: ProductType) -> bool:
	var index: int = items.rfind(type)
	if index < 0:
		return false
	if index == 0:
		finish_current()
	else:
		items.remove_at(index)
	return true
