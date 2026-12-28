class_name CaptureView
extends Node2D
## Vlaggenmast voor een gebouw dat te veroveren is. Het bordje bovenin laat zien wat het
## oplevert, de vlag van wie het is, en de ring hoe ver een verovering is.

const POLE_HEIGHT: float = 104.0
const POLE: Color = Color(0.2, 0.17, 0.12)
## Plek van de mast, vanaf de voorste hoek van het gebouw, in cellen.
const OFFSET: Vector2 = Vector2(-0.1, -0.1)
const BADGE_HEIGHT: float = 118.0
const BADGE_RADIUS: float = 15.0
const EDGE: Color = Color(0.08, 0.1, 0.06, 0.95)
const PAPER: Color = Color(0.93, 0.9, 0.8)
const CROSS: Color = Color(0.74, 0.12, 0.1)
const INK: Color = Color(0.16, 0.2, 0.26)
const COIN: Color = Color(0.82, 0.6, 0.16)

var _point: CapturePoint
var _flag: Sprite2D
var _holder: Entity.Team = Entity.Team.NEUTRAL
var _shown: Vector2i = Vector2i(-1, -1)
var _time: float = 0.0


func setup(point: CapturePoint) -> void:
	_point = point
	position = IsoMath.cell_to_screen(Vector2(point.house.get_area().end) - Vector2(0.5, 0.5) + OFFSET)
	refresh(0.0)


func refresh(delta: float) -> void:
	_time += delta
	if _holder != _point.holder:
		_holder = _point.holder
		_raise_flag()
	if _flag != null:
		_flag.frame = floori(
			_time / GarrisonView.FLAG_SECONDS * GarrisonView.FLAG_FRAMES
		) % GarrisonView.FLAG_FRAMES
	var shown: Vector2i = Vector2i(_point.contender, roundi(_point.get_share() * 100.0))
	if shown != _shown:
		_shown = shown
		queue_redraw()


func _raise_flag() -> void:
	if _flag != null:
		_flag.queue_free()
		_flag = null
	if not GarrisonView.FLAGS.has(_holder):
		return
	_flag = Art.create_sheet_sprite(
		GarrisonView.FLAGS[_holder], GarrisonView.FLAG_FRAMES, GarrisonView.FLAG_ANCHOR
	)
	_flag.position.y = -POLE_HEIGHT + 14.0
	add_child(_flag)


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0.0, -POLE_HEIGHT), POLE, 3.5, true)
	var middle: Vector2 = Vector2(0.0, -BADGE_HEIGHT)
	draw_circle(middle, BADGE_RADIUS + 2.5, EDGE, true, -1.0, true)
	draw_circle(middle, BADGE_RADIUS, PAPER, true, -1.0, true)
	draw_set_transform(middle)
	match _point.get_service():
		ObstacleType.Service.HOSPITAL:
			draw_rect(Rect2(-3.0, -9.0, 6.0, 18.0), CROSS)
			draw_rect(Rect2(-9.0, -3.0, 18.0, 6.0), CROSS)
		ObstacleType.Service.GARAGE:
			draw_line(Vector2(-6.0, 7.0), Vector2(2.0, -2.0), INK, 4.5, true)
			draw_arc(Vector2(4.5, -4.5), 4.5, -PI * 0.25 + 0.7, PI * 1.75 - 0.7, 16, INK, 3.4, true)
		ObstacleType.Service.HARBOUR:
			draw_circle(Vector2.ZERO, 9.0, COIN, true, -1.0, true)
			draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 24, INK, 1.6, true)
			draw_line(Vector2(0.0, -5.0), Vector2(0.0, 5.0), INK, 2.4, true)
	if _point.contender != Entity.Team.NEUTRAL:
		var color: Color = UiStyle.GOOD if _point.contender == Entity.Team.PLAYER else UiStyle.ENEMY
		draw_arc(
			Vector2.ZERO, BADGE_RADIUS + 5.0, -PI * 0.5, -PI * 0.5 + TAU * _point.get_share(), 40,
			color, 5.0, true
		)
	draw_set_transform(Vector2.ZERO)
