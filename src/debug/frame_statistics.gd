class_name FrameStatistics
extends RefCounted
## Verzamelt frametijden en vat ze samen.

var _frame_times: PackedFloat32Array = PackedFloat32Array()


func add(delta: float) -> void:
	_frame_times.append(delta)


func get_average_fps() -> float:
	var total: float = 0.0
	for time: float in _frame_times:
		total += time
	return _frame_times.size() / total if total > 0.0 else 0.0


## Gemiddelde FPS over de traagste 1% van de frames; laat haperingen zien.
func get_low_fps() -> float:
	if _frame_times.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = _frame_times.duplicate()
	sorted.sort()
	sorted.reverse()
	var count: int = maxi(1, floori(sorted.size() * 0.01))
	var total: float = 0.0
	for i: int in range(count):
		total += sorted[i]
	return count / total
