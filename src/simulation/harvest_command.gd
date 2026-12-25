class_name HarvestCommand
extends Command
## Bevel aan vrachtwagens: haal voorraden op. Zonder bron rijden ze naar
## een depot om te lossen, en gaan daarna vanzelf verder met ophalen.

var source: SupplyPoint
## Het depot dat de speler aanwijst; zonder keuze het dichtstbijzijnde.
var depot: Building


func _init(for_units: Array[Unit], from_source: SupplyPoint, to_depot: Building = null) -> void:
	super(for_units)
	source = from_source
	depot = to_depot
