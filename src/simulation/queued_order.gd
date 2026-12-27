class_name QueuedOrder
extends RefCounted
## Eén bevel dat een unit later uitvoert.

enum Kind { MOVE, ADVANCE, ATTACK, UNLOAD }

var kind: Kind
## Eigen plek van deze unit bij MOVE en ADVANCE.
var cell: Vector2i
## Plek die de speler aanwees, gelijk voor de hele groep.
var goal: Vector2i
var order_id: int = 0
## Alleen bij ATTACK.
var target: Entity
