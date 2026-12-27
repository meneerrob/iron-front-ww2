class_name TargetChoice
extends RefCounted
## Hoe goed een doel bij een wapen past. Een bazooka kiest zo eerst een tank en een geweer
## eerst een soldaat, ook als er iets anders dichterbij staat.

enum Fit { GOOD, FAIR, POOR }

## Vanaf dit deel van het beste effect van een wapen past een doel er goed of redelijk bij.
const GOOD_SHARE: float = 0.65
const FAIR_SHARE: float = 0.2
## Groter dan elk bereik: een beter passend doel gaat voor, hoe ver het ook staat.
const STEP: float = 20.0


static func get_fit(weapon: WeaponType, target: Entity) -> Fit:
	var share: float = _get_factor(weapon, target) / weapon.get_best_factor()
	if share >= GOOD_SHARE:
		return Fit.GOOD
	return Fit.FAIR if share >= FAIR_SHARE else Fit.POOR


## Lager is beter. Binnen dezelfde groep wint het dichtstbijzijnde doel.
static func get_score(weapon: WeaponType, target: Entity, distance: float) -> float:
	return distance + STEP * get_fit(weapon, target)


static func _get_factor(weapon: WeaponType, target: Entity) -> float:
	if target is Obstacle:
		return weapon.get_garrison_factor()
	return weapon.get_factor_against(target.get_armor())
