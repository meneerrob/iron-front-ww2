class_name FlakLamp
extends Node2D
## Zoeklicht bij luchtafweer. Het zoekt de lucht af en volgt een vijandelijk vliegtuig
## zodra dat in de buurt is. Alleen beeld.

const TEXTURE: Texture2D = preload("res://assets/sprites/flak_lamp.png")
const ANCHOR: Vector2 = Vector2(20.0, 20.0)
## Standen van links naar rechts, zie lamp_sheet in tools/art/render_all.py.
const FRAMES: int = 24
const MAX_LEAN: float = deg_to_rad(69.0)
## Van het draaipunt tot de lens, en de maat van de bundel. Die is kleiner dan bij een
## los zoeklicht.
const LENS: float = 7.0
const BEAM_SCALE: Vector2 = Vector2(0.62, 0.55)
## Zo ver vanaf het geschut wordt een vliegtuig gevolgd, in cellen.
const REACH: float = 24.0

var _beam: SearchlightBeam
var _sprite: Sprite2D


func setup(type: BuildingType, phase: float) -> void:
	# Vlak voor het geschut sorteren.
	var front: Vector2 = Vector2(0.0, (type.footprint.x + type.footprint.y) * IsoMath.HALF_TILE.y * 0.5 + 2.0)
	var pivot: Vector2 = BuildingLife.to_screen(type.lamp)
	position = Vector2(pivot.x, front.y)
	var up: Vector2 = Vector2(0.0, pivot.y - front.y)
	_sprite = Art.create_sheet_sprite(TEXTURE, FRAMES, ANCHOR - up)
	add_child(_sprite)
	_beam = SearchlightBeam.new()
	_beam.setup(up, phase, LENS)
	_beam.scale = BEAM_SCALE
	add_child(_beam)
	refresh()


## At is de plek van een vliegtuig op het scherm, in de laag van het gebouw.
func follow(at: Vector2) -> void:
	_beam.follow(at - (get_parent() as Node2D).position - position - _beam.position)


func search() -> void:
	_beam.search()


func switch(is_on: bool) -> void:
	_beam.visible = is_on


func refresh() -> void:
	_sprite.frame = get_frame(_beam.rotation)


static func get_frame(lean: float) -> int:
	return clampi(roundi((lean / MAX_LEAN + 1.0) * 0.5 * (FRAMES - 1)), 0, FRAMES - 1)
