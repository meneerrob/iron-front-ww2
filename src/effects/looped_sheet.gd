class_name LoopedSheet
extends Sprite2D
## Speelt een sprite sheet eindeloos af, zoals een vlag, een kraan of vuur.

var _frame_count: int = 1
var _speed: float = 12.0
## Heen en weer in plaats van steeds opnieuw vooraan.
var _is_swinging: bool = false
var _time: float = 0.0


func setup(
	sheet: Texture2D, frame_count: int, frames_per_second: float, is_swinging: bool = false
) -> void:
	texture = sheet
	hframes = Art.COLUMNS
	vframes = ceili(float(frame_count) / Art.COLUMNS)
	_frame_count = frame_count
	_speed = frames_per_second
	_is_swinging = is_swinging
	_time = randf() * frame_count / frames_per_second


func _process(delta: float) -> void:
	_time += delta
	frame = get_frame_at(_time * _speed, _frame_count, _is_swinging)


## Een zwaai remt af aan de uiteinden.
static func get_frame_at(step: float, count: int, is_swinging: bool) -> int:
	if not is_swinging:
		return posmod(floori(step), count)
	var phase: float = 0.5 - 0.5 * cos(PI * step / count)
	return clampi(roundi(phase * (count - 1)), 0, count - 1)
