class_name Mood
extends RefCounted
## Licht en weer van een missie.

## Kleur waarmee de hele wereld vermenigvuldigd wordt.
var light: Color = Color.WHITE
## Mist of rook, van 0 tot 1.
var fog: float = 0.0
var fog_color: Color = Color(0.8, 0.84, 0.86)
## Dichtheid van lage mist die tussen de bomen hangt, van 0 tot 1.
var ground_mist: float = 0.0
## Schaduwen van overdrijvende wolken, van 0 tot 1.
var clouds: float = 0.18
## Donkere randen in beeld, van 0 tot 1.
var vignette: float = 0.22


static func create(tint: Color, mist: float, mist_color: Color, shadows: float) -> Mood:
	var mood: Mood = Mood.new()
	mood.light = tint
	mood.fog = mist
	mood.fog_color = mist_color
	mood.clouds = shadows
	return mood
