class_name AirStrikeView
extends Node2D
## Het vliegtuig van een luchtaanval, met zijn schaduw op de grond en vallende bommen.

const PLANES: Dictionary[AirStrike.Kind, Texture2D] = {
	AirStrike.Kind.P47: preload("res://assets/sprites/p47.png"),
	AirStrike.Kind.JU87: preload("res://assets/sprites/ju87_flying.png"),
	AirStrike.Kind.JU88: preload("res://assets/sprites/ju88_flying.png"),
}
const FRAMES: int = 4
const ANCHOR: Vector2 = Vector2(150, 120)
const RAID_ANCHOR: Vector2 = Vector2(210, 170)
const SIZE: float = 1.45
## Hoogte boven de grond, in pixels.
const ALTITUDE: float = 330.0
const SPIN: float = 30.0
## Een aangekondigde aanval is pas zo kort voor de aankomst te zien.
const APPEAR_SECONDS: float = 4.0
const FALL_SECONDS: float = 0.75
const BOMB_COLOR: Color = Color(0.16, 0.17, 0.13)

var strike: AirStrike

var _plane: Sprite2D
var _shadow: Sprite2D
var _elapsed: float = 0.0


## Ground is de laag voor de schaduw.
func setup(air_strike: AirStrike, ground: Node2D) -> void:
	strike = air_strike
	z_index = 3
	_shadow = _create_sprite()
	_shadow.modulate = Color(0.0, 0.0, 0.0, 0.3)
	_shadow.scale *= Vector2(1.0, 0.8)
	ground.add_child(_shadow)
	_plane = _create_sprite()
	_plane.position.y = -ALTITUDE
	add_child(_plane)
	refresh(0.0)


## Extra is de tijd sinds de laatste simulatietik.
func refresh(extra: float) -> void:
	position = IsoMath.cell_to_screen(strike.get_position(extra))
	_shadow.position = position
	_elapsed = strike.elapsed + extra
	visible = _elapsed > -APPEAR_SECONDS
	_shadow.visible = visible
	var fall: float = strike.get_fall(extra)
	_plane.position.y = -ALTITUDE * (1.0 - fall * fall)
	_plane.rotation = fall * 0.7 * signf(strike.heading.x - strike.heading.y)
	_plane.frame = posmod(floori(_elapsed * SPIN), FRAMES)
	queue_redraw()


## Plek van het vliegtuig zelf, dus niet op de grond.
func get_plane_position() -> Vector2:
	return position + _plane.position


func remove() -> void:
	_shadow.queue_free()
	queue_free()


func _draw() -> void:
	if strike.is_downed():
		return
	for i: int in range(AirStrike.BOMBS):
		var left: float = strike.get_impact_time(i) - _elapsed
		if left <= 0.0 or left > FALL_SECONDS:
			continue
		var fallen: float = 1.0 - left / FALL_SECONDS
		var from: Vector2 = IsoMath.cell_to_screen(
			strike.get_impact(i) - strike.heading * AirStrike.SPEED * left * 0.6
		)
		var at: Vector2 = from - Vector2(0.0, ALTITUDE * (1.0 - fallen * fallen)) - position
		draw_line(at, at + Vector2(3.0, 13.0), BOMB_COLOR, 6.0, true)


func _create_sprite() -> Sprite2D:
	var sprite: Sprite2D = Art.create_sheet_sprite(
		PLANES[strike.plane], FRAMES, RAID_ANCHOR if strike.is_raid() else ANCHOR
	)
	sprite.scale *= SIZE
	return sprite
