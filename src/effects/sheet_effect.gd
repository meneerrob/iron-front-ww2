class_name SheetEffect
extends Sprite2D
## Speelt een sprite sheet van één rij één keer af en ruimt zichzelf op.

var _duration: float = 1.0
var _elapsed: float = 0.0


func setup(sheet: Texture2D, frame_count: int, duration: float) -> void:
	texture = sheet
	hframes = frame_count
	_duration = duration


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	frame = floori(_elapsed / _duration * hframes)
