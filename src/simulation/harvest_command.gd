class_name HarvestCommand
extends Command
## Bevel aan vrachtwagens: haal voorraden op. Zonder bron rijden ze terug naar
## het depot om te lossen.

var source: SupplyPoint


func _init(for_units: Array[Unit], from_source: SupplyPoint) -> void:
	super(for_units)
	source = from_source
